part of 'author.dart';

Never _fail(String message) {
  final where = _gen?.where;
  if (where == null || where.isEmpty) throw AuthorException(message);
  throw AuthorException('${where.join(' > ')}: $message');
}

final _identifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');
final _name = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');
const _reservedNames = {
  Protocol.stateRoot,
  Protocol.envRoot,
  Protocol.paramsRoot,
  'event',
  'error',
  'true',
  'false',
  'null',
};

const _open = '\u{E000}';
const _close = '\u{E001}';
const _localTag = '\u{E002}';
const _separator = '\u{E003}';

final _markerPattern = RegExp(
  '$_open(?:[\u{E010}-\u{E019}]+|'
  '$_localTag[\u{E010}-\u{E019}]+$_separator[\u{E010}-\u{E019}]+)$_close',
);

bool _hasMarker(String text) =>
    text.contains(_open) && _markerPattern.hasMatch(text);

String _digits(int value) => '$value'.codeUnits
    .map((unit) => String.fromCharCode(0xE010 + unit - 48))
    .join();

int _undigits(String text) => int.parse(
  String.fromCharCodes(text.codeUnits.map((unit) => unit - 0xE010 + 48)),
);

final _shared = <String, Expr<Object?>>{};
final _sharedBySignature = <String, String>{};
final _sharedOf = Expando<String>();
final _localOf = Expando<(int, String)>();
final _ids = Expando<int>();
var _nextId = 0;

int _idOf(Object object) => _ids[object] ??= ++_nextId;

final _bornIn = Expando<int>();
final _anchored = <String, WeakReference<Expr<Object?>>>{};
final _anchors = Expando<List<Expr<Object?>>>();
final _released = Finalizer<String>(_anchored.remove);
Object? _bornSeen;

void _born(Object object) {
  final context = _gen;
  if (context != null) _bornIn[object] = context._serial;
}

int _stableId(Object object) {
  if (_bornIn[object] != null) {
    _bornSeen ??= object;
    throw const _Unstable();
  }
  return _idOf(object);
}

String _mark(Expr<Object?> expr) {
  final shared = _sharedOf[expr];
  if (shared != null) return shared;
  final context = _gen;
  if (context != null) {
    final local = _localOf[expr];
    if (local != null && local.$1 == context._serial) return local.$2;
  }
  _bornSeen = null;
  final signature = _signatureOf(expr._node);
  final anchor = _bornSeen;
  _bornSeen = null;
  if (signature == null && context != null) {
    final marker =
        '$_open$_localTag${_digits(context._serial)}$_separator'
        '${_digits(context._markers.length)}$_close';
    context._markers[marker] = expr;
    _localOf[expr] = (context._serial, marker);
    if (anchor != null) {
      (_anchors[anchor] ??= []).add(expr);
      _anchored[marker] = WeakReference(expr);
      _released.attach(expr, marker);
    }
    return marker;
  }
  var marker = signature == null ? null : _sharedBySignature[signature];
  if (marker == null) {
    marker = '$_open${_digits(_shared.length)}$_close';
    _shared[marker] = expr;
    if (signature != null) _sharedBySignature[signature] = marker;
  }
  _sharedOf[expr] = marker;
  return marker;
}

Expr<Object?> _resolveMarker(String marker, String text) {
  if (!marker.startsWith('$_open$_localTag')) {
    final expr = _shared[marker];
    if (expr == null) _fail('unknown expression marker in "$text"');
    return expr;
  }
  final body = marker.substring(2, marker.length - 1);
  final split = body.indexOf(_separator);
  final serial = split < 0 ? -1 : _undigits(body.substring(0, split));
  final context = _gen;
  final expr = context == null || context._serial != serial
      ? _anchored[marker]?.target
      : context._markers[marker];
  if (expr == null) {
    _fail(
      'the text "$text" interpolates a value that only exists inside another '
      'generation (a ForEach item, a lambda parameter or a function '
      'parameter); build the text inside the build function that uses it',
    );
  }
  return expr;
}

final class _Placeholder extends _Key {
  @override
  String get description => 'lambda parameter';
}

final class _Unstable implements Exception {
  const _Unstable();
}

String? _signatureOf(_N node) {
  try {
    return jsonEncode(_signature(node, const []));
  } on _Unstable {
    return null;
  }
}

