part of 'author.dart';

/// An action of the DSL: one step, or several composed into one value.
///
/// Every event of the DSL takes an `Action` (`onPressed:`, `onChanged:`,
/// `Screen.onInit`, the `on:` of a [Node], the body of a [NamedAction]).
/// An action contains others: [Do.all] runs a list in order, [then] chains
/// the next one, [Do.when] branches, [onError] handles a failure and
/// [whenComplete] is the `finally`. It becomes the `do` list of the
/// protocol, exactly as written by hand:
///
/// | DSL | JSON `do` |
/// |---|---|
/// | [Do.set], `ref.set(value)` | `set` |
/// | [Do.when], [If] | `if` |
/// | [Do.run], a [NamedAction] call | `run` (with `as` for `into:`) |
/// | [Do.returns], [Return] | `return` |
/// | [Do.emit], [Emit] | `emit` |
/// | [Do.get], [Do.post], [Do.fetch], [fetch] | `fetch` |
/// | [Do.push], [Do.pushNamed], [Do.pushReplacement] and the other methods of the `Navigator` | `push`, `pushReplacement`, `pushAndRemoveUntil`, `popAndPush`, `pop`, `maybePop`, `popUntil`, `canPop` |
/// | [Do.showGeneralDialog] | `showGeneralDialog` |
/// | an app action, a [TramaAction] (`ShowToast(message: m)`) | its name, such as `shop.toast` |
/// | [Do.all], [then] | the steps, one after the other |
///
/// Steps run in order; each one sees the state written by the previous
/// ones and the [local]s they produced. A step that fails without
/// `onError` stops the sequence and is reported to the app; with
/// `onError`, the sequence goes on.
///
/// ```dart
/// final order = local<HttpResult>('order');
///
/// FilledButton(
///   child: const Text('Load'),
///   onPressed: Do.set(loading, .literal(true))
///       .then(Do.get(api, '/orders/$id', into: order))
///       .onError((e) => Do.set(failure, e.message))
///       .whenComplete(Do.set(loading, .literal(false)))
///       .then(Do.when(order.ok, then: Do.set(details, order.body))),
/// )
/// ```
///
/// [onError], [whenComplete] and [into] apply to the last step written
/// before them: in a chain of [then], the last link; on [Do.all], the
/// whole group. [policy] and [debounce] apply to the whole action of the
/// event.
sealed class Action {
  /// Base constructor of the actions.
  const Action();

  /// This action and then [next], as one action. Chains are flat:
  /// `a.then(b).then(c)` is the list `[a, b, c]`.
  ///
  /// ```dart
  /// Do.set(saving, .literal(true)).then(Do.post(api, '/orders', body: draft))
  /// ```
  Action then(Action next) => _Seq([..._links(this), ..._links(next)]);

  /// `onError`: when the last step fails, runs what [handler] returns
  /// instead of stopping the sequence; the sequence then goes on. The
  /// handler receives the typed [ActionError] (`e.message`, `e.isHttp`,
  /// `e.status`...), which is only valid inside it.
  ///
  /// On a chain it applies to the last link; on [Do.all] to the whole
  /// group. A step has a single `onError`.
  ///
  /// ```dart
  /// Do.get(api, '/orders', into: orders)
  ///     .onError((e) => Do.set(failure,
  ///         when(e.isHttp, .literal('Server said ${e.status}'), e.message)))
  /// ```
  Action onError(Action Function(ActionError e) handler) =>
      _onLast(this, (step) => _Mod(step, error: handler));

  /// [onError] with an action that does not read the error.
  /// `onErrorDo(Do.nothing)` ignores the failure.
  ///
  /// ```dart
  /// Track(name: 'opened').onErrorDo(Do.nothing)
  /// ```
  Action onErrorDo(Action action) => onError((_) => action);

  /// `finally`: runs [action] after the last step, whether it succeeded,
  /// failed (after `onError`) or was cancelled. It does not see the result
  /// of the step nor the error.
  ///
  /// It is called `whenComplete` because `finally` is a reserved word in
  /// Dart. On a chain it applies to the last link; on [Do.all] to the whole
  /// group. A step has a single `finally`.
  ///
  /// ```dart
  /// Do.post(api, '/orders', body: draft)
  ///     .whenComplete(Do.set(saving, .literal(false)))
  /// ```
  Action whenComplete(Action action) =>
      _onLast(this, (step) => _Mod(step, always: action));

  /// `as`: [target], created with [local], receives the result of the last
  /// step and is valid in the following steps of the same sequence. Only
  /// steps with a result take it: [Do.run], [Do.fetch] and the verbs,
  /// the navigations that open a route ([Do.push], [Do.showGeneralDialog]
  /// and the like), [Do.maybePop], [Do.canPop] and the app actions
  /// ([TramaAction]).
  ///
  /// ```dart
  /// final choice = local<Map<String, Object?>?>('choice');
  /// Do.push(.id('shop/picker')).into(choice)
  ///     .then(Do.set(selected, choice))
  /// ```
  Action into(Ref<Object?> target) =>
      _onLast(this, (step) => _Mod(step, target: target));

