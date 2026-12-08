import 'dart:convert';

import '../../domain/contract/catalog.dart';
import '../../domain/contract/contract_checker.dart';
import '../../domain/contract/issue.dart';
import '../../domain/contract/sdk_action_specs.dart';
import '../../domain/contract/specs.dart';
import '../../domain/expr/ast.dart';
import '../../domain/contract/prop_type.dart';
import '../../domain/errors.dart';
import '../../domain/protocol/action_step.dart';
import '../../domain/protocol/document.dart';
import '../../domain/protocol/document_codec.dart';
import '../../domain/protocol/feed.dart';
import '../../domain/protocol/protocol.dart';
import '../../domain/protocol/screen_id.dart';
import '../../domain/contract/validator.dart';

/// Checks [document] against [catalog] without running it. The rules of
/// [validators] run after those of the protocol and add their issues.
///
/// [screens] maps screen ids to the `params` they declare, as
/// `Manifest.screenParams` gives: the constant `params` of a navigation
/// (`push`, `showGeneralDialog`...) to one of them are checked against the
/// declaration. A target
/// missing from [screens] is not checked.
///
/// The export runs it on every screen (with the catalog of the screens
/// package merged with the basic one); an app can run it on documents it
/// receives through `RegistrySnapshot.validate`. Each issue has a stable
/// code; errors make the export fail, warnings are reported only.
///
/// | Code | Severity | Meaning |
/// |---|---|---|
/// | `unknown-component` | error (warning with `fallback`) | `type` not in the catalog |
/// | `unknown-prop` | warning | prop not declared by the component |
/// | `unknown-variant` | error | `variant` not declared by the component |
/// | `variant-prop` | warning | prop of another constructor than the `variant` |
/// | `slot-shape` | error | a list in a single slot, or a node in a list slot |
/// | `child-type` | error | child of a type the component does not accept |
/// | `parent` | error | node inside a parent its component does not accept |
/// | `ancestor` | error | node outside the ancestor its component requires |
/// | `node-arg` | error | argument of type `node` that is not a valid node |
/// | `target-unknown` | error | `target` of a method step that is no `id` of the document |
/// | `method-unknown` | error | method the component of the target does not declare |
/// | `missing-prop` | error | required prop missing |
/// | `prop-type` | error | constant prop of the wrong type, or an expression in a configuration prop |
/// | `unknown-event` | error | event the component does not fire |
/// | `unknown-slot` | error | slot the component does not declare |
/// | `children` | error | more children than the component accepts |
/// | `bind-unsupported` | error | `bind` on a component without `bind` |
/// | `unknown-action` | error | `do` not registered in the catalog |
/// | `unknown-arg` | warning | argument not declared by the action |
/// | `missing-arg` | error | required argument missing |
/// | `arg-type` | error | constant argument of the wrong type |
/// | `unknown-function` | error | function not in the catalog nor in `functions` |
/// | `function-arity` | error | wrong number of arguments |
/// | `shadowed-function` | warning | document function hides a built-in one |
/// | `unknown-identifier` | error | name that is neither state nor local |
/// | `unknown-param` | error | `params.x` not declared by the document |
/// | `read-only` | error | write to `env` or `params` |
/// | `undeclared-state` | warning | write to a state key the document `state` does not declare |
/// | `recursive-action` | error when the action always runs itself, warning when only some branch does | `actions` that reach themselves through `run` |
/// | `return-outside-action` | error | `return` outside `actions`, `popRequest` and the `answers` events of a component |
/// | `reserved-key` | warning | unknown `$...` key, ignored |
/// | `service-not-constant` | error | `fetch.service` is an expression |
/// | `unknown-service` | error | service not in the catalog |
/// | `fetch-path` | error | `fetch.path` not relative to the service (see `SdkActionSpecs.fetchPathProblem`) |
/// | `navigation-target` | error | navigation without exactly one of `screen`, `route` (and `child` in dialogs and sheets), or with the arguments of another target |
/// | `invalid-screen` | error | `screen` of a navigation is not a screen id |
/// | `route-match` | error | constant `until` that is empty |
/// | `screen-missing-param` | error | required param of the target screen missing |
/// | `screen-param-type` | error | constant param of the wrong type |
/// | `screen-unknown-param` | warning | param the target screen does not declare |
/// | `feed-unknown` | error | constant `feed` of a node, `loadMore` or `refresh` that is no feed of the document |
/// | `feed-readonly` | error | `set` or `bind` on the state of a feed |
///
/// ```dart
/// final issues = tramaValidate(
///   TramaDocument.parse(json),
///   TramaCatalog.merge([basicCatalog, myCatalog]),
///   screens: manifest.screenParams,
/// );
/// for (final issue in issues) {
///   print(issue);
/// }
/// ```
List<TramaIssue> tramaValidate(
  TramaDocument document,
  TramaCatalog catalog, {
  List<TramaValidator> validators = const [],
  Map<String, Map<String, Prop>> screens = const {},
}) {
  final issues = _Validator(document, catalog, screens).run();
  if (validators.isEmpty) return issues;
  return [
    ...issues,
    for (final validator in validators)
      ...validator.validate(document, catalog),
  ];
}