Object? _signature(_N node, List<_Placeholder> allowed) {
  Object? sig(_N child) => _signature(child, allowed);
  switch (node) {
    case _Printed(:final text, :final prec):
      return ['printed', text, prec];
    case _Lit(:final value):
      return ['lit', value];
    case _Root(:final name, :final state, :final feed):
      return [
        'root',
        name,
        if (state != null) _stableId(state),
        if (feed != null) _stableId(feed),
      ];
    case _Param(:final ref):
      return ['param', _stableId(ref)];
    case _Bound(:final key):
      return switch (key) {
        _Placeholder() when allowed.contains(key) => [
          'placeholder',
          allowed.indexOf(key),
        ],
        _ParamKey(:final action, :final name) => [
          'action-param',
          _stableId(action),
          name,
        ],
        _LocalKey(:final name) => ['local', name],
        _SpecialKey(:final name) => ['special', name],
        _ => throw const _Unstable(),
      };
    case _Member(:final target, :final name):
      return ['member', sig(target), name];
    case _Index(:final target, :final index):
      return ['index', sig(target), sig(index)];
    case _Call(:final name, :final args):
      return ['call', name, for (final arg in args) sig(arg)];
    case _Compiled():
      throw const _Unstable();
    case _FunctionCall(:final function, :final args):
      return [
        'function',
        _stableId(function),
        for (final arg in args) sig(arg),
      ];
    case _Unary(:final op, :final operand):
      return ['unary', op, sig(operand)];
    case _Binary(:final op, :final left, :final right):
      return ['binary', op, sig(left), sig(right)];
    case _Cond(:final test, :final then, :final otherwise):
      return ['cond', sig(test), sig(then), sig(otherwise)];
    case _ListLit(:final items):
      return ['list', for (final item in items) sig(item)];
    case _MapLit(:final keys, :final values):
      return ['map', keys, for (final value in values) sig(value)];
    case _Lambda(:final arity, :final body):
      final params = [for (var i = 0; i < arity; i++) _Placeholder()];
      final result = body([for (final p in params) _Bound(p)]);
      return [
        'lambda',
        arity,
        _signature(_toNode(result), [...allowed, ...params]),
      ];
    case _Interp(:final parts):
      return [
        'interp',
        for (final part in parts) part is String ? part : sig(part as _N),
      ];
  }
}

String _plain(String text, String what) {
  if (_hasMarker(text)) {
    _fail(
      '$what does not accept an expression or an interpolated Expr '
      '("$text"); use a constant text',
    );
  }
  return text;
}

String _checkName(String name, String what) {
  _plain(name, what);
  if (!_name.hasMatch(name) || _reservedNames.contains(name)) {
    _fail(
      'invalid $what "$name": use letters, digits and "_", start with a '
      'letter and avoid ${_reservedNames.join(', ')}',
    );
  }
  return name;
}

abstract class _Key {
  String get description;
  String? get fixedName => null;
  bool get writable => false;
}

final class _SymbolKey extends _Key {
  _SymbolKey(this.description, {this.writable = false});

  @override
  final String description;

  @override
  final bool writable;
}

final class _ParamKey extends _Key {
  _ParamKey(this.action, this.name);

  final NamedAction<Object?> action;
  final String name;

  @override
  String get description => 'parameter "$name" of the action "${action.name}"';

  @override
  String get fixedName => name;

  @override
  bool operator ==(Object other) =>
      other is _ParamKey &&
      identical(other.action, action) &&
      other.name == name;

  @override
  int get hashCode => Object.hash(identityHashCode(action), name);
}

final class _LocalKey extends _Key {
  _LocalKey(this.name);

  final String name;

  @override
  String get description => 'result "$name"';

  @override
  String get fixedName => name;

  @override
  bool operator ==(Object other) => other is _LocalKey && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

final class _SpecialKey extends _Key {
  _SpecialKey(this.name, this.description);

  final String name;

  @override
  final String description;

  @override
  String get fixedName => name;
}

final _eventKey = _SpecialKey('event', '"event"');
final _errorKey = _SpecialKey('error', '"error"');

final class _Binding {
  _Binding(this.key, this.name);

  final _Key key;
  final String name;
}

enum _OwnerKind { action, function }

final class _Frame {
  _Frame(this.owner, [this.kind = _OwnerKind.action]);

  final String? owner;
  final _OwnerKind kind;
  final List<_Binding> bindings = [];
  int symbols = 0;
}

/// The state of one generation of a document (`Screen.toJson`,
/// `Expr.source`): the scope stack, the state, actions and functions
/// collected so far and the table of expression markers created while it
/// runs.
///
/// A [Screen] runs its own context; nothing of it survives the generation.
/// Markers of expressions that only exist inside a generation (a `ForEach`
/// item, a lambda parameter) live in the context and go away with it; the
/// others are shared, keyed by the shape of the expression, so generating
/// the same screens again reuses them instead of growing the table. An
/// expression over a state, parameter, `DocFunction` or `NamedAction`
/// created while a generation runs (as a server that builds screens per
/// request does) is not shared: it lives as long as that object, so texts
/// built from it keep working in other generations while the object is
/// reachable (a `late final` field of the screen, created once, always is),
/// and the
/// table does not grow with the requests.
///
/// Screen authors never create one: [Screen.toJson] does. It is public for
/// tools and tests that inspect a generation, such as checking that the
/// marker table does not grow:
///
/// ```dart
/// screen.toJson();
/// final shared = AuthoringContext.sharedMarkerCount;
/// screen.toJson();
/// assert(AuthoringContext.sharedMarkerCount == shared);
/// ```
///
/// Its members describe the generation in progress (states, actions,
/// functions, scopes) and may change between versions; read them, do not
/// rely on their shape.
final class AuthoringContext {
  AuthoringContext._(this.screen) : _serial = ++_serials;

