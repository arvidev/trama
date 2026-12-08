import 'dart:convert';

import '../contract/specs.dart';
import '../errors.dart';
import '../expr/ast.dart';
import 'action_step.dart';
import 'document.dart';
import 'event_handler.dart';
import 'feed.dart';
import 'protocol.dart';
import 'repeated_id.dart';

/// Reads the protocol JSON into the immutable model, with the expressions
/// compiled. A shape error is a [TramaFormatException] with its path.
///
/// It checks the shape only (keys, types, expression syntax, repeated ids,
/// template cycles, nesting up to [Protocol.maxDocumentDepth] levels);
/// whether components, actions and identifiers exist is the job of
/// `tramaValidate`. An unknown top-level key is an error: this SDK reads
/// only the current protocol, so a document that needs a newer one fails
/// to open instead of opening wrong. Keys starting
/// with `$` are ignored and kept in `ignoredKeys`.
///
/// Constant values (the initial `state`, constant props and arguments) are
/// frozen: their maps and lists are unmodifiable, so a document shared by
/// many sessions never changes.
///
/// ```dart
/// try {
///   final document = DocumentCodec.decode(jsonText);
/// } on TramaFormatException catch (error) {
///   print(error); // TramaFormatException: "root" is required (at root)
/// }
/// ```
abstract final class DocumentCodec {
  /// Decodes a document from JSON text or an already decoded map; the same
  /// as [TramaDocument.parse].
  static TramaDocument decode(Object source) {
    Object? json = source;
    if (source is String) {
      try {
        json = jsonDecode(source);
      } on FormatException catch (error) {
        throw TramaFormatException('invalid JSON: ${error.message}');
      }
    }
    if (json is! Map) {
      throw TramaFormatException('the document must be a JSON object');
    }
    return _Reader().read(_stringKeys(json));
  }

  /// Reads a single node outside a document, such as the argument of type
  /// `PropType.node` of an action (the `child` of `showDialog`); [path]
  /// names it in error messages and derives the ids of its nodes. Templates
  /// it `use`s are not checked: they belong to the document of the step.
  static TramaNode node(Object? json, String path) =>
      _Reader()._node(json, path, '@$path');

  /// Compiles a prop or argument value: `{"$": ...}` at any depth becomes
  /// an expression; [path] names the value in error messages. Constant maps
  /// and lists come out frozen.
  static TramaValue value(Object? json, String path) => _value(json, path, 0);

  static TramaValue _value(Object? json, String path, int depth) {
    if (json is Map) {
      if (json.length == 1 && json.containsKey(r'$')) {
        return TramaExprValue(_parseExpr(json[r'$'], path));
      }
      _deep(depth, path);
      final entries = <String, TramaValue>{};
      var constant = true;
      for (final entry in json.entries) {
        final key = '${entry.key}';
        final compiled = _value(entry.value, '$path.$key', depth + 1);
        if (compiled is! TramaConstant) constant = false;
        entries[key] = compiled;
      }
      if (!constant) return TramaMapValue(entries);
      return TramaConstant(
        Map<String, Object?>.unmodifiable({
          for (final MapEntry(:key, :value) in entries.entries)
            key: (value as TramaConstant).value,
        }),
      );
    }
    if (json is List) {
      _deep(depth, path);
      final items = <TramaValue>[];
      var constant = true;
      for (var i = 0; i < json.length; i++) {
        final compiled = _value(json[i], '$path[$i]', depth + 1);
        if (compiled is! TramaConstant) constant = false;
        items.add(compiled);
      }
      if (!constant) return TramaListValue(items);
      return TramaConstant(
        List<Object?>.unmodifiable([
          for (final item in items) (item as TramaConstant).value,
        ]),
      );
    }
    return TramaConstant(json);
  }

  static Object? _freeze(Object? json, String path, int depth) {
    if (json is Map) {
      _deep(depth, path);
      return Map<String, Object?>.unmodifiable({
        for (final MapEntry(:key, :value) in json.entries)
          '$key': _freeze(value, '$path.$key', depth + 1),
      });
    }
    if (json is List) {
      _deep(depth, path);
      return List<Object?>.unmodifiable([
        for (var i = 0; i < json.length; i++)
          _freeze(json[i], '$path[$i]', depth + 1),
      ]);
    }
    return json;
  }
}

void _deep(int depth, String path) {
  if (depth >= Protocol.maxDocumentDepth) {
    _fail(
      'nested deeper than ${Protocol.maxDocumentDepth} levels',
      path,
    );
  }
}