  /// The whole action of the event with a concurrency [policy] and an
  /// optional [debounce]; see [Handler].
  ///
  /// ```dart
  /// TextField(bind: query, onChanged: Do.run(search).policy(.restart))
  /// ```
  Handler policy(EventPolicy policy, {Duration? debounce}) =>
      Handler(this, policy: policy, debounce: debounce);

  /// The whole action of the event run once, [wait] after the event stops
  /// firing, with the data of the last firing; see [Handler].
  ///
  /// ```dart
  /// TextField(
  ///   bind: query,
  ///   onChanged: Do.run(search)
  ///       .debounce(const Duration(milliseconds: 300), policy: .restart),
  /// )
  /// ```
  Handler debounce(Duration wait, {EventPolicy policy = EventPolicy.drop}) =>
      Handler(this, policy: policy, debounce: wait);
}

List<Action> _links(Action action) => action is _Seq ? action.steps : [action];

Action _onLast(Action action, Action Function(Action step) change) {
  if (action is! _Seq) return change(action);
  final steps = action.steps;
  return _Seq([
    ...steps.take(steps.length - 1),
    change(steps.last),
  ]);
}

final class _SetAction extends Action {
  _SetAction(this.target, this.value) {
    _wrote(this);
  }

  final Ref<Object?> target;
  final Value<Object?> value;
}

final class _Seq extends Action {
  const _Seq(this.steps);

  final List<Action> steps;
}

final class _Block extends Action {
  const _Block(this.steps);

  final List<Action> steps;
}

final class _Parallel extends Action {
  _Parallel(this.branches) {
    _wrote(this);
  }

  final List<Action> branches;
}

final class _Unawaited extends Action {
  _Unawaited(this.action) {
    _wrote(this);
  }

  final Action action;
}

/// The locals the last `parallel` generated leaves for the next steps; the
/// step that wrote it takes them right after its JSON.
List<_LocalKey>? _pendingExports;

List<_LocalKey>? _takeExports() {
  final exports = _pendingExports;
  _pendingExports = null;
  return exports;
}

final class _Mod extends Action {
  _Mod(this.step, {this.error, this.always, this.target}) {
    _wrote(this);
  }

  final Action step;
  final Action Function(ActionError e)? error;
  final Action? always;
  final Ref<Object?>? target;
}

/// `{"do": "if", "when": ..., "then": [...], "else": [...]}`.
///
/// The `if` of an action (for the `if` of a node, use [Visibility]); the
/// same as [Do.when]. Locals of the enclosing sequence are visible in both
/// branches.
///
/// ```dart
/// If(local<int?>('quantity').isNotNull,
///     then: cart.set(cart + local<int>('quantity')),
///     orElse: ShowToast(message: 'Nothing added'))
/// ```
final class If extends Action {
  /// Runs `then` when [condition] is true, else `orElse`.
  If(this.condition, {required Action then, Action? orElse})
    : whenTrue = then,
      whenFalse = orElse {
    _wrote(this);
  }

  /// An expression, or a constant as `.literal(true)`; true unless `null`
  /// or `false`.
  final Value<bool?> condition;

  /// The action when [condition] is true, the `then:` of the constructor.
  final Action whenTrue;

  /// The action when [condition] is false, the `orElse:` of the
  /// constructor.
  final Action? whenFalse;
}

/// An event for the host app: `{"do": "emit", "name": ..., "data": ...}`;
/// the same as [Do.emit].
///
/// The app receives it in `onEvent` (of `TramaSession` or `TramaFlutter`)
/// as a `TramaEvent(name, data)`, with [data] already evaluated. Use it for
/// analytics or to tell native code something happened; it does not wait
/// for an answer (for that, register an action of the app).
///
/// ```dart
/// Emit('order_viewed', .literal({'id': orderId}))
/// Emit.sensitive('signed_in', .literal({'document': cpf}))
/// ```
final class Emit extends Action {
  /// Emits the event [name] with optional [data].
  Emit(this.name, [this.data]) : sensitive = false {
    _wrote(this);
  }

  /// Emits the event [name] with [data] that is personal data or a secret:
  /// the step gets `"sensitive": true` and observers get `[REDACTED]` as
  /// the data; the app (`onEvent`) still gets it.
  Emit.sensitive(this.name, this.data) : sensitive = true {
    _wrote(this);
  }

  /// The name of the event, a constant text.
  final String name;

  /// The data of the event, any JSON; may hold expressions.
  final Value<Object?>? data;

  /// Whether [data] is hidden from observers (`"sensitive": true`).
  final bool sensitive;
}

/// `{"do": "return", "value": ...}`, the same as [Do.returns]: ends the
/// [NamedAction] it is in and hands [value] to the `into:` (or `result:`)
/// of whoever called it. In `Screen.onPopRequest`, `Return(true)` lets
/// the screen close.
///
/// Anywhere else it is an [AuthorException]: in an event it would only stop
/// the sequence.
///
/// ```dart
/// final countDone = NamedAction<int>('countDone', build: (_) =>
///     Return(tasks.where((task) => task['done'].cast()).length));
/// ```
final class Return extends Action {
  /// Ends the action, handing [value] back.
  Return([this.value]) {
    _wrote(this);
  }

