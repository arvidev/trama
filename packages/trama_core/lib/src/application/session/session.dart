import 'dart:async';
import 'dart:convert';

import '../../domain/errors.dart';
import '../../domain/expr/ast.dart';
import '../../domain/protocol/document.dart';
import '../../domain/protocol/event_handler.dart';
import '../../domain/protocol/feed.dart';
import '../../domain/protocol/path.dart';
import '../../domain/protocol/protocol.dart';
import '../../domain/values.dart';
import '../actions/action_call.dart';
import '../actions/action_interpreter.dart';
import '../eval/evaluator.dart';
import '../eval/scope.dart';
import '../ports/defer_resolver.dart';
import '../ports/observer.dart';
import '../ports/session_hook.dart';
import '../ports/state_middleware.dart';
import '../ports/tools.dart';
import '../registry/definitions.dart';
import '../state/shared_state.dart';
import '../state/store.dart';
import 'extensions.dart';
import 'feeds.dart';
import 'observers.dart';

final class _Gate {
  CancelToken? running;
  Future<void> current = Future<void>.value();
  Timer? timer;
  (Scope, ActionContext)? pending;
  Completer<void>? debounced;
}

final class _Opening implements SessionOpening {
  _Opening(this._session);

  final TramaSession _session;

  @override
  String? get screen => _session.documentId;

  @override
  bool declares(String key) => _session._document.initialState.containsKey(key);

  @override
  Object? read(String key) => _session._store.state[key];

  @override
  bool written(String key) => _session._wasWritten(key);

  @override
  bool restore(String key, Object? value) => _session._restore(key, value);
}

final class _State implements StateAccess, FeedAccess {
  _State(this._session);

  final TramaSession _session;

  @override
  Object? read(String path) => _session.read(path);

  @override
  void write(String path, Object? value) => _session.write(path, value);

  @override
  Future<void> loadMore(String feed, ActionContext context) =>
      _session.loadMore(feed, context: context);

  @override
  Future<void> refresh(String feed, ActionContext context) =>
      _session.refresh(feed, context: context);
}

Map<String, Object?> _withFeeds(
  Map<String, Object?> state,
  Map<String, TramaFeed> feeds,
) => {
  ...state,
  for (final name in feeds.keys) name: TramaFeed.initialState,
};

/// An open screen: document, state, evaluator and actions.
///
/// It is the facade the app and the renderer use, with or without Flutter.
/// State, evaluator and interpreter live inside it. Middlewares, observers,
/// hooks, services and navigation arrive through [TramaExtensions]
/// (`registry.freeze().extensions`). In Flutter, `TramaController` wraps a
/// session; on a server, in a test or in a tool you use it directly.
///
/// Lifecycle:
///
/// 1. **Construct**: the parameters are checked (an [ArgumentError] when a
///    required one is missing or has another type), the state starts from
///    the document `state`, and the [SessionHook]s (such as
///    `PersistedState`) start without being awaited.
/// 2. **[ready]** completes when the hooks finish; [start] awaits it and
///    then runs `on.init`.
/// 3. **Render**: a renderer evaluates props with [resolve] (or
///    [evaluate]) passing a `Tracker`, then [subscribe]s to the paths it
///    read; any write that overlaps them calls the listener (rebuild).
/// 4. **Events**: node events go through [handle] (with the concurrency
///    policy and `debounce` of the handler), app events through [dispatch]
///    (`on.<name>`), named actions through [run]; [read] and [write] reach
///    the state from Dart.
/// 5. **Exit guard**: [canPop] says whether the back button may close the
///    screen; [requestPop] runs `on.popRequest` when it may not.
/// 6. **Composition**: [child] opens a `defer` part that shares the
///    registry and follows the `env`; [replace] swaps the document; the
///    keys of the document `shared` live in the [shared] state, when one
///    is given, together with the other screens that share it.
/// 7. **[dispose]** cancels running sequences (their `finally` still
///    runs), pending debounces and child sessions, then runs `on.dispose`.
///
/// ```dart
/// final snapshot = (TramaRegistry<void>()
///       ..use(coreFunctions)
///       ..use(sdkActions))
///     .freeze();
/// final session = TramaSession(
///   document: TramaDocument.parse(json),
///   params: {'orderId': 'A-1001'},
///   env: {'locale': 'en'},
///   functions: snapshot.functions,
///   actions: snapshot.actions,
///   extensions: snapshot.extensions,
///   onError: print,
/// );
/// await session.start();
/// print(session.read('order.status'));
/// await session.dispatch('refresh');
/// session.dispose();
/// ```
final class TramaSession {
  /// Opens [document] with [env] and [params]. Throws [ArgumentError] when
  /// a required parameter is missing or one of them does not have the
  /// declared type; parameters the document does not declare are dropped.
  ///
  /// [functions] and [actions] are usually `snapshot.functions` and
  /// `snapshot.actions` of a frozen `TramaRegistry`; [extensions] is
  /// `snapshot.extensions` (pipelines, observers, hooks, services). [defer]
  /// answers the `defer` nodes; [onError] receives every [TramaError] the
  /// screen reports and [onEvent] every `emit`. [source] names the session
  /// in errors when the document has no `id` (a `defer` child). With
  /// [shared], the keys the document lists in `shared` are read and
  /// written there.
  ///
  /// The [SessionHook]s of [extensions] start here, without waiting; [start]
  /// awaits them ([ready]) before running `on.init`.
  TramaSession({
    required TramaDocument document,
    Map<String, Object?> env = const {},
    Map<String, Object?> params = const {},
    Map<String, TramaFunction> functions = const {},
    TramaActions actions = TramaActions.none,
    DeferResolver? defer,
    this.onError,
    this.onEvent,
    String? source,
    TramaExtensions extensions = TramaExtensions.none,
    this.shared,
  }) : _document = document,
       _functions = functions,
       _actions = actions,
       _defer = defer,
       _source = source,
       _extensions = extensions,
       _statePipeline = extensions.state,
       _givenParams = params,
       _store = TramaStore(
         state: _withFeeds(document.initialState, document.feeds),
         env: Map<String, Object?>.of(env),
         params: _checkParams(document, params, source),
       ) {
    _store.onListenerError = _listenerFailed;
    final shared = this.shared;
    if (shared != null) {
      final target = sharedStoreOf(shared);
      for (final key in document.shared) {
        _store.link(key, target);
      }
    }
    _evaluator = Evaluator(
      store: _store,
      functions: functions,
      documentFunctions: document.functions,
      maxSteps: extensions.limits.maxSteps,
      maxValueSize: extensions.limits.maxValueSize,
    );
    _interpreter = ActionInterpreter(
      evaluator: _evaluator,
      maxSteps: extensions.limits.maxActionSteps,
      actions: actionDefinitionsOf(actions),
      state: _access,
      namedActions: () => _document.actions,
      report: report,
      commit: _commit,
      screen: () => documentId,
      onEvent: onEvent,
      pipeline: extensions.actions,
      observe: _observers == null ? null : _notify,
      ports: extensions.ports,
      methods: _callMethod,
      debugger: extensions.debugger,
      session: this,
      backgroundToken: _backgroundToken,
      backgroundDone: _active.remove,
    );
    _feeds = FeedEngine(
      feeds: () => _document.feeds,
      read: _feedValue,
      write: _writeFeed,
      runPage: _runPage,
      resolve: (value, scope) => resolve(value, scope, strict: true),
      token: CancelToken.new,
      duplicated: (feed, keys) {
        if (_observers != null) {
          _notify(FeedDuplicated(screen: documentId, feed: feed, keys: keys));
        }
      },
      report: report,
    );
    if (_observers != null) {
      _notify(ScreenOpened(screen: documentId, params: _store.params));
    }
    final hooks = extensions.hooks;
    if (hooks.isNotEmpty) {
      _written = {};
      _ready = _open(hooks);
    }
  }