Map<String, Object?> _stringKeys(Map<Object?, Object?> map) =>
    map is Map<String, Object?>
    ? map
    : {for (final entry in map.entries) '${entry.key}': entry.value};

bool _isReservedKey(String key) => key.startsWith(r'$');

List<String> _ignoredKeys(Map<String, Object?> map) => [
  for (final key in map.keys)
    if (_isReservedKey(key)) key,
];

Never _fail(String message, String path) =>
    throw TramaFormatException(message, path: path);

TramaExpr _parseExpr(Object? source, String path) {
  if (source is! String) _fail('expected an expression string', path);
  try {
    return TramaExpr.parse(source);
  } on ExpressionException catch (error) {
    _fail('invalid expression: ${error.message}', path);
  }
}

class _Reader {
  static const _topLevel = {
    'sdui',
    'id',
    'params',
    'state',
    'functions',
    'actions',
    'templates',
    'on',
    'canPop',
    'shared',
    'feeds',
    'sensitive',
    'root',
  };

  static const _feedKeys = {
    'load',
    'by',
    'pageSize',
    'key',
    'args',
    'firstPage',
    'autoload',
  };

  static const _reserved = {
    'type',
    'variant',
    'use',
    'with',
    'id',
    'if',
    'for',
    'bind',
    'on',
    'children',
    'slots',
    'fallback',
  };

  static const _common = {'do', 'as', 'onError', 'finally'};

  static const _handlerKeys = {'do', 'policy', 'debounce'};

  static const _controlKeys = {
    'set': {'path', 'value'},
    'if': {'when', 'then', 'else'},
    'run': {'name', 'args'},
    'return': {'value'},
    'emit': {'name', 'data', 'sensitive'},
    'parallel': {'branches'},
    'unawaited': {'steps'},
  };

  final Map<String, String> _ids = {};
  final List<(String, String)> _uses = [];
  final List<(String, String)> _runs = [];
  int _depth = 0;

  T _nested<T>(String path, T Function() read) {
    _deep(_depth, path);
    _depth++;
    try {
      return read();
    } finally {
      _depth--;
    }
  }

  TramaDocument read(Map<String, Object?> json) {
    final version = json['sdui'];
    if (version is! int) {
      _fail('"sdui" must be an integer with the protocol version', 'sdui');
    }
    if (version < Protocol.minVersion || version > Protocol.maxVersion) {
      throw TramaFormatException(
        'protocol version $version is not supported '
        '(accepted: ${Protocol.minVersion} to ${Protocol.maxVersion})',
        path: 'sdui',
        kind: ErrorKind.version,
      );
    }
    for (final key in json.keys) {
      if (!_topLevel.contains(key) && !_isReservedKey(key)) {
        _fail(
          'unknown key "$key": this SDK reads protocol $version, whose '
          'top-level keys are ${_topLevel.join(', ')}',
          key,
        );
      }
    }
    final id = json['id'];
    if (id != null && id is! String) _fail('"id" must be a string', 'id');

    final state =
        DocumentCodec._freeze(_map(json['state'], 'state'), 'state', 0)!
            as Map<String, Object?>;
    for (final key in Protocol.roots) {
      if (state.containsKey(key)) {
        _fail('"$key" is a reserved name', 'state.$key');
      }
    }

    final params = <String, Prop>{};
    _map(json['params'], 'params').forEach((name, value) {
      final path = 'params.$name';
      if (name.isEmpty || name.contains('.')) {
        _fail('a parameter name must be non-empty and without "."', path);
      }
      params[name] = Prop.fromJson(value, path);
    });

    final functions = <String, TramaExpr>{};
    _map(json['functions'], 'functions').forEach((name, source) {
      final path = 'functions.$name';
      if (name.contains('.')) {
        _fail('a document function name cannot contain "."', path);
      }
      final expr = _parseExpr(source, path);
      if (!expr.isLambda) {
        _fail('the function must be a lambda, such as "(a, b) => a + b"', path);
      }
      functions[name] = expr;
    });

    final actions = <String, List<ActionStep>>{};
    _map(json['actions'], 'actions').forEach((name, value) {
      actions[name] = _steps(value, 'actions.$name');
    });

    final templates = <String, TramaNode>{};
    _map(json['templates'], 'templates').forEach((name, value) {
      templates[name] = _node(
        value,
        'templates.$name',
        '@template.$name',
        root: true,
      );
    });

    final feeds = _feeds(json['feeds'], state);

    final on = _events(json['on'], 'on');
    final canPop = _canPop(json['canPop']);
    final shared = _shared(json['shared']);
    final sensitive = _sensitive(json['sensitive']);
    if (!json.containsKey('root')) _fail('"root" is required', 'root');
    final root = _node(json['root'], 'root', '@root', root: true);

    for (final (name, path) in _uses) {
      if (!templates.containsKey(name)) {
        _fail('template "$name" does not exist', path);
      }
    }
    for (final (name, path) in _runs) {
      if (!actions.containsKey(name)) {
        _fail('action "$name" does not exist in the document', path);
      }
    }
    _checkCycles(templates);

    return TramaDocument(
      version: version,
      id: id as String?,
      initialState: state,
      functions: functions,
      actions: actions,
      templates: templates,
      on: on,
      root: root,
      ignoredKeys: _ignoredKeys(json),
      params: params,
      canPop: canPop,
      shared: shared,
      feeds: feeds,
      sensitive: sensitive,
    );
  }