  /// What the caller's `result:` receives.
  final Value<Object?>? value;
}

/// A step of an action of the SDK, checked against its [ActionSpec]
/// (`loadMore` and `refresh` of a feed). Internal: app actions are
/// [TramaAction] classes.
///
/// What the handler returns goes to [result] (normalized to JSON); what it
/// throws goes to `onError:`. The keys `do`, `as`, `onError` and `finally`
/// cannot be argument names.
final class HostAction extends Action {
  /// Calls the action of [spec] with [args]; `onError:` handles a failure,
  /// with `error` in scope, and `whenComplete:` is the `finally`.
  HostAction(
    this.spec, {
    this.args = const {},
    this.result,
    Action? onError,
    Action? whenComplete,
  }) : _onError = onError,
       _finally = whenComplete {
    _wrote(this);
  }

  /// The contract of the action.
  final ActionSpec spec;

  /// The arguments, which may hold expressions.
  final Map<String, Object?> args;

  /// Created with `local('name')`; valid in the following steps of the
  /// same sequence.
  final Ref<Object?>? result;

  final Action? _onError;
  final Action? _finally;
}

/// Calls the method [method] of the node with the key [target] on screen:
/// `{"do": "animateTo", "target": "orderList", "offset": 0}`. Created with
/// [Do.method]; the export checks that the node exists and that its
/// component declares the method and its arguments.
final class CallMethod extends Action {
  /// Calls [method] of the node [target] with [args].
  CallMethod(
    this.target,
    this.method, {
    this.args = const {},
    this.result,
    Action? onError,
    Action? whenComplete,
  }) : _onError = onError,
       _finally = whenComplete {
    _wrote(this);
  }

  /// The key of the node, its `id`.
  final Key target;

  /// The method, with the name of Flutter, such as `animateTo`.
  final String method;

  /// The arguments, which may hold expressions.
  final Map<String, Value<Object?>> args;

  /// Created with `local('name')`; receives what the method returns.
  final Ref<Object?>? result;

  final Action? _onError;
  final Action? _finally;
}

/// A named action of the document. It runs without the variables of its
/// caller: what it needs comes in through [params]. With [Do.returns] it
/// hands a value of type [T] back to the caller's `into:`.
///
/// It is written once in the document `actions` and run by name with
/// `run`, so a sequence used by several buttons and events is not repeated.
/// Its body reads the state, `env`, `params` and its own parameters, and
/// may call other named actions.
///
/// ```dart
/// final loadOrder = NamedAction<Object?>(
///   'loadOrder',
///   params: ['id'],
///   build: (p) {
///     final response = local<HttpResult>('response');
///     return Do.get(api, '/orders/${p('id')}', into: response)
///         .then(Do.returns(response.body));
///   },
/// );
///
/// final loaded = local<Object?>('loaded');
///
/// // In the screen class:
/// @override
/// Action get onInit =>
///     Do.run(loadOrder, {'id': orderId}, loaded).then(order.set(loaded));
/// ```
///
/// Two instances with the same name and different bodies are an
/// [AuthorException]; keep one instance per action.
final class NamedAction<T extends Object?> extends Action {
  /// Declares the action [name] with [params]; [build] returns its body,
  /// reading the parameters through `p('name')`.
  NamedAction(
    this.name, {
    this.params = const [],
    required Action Function(Params p) build,
  }) : _build = build {
    _born(this);
    _wrote(this);
    _checkName(name, 'action name');
    for (final param in params) {
      _checkName(param, 'parameter name of the action "$name"');
    }
    if (params.toSet().length != params.length) {
      _fail('the action "$name" repeats parameters: $params');
    }
  }

  /// The name of the action in the document.
  final String name;

  /// The names of the parameters.
  final List<String> params;
  final Action Function(Params p) _build;

  /// `{"do": "run", "name": ..., "args": {...}, "as": ...}`, the same as
  /// [Do.run]. [result], created with `local<T>('name')`, receives the
  /// value of [Return] in the following steps of the same sequence.
  ///
  /// [args] must give exactly the declared [params]. [onError] handles a
  /// failure inside the action that the action did not handle itself;
  /// [whenComplete] is its `finally`.
  ///
  /// ```dart
  /// loadOrder({'id': orderId}, result: loaded)
  /// ```
  Action call(
    Map<String, Value<Object?>> args, {
    Ref<T>? result,
    Action? onError,
    Action? whenComplete,
  }) => _Run(this, args, result, onError, whenComplete);
}

/// The parameters of a [NamedAction], handed to its `build`: `p('id')` is
/// the `Ref` of the parameter `id`, usable in any expression of the body.
final class Params {
  Params._(this._action);

  final NamedAction<Object?> _action;

  /// The parameter [name], which the action must declare.
  Ref<T> call<T extends Object?>(String name) {
    if (!_action.params.contains(name)) {
      _fail(
        'the action "${_action.name}" does not declare the parameter "$name"; '
        'add it to params: [...]',
      );
    }
    return Ref._(_Bound(_ParamKey(_action, name)));
  }
}