  static AuthoringContext? _current;
  static var _serials = 0;

  /// The context of the generation running now; `null` outside one.
  static AuthoringContext? get current => _current;

  /// How many markers are shared by all generations: those of expressions
  /// interpolated in texts (`'Hello, $name'`) that do not depend on a
  /// generation. It grows with the distinct expressions of the program, not
  /// with the number of generations.
  static int get sharedMarkerCount => _shared.length;

  /// The id of the screen being generated; `null` for `Expr.source`.
  final String? screen;

  /// How many markers this generation created for expressions that only
  /// exist inside it.
  int get markerCount => _markers.length;

  final int _serial;
  final Map<String, Expr<Object?>> _markers = {};

  /// The scope stack: one frame per named action or function being built.
  final List<_Frame> frames = [_Frame(null)];

  /// Where the generation is (screen, action, node), for error messages.
  final List<String> where = [];

  /// The states used so far, by name.
  final Map<String, StateRef<Object?>> states = {};

  /// The initial values of [states], as JSON.
  final Map<String, Object?> stateJson = {};

  /// The states marked as sensitive, by `state(..., sensitive: true)` or by
  /// a component whose spec is `sensitive`.
  final Set<String> sensitiveStates = {};

  /// The feeds used so far, by name.
  final Map<String, Feed<Object?>> feeds = {};

  /// The `feeds` of the document, by name.
  final Map<String, Object?> feedJson = {};

  /// The named actions generated so far, by name.
  final Map<String, List<Object?>> actions = {};

  /// The [NamedAction] instances already generated.
  final Map<NamedAction<Object?>, bool> defined = Map.identity();

  /// The document functions generated so far, by name.
  final Map<String, String> functions = {};

  /// The [DocFunction] instances already generated.
  final Map<DocFunction<Object?>, bool> definedFunctions = Map.identity();

  /// The parameters the screen declares, by name.
  final Map<String, ParamRef<Object?>> params = {};

  /// Names of results and action parameters, with what they are, to catch
  /// one hiding a state.
  final Map<String, String> localNames = {};

  /// Whether `Return` is allowed where the generation is.
  bool returnAllowed = false;

  /// The innermost scope frame.
  _Frame get top => frames.last;

  static T _run<T>(String? screen, T Function(AuthoringContext context) body) {
    final previous = _current;
    final context = _current = AuthoringContext._(screen);
    try {
      return body(context);
    } finally {
      _current = previous;
    }
  }

  /// Binds [key] in the innermost frame and returns its name.
  _Binding bind(_Key key) {
    final frame = top;
    final fixed = key.fixedName;
    final String name;
    if (fixed != null) {
      name = fixed;
    } else {
      frame.symbols++;
      name = '_${frame.symbols}';
    }
    final binding = _Binding(key, name);
    frame.bindings.add(binding);
    return binding;
  }

  /// Removes [binding], the last one bound.
  void unbind(_Binding binding) {
    final frame = top;
    final removed = frame.bindings.removeLast();
    if (!identical(removed, binding)) {
      throw StateError('scope stack out of order');
    }
    if (binding.key.fixedName == null) frame.symbols--;
  }

  /// Runs [body] with [keys] bound, unbinding them afterwards.
  T scoped<T>(List<_Key> keys, T Function(List<_Binding> bindings) body) {
    final bindings = [for (final key in keys) bind(key)];
    try {
      return body(bindings);
    } finally {
      for (final binding in bindings.reversed) {
        unbind(binding);
      }
    }
  }

  /// Runs [body] in a new frame owned by [owner], which does not see the
  /// variables of the frames below it.
  T barrier<T>(
    String owner,
    T Function() body, {
    _OwnerKind kind = _OwnerKind.action,
  }) {
    frames.add(_Frame(owner, kind));
    final depth = where.length;
    final returns = returnAllowed;
    returnAllowed = kind == _OwnerKind.action;
    try {
      return body();
    } finally {
      frames.removeLast();
      where.length = depth;
      returnAllowed = returns;
    }
  }

  /// Runs [body] with `Return` [allowed] or not.
  T allowingReturn<T>(bool allowed, T Function() body) {
    final previous = returnAllowed;
    returnAllowed = allowed;
    try {
      return body();
    } finally {
      returnAllowed = previous;
    }
  }