  Map<String, TramaFeed> _feeds(Object? json, Map<String, Object?> state) {
    final feeds = <String, TramaFeed>{};
    _map(json, 'feeds').forEach((name, value) {
      final path = 'feeds.$name';
      if (name.isEmpty || name.contains('.') || name.startsWith(r'$')) {
        _fail('a feed name must be non-empty, without "." or "\$"', path);
      }
      if (Protocol.roots.contains(name)) {
        _fail('"$name" is a reserved name', path);
      }
      if (state.containsKey(name)) {
        _fail(
          'the feed "$name" has a state of its own; remove "$name" from '
          '"state"',
          path,
        );
      }
      final map = _map(value, path);
      for (final key in map.keys) {
        if (!_feedKeys.contains(key) && !_isReservedKey(key)) {
          _fail(
            '"$key" is not allowed in a feed; the keys are '
                '${_feedKeys.join(', ')}',
            '$path.$key',
          );
        }
      }
      final load = map['load'];
      if (load is! String || load.isEmpty) {
        _fail('"load" must name the action that loads a page', '$path.load');
      }
      _runs.add((load, '$path.load'));
      final by = FeedPaging.values
          .where((paging) => paging.name == map['by'])
          .firstOrNull;
      if (by == null) {
        _fail(
          '"by" must be ${FeedPaging.values.map((p) => p.name).join(', ')}',
          '$path.by',
        );
      }
      final pageSize = map['pageSize'] ?? 20;
      if (pageSize is! int || pageSize < 1) {
        _fail('"pageSize" must be an integer >= 1', '$path.pageSize');
      }
      final firstPage = map['firstPage'];
      if (firstPage != null) {
        if (firstPage is! int || firstPage < 0) {
          _fail('"firstPage" must be an integer >= 0', '$path.firstPage');
        }
        if (by != FeedPaging.page) {
          _fail('"firstPage" goes with "by": "page"', '$path.firstPage');
        }
      }
      final autoload = map['autoload'] ?? true;
      if (autoload is! bool) {
        _fail('"autoload" must be true or false', '$path.autoload');
      }
      final args = <String, TramaValue>{};
      _map(map['args'], '$path.args').forEach((key, value) {
        if (TramaFeed.requestKeys.contains(key)) {
          _fail(
            '"$key" is what the page action already receives; pick another '
                'name',
            '$path.args.$key',
          );
        }
        args[key] = DocumentCodec.value(value, '$path.args.$key');
      });
      feeds[name] = TramaFeed(
        name: name,
        load: load,
        by: by,
        pageSize: pageSize,
        key: map['key'] == null ? null : _parseExpr(map['key'], '$path.key'),
        args: args,
        firstPage: firstPage is int ? firstPage : 1,
        autoload: autoload,
      );
    });
    return Map.unmodifiable(feeds);
  }

  List<String> _shared(Object? json) {
    if (json == null) return const [];
    if (json is! List) _fail('"shared" must be a list of state keys', 'shared');
    final keys = <String>[];
    for (var i = 0; i < json.length; i++) {
      final key = json[i];
      if (key is! String || key.isEmpty) {
        _fail('a shared key must be a non-empty string', 'shared[$i]');
      }
      if (keys.contains(key)) _fail('"$key" is repeated', 'shared[$i]');
      keys.add(key);
    }
    return List.unmodifiable(keys);
  }