final class _Run extends Action {
  _Run(
    this.action,
    this.args,
    this.result,
    this.errorAction,
    this.finallyAction,
  ) {
    _wrote(this);
  }

  final NamedAction<Object?> action;
  final Map<String, Value<Object?>> args;
  final Ref<Object?>? result;
  final Action? errorAction;
  final Action? finallyAction;
}

/// HTTP method of [fetch] and [Do.fetch]; `GET` when omitted. With dot
/// shorthands: `Do.fetch(api, '/orders', method: .head)`.
enum HttpMethod {
  /// `GET`.
  get('GET'),

  /// `POST`.
  post('POST'),

  /// `PUT`.
  put('PUT'),

  /// `PATCH`.
  patch('PATCH'),

  /// `DELETE`.
  delete('DELETE'),

  /// `HEAD`.
  head('HEAD');

  const HttpMethod(this.wire);

  /// The method as the protocol writes it.
  final String wire;
}

final class _Fetch extends Action {
  _Fetch(
    this.service,
    this.method,
    this.path,
    this.query,
    this.headers,
    this.body,
    this.result,
    this.errorAction,
    this.finallyAction,
  ) {
    _wrote(this);
  }

  final ServiceSpec service;
  final HttpMethod? method;
  final String path;
  final Map<String, Value<Object?>>? query;
  final Map<String, Value<Object?>>? headers;
  final Value<Object?>? body;
  final Ref<Object?>? result;
  final Action? errorAction;
  final Action? finallyAction;
}

/// `{"do": "fetch", ...}`: a request to the named service of the app. The
/// verbs [Do.get], [Do.post], [Do.put], [Do.patch], [Do.delete] and
/// [Do.fetch] write the same step.
///
/// The screen never picks a host or sees a token: the app registers a
/// `TramaService` for [service] and decides base URL, authentication and
/// retries (in `ServiceMiddleware`s). [query] and [headers] become maps of
/// texts (`null` values are dropped); [body] is any JSON and may hold
/// expressions. A `timeout` of the [ServiceSpec] fails with type `timeout`;
/// leaving the screen cancels the request.
///
/// [service] is the constant [ServiceSpec] (also listed in the catalog of
/// the screens package); [path] is a text relative to the service that
/// starts with `/`, with interpolation allowed (`'/products/$id'`), or an
/// expression as the whole text (`path.asText`). On 2xx, [result]
/// receives `{status, body, headers}`; any other status or a network
/// failure goes to [onError], with `error.type` `http`, `network` or
/// `timeout`. [whenComplete] is the `finally` of the step.
///
/// ```dart
/// final response = local<Map<String, Object?>>('response');
/// fetch(api, path: '/products/$id', result: response,
///     onError: failure.set(error['message'].cast()),
///     whenComplete: loading.set(.literal(false)))
///   .then(Do.when(response.isNotNull, then: product.set(response['body'].cast())))
/// ```
Action fetch(
  ServiceSpec service, {
  HttpMethod? method,
  required String path,
  Map<String, Value<Object?>>? query,
  Map<String, Value<Object?>>? headers,
  Value<Object?>? body,
  Ref<Object?>? result,
  Action? onError,
  Action? whenComplete,
}) => _Fetch(
  service,
  method,
  path,
  query,
  headers,
  body,
  result,
  onError,
  whenComplete,
);

final class _Navigate extends Action {
  _Navigate(
    this.spec, {
    this.screen,
    this.params,
    this.route,
    this.arguments,
    this.child,
    this.extra = const {},
    this.result,
  }) {
    _wrote(this);
  }

  final ActionSpec spec;
  final ScreenTarget? screen;
  final Map<String, Value<Object?>>? params;
  final String? route;
  final Value<Object?>? arguments;
  final Widget? child;
  final Map<String, Object?> extra;
  final Ref<Object?>? result;
}

/// The action of an event with a concurrency policy: what to do when the
/// event fires again while the previous run has not finished. A plain
/// action keeps working (policy `drop`, no debounce). [Action.policy] and
/// [Action.debounce] write the same thing.
///
/// - [EventPolicy.drop] (default): a new firing is ignored while the
///   previous one runs, so a double tap pays once.
/// - [EventPolicy.restart]: the running sequence is cancelled (its
///   `finally` runs, its pending request is cancelled) and a new one
///   starts; for searches and refreshes where the last one wins.
/// - [EventPolicy.queue]: firings run one after the other, in order.
///
/// `debounce:` waits until the event stops firing for that long and runs
/// once, with the data of the last firing.
///
/// ```dart
/// TextField(
///   bind: query,
///   onChanged: Handler(search({}), policy: .restart,
///       debounce: const Duration(milliseconds: 300)),
/// )
/// ```
///
/// It is the whole action of an event: inside [Do.all] or [Action.then] it
/// is an [AuthorException]. [then], [onError], [whenComplete] and [into]
/// apply to [action] and keep the policy.
final class Handler extends Action {
  /// Wraps [action] with a concurrency `policy` and an optional `debounce`,
  /// which must be positive.
  Handler(
    this.action, {
    EventPolicy policy = EventPolicy.drop,
    Duration? debounce,
  }) : eventPolicy = policy,
       debounceDelay = debounce {
    if (debounce != null && debounce <= Duration.zero) {
      _fail('Handler(debounce: $debounce) must be a positive duration');
    }
  }