  /// The empty scope: no local variables. Pass it to [resolve], [handle]
  /// and the other members that take a scope when nothing is local.
  static const rootScope = Evaluator.rootScope;

  /// Receives the errors of the screen: expressions that failed while
  /// rendering, actions that failed without `onError`, hooks and observers
  /// that threw. They arrive redacted, as the observers get them (see
  /// [report]).
  final void Function(TramaError error)? onError;

  /// Receives the events the screen emits with `emit`, such as
  /// `{"do": "emit", "name": "paid", "data": {...}}`.
  final void Function(TramaEvent event)? onEvent;

  /// Where the keys of the document `shared` live, or `null` (they are
  /// local). The `defer` parts of the screen use the same one.
  final TramaSharedState? shared;
  final Map<String, TramaFunction> _functions;
  final TramaActions _actions;
  final DeferResolver? _defer;
  final String? _source;
  final TramaExtensions _extensions;
  final StatePipeline? _statePipeline;
  late final List<TramaObserver>? _observers = TramaTools.sessionObservers(
    _extensions.observers,
    this,
  );
  final TramaStore _store;
  final Map<String, Object?> _givenParams;
  late final Evaluator _evaluator;
  late final ActionInterpreter _interpreter;
  late final FeedEngine _feeds;
  late final StateAccess _access = _State(this);
  TramaDocument _document;
  bool _disposed = false;
  bool _popping = false;
  Subscription? _envLink;
  final Set<CancelToken> _active = {};
  final Expando<Map<EventHandler, _Gate>> _gates = Expando();
  final Map<Object, Map<EventHandler, _Gate>> _valueGates = {};
  final Set<_Gate> _waiting = {};
  final List<(DeferRequest, Completer<TramaDocument>)> _deferQueue = [];
  final Set<TramaSession> _children = {};
  TramaSession? _parent;
  Future<void>? _ready;
  Set<String>? _written;
  bool _wroteAll = false;

  /// The current document; it changes only with [replace].
  TramaDocument get document => _document;

  /// The id in errors: the `id` of the document or, in a `defer` child
  /// without id, the `source`.
  String? get documentId => _document.id ?? _source;

  /// Whether [dispose] was called.
  bool get isDisposed => _disposed;

  /// The parameters the screen was opened with, already checked against
  /// the document `params`; expressions read them as `params.<name>`.
  Map<String, Object?> get params => _store.params;

  /// An unmodifiable snapshot of the current `state` map; handy for
  /// inspectors, logging and tests.
  Map<String, Object?> get stateSnapshot => Map.unmodifiable(_store.state);

  /// An unmodifiable snapshot of the current `env` map; handy for
  /// inspectors, logging and tests.
  Map<String, Object?> get envSnapshot => Map.unmodifiable(_store.env);

  /// The number of active state subscriptions; useful in tests to check
  /// that a renderer cancels what it subscribed.
  int get subscriptionCount => _store.subscriptionCount;

  /// Completes when the [SessionHook]s finish (right away when there are
  /// none). [start] awaits it, so `on.init` sees restored values.
  Future<void> get ready => _ready ?? Future<void>.value();

  final Map<String, List<ExposedMethods>> _exposed = {};