  List<String> _sensitive(Object? json) {
    if (json == null) return const [];
    if (json is! List) {
      _fail('"sensitive" must be a list of state keys', 'sensitive');
    }
    final keys = <String>[];
    for (var i = 0; i < json.length; i++) {
      final key = json[i];
      if (key is! String || key.isEmpty) {
        _fail('a sensitive key must be a non-empty string', 'sensitive[$i]');
      }
      if (keys.contains(key)) _fail('"$key" is repeated', 'sensitive[$i]');
      keys.add(key);
    }
    return List.unmodifiable(keys);
  }

  bool _flag(Object? json, String path) {
    if (json == null) return false;
    if (json is! bool) _fail('expected true or false', path);
    return json;
  }

  TramaValue? _canPop(Object? json) {
    if (json == null) return null;
    if (json is bool) return TramaConstant(json);
    if (json is Map && json.length == 1 && json.containsKey(r'$')) {
      return TramaExprValue(_parseExpr(json[r'$'], 'canPop'));
    }
    _fail(r'"canPop" must be true, false or {"$": ...}', 'canPop');
  }

  Map<String, Object?> _map(Object? value, String path) {
    if (value == null) return const {};
    if (value is! Map) _fail('expected an object', path);
    return _stringKeys(value);
  }

  TramaNode _node(
    Object? json,
    String path,
    String autoId, {
    bool root = false,
  }) => _nested(path, () => _readNode(json, path, autoId, root));

  TramaNode _readNode(Object? json, String path, String autoId, bool root) {
    if (json is! Map) _fail('expected a node (object)', path);
    final map = _stringKeys(json);
    final type = map['type'];
    final use = map['use'];
    if ((type == null) == (use == null)) {
      _fail('the node needs "type" or "use", and only one of them', path);
    }
    if (type != null && type is! String) {
      _fail('"type" must be a string', '$path.type');
    }
    if (use != null && use is! String) {
      _fail('"use" must be a string', '$path.use');
    }
    if (use == null && map.containsKey('with')) {
      _fail('"with" is only allowed with "use"', '$path.with');
    }
    final variant = map['variant'];
    if (variant != null && (variant is! String || variant.isEmpty)) {
      _fail('"variant" must be a non-empty string', '$path.variant');
    }
    if (variant != null && use != null) {
      _fail('"variant" goes with "type", not with "use"', '$path.variant');
    }

    final rawId = map['id'];
    final String id;
    if (rawId == null) {
      id = autoId;
    } else if (rawId is String && rawId.isNotEmpty && !rawId.startsWith('@')) {
      id = rawId;
    } else {
      _fail(
        '"id" must be a non-empty string not starting with "@"',
        '$path.id',
      );
    }
    final first = _ids.putIfAbsent(id, () => '$path.id');
    if (first != '$path.id') _fail(repeatedIdMessage(id, first), '$path.id');
    final base = autoId;

    final repeat = _for(map['for'], '$path.for');
    if (root && repeat != null) {
      _fail('"for" is not allowed at the root', '$path.for');
    }

    TramaExpr? bind;
    if (map['bind'] != null) {
      bind = _parseExpr(map['bind'], '$path.bind');
      if (!bind.isPath) _fail('"bind" must be a path', '$path.bind');
    }

    final children = <TramaNode>[];
    final rawChildren = map['children'];
    if (rawChildren != null) {
      if (rawChildren is! List) _fail('expected a list', '$path.children');
      for (var i = 0; i < rawChildren.length; i++) {
        children.add(_node(rawChildren[i], '$path.children[$i]', '$base/$i'));
      }
    }

    final slots = <String, TramaNode>{};
    final listSlots = <String, List<TramaNode>>{};
    _map(map['slots'], '$path.slots').forEach((name, value) {
      final slotPath = '$path.slots.$name';
      if (value is List) {
        listSlots[name] = [
          for (var i = 0; i < value.length; i++)
            _node(value[i], '$slotPath[$i]', '$base:$name/$i'),
        ];
      } else {
        slots[name] = _node(value, slotPath, '$base:$name');
      }
    });

    final props = <String, TramaValue>{};
    map.forEach((key, value) {
      if (!_reserved.contains(key) && !_isReservedKey(key)) {
        props[key] = DocumentCodec.value(value, '$path.$key');
      }
    });

    final withArgs = <String, TramaValue>{};
    _map(map['with'], '$path.with').forEach((key, value) {
      withArgs[key] = DocumentCodec.value(value, '$path.with.$key');
    });

    if (use != null) _uses.add((use as String, '$path.use'));

    return TramaNode(
      id: id,
      location: path,
      type: type as String?,
      variant: variant as String?,
      template: use as String?,
      withArgs: withArgs,
      condition: map['if'] == null ? null : _parseExpr(map['if'], '$path.if'),
      repeat: repeat,
      bind: bind,
      on: _events(map['on'], '$path.on', node: id),
      children: children,
      slots: slots,
      listSlots: listSlots,
      fallback: map['fallback'] == null
          ? null
          : _node(map['fallback'], '$path.fallback', '$base!'),
      props: props,
      ignoredKeys: _ignoredKeys(map),
    );
  }