  /// The action of the event.
  final Action action;

  /// `drop` (default) ignores the new run, `restart` cancels the running
  /// one, `queue` runs them in order; the `policy:` of the constructor.
  final EventPolicy eventPolicy;

  /// Waits this long after the last firing before running; the
  /// `debounce:` of the constructor.
  final Duration? debounceDelay;

  Handler _with(Action next) =>
      Handler(next, policy: eventPolicy, debounce: debounceDelay);

  @override
  Action then(Action next) => _with(action.then(next));

  @override
  Action onError(Action Function(ActionError e) handler) =>
      _with(action.onError(handler));

  @override
  Action whenComplete(Action action) => _with(this.action.whenComplete(action));

  @override
  Action into(Ref<Object?> target) => _with(action.into(target));

  @override
  Handler policy(EventPolicy policy, {Duration? debounce}) =>
      Handler(action, policy: policy, debounce: debounce ?? debounceDelay);

  @override
  Handler debounce(Duration wait, {EventPolicy? policy}) =>
      Handler(action, policy: policy ?? eventPolicy, debounce: wait);
}

Object? _handlerJson(Action action, List<_Key> keys) {
  var body = action;
  var policy = EventPolicy.drop;
  Duration? debounce;
  if (action case Handler(
    action: final inner,
    :final eventPolicy,
    :final debounceDelay,
  )) {
    body = inner;
    policy = eventPolicy;
    debounce = debounceDelay;
  }
  final steps = _gen!.scoped(keys, (_) => _stepsJson(body));
  if (steps.isEmpty) return null;
  if (policy != EventPolicy.drop || debounce != null) {
    return {
      'do': steps,
      if (policy != EventPolicy.drop) 'policy': policy.name,
      if (debounce != null) 'debounce': debounce.inMilliseconds,
    };
  }
  return steps;
}

List<Action> _flat(Action action) {
  final out = <Action>[];
  void add(Action item) {
    switch (item) {
      case _Seq(:final steps) || _Block(:final steps):
        steps.forEach(add);
      case Handler():
        _fail(
          'policy and debounce (Handler) go on the whole action of an event, '
          'not inside Do.all([...]) or then(...)',
        );
      default:
        out.add(item);
    }
  }

  add(action);
  return out;
}

List<Object?> _stepsJson(Action action) {
  final gen = _gen!;
  final bound = <_Binding>[];
  try {
    return [
      for (final step in _flat(action)) _actionAndResult(step, gen, bound),
    ];
  } finally {
    for (final binding in bound.reversed) {
      gen.unbind(binding);
    }
  }
}

(String, Ref<Object?>?) _resultOf(Action action) => switch (action) {
  HostAction(:final spec, :final result) => (spec.name, result),
  TramaAction(:final name) => (name, null),
  _Run(:final action, :final result) => ('action "${action.name}"', result),
  NamedAction<Object?>() => ('action "${action.name}"', null),
  _Fetch(:final result) => ('fetch', result),
  _Navigate(:final spec, :final result) => (spec.name, result),
  CallMethod(:final method, :final result) => ('method "$method"', result),
  _Mod(:final step, target: final into) => switch (_flat(step)) {
    [final single] when into != null => (_resultOwner(single), into),
    [final single] => _resultOf(single),
    _ => ('', null),
  },
  _ => ('', null),
};

String _resultOwner(Action step) => switch (step) {
  HostAction() ||
  TramaAction() ||
  _Run() ||
  NamedAction<Object?>() ||
  CallMethod() ||
  _Fetch() => _resultOf(step).$1,
  _Navigate(:final spec) when _resultless.contains(spec.name) => _noResult(
    '"${spec.name}"',
  ),
  _Navigate() => _resultOf(step).$1,
  _Mod(:final step) => switch (_flat(step)) {
    [final single] => _resultOwner(single),
    _ => _noResult('Do.all([...]) with several steps'),
  },
  _ => _noResult('this step'),
};

const _resultless = {'pop', 'popUntil'};

Never _noResult(String what) => _fail(
  'into: goes on a step with a result (Do.run, Do.fetch and the HTTP verbs, '
  'Do.push and the navigations that open a route, Do.maybePop, Do.canPop, '
  'an app action, Do.method); $what has none',
);

_LocalKey _localKey(Ref<Object?> result, String owner) {
  final key = result._node;
  if (key is! _Bound || key.key is! _LocalKey) {
    _fail('the result of "$owner" must be created with local(\'name\')');
  }
  return key.key as _LocalKey;
}

Object? _actionAndResult(
  Action action,
  AuthoringContext gen,
  List<_Binding> bound,
) {
  final json = _actionJson(action);
  final exports = _takeExports();
  if (_recordSources) _stepOf[json] = action;
  if (exports != null) {
    for (final local in exports) {
      gen.localNames[local.name] = 'the result';
      bound.add(gen.bind(local));
    }
  }
  final (owner, result) = _resultOf(action);
  if (result != null) {
    final local = _localKey(result, owner);
    gen.localNames[local.name] = 'the result';
    bound.add(gen.bind(local));
  }
  return json;
}