final class _Scope {
  const _Scope(
    this.names, {
    this.open = false,
    this.named = false,
    this.noReturn,
  });

  static const empty = _Scope({});

  final Set<String> names;

  /// Accepts names not known statically, such as dynamic `args` of `run`.
  final bool open;

  /// Inside a named action, where `return` is valid.
  final bool named;

  /// Inside the steps of a `parallel` or of an `unawaited` (its name),
  /// where `return` is not valid even in a named action.
  final String? noReturn;

  _Scope add(Iterable<String> more) => _Scope(
    {...names, ...more},
    open: open,
    named: named,
    noReturn: noReturn,
  );

  _Scope inside(String step) =>
      _Scope(names, open: open, named: named, noReturn: step);
}

class _Validator {
  _Validator(this.document, TramaCatalog catalog, this.screens)
    : _checker = ContractChecker(catalog),
      catalog = catalog;

  final TramaDocument document;
  final TramaCatalog catalog;
  final Map<String, Map<String, Prop>> screens;
  final ContractChecker _checker;
  final List<(TramaIssue, String?)> _found = [];
  final Set<String> _written = {};
  final Map<String, Set<String>> _templateParams = {};
  final Map<String, Set<String>> _actionParams = {};
  final Set<String> _openActions = {};
  final Map<String, TramaNode> _byId = {};

  /// The types of the component nodes above the one being visited, the
  /// nearest last; `null` inside a template, whose place is not known.
  List<String>? _ancestors;

  List<TramaIssue> run() {
    document.visitNodes((node) {
      if (!node.id.startsWith('@')) _byId[node.id] = node;
    });
    _collectCallers();
    _recursion();
    _reserved(document.ignoredKeys, '');
    document.functions.forEach((name, expr) {
      final path = 'functions.$name';
      if (catalog.functions.containsKey(name)) {
        _add(
          'shadowed-function',
          path,
          'the document function "$name" hides the built-in function of the same '
              'name',
          severity: Severity.warning,
        );
      }
      _expr(expr, path, _Scope.empty);
    });
    _ancestors = [];
    _node(document.root, _Scope.empty);
    _ancestors = null;
    document.templates.forEach((name, node) {
      _node(node, _Scope(_templateParams[name] ?? const {}));
    });
    document.actions.forEach((name, steps) {
      _steps(
        steps,
        _Scope(
          _actionParams[name] ?? const {},
          open: _openActions.contains(name),
          named: true,
        ),
      );
    });
    document.on.forEach((name, handler) {
      _steps(
        handler.steps,
        name == Protocol.popRequestEvent
            ? const _Scope({}, named: true)
            : Protocol.lifecycleEvents.contains(name)
            ? _Scope.empty
            : const _Scope({'event'}),
      );
    });
    final canPop = document.canPop;
    if (canPop != null) _value(canPop, 'canPop', _Scope.empty);
    document.feeds.forEach((name, feed) {
      final key = feed.key;
      if (key != null) _expr(key, 'feeds.$name.key', const _Scope({'item'}));
      feed.args.forEach(
        (arg, value) => _value(value, 'feeds.$name.args.$arg', _Scope.empty),
      );
    });
    for (var i = 0; i < document.sensitive.length; i++) {
      final key = document.sensitive[i];
      if (!document.initialState.containsKey(key) &&
          !document.feeds.containsKey(key)) {
        _add(
          'sensitive-unknown',
          'sensitive[$i]',
          'the sensitive key "$key" is not declared in "state"; declare it '
              'there with its initial value',
        );
      }
    }
    for (var i = 0; i < document.shared.length; i++) {
      final key = document.shared[i];
      if (!document.initialState.containsKey(key)) {
        _add(
          'shared-unknown',
          'shared[$i]',
          'the shared key "$key" is not declared in "state"; declare it '
              'there with its initial value',
        );
      }
    }
    final seen = <String>{};
    return [
      for (final (issue, identifier) in _found)
        if ((identifier == null || !_written.contains(identifier)) &&
            seen.add('${issue.code} ${issue.path} ${issue.message}'))
          issue,
    ];
  }