  TramaFor? _for(Object? json, String path) {
    if (json == null) return null;
    if (json is String) {
      return TramaFor(
        each: _parseExpr(json, path),
        item: 'item',
        index: 'index',
      );
    }
    final map = _map(json, path);
    if (map['each'] == null) _fail('"each" is required', '$path.each');
    return TramaFor(
      each: _parseExpr(map['each'], '$path.each'),
      item: _name(map['as'], 'item', '$path.as'),
      index: _name(map['index'], 'index', '$path.index'),
      key: map['key'] == null ? null : _parseExpr(map['key'], '$path.key'),
    );
  }

  String _name(Object? value, String fallback, String path) {
    if (value == null) return fallback;
    if (value is String && value.isNotEmpty) return value;
    _fail('expected a name', path);
  }

  Map<String, EventHandler> _events(
    Object? json,
    String path, {
    String? node,
  }) {
    final events = <String, EventHandler>{};
    _map(json, path).forEach((name, value) {
      events[name] = _handler(value, '$path.$name', name, node);
    });
    return events;
  }

  EventHandler _handler(
    Object? json,
    String path,
    String event,
    String? node,
  ) {
    if (json is! Map || json['do'] is! List) {
      return EventHandler(
        _steps(json, path),
        event: event,
        node: node,
        location: path,
      );
    }
    final map = _stringKeys(json);
    for (final key in map.keys) {
      if (!_handlerKeys.contains(key) && !_isReservedKey(key)) {
        _fail('"$key" is not allowed in an event handler', '$path.$key');
      }
    }
    final policyName = map['policy'] ?? EventPolicy.drop.name;
    final policy = EventPolicy.values
        .where((policy) => policy.name == policyName)
        .firstOrNull;
    if (policy == null) {
      _fail(
        '"policy" must be ${EventPolicy.values.map((p) => p.name).join(', ')}',
        '$path.policy',
      );
    }
    final debounce = map['debounce'];
    if (debounce != null && (debounce is! int || debounce < 0)) {
      _fail(
        '"debounce" must be an integer of milliseconds >= 0',
        '$path.debounce',
      );
    }
    return EventHandler(
      _steps(map['do'], '$path.do'),
      policy: policy,
      debounce: debounce is int && debounce > 0
          ? Duration(milliseconds: debounce)
          : null,
      event: event,
      node: node,
      location: path,
    );
  }

  List<ActionStep> _steps(Object? json, String path) {
    if (json == null) return const [];
    if (json is List) {
      return [
        for (var i = 0; i < json.length; i++) _step(json[i], '$path[$i]'),
      ];
    }
    return [_step(json, path)];
  }

  ActionStep _step(Object? json, String path) =>
      _nested(path, () => _readStep(json, path));