Map<String, Object?> _actionJson(Action action) {
  switch (action) {
    case _SetAction(:final target, :final value):
      return {'do': 'set', 'path': _path(target, 'set'), 'value': _json(value)};
    case If(:final condition, :final whenTrue, :final whenFalse):
      final node = _toNode(condition);
      final Object when = switch (node) {
        _Lit(value: final bool value) => value,
        _ => _top(node),
      };
      final otherwise = whenFalse == null
          ? const <Object?>[]
          : _stepsJson(whenFalse);
      return {
        'do': 'if',
        'when': when,
        'then': _stepsJson(whenTrue),
        if (otherwise.isNotEmpty) 'else': otherwise,
      };
    case Emit(:final name, :final data, :final sensitive):
      return {
        'do': 'emit',
        'name': _plain(name, 'Emit event name'),
        if (data != null) 'data': _json(data),
        if (sensitive) 'sensitive': true,
      };
    case Return(:final value):
      if (!_gen!.returnAllowed) {
        _fail(
          'Return only works inside a NamedAction or in '
          'Screen.onPopRequest; in an event it would just stop the sequence',
        );
      }
      return {'do': 'return', if (value != null) 'value': _json(value)};
    case HostAction():
      return _hostJson(action);
    case TramaAction():
      return _typedActionJson(action);
    case NodeEvent():
      _fail(
        'an event read from a document cannot be written into a screen; '
        'decoded nodes only render',
      );
    case CallMethod():
      return _methodJson(action);
    case NamedAction<Object?>():
      return _runJson(action, const {});
    case _Run(
      :final action,
      :final args,
      :final result,
      :final errorAction,
      :final finallyAction,
    ):
      return _withExtras(
        _runJson(action, args),
        result,
        errorAction,
        finallyAction,
        'action "${action.name}"',
      );
    case _Fetch():
      return _fetchJson(action);
    case _Navigate():
      return _navigateJson(action);
    case _Parallel():
      return _parallelJson(action);
    case _Unawaited(action: final inner):
      return {
        'do': 'unawaited',
        'steps': _gen!.allowingReturn(false, () => _stepsJson(inner)),
      };
    case _Mod():
      return _modJson(action);
    case _Seq() || _Block() || Handler():
      throw StateError('a sequence reached _actionJson');
  }
}

Map<String, Object?> _parallelJson(_Parallel action) {
  final gen = _gen!;
  final exports = <_LocalKey>[];
  final branches = <Object?>[];
  for (final branch in action.branches) {
    final bound = <_Binding>[];
    try {
      branches.add(
        gen.allowingReturn(false, () {
          return [
            for (final step in _flat(branch))
              _actionAndResult(step, gen, bound),
          ];
        }),
      );
    } finally {
      for (final binding in bound.reversed) {
        gen.unbind(binding);
      }
    }
    for (final binding in bound) {
      final local = binding.key as _LocalKey;
      if (exports.any((other) => other.name == local.name)) {
        _fail(
          'two branches of Do.parallel set the local "${local.name}"; the '
          'branches run at the same time, so give each result its own local',
        );
      }
      exports.add(local);
    }
  }
  _pendingExports = exports;
  return {'do': 'parallel', 'branches': branches};
}

const _extraKeys = ['as', 'onError', 'finally'];

Map<String, Object?> _modJson(_Mod action) {
  Ref<Object?>? into;
  Action Function(ActionError e)? error;
  Action? always;
  Action step = action;
  while (step is _Mod) {
    final mod = step;
    if (mod.target != null) {
      if (into != null) _fail('into: was given twice to the same step');
      into = mod.target;
    }
    if (mod.error != null) {
      if (error != null) _fail('onError was given twice to the same step');
      error = mod.error;
    }
    if (mod.always != null) {
      if (always != null) {
        _fail('whenComplete was given twice to the same step');
      }
      always = mod.always;
    }
    final inner = _flat(mod.step);
    step = inner.length == 1 ? inner.single : _Block(inner);
  }
  final Map<String, Object?> json;
  List<_LocalKey>? exports;
  if (step is _Block) {
    if (step.steps.isEmpty) {
      _fail('onError, whenComplete and into need a step; the action is empty');
    }
    if (into != null) _noResult('Do.all([...]) with several steps');
    json = {'do': 'if', 'when': true, 'then': _stepsJson(step)};
  } else {
    json = _actionJson(step);
    exports = _takeExports();
  }
  final what = json['do'];
  if (into != null) {
    if (json.containsKey('as')) _fail('the step "$what" already has a result');
    json['as'] = _localKey(into, _resultOwner(step)).name;
  }
  if (error != null) {
    if (json.containsKey('onError')) {
      _fail('the step "$what" already has onError');
    }
    final handler = error;
    json['onError'] = _gen!.allowingReturn(
      what != 'unawaited' && _gen!.returnAllowed,
      () => _gen!.scoped(
        [_errorKey],
        (_) => _stepsJson(handler(const ActionError._())),
      ),
    );
  }
  if (always != null) {
    if (json.containsKey('finally')) {
      _fail('the step "$what" already has whenComplete');
    }
    final cleanup = always;
    json['finally'] = _gen!.allowingReturn(
      what != 'unawaited' && _gen!.returnAllowed,
      () => _stepsJson(cleanup),
    );
  }
  _pendingExports = exports;
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (!_extraKeys.contains(key)) key: value,
    for (final key in _extraKeys)
      if (json.containsKey(key)) key: json[key],
  };
}