  /// The name [key] is bound to; fails if it is out of scope.
  String lookup(_Key key) {
    final frame = top;
    for (final binding in frame.bindings.reversed) {
      if (binding.key == key) return binding.name;
    }
    for (final lower in frames.reversed.skip(1)) {
      for (final binding in lower.bindings) {
        if (binding.key == key) _captured(key, frame);
      }
    }
    _outOfScope(key);
  }

  Never _captured(_Key key, _Frame frame) {
    final owner = frame.owner!;
    if (frame.kind == _OwnerKind.function) {
      _fail(
        '${identical(key, _eventKey) ? '"event"' : key.description} was used '
        'inside the DocFunction "$owner", which only sees its own parameters, '
        'the state, env and params; pass the value as an argument: '
        '$owner(..., value)',
      );
    }
    if (identical(key, _eventKey)) {
      _fail(
        '"event" was used inside the action "$owner", which does not receive '
        'the event of its caller. Pass it as a parameter: '
        "NamedAction('$owner', params: ['value'], build: (p) => ...p('value')...) "
        "and call $owner({'value': event})",
      );
    }
    _fail(
      '${key.description} was captured inside the action "$owner", which runs '
      'without the variables of its caller. Pass the value as a parameter: '
      "NamedAction('$owner', params: ['value'], build: (p) => ...p('value')...) "
      "and call $owner({'value': ...})",
    );
  }

  Never _outOfScope(_Key key) {
    if (identical(key, _eventKey)) {
      _fail(
        '"event" only exists in the actions of a node event '
        '(onTap, onChanged...)',
      );
    }
    if (identical(key, _errorKey)) {
      _fail('"error" only exists in the actions of onError');
    }
    if (key is _LocalKey) {
      _fail(
        '${key.description} only exists in the actions after the one that '
        'declares it with result:, in the same list',
      );
    }
    _fail(
      '${key.description} was used outside the scope where it exists '
      '(outside the ForEach, the lambda or the action that created it)',
    );
  }

  /// Collects the state [ref]; fails on two states with the same name and
  /// different initial values.
  void addState(StateRef<Object?> ref) {
    if (ref.sensitive) sensitiveStates.add(ref.name);
    final existing = states[ref.name];
    if (existing != null) {
      if (identical(existing, ref)) return;
      if (jsonEncode(stateJson[ref.name]) != jsonEncode(ref._json)) {
        _fail(
          'there are two states "${ref.name}" with different initial values '
          '(${jsonEncode(stateJson[ref.name])} and ${jsonEncode(ref._json)}); '
          'the state belongs to the screen, so use different names',
        );
      }
      return;
    }
    if (feeds.containsKey(ref.name)) _feedTaken(ref.name);
    states[ref.name] = ref;
    stateJson[ref.name] = ref._json;
  }

  /// Collects the feed [feed] and its page action; fails on two feeds with
  /// the same name or a feed named as a state.
  void addFeed(Feed<Object?> feed) {
    final existing = feeds[feed.name];
    if (existing != null) {
      if (identical(existing, feed)) return;
      _fail(
        'there are two feeds "${feed.name}"; declare the feed once and use '
        'the same instance',
      );
    }
    if (states.containsKey(feed.name)) _feedTaken(feed.name);
    feeds[feed.name] = feed;
    feedJson[feed.name] = feed._toJson(this);
  }

  Never _feedTaken(String name) => _fail(
    'the feed "$name" and a state have the same name; the feed has a state '
    'of its own, so rename one of them',
  );

  /// Fails if [ref] is not a parameter declared by the screen.
  void checkParam(ParamRef<Object?> ref) {
    if (screen == null) return;
    final declared = params[ref.name];
    if (declared != null &&
        (identical(declared, ref) ||
            jsonEncode(declared.prop.toJson()) ==
                jsonEncode(ref.prop.toJson()))) {
      return;
    }
    _fail(
      declared == null
          ? 'the parameter "${ref.name}" is not declared by the screen '
                '"$screen"; add it to the `params` of the screen'
          : 'the parameter "${ref.name}" is declared by the screen "$screen" '
                'with another type (${jsonEncode(declared.prop.toJson())}); '
                'use the same param(...) in both places',
    );
  }

  /// Fails if a result or action parameter hides a state.
  void checkNames() {
    localNames.forEach((name, what) {
      if (states.containsKey(name) || feeds.containsKey(name)) {
        _fail(
          '$what "$name" hides the state of the same name; rename one of them',
        );
      }
    });
  }
}

AuthoringContext? get _gen => AuthoringContext._current;

T _withGen<T>(T Function(AuthoringContext gen) body) {
  final current = _gen;
  if (current != null) return body(current);
  return AuthoringContext._run(null, body);
}