  void _collectCallers() {
    for (final feed in document.feeds.values) {
      _actionParams.putIfAbsent(feed.load, () => {}).addAll([
        ...TramaFeed.requestKeys,
        ...feed.args.keys,
      ]);
    }
    document.visitNodes((node) {
      final template = node.template;
      if (template != null) {
        _templateParams
            .putIfAbsent(template, () => {})
            .addAll(node.withArgs.keys);
      }
    });
    document.visitActions((step) {
      if (step is! RunStep) return;
      final params = _actionParams.putIfAbsent(step.action, () => {});
      switch (step.args) {
        case TramaConstant(value: final Map<Object?, Object?> map):
          params.addAll(map.keys.map((key) => '$key'));
        case TramaMapValue(:final entries):
          params.addAll(entries.keys);
        case TramaExprValue():
          _openActions.add(step.action);
        case TramaConstant() || TramaListValue() || null:
          break;
      }
    });
  }

  void _recursion() {
    final always = <String, Set<String>>{};
    final any = <String, Set<String>>{};
    void collect(String name, List<ActionStep> steps, bool sure) {
      for (final step in steps) {
        if (step is RunStep) {
          (any[name] ??= {}).add(step.action);
          if (sure) (always[name] ??= {}).add(step.action);
        }
        if (step is IfStep) {
          collect(name, step.then, false);
          collect(name, step.otherwise, false);
        } else {
          collect(name, step.nested, sure);
        }
        final onError = step.onError;
        if (onError != null) collect(name, onError, false);
        final cleanup = step.finallySteps;
        if (cleanup != null) collect(name, cleanup, sure);
      }
    }

    document.actions.forEach((name, steps) => collect(name, steps, true));

    bool reaches(Map<String, Set<String>> graph, String from) {
      final seen = <String>{};
      final pending = [...?graph[from]];
      while (pending.isNotEmpty) {
        final next = pending.removeLast();
        if (next == from) return true;
        if (seen.add(next)) pending.addAll(graph[next] ?? const {});
      }
      return false;
    }

    for (final name in document.actions.keys) {
      if (reaches(always, name)) {
        _add(
          'recursive-action',
          'actions.$name',
          'the action "$name" always runs itself again through "run"; it '
              'fails after ${Protocol.maxRunDepth} nested runs. Put the "run" '
              'that repeats it inside an "if" that ends the recursion',
        );
      } else if (reaches(any, name)) {
        _add(
          'recursive-action',
          'actions.$name',
          'the action "$name" may run itself again through "run"; the '
              'recursion stops with an error after ${Protocol.maxRunDepth} '
              'nested runs, so make sure a condition ends it',
          severity: Severity.warning,
        );
      }
    }
  }