  ActionStep _readStep(Object? json, String path) {
    if (json is! Map) _fail('expected an action (object)', path);
    final map = _stringKeys(json);
    final name = map['do'];
    if (name is! String || name.isEmpty) {
      _fail('the action needs "do" with its name', '$path.do');
    }
    final resultName = map['as'];
    if (resultName != null && (resultName is! String || resultName.isEmpty)) {
      _fail('"as" must be a name', '$path.as');
    }
    final onError = map.containsKey('onError')
        ? _steps(map['onError'], '$path.onError')
        : null;
    final finallySteps = map.containsKey('finally')
        ? _steps(map['finally'], '$path.finally')
        : null;
    final ignored = _ignoredKeys(map);

    final known = _controlKeys[name];
    if (known != null) {
      for (final key in map.keys) {
        if (!_common.contains(key) &&
            !known.contains(key) &&
            !_isReservedKey(key)) {
          _fail('"$key" is not allowed in "$name"', '$path.$key');
        }
      }
      if (resultName != null && name != 'run') {
        _fail('"as" is not allowed in "$name"', '$path.as');
      }
    }

    TramaValue? optional(String key) => map.containsKey(key)
        ? DocumentCodec.value(map[key], '$path.$key')
        : null;

    switch (name) {
      case 'set':
        final target = _parseExpr(map['path'], '$path.path');
        if (!target.isPath) _fail('"path" must be a path', '$path.path');
        if (!map.containsKey('value')) {
          _fail('"value" is required', '$path.value');
        }
        return SetStep(
          location: path,
          path: target,
          value: DocumentCodec.value(map['value'], '$path.value'),
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
      case 'if':
        return IfStep(
          location: path,
          condition: _condition(map, '$path.when'),
          then: _steps(map['then'], '$path.then'),
          otherwise: _steps(map['else'], '$path.else'),
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
      case 'run':
        final action = map['name'];
        if (action is! String) _fail('"name" must be a string', '$path.name');
        _runs.add((action, '$path.name'));
        return RunStep(
          location: path,
          action: action,
          args: optional('args'),
          resultName: resultName as String?,
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
      case 'return':
        return ReturnStep(
          location: path,
          value: optional('value'),
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
      case 'emit':
        if (!map.containsKey('name')) {
          _fail('"name" is required', '$path.name');
        }
        return EmitStep(
          location: path,
          event: DocumentCodec.value(map['name'], '$path.name'),
          data: optional('data'),
          sensitive: _flag(map['sensitive'], '$path.sensitive'),
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
      case 'parallel':
        final branches = map['branches'];
        if (branches is! List) {
          _fail(
            '"branches" must be a list of lists of steps',
            '$path.branches',
          );
        }
        return ParallelStep(
          location: path,
          branches: [
            for (var i = 0; i < branches.length; i++)
              _steps(branches[i], '$path.branches[$i]'),
          ],
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
      case 'unawaited':
        if (!map.containsKey('steps')) {
          _fail('"steps" is required', '$path.steps');
        }
        return UnawaitedStep(
          location: path,
          steps: _steps(map['steps'], '$path.steps'),
          onError: onError,
          finallySteps: finallySteps,
          ignoredKeys: ignored,
        );
    }

    final args = <String, TramaValue>{};
    final rawArgs = <String, Object?>{};
    map.forEach((key, value) {
      if (!_common.contains(key) && !_isReservedKey(key) && key != 'target') {
        args[key] = DocumentCodec.value(value, '$path.$key');
        rawArgs[key] = value;
      }
    });
    if (map.containsKey('target')) {
      final target = map['target'];
      if (target is! String || target.isEmpty) {
        _fail('"target" must be the id of a node', '$path.target');
      }
      return MethodStep(
        location: path,
        name: name,
        target: target,
        args: args,
        resultName: resultName as String?,
        onError: onError,
        finallySteps: finallySteps,
        ignoredKeys: ignored,
      );
    }
    return CallStep(
      location: path,
      name: name,
      args: args,
      rawArgs: rawArgs,
      resultName: resultName as String?,
      onError: onError,
      finallySteps: finallySteps,
      ignoredKeys: ignored,
    );
  }

  TramaExpr _condition(Map<String, Object?> map, String path) {
    if (!map.containsKey('when')) _fail('"when" is required', path);
    final when = map['when'];
    if (when is bool) return TramaExpr.parse('$when');
    if (when is String) return _parseExpr(when, path);
    if (when is Map && when.length == 1 && when.containsKey(r'$')) {
      return _parseExpr(when[r'$'], path);
    }
    _fail(
      r'"when" must be an expression string, {"$": ...}, true or false',
      path,
    );
  }

  void _checkCycles(Map<String, TramaNode> templates) {
    final uses = <String, Set<String>>{};
    templates.forEach((name, node) {
      final found = <String>{};
      node.visit((child) {
        if (child.template != null) found.add(child.template!);
      });
      uses[name] = found;
    });
    final done = <String>{};
    final open = <String>{};
    void walk(String name) {
      if (done.contains(name)) return;
      if (!open.add(name)) {
        _fail('template "$name" references itself', 'templates.$name');
      }
      for (final next in uses[name] ?? const <String>{}) {
        walk(next);
      }
      open.remove(name);
      done.add(name);
    }

    templates.keys.forEach(walk);
  }
}