Map<String, Object?> _withExtras(
  Map<String, Object?> json,
  Ref<Object?>? result,
  Action? onError,
  Action? whenComplete,
  String owner,
) {
  if (result != null) json['as'] = _localKey(result, owner).name;
  if (onError != null) {
    json['onError'] = _gen!.scoped([_errorKey], (_) => _stepsJson(onError));
  }
  if (whenComplete != null) json['finally'] = _stepsJson(whenComplete);
  return json;
}

Map<String, Object?> _sdkJson(ActionSpec spec, Map<String, Object?> args) {
  final json = <String, Object?>{'do': spec.name};
  args.forEach((key, value) {
    if (value != null) json[key] = _json(value);
  });
  _contract(
    ContractChecker.action(spec, {
      for (final MapEntry(:key, :value) in json.entries)
        if (key != 'do')
          key: _isDynamic(value) ? ContractChecker.computed : value,
    }, spec.name),
  );
  return json;
}

Map<String, Object?> _methodJson(CallMethod action) {
  final method = _plain(action.method, 'method name');
  final json = <String, Object?>{
    'do': method,
    'target': _keyId(action.target),
  };
  action.args.forEach((key, value) {
    _plain(key, 'method argument');
    if (const {'do', 'target', 'as', 'onError', 'finally'}.contains(key)) {
      _fail('"$key" is reserved and cannot be an argument of "$method"');
    }
    json[key] = _json(value);
  });
  return _withExtras(
    json,
    action.result,
    action._onError,
    action._finally,
    method,
  );
}

Map<String, Object?> _hostJson(HostAction action) {
  final spec = action.spec;
  final json = <String, Object?>{'do': spec.name};
  action.args.forEach((key, value) {
    _plain(key, 'action argument');
    if (const {'do', 'as', 'onError', 'finally'}.contains(key)) {
      _fail('"$key" is reserved and cannot be an argument of "${spec.name}"');
    }
    if (value == null) return;
    if (value is Widget && spec.args[key]?.type is NodeType) {
      final nodes = _emit(value);
      if (nodes.length != 1 || nodes.single.repeat != null) {
        _fail(
          'the argument "$key" of "${spec.name}" takes a single node, '
          'without ForEach or Visibility with replacement',
        );
      }
      json[key] = nodes.single.toJson();
      return;
    }
    json[key] = _json(value);
  });
  _contract(
    ContractChecker.action(spec, {
      for (final MapEntry(:key, :value) in json.entries)
        if (key != 'do')
          key: _isDynamic(value) ? ContractChecker.computed : value,
    }, spec.name),
  );
  return _withExtras(
    json,
    action.result,
    action._onError,
    action._finally,
    spec.name,
  );
}