  void _add(
    String code,
    String path,
    String message, {
    Severity severity = Severity.error,
    String? identifier,
  }) => _found.add((
    TramaIssue(code, path, message, severity: severity),
    identifier,
  ));

  void _reserved(List<String> keys, String path) {
    for (final key in keys) {
      _add(
        'reserved-key',
        path.isEmpty ? key : '$path.$key',
        'unknown reserved key "$key"; it was ignored',
        severity: Severity.warning,
      );
    }
  }

  void _node(TramaNode node, _Scope outer) {
    final path = node.location;
    _reserved(node.ignoredKeys, path);
    var scope = outer;
    final repeat = node.repeat;
    if (repeat != null) {
      _expr(repeat.each, '$path.for', outer);
      scope = outer.add([repeat.item, repeat.index]);
      final key = repeat.key;
      if (key != null) _expr(key, '$path.for', scope);
    }
    final condition = node.condition;
    if (condition != null) _expr(condition, '$path.if', scope);
    final bind = node.bind;
    if (bind != null) {
      _write(bind, scope, '$path.bind');
      _expr(bind, '$path.bind', scope);
    }
    final type = node.type;
    final spec = type == null ? null : catalog.components[type];
    node.props.forEach((key, value) {
      final locals = spec?.locals[key];
      _value(
        value,
        '$path.$key',
        locals == null ? scope : scope.add(locals),
      );
    });
    node.withArgs.forEach(
      (key, value) => _value(value, '$path.with.$key', scope),
    );
    if (type != null) _component(node, type);
    if (spec != null && spec.props.containsKey('feed')) {
      _feedName(node.props['feed'], '$path.feed');
    }
    node.on.forEach((name, handler) {
      final answers = spec?.answers.contains(name) ?? false;
      _steps(
        handler.steps,
        answers
            ? _Scope({...scope.names, 'event'}, open: scope.open, named: true)
            : scope.add(const ['event']),
      );
    });
    final ancestors = _ancestors;
    if (spec != null && ancestors != null) {
      _issues(ContractChecker.ancestorOf(spec, ancestors, node.location));
    }
    if (type != null) ancestors?.add(type);
    _Scope inner(String key) {
      final locals = spec?.locals[key];
      return locals == null ? scope : scope.add(locals);
    }

    void child(TramaNode child, _Scope scope) {
      final childType = child.type;
      final childSpec = childType == null
          ? null
          : catalog.components[childType];
      if (type != null && childSpec != null) {
        _issues(ContractChecker.parentOf(childSpec, type, child.location));
      }
      _node(child, scope);
    }

    try {
      for (final item in node.children) {
        child(item, inner('children'));
      }
      node.slots.forEach((name, slot) => child(slot, inner(name)));
      node.listSlots.forEach((name, list) {
        for (final item in list) {
          child(item, inner(name));
        }
      });
    } finally {
      if (type != null) ancestors?.removeLast();
    }
    final fallback = node.fallback;
    if (fallback != null) _node(fallback, scope);
  }

  void _component(TramaNode node, String type) {
    final children = node.children;
    _issues(
      _checker.node(
        type,
        NodeShape(
          props: {
            for (final MapEntry(:key, :value) in node.props.entries)
              key: _constant(value),
          },
          variant: node.variant,
          events: node.on.keys,
          slots: node.slots.keys,
          listSlots: node.listSlots.keys,
          children: children.length,
          childTypes: [
            for (final child in children)
              if (child.type case final String type) type,
          ],
          repeatedChild: children.any((child) => child.repeat != null),
          bind: node.bind != null,
          fallback: node.fallback != null,
        ),
        node.location,
      ),
    );
  }

  void _issues(List<TramaIssue> issues) {
    for (final issue in issues) {
      _found.add((issue, null));
    }
  }

  static Object? _constant(TramaValue value) =>
      value is TramaConstant ? value.value : ContractChecker.computed;

  void _steps(List<ActionStep> steps, _Scope scope) {
    var current = scope;
    for (final step in steps) {
      _step(step, current);
      final leaves = step.leaves;
      if (leaves.isNotEmpty) current = current.add(leaves);
    }
  }