  /// Registers the [methods] of the node [nodeId] while it is on screen;
  /// the steps with `"target": nodeId` call them (`MethodStep`). The
  /// renderer calls it for the node builders (`c.expose` in Flutter);
  /// update [ExposedMethods.methods] on every build and call
  /// [ExposedMethods.remove] when the node leaves the screen.
  ///
  /// ```dart
  /// final exposed = session.exposeMethods('orderList', {
  ///   'jumpTo': (args) => controller.jumpTo((args['offset'] as num).toDouble()),
  /// });
  /// // ...
  /// exposed.remove();
  /// ```
  ExposedMethods exposeMethods(
    String nodeId,
    Map<String, NodeMethod> methods,
  ) {
    final exposed = ExposedMethods._(this, nodeId, methods);
    (_exposed[nodeId] ??= []).add(exposed);
    return exposed;
  }

  FutureOr<Object?> _callMethod(
    String target,
    String method,
    Map<String, Object?> args,
    ActionContext context,
  ) {
    final exposed = _exposed[target] ?? const [];
    if (exposed.isEmpty) {
      throw ActionException(
        'the node "$target" is not on screen',
        type: 'target-unknown',
      );
    }
    if (exposed.length > 1) {
      throw ActionException(
        'the node "$target" is on screen ${exposed.length} times (it is '
        'repeated by a "for"); call methods only on a node shown once',
        type: 'target-unknown',
      );
    }
    final handler = exposed.single.methods[method];
    if (handler == null) {
      throw ActionException(
        'the node "$target" does not expose the method "$method"',
        type: 'method-unknown',
      );
    }
    return handler(args);
  }

  /// Reports [error] to `onError` and to the observers (as
  /// `ErrorReported`), filling in the id of this screen. Renderers use it
  /// for build failures; actions of the host can use it too.
  ///
  /// Both get it redacted by the `TramaRedactor` of the [extensions]: JWT
  /// and `Bearer` values in the message and the values of picked keys in
  /// the cause become `[REDACTED]`.
  void report(TramaError error) {
    final located = error.withDocumentId(documentId);
    _toApp(located);
    final observers = _observers;
    if (observers != null) {
      notifyObservers(
        observers,
        ErrorReported(located, screen: documentId),
        _observerFailed,
        redactor: _extensions.redactor,
        sensitiveState: _sensitiveState,
        sensitiveParams: _sensitiveParams,
      );
    }
  }

  void _notify(TramaObservation event) => notifyObservers(
    _observers!,
    event,
    _observerFailed,
    redactor: _extensions.redactor,
    sensitiveState: _sensitiveState,
    sensitiveParams: _sensitiveParams,
  );

  void _observerFailed(TramaError error) =>
      _toApp(error.withDocumentId(documentId));

  void _toApp(TramaError error) {
    final sink = onError;
    if (sink != null) sink(_extensions.redactor.error(error));
  }

  static final Expando<(Set<String>, Set<String>)> _marks = Expando();

  (Set<String>, Set<String>) get _marksOfDocument => _marks[_document] ??= (
    _document.sensitive.toSet(),
    {
      for (final MapEntry(:key, :value) in _document.params.entries)
        if (value.sensitive) key,
    },
  );

  /// The state keys the document marks as `sensitive`.
  Set<String> get _sensitiveState => _marksOfDocument.$1;

  /// The parameters the document declares with `"sensitive": true`.
  Set<String> get _sensitiveParams => _marksOfDocument.$2;

  /// [stateSnapshot] as observers see it: the values of the keys the
  /// document marks as sensitive and of the keys picked by the
  /// `TramaRedactor` of the [extensions] are `[REDACTED]`, and so are JWT
  /// and `Bearer` values in texts. The inspector shows this one.
  Map<String, Object?> get redactedState => _extensions.redactor.map(
    _store.state,
    sensitive: _sensitiveState,
  );

  /// [envSnapshot] as observers see it (see [redactedState]).
  Map<String, Object?> get redactedEnv =>
      _extensions.redactor.map(Map.unmodifiable(_store.env));

  /// [params] as observers see it: sensitive parameters and picked keys
  /// are `[REDACTED]` (see [redactedState]).
  Map<String, Object?> get redactedParams =>
      _extensions.redactor.map(_store.params, sensitive: _sensitiveParams);

  void _listenerFailed(Object error, StackTrace stackTrace) => report(
    TramaError(
      kind: ErrorKind.extension,
      message: 'a listener of the state threw: $error',
      cause: error,
      stackTrace: stackTrace,
    ),
  );

  /// Evaluates [expr] in [scope]; failures throw [ExpressionException].
  /// The paths read go to [tracker], if given, so the caller can
  /// [subscribe] to them.
  ///
  /// ```dart
  /// final total = session.evaluate(
  ///   TramaExpr.parse('sum(items, (i) => i.price)'),
  ///   TramaSession.rootScope,
  /// );
  /// ```
  Object? evaluate(TramaExpr expr, Scope scope, {Tracker? tracker}) =>
      _evaluator.eval(expr, scope, tracker);