Map<String, Object?> _fetchJson(_Fetch action) {
  final service = action.service;
  if (_hasMarker(service.name)) {
    _fail(
      'fetch: the service must be a constant ServiceSpec, not one named by '
      'an expression ("${service.name}"); the manifest lists the services '
      'each screen needs',
    );
  }
  if (service.name.isEmpty) _fail('fetch: the service name is empty');
  final path = action.path;
  final (text, whole) = _wholeText(path);
  if (whole == null && !_hasMarker(text)) {
    final problem = SdkActionSpecs.fetchPathProblem(text);
    if (problem != null) _badFetchPath(text, problem);
  } else if (whole == null && _markerPattern.matchAsPrefix(text) == null) {
    final head = text.substring(0, _markerPattern.firstMatch(text)!.start);
    if (!head.startsWith('/') || head.startsWith('//')) {
      _badFetchPath(text, 'does not start with a single "/"');
    }
    for (final part in _literalParts(text)) {
      if (part.contains('://') ||
          part.contains(r'\') ||
          part.contains('?') ||
          part.contains('#')) {
        _badFetchPath(text, 'has "://", "\\", "?" or "#"');
      }
    }
  }
  return _withExtras(
    _sdkJson(SdkActionSpecs.fetch, {
      'service': service.name,
      'method': action.method?.wire,
      'path': path,
      'query': action.query,
      'headers': action.headers,
      'body': action.body,
    }),
    action.result,
    action.errorAction,
    action.finallyAction,
    'fetch',
  );
}

Never _badFetchPath(String path, String problem) => _fail(
  'fetch: path "${_shown(path)}" $problem; it must be relative to the '
  'service, as "/products/1", with the query in query:; the screen never '
  'picks the host nor leaves the base path of the service',
);

Iterable<String> _literalParts(String text) =>
    text.split(_markerPattern).where((part) => part.isNotEmpty);

String _shown(String text) =>
    [for (final part in _literalParts(text)) part].join('\${...}');

Map<String, Object?> _navigateJson(_Navigate action) {
  final name = action.spec.name;
  final screen = action.screen;
  final route = action.route;
  final child = action.child;
  final declared = action.spec.args;
  if (declared.containsKey('screen')) {
    final given = [child, screen, route].where((item) => item != null).length;
    if (given != 1) {
      _fail(
        '$name needs ${declared.containsKey('child') ? 'child: (a Widget), ' : ''}'
        'a screen (a Screen or a screen id) or a route (an app route), and '
        'only one of them',
      );
    }
  }
  final Object? target;
  switch (screen) {
    case null:
      target = null;
    case Screen():
      _checkScreenParams(name, screen, action.params ?? const {});
      target = screen.id;
    case _ScreenId(:final id) when !_hasMarker(id) && !id.contains(_wholeTag):
      if (!ScreenId.isValid(id)) {
        _fail(
          '$name: "$id" is not a screen id; use "namespace/name", as '
          '"shop/product"',
        );
      }
      target = id;
    case _ScreenId(:final id):
      target = id;
  }
  Object? node;
  if (child != null) {
    final nodes = _emit(child);
    if (nodes.length != 1 || nodes.single.repeat != null) {
      _fail(
        '$name: child: takes a single node, without ForEach or Visibility '
        'with replacement',
      );
    }
    node = nodes.single.toJson();
  }
  final json = _sdkJson(action.spec, {
    'screen': target,
    'params': action.params,
    'route': route,
    'arguments': action.arguments,
    for (final MapEntry(:key, :value) in action.extra.entries)
      key: switch (value) {
        RouteMatch() => value.toString(),
        _ => value,
      },
  });
  return _withExtras(
    {
      'do': json['do'],
      if (node != null) 'child': node,
      for (final MapEntry(:key, :value) in json.entries)
        if (key != 'do') key: value,
    },
    action.result,
    null,
    null,
    name,
  );
}

void _checkScreenParams(
  String action,
  Screen screen,
  Map<String, Value<Object?>> given,
) {
  final declared = {for (final param in screen.params) param.name: param};
  for (final MapEntry(:key, :value) in given.entries) {
    final param = declared[key];
    if (param == null) {
      _fail(
        '$action: the screen "${screen.id}" does not declare the parameter '
        '"$key"; ${declared.isEmpty ? 'it declares none' : 'it declares ${declared.keys.join(', ')}'}',
      );
    }
    final json = _json(value);
    if (json != null && !_isDynamic(json) && !_hasExpression(json)) {
      if (!param.prop.type.accepts(json)) {
        _fail(
          '$action: the parameter "$key" of "${screen.id}" expects '
          '${jsonEncode(param.prop.type.toJson())} and got ${jsonEncode(json)}',
        );
      }
    }
  }
  for (final param in screen.params) {
    if (param.prop.required && given[param.name] == null) {
      _fail(
        '$action: the screen "${screen.id}" requires the parameter '
        '"${param.name}"',
      );
    }
  }
}

bool _hasExpression(Object? json) => switch (json) {
  Map<Object?, Object?>() =>
    json.containsKey(r'$') || json.values.any(_hasExpression),
  List<Object?>() => json.any(_hasExpression),
  _ => false,
};

Map<String, Object?> _runJson(
  NamedAction<Object?> action,
  Map<String, Value<Object?>> args,
) {
  final missing = action.params.where((p) => !args.containsKey(p)).toList();
  final extra = args.keys.where((k) => !action.params.contains(k)).toList();
  if (missing.isNotEmpty || extra.isNotEmpty) {
    _fail(
      'the action "${action.name}" expects the parameters ${action.params}; '
              '${missing.isEmpty ? '' : 'missing $missing '}'
              '${extra.isEmpty ? '' : 'unexpected $extra'}'
          .trim(),
    );
  }
  final encoded = {
    for (final entry in args.entries) entry.key: _json(entry.value),
  };
  _define(action);
  return {
    'do': 'run',
    'name': action.name,
    if (encoded.isNotEmpty) 'args': encoded,
  };
}

/// How errors name the parameters of an action the DSL writes itself (the
/// page action of a feed), so they point at what the author wrote.
final _paramLabels = Expando<String Function(String param)>(
  'paramLabels',
);

void _define(NamedAction<Object?> action) {
  final gen = _gen!;
  if (gen.defined.containsKey(action)) return;
  gen.defined[action] = true;
  final label = _paramLabels[action];
  for (final param in action.params) {
    gen.localNames[param] =
        label?.call(param) ?? 'the parameter of the action "${action.name}"';
  }
  final body = gen.barrier(action.name, () {
    gen.where.add('action "${action.name}"');
    return gen.scoped([
      for (final param in action.params) _ParamKey(action, param),
    ], (_) => _stepsJson(action._build(Params._(action))));
  });
  final existing = gen.actions[action.name];
  if (existing == null) {
    gen.actions[action.name] = body;
  } else if (jsonEncode(existing) != jsonEncode(body)) {
    _fail(
      'there are two NamedAction "${action.name}" with different bodies; '
      'use different names or the same instance',
    );
  }
}