  void _step(ActionStep step, _Scope scope) {
    final path = step.location;
    _reserved(step.ignoredKeys, path);
    switch (step) {
      case SetStep(path: final target, :final value):
        _write(target, scope, '$path.path');
        _expr(target, '$path.path', scope);
        _value(value, '$path.value', scope);
      case IfStep(:final condition, :final then, :final otherwise):
        _expr(condition, '$path.when', scope);
        _steps(then, scope);
        _steps(otherwise, scope);
      case ParallelStep(:final branches):
        for (final branch in branches) {
          _steps(branch, scope.inside('parallel'));
        }
      case UnawaitedStep(:final steps):
        _steps(steps, scope.inside('unawaited'));
      case RunStep(:final args):
        if (args != null) _value(args, '$path.args', scope);
      case ReturnStep(:final value):
        if (scope.noReturn case final step?) {
          _add(
            'return-in-$step',
            path,
            '"return" cannot end the action from inside "$step"; the steps '
                'of "$step" run on their own',
          );
        } else if (!scope.named) {
          _add(
            'return-outside-action',
            path,
            '"return" is only valid inside a named action (actions)',
          );
        }
        if (value != null) _value(value, '$path.value', scope);
      case EmitStep(:final event, :final data):
        _value(event, '$path.name', scope);
        if (data != null) _value(data, '$path.data', scope);
      case MethodStep(:final name, :final target, :final args):
        final node = _byId[target];
        final spec = node?.type == null ? null : catalog.components[node!.type];
        if (node == null) {
          _add(
            'target-unknown',
            '$path.target',
            '"$target" is not the id of a node of the document',
          );
        } else if (spec != null) {
          _issues(
            ContractChecker.method(spec, name, {
              for (final MapEntry(:key, :value) in args.entries)
                key: _constant(value),
            }, path),
          );
        }
        args.forEach((key, value) => _value(value, '$path.$key', scope));
      case CallStep(:final name, :final args):
        final declared = catalog.actions[name]?.args ?? const {};
        bool isNode(String key) => declared[key]?.type is NodeType;
        _issues(
          _checker.call(name, {
            for (final MapEntry(:key, :value) in args.entries)
              key: isNode(key) ? ContractChecker.computed : _constant(value),
          }, path),
        );
        final locals = catalog.actions[name]?.locals ?? const {};
        args.forEach((key, value) {
          if (isNode(key)) {
            _nodeArg(step.rawArgs[key], '$path.$key', scope);
          } else {
            final names = locals[key];
            _value(
              value,
              '$path.$key',
              names == null ? scope : scope.add(names),
            );
          }
        });
        if (SdkActionSpecs.feeds.any((spec) => spec.name == name)) {
          _feedName(args['feed'], '$path.feed');
        }
        if (name == SdkActionSpecs.fetch.name) {
          _fetch(args, path);
        } else if (declared.containsKey('screen') &&
            declared.containsKey('route')) {
          _target(name, args, path, child: declared.containsKey('child'));
        }
        if (declared.containsKey('until')) _until(args['until'], path);
    }
    // The onError and finally of an unawaited run with its background work.
    final outer = step is UnawaitedStep ? scope.inside('unawaited') : scope;
    final onError = step.onError;
    if (onError != null) _steps(onError, outer.add(const ['error']));
    final always = step.finallySteps;
    if (always != null) _steps(always, outer);
  }

  void _nodeArg(Object? json, String path, _Scope scope) {
    if (json == null) return;
    final TramaNode node;
    try {
      node = DocumentCodec.node(json, path);
    } on TramaFormatException catch (error) {
      _add(
        'node-arg',
        error.path.isEmpty ? path : error.path,
        error.message,
      );
      return;
    }
    final ancestors = _ancestors;
    _ancestors = null;
    try {
      _node(node, scope);
    } finally {
      _ancestors = ancestors;
    }
  }