  /// Evaluates [expr]; an error becomes `null` and is reported (kind
  /// `expression`) with [nodeId]. This is what a renderer uses for `if`,
  /// `for` and props, so one bad expression does not break the screen.
  Object? evaluateSafe(
    TramaExpr expr,
    Scope scope, {
    Tracker? tracker,
    String? nodeId,
  }) {
    try {
      return _evaluator.eval(expr, scope, tracker);
    } on ExpressionException catch (error, stackTrace) {
      report(
        TramaError(
          kind: ErrorKind.expression,
          message: error.message,
          nodeId: nodeId,
          source: error.source,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
      return null;
    }
  }

  /// Resolves [value] (a prop or argument of the document), evaluating its
  /// expressions in [scope], at any depth of lists and maps. Failures are
  /// reported with [nodeId] and become `null`; with [strict], they throw
  /// instead. Paths read go to [tracker].
  ///
  /// ```dart
  /// final tracker = Tracker();
  /// final text = session.resolve(
  ///   node.props['text']!,
  ///   TramaSession.rootScope,
  ///   tracker: tracker,
  ///   nodeId: node.id,
  /// );
  /// final subscription = session.subscribe(tracker.deps, rebuild);
  /// ```
  Object? resolve(
    TramaValue value,
    Scope scope, {
    Tracker? tracker,
    String? nodeId,
    bool strict = false,
  }) {
    switch (value) {
      case TramaConstant(:final value):
        return value;
      case TramaExprValue(:final expr):
        return strict
            ? _evaluator.eval(expr, scope, tracker)
            : evaluateSafe(expr, scope, tracker: tracker, nodeId: nodeId);
      case TramaListValue(:final items):
        return <Object?>[
          for (final item in items)
            resolve(
              item,
              scope,
              tracker: tracker,
              nodeId: nodeId,
              strict: strict,
            ),
        ];
      case TramaMapValue(:final entries):
        return <String, Object?>{
          for (final entry in entries.entries)
            entry.key: resolve(
              entry.value,
              scope,
              tracker: tracker,
              nodeId: nodeId,
              strict: strict,
            ),
        };
    }
  }

  /// The state path [expr] points to, as segments such as
  /// `['state', 'items', 0, 'done']`; aliases of [scope] (the item of a
  /// `for`) resolve to the list they come from. Throws
  /// [ExpressionException] when [expr] is not a writable path (`env`,
  /// `params` and locals are read-only).
  TramaPath path(TramaExpr expr, Scope scope) => _evaluator.path(expr, scope);

  /// Like [path], but `null` when [expr] is not a valid path; renderers
  /// use it to know whether a `with` argument or a `for` source can be
  /// written back.
  TramaPath? tryPath(TramaExpr expr, Scope scope) =>
      _evaluator.tryPath(expr, scope);

  /// Writes [value] at the path [target] evaluated in [scope], as `bind`
  /// does when the user types or toggles, and returns the value the path
  /// holds afterwards. The write goes through the [StateMiddleware]s, so
  /// the result differs from [value] when one of them normalizes it (a
  /// mask, a trim) or vetoes it (the previous value).
  ///
  /// ```dart
  /// final stored = session.assign(node.bind!, instance.scope, 'new text');
  /// ```
  Object? assign(TramaExpr target, Scope scope, Object? value) {
    final path = _evaluator.path(target, scope);
    _commit(path, value, StateAuthor.bind);
    return _store.peek(path);
  }

  /// Reads a path such as `items[0].name`, `env.locale` or `params.id`.
  /// A bare name is a state key; reads never go through middlewares.
  ///
  /// ```dart
  /// session.read('cart.items[0].name');
  /// session.read('params.orderId');
  /// ```
  Object? read(String path) =>
      _evaluator.eval(TramaExpr.parse(path), rootScope);

  /// Writes the state at [path] (such as `cart.count`) through the
  /// [StateMiddleware]s, notifying the subscriptions that overlap it.
  /// `env` and `params` are read-only. Observers see [author] as the
  /// [StateChanged.author]: the app, unless a tool writes.
  ///
  /// ```dart
  /// session.write('filter', 'open');
  /// ```
  void write(
    String path,
    Object? value, {
    StateAuthor author = StateAuthor.app,
  }) => _commit(
    _evaluator.path(TramaExpr.parse(path), rootScope),
    value,
    author,
  );

  /// Writes the `env` key [key]; it does not go through the
  /// [StateMiddleware]s. Child sessions (`defer`) follow the change. Use it
  /// when the app environment changes (user, locale, theme).
  void setEnv(String key, Object? value) =>
      _store.write([Protocol.envRoot, key], value);

  void _commit(
    TramaPath path,
    Object? value, [
    StateAuthor author = StateAuthor.app,
    int? invocation,
  ]) {
    if (path.length > 1 &&
        path.first == Protocol.stateRoot &&
        _document.feeds.containsKey(path[1])) {
      throw ActionException(
        'the feed "${path[1]}" is written only by its pages; use '
        '"loadMore" and "refresh"',
        type: 'feed-readonly',
      );
    }
    final pipeline = _statePipeline;
    final observers = _observers;
    if (pipeline == null && observers == null) {
      if (_written != null) _markWritten(path);
      _store.write(path, value);
      return;
    }
    final old = _store.peek(path);
    var result = value;
    if (pipeline != null) {
      result = pipeline(
        StateWrite(
          path.sublist(1),
          old: old,
          value: value,
          screen: documentId,
          state: _access,
        ),
      );
      if (identical(result, StateWrite.veto)) return;
    }
    if (_written != null) _markWritten(path);
    _store.write(path, result);
    if (observers != null && !_same(old, result)) {
      _notify(
        StateChanged(
          screen: documentId,
          path: formatPath(path.sublist(1)),
          old: old,
          value: result,
          author: author,
          invocation: invocation,
        ),
      );
    }
  }

  static bool _same(Object? a, Object? b) =>
      identical(a, b) || (tramaIsPrimitive(b) && a == b);

  void _markWritten(TramaPath path) {
    if (path.length < 2) {
      _wroteAll = true;
    } else {
      _written!.add('${path[1]}');
    }
  }

  bool _wasWritten(String key) =>
      _wroteAll || (_written?.contains(key) ?? false);

  bool _restore(String key, Object? value) {
    if (_disposed || _wasWritten(key)) return false;
    final path = [Protocol.stateRoot, key];
    final old = _store.peek(path);
    _store.write(path, value);
    if (_observers != null && !_same(old, value)) {
      _notify(
        StateChanged(
          screen: documentId,
          path: key,
          old: old,
          value: value,
          author: StateAuthor.restore,
        ),
      );
    }
    return true;
  }

  Future<void> _open(List<SessionHook> hooks) async {
    final opening = _Opening(this);
    await Future.wait([
      for (final hook in hooks)
        Future.sync(() => hook.onSessionOpen(opening)).then<void>(
          (_) {},
          onError: (Object error, StackTrace stackTrace) => report(
            TramaError(
              kind: ErrorKind.extension,
              message:
                  'hook ${hook.runtimeType} failed while opening the screen: $error',
              cause: error,
              stackTrace: stackTrace,
            ),
          ),
        ),
    ]);
  }

  /// Calls [listener] whenever a write overlaps one of [deps] (a write to
  /// `cart` overlaps `cart.items[0]` and the other way round). Cancel the
  /// returned [Subscription] when the listener goes away.
  ///
  /// ```dart
  /// final subscription = session.subscribe(tracker.deps, markNeedsBuild);
  /// subscription.cancel();
  /// ```
  Subscription subscribe(List<TramaPath> deps, void Function() listener) =>
      _store.subscribe(deps, listener);

  /// Calls [onChange] with the new value of [path] (as in [read]) whenever
  /// it changes: a write that overlaps it and gives another value. Cancel
  /// the returned [Subscription] when you stop listening. Throws an
  /// [ExpressionException] when [path] does not parse.
  ///
  /// ```dart
  /// final subscription = session.listen('cart.total', (total) {
  ///   print('total: $total');
  /// });
  /// ```
  Subscription listen(String path, void Function(Object? value) onChange) {
    final expr = TramaExpr.parse(path);
    return _store.watch(
      (tracker) => _evaluator.eval(expr, rootScope, tracker),
      onChange,
    );
  }

  /// Calls the method [method] of the node with id [target], as the step
  /// `{"do": method, "target": target, "args": args}` does: scroll a list
  /// to the top, focus a field. Fails with an [ActionException] when the
  /// node is not on screen (`target-unknown`) or does not expose the
  /// method (`method-unknown`).
  ///
  /// ```dart
  /// await session.callMethod('orderList', 'jumpTo', args: {'offset': 0});
  /// ```
  Future<Object?> callMethod(
    String target,
    String method, {
    Map<String, Object?> args = const {},
    ActionContext context = ActionContext.none,
  }) => Future.sync(() => _callMethod(target, method, args, context));

  /// The state of the feed [feed] (`{items, status, end, error, next,
  /// total}`), or `null` when the document has no such feed. The read goes
  /// to [tracker], so a renderer rebuilds when a page arrives.
  ///
  /// ```dart
  /// final orders = session.feedState('orders', tracker: tracker);
  /// orders?['status']; // 'ready'
  /// ```
  Map<String, Object?>? feedState(String feed, {Tracker? tracker}) {
    if (!_document.feeds.containsKey(feed)) return null;
    final value = _store.read([Protocol.stateRoot, feed], tracker);
    return value is Map<String, Object?> ? value : TramaFeed.initialState;
  }

  /// Loads the next page of the feed [feed], as the step
  /// `{"do": "loadMore", "feed": ...}`: the first one while nothing came or
  /// the first page failed. Ignored while a page is on its way (the future
  /// is then that page) and after the end. With [automatic] (the end of the
  /// list on screen asked for it), a feed whose last page failed waits for
  /// an explicit `loadMore`. Completes when the page comes or fails; a
  /// failure goes to the `error` of the feed. Throws [ActionException]
  /// (`feed-unknown`) when the document has no such feed.
  ///
  /// ```dart
  /// await session.loadMore('orders');
  /// session.read('orders.items');
  /// ```
  Future<void> loadMore(
    String feed, {
    ActionContext context = ActionContext.none,
    bool automatic = false,
  }) {
    if (_disposed) return Future.value();
    return _feeds.loadMore(feed, context, automatic: automatic);
  }

  /// Loads the feed [feed] again from the first page, as the step
  /// `{"do": "refresh", "feed": ...}`, cancelling the page on its way. The
  /// items stay until the new first page comes, which replaces them; a
  /// failure keeps them and goes to the `error` of the feed. A refresh
  /// while another one runs waits for it. Throws [ActionException]
  /// (`feed-unknown`) when the document has no such feed.
  ///
  /// ```dart
  /// await session.refresh('orders');
  /// ```
  Future<void> refresh(
    String feed, {
    ActionContext context = ActionContext.none,
  }) {
    if (_disposed) return Future.value();
    return _feeds.refresh(feed, context);
  }

  /// Tells the session that a node bound to the feed [feed] is on screen:
  /// the first page loads when the feed has `autoload` (the default) and
  /// nothing was asked yet. Renderers call it on every build of such a
  /// node, so a feed in a tab never opened costs nothing.
  void showFeed(
    String feed, {
    ActionContext context = ActionContext.none,
  }) {
    if (!_disposed) _feeds.shown(feed, context);
  }

  Map<String, Object?> _feedValue(String feed) {
    final value = _store.peek([Protocol.stateRoot, feed]);
    return value is Map<String, Object?> ? value : TramaFeed.initialState;
  }

  void _writeFeed(String feed, Map<String, Object?> value) {
    final path = [Protocol.stateRoot, feed];
    final old = _store.peek(path);
    _store.write(path, value);
    if (_observers != null) {
      _notify(
        StateChanged(
          screen: documentId,
          path: feed,
          old: old,
          value: value,
          author: StateAuthor.feed,
        ),
      );
    }
  }

  Future<Object?> _runPage(
    String load,
    Map<String, Object?> args,
    ActionContext context,
    CancelToken token,
  ) {
    final steps = _document.actions[load];
    if (steps == null) {
      throw ActionException('the page action "$load" does not exist');
    }
    if (_disposed) return Future.value();
    _active.add(token);
    return _interpreter
        .runNamedOrThrow(
          steps,
          args,
          context,
          token,
          trigger: _interpreter.trigger('run', location: 'actions.$load'),
        )
        .whenComplete(() => _active.remove(token));
  }

  /// Runs the named action [action] of the document (`actions.<name>`)
  /// with [args] as its local variables and returns the value of its
  /// `return` (or `null`). Throws [ArgumentError] when the document has no
  /// such action; after [dispose] it completes with `null`.
  ///
  /// ```dart
  /// final total = await session.run('quote', args: {'zip': '01000'});
  /// ```
  Future<Object?> run(
    String action, {
    Map<String, Object?> args = const {},
    ActionContext context = ActionContext.none,
  }) {
    final steps = _document.actions[action];
    if (steps == null) {
      throw ArgumentError.value(
        action,
        'action',
        'no such action in the document',
      );
    }
    if (_disposed) return Future.value();
    final token = _track(CancelToken());
    return _interpreter
        .runNamed(
          steps,
          args,
          context,
          token,
          trigger: _interpreter.trigger('run', location: 'actions.$action'),
        )
        .whenComplete(() => _active.remove(token));
  }

  /// Runs `on.init` of the document, after [ready]. Call it once, after
  /// the first frame or right away outside Flutter; [context] carries the
  /// navigator for `push` and `pop` in `init`.
  ///
  /// ```dart
  /// await session.start(context: ActionContext(navigator: navigator));
  /// ```
  Future<void> start({ActionContext context = ActionContext.none}) {
    final ready = _ready;
    if (ready != null) return ready.then((_) => _init(context));
    return _init(context);
  }

  Future<void> _init(ActionContext context) {
    final handler = _document.on['init'];
    if (handler == null || handler.steps.isEmpty || _disposed) {
      return Future.value();
    }
    final token = _track(CancelToken());
    return _interpreter
        .run(
          handler.steps,
          rootScope,
          context,
          token,
          trigger: _trigger(handler, 'init'),
        )
        .whenComplete(() => _active.remove(token));
  }

  /// Whether the user may leave the screen now, from the document
  /// `canPop`: `null` when the document does not guard its exit, `false`
  /// when it only has `on.popRequest`. Reads go to [tracker], so a
  /// renderer rebuilds when the answer changes. A failing expression is
  /// reported and counts as `false`.
  bool? canPop({Tracker? tracker}) {
    final document = _document;
    if (!document.guardsPop) return null;
    final value = document.canPop;
    if (value == null) return false;
    return resolve(value, rootScope, tracker: tracker) == true;
  }

  /// Runs `on.popRequest` when the user tries to leave a screen whose
  /// [canPop] is false, and completes with whether the screen may close:
  /// `true` only when the handler ends with `return true`. Without the
  /// handler, after [dispose] and while a previous request still runs, it
  /// completes with `false`.
  Future<bool> requestPop({ActionContext context = ActionContext.none}) {
    final handler = _document.on[Protocol.popRequestEvent];
    if (handler == null || _disposed || _popping) return Future.value(false);
    _popping = true;
    final token = _track(CancelToken());
    return _interpreter
        .runReturning(
          handler.steps,
          rootScope,
          context,
          token,
          trigger: _trigger(handler, Protocol.popRequestEvent),
        )
        .then((value) => value == true && !token.isCancelled)
        .whenComplete(() {
          _popping = false;
          _active.remove(token);
        });
  }

  /// Runs `on.<event>` of the document with `event = data`, following the
  /// policy of the handler. An event without a handler is ignored; the
  /// lifecycle events (`init`, `dispose`, `popRequest`) are not dispatched.
  /// The app uses it for push notifications, pull to refresh, app bar
  /// buttons.
  ///
  /// ```dart
  /// await session.dispatch('refresh', {'reason': 'push'});
  /// ```
  Future<void> dispatch(
    String event, [
    Object? data,
    ActionContext context = ActionContext.none,
  ]) {
    if (Protocol.lifecycleEvents.contains(event)) {
      throw ArgumentError.value(
        event,
        'event',
        'a lifecycle event of the screen; not valid in dispatch',
      );
    }
    final handler = _document.on[event];
    if (handler == null) return Future.value();
    return handle(handler, rootScope.child({'event': data}), context: context);
  }

  /// Runs [handler] in [scope] applying `policy` and `debounce`. Firings of
  /// the same handler with the same [owner] (the node on screen, for
  /// instance) share the policy; without [owner], the handler itself is
  /// the key.
  ///
  /// [owner] may be any object. An object with identity (a widget state, an
  /// element, an `Object()` kept per node) is held weakly, so it goes away
  /// with the node; a `String`, number, `bool` or record compares by value
  /// (two equal texts are the same owner) and is kept until [dispose].
  /// Pass the event data in [scope] as `event`, and the navigator in
  /// [context].
  ///
  /// ```dart
  /// await session.handle(
  ///   node.on['tap']!,
  ///   instance.scope.child({'event': null}),
  ///   owner: ownerOf(instance),
  ///   context: ActionContext(navigator: navigator),
  /// );
  /// ```
  Future<void> handle(
    EventHandler handler,
    Scope scope, {
    Object? owner,
    ActionContext context = ActionContext.none,
  }) {
    if (_disposed || handler.steps.isEmpty) return Future.value();
    final key = owner ?? handler;
    final gates = key is String || key is num || key is bool || key is Record
        ? _valueGates[key] ??= {}
        : _gates[key] ??= {};
    final gate = gates[handler] ??= _Gate();
    final wait = handler.debounce;
    if (wait == null) return _admit(gate, handler, scope, context);
    gate.timer?.cancel();
    gate.pending = (scope, context);
    final done = gate.debounced ??= Completer<void>();
    _waiting.add(gate);
    gate.timer = Timer(wait, () {
      _waiting.remove(gate);
      final (pendingScope, pendingContext) = gate.pending!;
      gate
        ..timer = null
        ..pending = null
        ..debounced = null;
      done.complete(_admit(gate, handler, pendingScope, pendingContext));
    });
    return done.future;
  }

  /// Runs [handler] in [scope] right away and completes with the value of
  /// its `return` (`null` without one, or when it fails or is cancelled),
  /// for a callback of Flutter that waits for an answer, such as the
  /// `confirmDismiss` of a `Dismissible`. The `policy` and `debounce` of
  /// the handler do not apply: each call is answered.
  ///
  /// ```dart
  /// final dismiss = await session.handleReturning(
  ///   node.on['confirmDismiss']!,
  ///   instance.scope.child({'event': 'endToStart'}),
  /// ) == true;
  /// ```
  Future<Object?> handleReturning(
    EventHandler handler,
    Scope scope, {
    ActionContext context = ActionContext.none,
  }) {
    if (_disposed || handler.steps.isEmpty) return Future.value();
    final token = _track(CancelToken());
    return _interpreter
        .runReturning(
          handler.steps,
          scope,
          context,
          token,
          trigger: _trigger(handler, null),
        )
        .then((value) => token.isCancelled ? null : value)
        .whenComplete(() => _active.remove(token));
  }

  Future<void> _admit(
    _Gate gate,
    EventHandler handler,
    Scope scope,
    ActionContext context,
  ) {
    final running = gate.running;
    if (running == null) return _launch(gate, handler, scope, context, null);
    switch (handler.policy) {
      case EventPolicy.drop:
        return Future.value();
      case EventPolicy.restart:
        running.cancel();
        return _launch(gate, handler, scope, context, gate.current);
      case EventPolicy.queue:
        return _launch(gate, handler, scope, context, gate.current);
    }
  }

  Future<void> _launch(
    _Gate gate,
    EventHandler handler,
    Scope scope,
    ActionContext context,
    Future<void>? after,
  ) {
    final token = _track(CancelToken());
    gate.running = token;
    Future<void> body() async {
      if (after != null) await after;
      if (token.isCancelled) return;
      await _interpreter.run(
        handler.steps,
        scope,
        context,
        token,
        trigger: _trigger(handler, null),
      );
    }

    final done = body().whenComplete(() {
      _active.remove(token);
      if (identical(gate.running, token)) gate.running = null;
    });
    gate.current = done;
    return done;
  }

  /// The trigger of a firing of [handler]; [event] when the handler does
  /// not know its own name (one built by hand).
  ActionTrigger? _trigger(EventHandler handler, String? event) =>
      _interpreter.trigger(
        handler.event ?? event ?? 'event',
        node: handler.node,
        location: handler.location,
      );

  /// The token of the work of an `unawaited`: cancelled on [dispose],
  /// already cancelled after it.
  CancelToken _backgroundToken() {
    final token = CancelToken();
    if (_disposed) return token..cancel();
    return _track(token);
  }

  CancelToken _track(CancelToken token) {
    _active.add(token);
    return token;
  }

  /// A session of a child document, such as that of a `defer` coming from
  /// [source].
  ///
  /// The child shares functions, actions, extensions, reports and the
  /// [shared] state with this session, follows its `env` and is disposed
  /// together with it. Its
  /// [params] come from the `params` of the `defer` node; its state is its
  /// own. After [dispose], the child comes back already disposed.
  TramaSession child(
    TramaDocument document, {
    String? source,
    Map<String, Object?> params = const {},
  }) {
    final child = TramaSession(
      document: document,
      env: _store.env,
      params: params,
      functions: _functions,
      actions: _actions,
      defer: _defer,
      onError: onError,
      onEvent: onEvent,
      source: source,
      extensions: _extensions,
      shared: shared,
    );
    if (_disposed) {
      child._disposed = true;
      return child;
    }
    child._parent = this;
    _children.add(child);
    child._envLink = _store.subscribe(const [
      [Protocol.envRoot],
    ], () => child._followEnv(_store.env));
    return child;
  }

  void _followEnv(Map<String, Object?> env) {
    final current = _store.env;
    _store.batch(() {
      for (final key in {...current.keys, ...env.keys}) {
        if (!identical(current[key], env[key])) {
          _store.write([Protocol.envRoot, key], env[key]);
        }
      }
    });
  }

  /// Asks for the document of a `defer`. The requests of the same event
  /// loop turn go together to the [DeferResolver], and each one gets the
  /// answer at its position. Fails with an [ActionException] when the
  /// session has no resolver.
  Future<TramaDocument> loadDeferred(DeferRequest request) {
    if (_defer == null) {
      return Future.error(ActionException('no DeferResolver was configured'));
    }
    final completer = Completer<TramaDocument>();
    if (_deferQueue.isEmpty) scheduleMicrotask(_flushDeferred);
    _deferQueue.add((request, completer));
    return completer.future;
  }

  Future<void> _flushDeferred() async {
    final batch = List.of(_deferQueue);
    _deferQueue.clear();
    final List<Object?> results;
    try {
      results = await _defer!.resolve([
        for (final (request, _) in batch) request,
      ]);
    } catch (error, stackTrace) {
      for (final (_, completer) in batch) {
        completer.completeError(error, stackTrace);
      }
      return;
    }
    if (results.length != batch.length) {
      for (final (_, completer) in batch) {
        completer.completeError(
          ActionException(
            'the DeferResolver returned ${results.length} answers for '
            '${batch.length} requests',
          ),
        );
      }
      return;
    }
    for (var i = 0; i < batch.length; i++) {
      final (request, completer) = batch[i];
      final result = results[i];
      switch (result) {
        case null:
          completer.completeError(
            ActionException(
              'the DeferResolver did not return "${request.source}"',
            ),
          );
        case Exception() || Error():
          completer.completeError(result);
        case TramaDocument():
          completer.complete(result);
        default:
          try {
            completer.complete(TramaDocument.parse(result));
          } catch (error, stackTrace) {
            completer.completeError(error, stackTrace);
          }
      }
    }
  }

  /// Replaces the document, as when a newer version arrives while the
  /// screen is open. With [keepState], the current state wins over the
  /// initial state of the new document. The write does not go through the
  /// [StateMiddleware]s and `on.init` does not run again.
  ///
  /// The parameters the session was opened with are checked again against
  /// the `params` of [document] (an [ArgumentError], with nothing changed,
  /// when a new required one is missing or a type no longer matches). The
  /// running sequences and pending `debounce`s of the old document are
  /// cancelled (their `finally` still runs). The keys linked to the
  /// [shared] state when the session opened stay there, untouched. Throws
  /// [StateError] after [dispose].
  void replace(TramaDocument document, {bool keepState = false}) {
    if (_disposed) {
      throw StateError('replace on a disposed session');
    }
    final params = _checkParams(document, _givenParams, _source);
    _cancelRunning();
    _feeds.reset();
    final feeds = _document.feeds.keys.toSet();
    _document = document;
    _evaluator.documentFunctions = document.functions;
    _store.batch(() {
      final linked = _store.linkedKeys.toSet();
      final kept = {..._store.state}
        ..removeWhere((key, _) => feeds.contains(key));
      _store.reset(
        state: _withFeeds(
          keepState
              ? {...document.initialState, ...kept}
              : document.initialState,
          document.feeds,
        )..removeWhere((key, _) => linked.contains(key)),
      );
      _store.write(const [Protocol.paramsRoot], params);
    });
  }

  void _cancelRunning() {
    for (final token in List.of(_active)) {
      token.cancel();
    }
    for (final gate in List.of(_waiting)) {
      gate.timer?.cancel();
      final debounced = gate.debounced;
      gate
        ..timer = null
        ..pending = null
        ..debounced = null;
      debounced?.complete();
    }
    _waiting.clear();
  }

  /// Disposes the child sessions, cancels the running sequences and the
  /// pending `debounce`s and runs `on.dispose`. Cancelled sequences stop
  /// before their next step, run their `finally` and report nothing.
  /// Calling it again does nothing.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final child in List.of(_children)) {
      child.dispose();
    }
    _parent?._children.remove(this);
    _parent = null;
    _envLink?.cancel();
    _cancelRunning();
    _feeds.reset();
    _valueGates.clear();
    final handler = _document.on['dispose'];
    if (handler != null && handler.steps.isNotEmpty) {
      unawaited(
        _interpreter.run(
          handler.steps,
          rootScope,
          ActionContext.none,
          CancelToken(),
          trigger: _trigger(handler, 'dispose'),
        ),
      );
    }
    if (_observers != null) _notify(ScreenClosed(screen: documentId));
  }

  static Map<String, Object?> _checkParams(
    TramaDocument document,
    Map<String, Object?> given,
    String? source,
  ) {
    final declared = document.params;
    if (declared.isEmpty) return const {};
    final screen = document.id ?? source ?? 'without id';
    final params = <String, Object?>{};
    for (final MapEntry(:key, value: prop) in declared.entries) {
      final value = given[key];
      if (value == null) {
        if (prop.required) {
          throw ArgumentError(
            'screen "$screen" requires the parameter "$key" '
            '(${jsonEncode(prop.type.toJson())})',
          );
        }
        continue;
      }
      if (!prop.type.accepts(value)) {
        throw ArgumentError(
          'parameter "$key" of screen "$screen" expects '
          '${jsonEncode(prop.type.toJson())} and got ${_typeName(value)}',
        );
      }
      params[key] = value;
    }
    return params;
  }

  static String _typeName(Object value) => switch (value) {
    String() => 'text',
    num() => 'number',
    bool() => 'boolean',
    List() => 'list',
    Map() => 'map',
    _ => '${value.runtimeType}',
  };
}

/// A method of a node, run by a step with `target`: gets the evaluated
/// arguments and returns the result for `as` (or a `Future` of it).
typedef NodeMethod = FutureOr<Object?> Function(Map<String, Object?> args);

/// The methods a node on screen exposes, from
/// [TramaSession.exposeMethods].
final class ExposedMethods {
  ExposedMethods._(this._session, this.nodeId, this.methods);

  final TramaSession _session;

  /// The id of the node.
  final String nodeId;

  /// The methods by name; replace them when the node rebuilds.
  Map<String, NodeMethod> methods;

  /// Stops exposing the methods: the node left the screen.
  void remove() {
    final list = _session._exposed[nodeId];
    if (list == null) return;
    list.remove(this);
    if (list.isEmpty) _session._exposed.remove(nodeId);
  }
}