  void _fetch(Map<String, TramaValue> args, String path) {
    switch (args['service']) {
      case TramaConstant(value: final String service):
        if (!catalog.services.containsKey(service)) {
          _add(
            'unknown-service',
            '$path.service',
            'service "$service" is not in the catalog; '
                '${catalog.services.isEmpty ? 'none registered' : 'registered: ${catalog.services.keys.join(', ')}'}',
          );
        }
      case TramaExprValue() || TramaListValue() || TramaMapValue():
        _add(
          'service-not-constant',
          '$path.service',
          '"service" must be the constant name of the service, not an '
              'expression: the manifest lists the services of each screen',
        );
      case TramaConstant() || null:
        break;
    }
    switch (args['path']) {
      case TramaConstant(value: final String target):
        final problem = SdkActionSpecs.fetchPathProblem(target);
        if (problem != null) _fetchPath(path, '"$target" $problem');
      case TramaExprValue(:final expr):
        _fetchPathExpr(expr.root, path);
      case TramaConstant() || TramaListValue() || TramaMapValue() || null:
        break;
    }
  }

  void _fetchPathExpr(ExprNode root, String path) {
    switch (root) {
      case LiteralNode(value: final String target):
        final problem = SdkActionSpecs.fetchPathProblem(target);
        if (problem != null) _fetchPath(path, '"$target" $problem');
      case InterpolationNode(:final parts):
        if (parts.firstOrNull case LiteralNode(value: final String head)
            when !head.startsWith('/') || head.startsWith('//')) {
          _fetchPath(path, 'it starts with "$head" instead of a single "/"');
        }
        for (final part in parts) {
          if (part case LiteralNode(value: final String text)) {
            final segments = text.split('/');
            final inner = segments.length > 2
                ? segments.sublist(1, segments.length - 1)
                : const <String>[];
            if (text.contains('://') ||
                text.contains(r'\') ||
                text.contains('?') ||
                text.contains('#') ||
                inner.any((segment) => segment == '.' || segment == '..')) {
              _fetchPath(
                path,
                'the text "$text" has "://", "\\", "?", "#" or a "." or ".." '
                'segment; the query goes in "query"',
              );
            }
          }
        }
      default:
        break;
    }
  }

  void _fetchPath(String path, String problem) {
    _add(
      'fetch-path',
      '$path.path',
      '"path" is relative to the service, as "/invoices/1": $problem; a '
          'screen never picks the host nor leaves the base path of the '
          'service',
    );
  }

  void _target(
    String action,
    Map<String, TramaValue> args,
    String path, {
    required bool child,
  }) {
    final screen = args['screen'];
    final route = args['route'];
    final node = child ? args['child'] : null;
    final given = [node, screen, route].where((item) => item != null).length;
    if (given != 1) {
      _add(
        'navigation-target',
        path,
        '"$action" needs ${child ? '"child" (a node), ' : ''}"screen" (a '
            'screen id) or "route" (an app route), and only one of them',
      );
      return;
    }
    if (screen == null && args.containsKey('params')) {
      _add(
        'navigation-target',
        '$path.params',
        '"params" goes with "screen"; '
            '${route != null ? 'a route takes "arguments"' : '"child" takes neither'}',
      );
    }
    if (route == null && args.containsKey('arguments')) {
      _add(
        'navigation-target',
        '$path.arguments',
        '"arguments" goes with "route"; '
            '${screen != null ? 'a screen takes "params"' : '"child" takes neither'}',
      );
    }
    if (screen case TramaConstant(:final value)) {
      if (value is! String || !ScreenId.isValid(value)) {
        _add(
          'invalid-screen',
          '$path.screen',
          '"$value" is not a screen id; use "namespace/name", as "ns/home"',
        );
        return;
      }
      final declared = screens[value];
      if (declared != null) {
        _screenParams(value, declared, args['params'], path);
      }
    }
  }

  void _until(TramaValue? until, String path) {
    if (until case TramaConstant(value: '')) {
      _add(
        'route-match',
        '$path.until',
        '"until" is "first" or a route name (a screen id or a route), not '
            'an empty text',
      );
    }
  }

  void _screenParams(
    String screen,
    Map<String, Prop> declared,
    TramaValue? given,
    String path,
  ) {
    final Map<String, Object?> values;
    switch (given) {
      case null:
        values = const {};
      case TramaConstant(value: final Map<Object?, Object?> map):
        values = {for (final e in map.entries) '${e.key}': e.value};
      case TramaMapValue(:final entries):
        values = {
          for (final MapEntry(:key, :value) in entries.entries)
            key: _constant(value),
        };
      case TramaConstant() || TramaExprValue() || TramaListValue():
        return;
    }
    values.forEach((key, value) {
      final prop = declared[key];
      if (prop == null) {
        _add(
          'screen-unknown-param',
          '$path.params.$key',
          'screen "$screen" does not declare the parameter "$key"; '
              '${declared.isEmpty ? 'none declared' : 'declared: ${declared.keys.join(', ')}'}',
          severity: Severity.warning,
        );
      } else if (value != null &&
          !identical(value, ContractChecker.computed) &&
          !prop.type.accepts(value)) {
        _add(
          'screen-param-type',
          '$path.params.$key',
          'parameter "$key" of screen "$screen" expects '
              '${jsonEncode(prop.type.toJson())} and got ${jsonEncode(value)}',
        );
      }
    });
    declared.forEach((key, prop) {
      if (prop.required && values[key] == null) {
        _add(
          'screen-missing-param',
          '$path.params',
          'screen "$screen" requires the parameter "$key"',
        );
      }
    });
  }

  void _feedName(TramaValue? value, String path) {
    if (value case TramaConstant(value: final String name)
        when !document.feeds.containsKey(name)) {
      _add(
        'feed-unknown',
        path,
        '"$name" is not a feed of the document; '
            '${document.feeds.isEmpty ? 'declare it in "feeds"' : 'feeds: ${document.feeds.keys.join(', ')}'}',
      );
    }
  }

  void _value(TramaValue value, String path, _Scope scope) =>
      value.visitExpressions((expr) => _expr(expr, path, scope));

  void _write(TramaExpr target, _Scope scope, String path) {
    final root = target.pathRoot;
    if (root == null || scope.names.contains(root)) return;
    if (root == Protocol.envRoot || root == Protocol.paramsRoot) {
      _add('read-only', path, '"$root" is read-only');
      return;
    }
    if (document.feeds.containsKey(root)) {
      _add(
        'feed-readonly',
        path,
        'the feed "$root" is written only by its pages; use "loadMore" and '
            '"refresh"',
      );
      return;
    }
    if (root != Protocol.stateRoot &&
        !scope.open &&
        !document.initialState.containsKey(root)) {
      _add(
        'undeclared-state',
        path,
        '"$root" is not declared in the "state" of the document; declare it '
            'with its initial value, so the screen starts with it and reads '
            'of it are checked',
        severity: Severity.warning,
      );
    }
    _written.add(root);
  }

  void _expr(TramaExpr expr, String path, _Scope scope) {
    expr.visitIdentifiers((name) {
      if (Protocol.roots.contains(name) ||
          scope.open ||
          scope.names.contains(name) ||
          document.initialState.containsKey(name) ||
          document.feeds.containsKey(name)) {
        return;
      }
      _add(
        'unknown-identifier',
        path,
        '"$name" is neither state nor a local variable',
        identifier: name,
      );
    });
    if (!scope.open && !scope.names.contains(Protocol.paramsRoot)) {
      expr.visitRootMembers((root, member) {
        if (root != Protocol.paramsRoot ||
            document.params.containsKey(member)) {
          return;
        }
        _add(
          'unknown-param',
          path,
          '"params.$member" is not declared in the "params" of the screen; '
              '${document.params.isEmpty ? 'none declared' : 'declared: ${document.params.keys.join(', ')}'}',
        );
      });
    }
    expr.visitCallArities((name, arity) {
      if (!name.contains('.') && scope.names.contains(name)) return;
      if (document.functions.containsKey(name)) return;
      _issues(_checker.arity(name, arity, path));
    });
  }
}
