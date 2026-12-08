import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'component.dart';
import 'devtools/agent.dart';
import 'devtools/guard.dart';
import 'frame.dart';
import 'watch.dart';

/// Builds the widget shown in place of a component of unknown [type]: a
/// node whose `type` the registry does not have and that has no
/// `fallback`. By default, a short red note in debug and an empty box in
/// release.
typedef UnknownBuilder = Widget Function(BuildContext context, String type);

/// Builds a widget from an [error]: the placeholder of a node whose builder
/// threw, or (in `TramaScreen.errorBuilder`) of a screen that could not be
/// loaded or opened. By default, a short red note in debug and an empty box
/// in release.
typedef ErrorBuilder = Widget Function(BuildContext context, Object error);

/// The owner of one open screen: its [TramaSession] (state, actions,
/// handlers) and its life cycle.
///
/// `TramaScreen` creates and disposes one for you, and hands it to the
/// page through `TramaScreen.onController`. Create one yourself only when
/// the page already has the document (or loads it on its own), then show
/// it with `TramaView`:
///
/// ```dart
/// late final controller = TramaScope.of(context).controller(
///   document,
///   params: {'accountId': '42'},
/// );
///
/// @override
/// Widget build(BuildContext context) => Column(children: [
///   Expanded(child: TramaView(controller: controller)),
///   FilledButton(
///     onPressed: () => controller.dispatch('refresh'),
///     child: const Text('Refresh'),
///   ),
/// ]);
///
/// @override
/// void dispose() {
///   controller.dispose();
///   super.dispose();
/// }
/// ```
///
/// From the app you can [read], [write] and [watch] the state, change the
/// `env` ([setEnv]), fire a document handler ([dispatch]), run a named
/// action ([run]), call a method of a node ([call]), hear what the screen
/// emits ([events]), swap the document ([replace]), [validate] it and load
/// the failed `defer` parts again ([retryDeferred]). Prefer
/// `TramaFlutter.controller`, which wires the registry, `defer`, `onError`,
/// `onEvent`, `env` and placeholders of the root; this constructor is for
/// tests and for apps without a `TramaFlutter`.
///
/// Timing: the session starts (`on.init` runs) right after the first frame
/// in which a `TramaView` shows the controller, never inside `build`, so
/// `on.init` may `push` a route, `emit` an event or run an action of the
/// app that shows a `SnackBar`. `onError` and `onEvent` are never called
/// while Flutter builds the tree: what is reported during a build is
/// delivered right after that frame.
class TramaController extends ChangeNotifier {
  /// Opens [document] with [env] and [params]. Throws [ArgumentError] when a
  /// required parameter is missing or the type of one does not match.
  ///
  /// [onError] receives every error of the screen (`debugPrint` when
  /// `null`), [onEvent] every `emit` (as [events] does), and [defer]
  /// answers the `defer` nodes. With [shared], the keys the document lists
  /// in `shared` live there, together with the other screens that share
  /// it. [unknownBuilder] and [errorBuilder] replace the placeholders of
  /// unknown components and of nodes that failed to build.
  factory TramaController({
    required TramaDocument document,
    required RegistrySnapshot<ComponentBuilder> registry,
    Map<String, Object?> env = const {},
    Map<String, Object?> params = const {},
    void Function(TramaError error)? onError,
    void Function(TramaEvent event)? onEvent,
    DeferResolver? defer,
    UnknownBuilder? unknownBuilder,
    ErrorBuilder? errorBuilder,
    TramaSharedState? shared,
  }) {
    final events = StreamController<TramaEvent>.broadcast(sync: true);
    final agent = tramaDevToolsEnabled ? TramaDevToolsAgent.ensure() : null;
    final clock = agent == null ? null : (Stopwatch()..start());
    final controller = TramaController._(
      TramaSession(
        document: document,
        env: env,
        params: params,
        functions: registry.functions,
        actions: registry.actions,
        defer: defer,
        onError: _outsideBuild(onError ?? _defaultOnError),
        onEvent: _outsideBuild((event) {
          onEvent?.call(event);
          if (!events.isClosed) events.add(event);
        }),
        extensions: registry.extensions,
        shared: shared,
      ),
      registry: registry,
      unknownBuilder: unknownBuilder ?? _defaultUnknown,
      errorBuilder: errorBuilder ?? _defaultError,
      events: events,
    );
    agent?.opened(
      controller,
      session: controller._session,
      redactor: registry.redactor,
      sessionTime: clock!.elapsed,
      validate: () => _redacted(registry, controller.document),
    );
    return controller;
  }

  TramaController._(
    this._session, {
    required this.registry,
    required this.unknownBuilder,
    required this.errorBuilder,
    StreamController<TramaEvent>? events,
    TramaController? parent,
  }) : _events = events,
       _parent = parent;

  /// The frozen registry the screen runs with, as
  /// `(TramaWidgets()..use(coreWidgets)).freeze()`.
  final RegistrySnapshot<ComponentBuilder> registry;

  /// Builds the placeholder of an unknown component.
  final UnknownBuilder unknownBuilder;

  /// Builds the placeholder of a node that failed to build.
  final ErrorBuilder errorBuilder;
  final TramaSession _session;
  final StreamController<TramaEvent>? _events;
  final Map<String, PathWatch> _watches = {};
  final TramaController? _parent;
  final ValueNotifier<int> _deferRetries = ValueNotifier(0);
  BuildContext? _buildContext;
  TramaNavigator? _navigator;
  bool _started = false;
  bool _startPending = false;
  bool _disposed = false;

  /// The navigator of the screen: the one given to the `TramaView` that
  /// shows this controller (by default a `FlutterNavigator` over its
  /// route) or, for the child of a `defer`, the one of the parent screen.
  /// `null` before the screen is shown.
  TramaNavigator? get navigator => _navigator ?? _parent?.navigator;

  ActionContext get _context {
    final context = _buildContext;
    if (context == null) return ActionContext(navigator: navigator);
    return FlutterActionContext(
      context,
      navigator: navigator,
      screenContext: context,
      controller: this,
    );
  }

  /// The document of the screen.
  TramaDocument get document => _session.document;

  /// Id of the document in errors: its `id` or, for the child of a `defer`
  /// without an id, the `source`.
  String? get documentId => _session.documentId;

  /// The checked parameters the screen was opened with.
  Map<String, Object?> get params => _session.params;

  /// Where the keys of the document `shared` live, or `null`.
  TramaSharedState? get shared => _session.shared;

  /// The `emit`s of the screen (its `defer` parts included), as they
  /// happen: a broadcast stream that closes with [dispose]. Like
  /// `TramaFlutter.onEvent`, an event emitted during a build arrives right
  /// after that frame.
  ///
  /// ```dart
  /// controller.events
  ///     .where((event) => event.name == 'cart.checkout')
  ///     .listen((event) => Navigator.of(context).pushNamed('/pay'));
  /// ```
  Stream<TramaEvent> get events =>
      _events?.stream ?? _parent?.events ?? const Stream.empty();

  /// An unmodifiable snapshot of the current `state` map.
  Map<String, Object?> get stateSnapshot => _session.stateSnapshot;

  /// An unmodifiable snapshot of the current `env` map.
  Map<String, Object?> get envSnapshot => _session.envSnapshot;

  /// Reads the state at [path], as `cart.items` or `items[0].name`.
  ///
  /// ```dart
  /// final total = controller.read('cart.total') as num?;
  /// ```
  Object? read(String path) => _session.read(path);

  /// Writes [value] to the state at [path], through the state middlewares;
  /// the nodes that read it rebuild. `env` and `params` are read-only.
  ///
  /// ```dart
  /// controller.write('filters.onlyOpen', true);
  /// ```
  void write(String path, Object? value) => _session.write(path, value);

  /// The value at [path] (as in [read]) as a `ValueListenable` that
  /// notifies when it changes, to show state of the screen in the page
  /// without polling:
  ///
  /// ```dart
  /// ValueListenableBuilder(
  ///   valueListenable: controller.watch('cart.total'),
  ///   builder: (context, total, _) => Text('Total: $total'),
  /// )
  /// ```
  ///
  /// The same [path] gives the same instance, so calling it in `build` is
  /// fine. It listens to the state only while it has listeners, and stops
  /// with [dispose].
  ValueListenable<Object?> watch(String path) => _watches.putIfAbsent(
    path,
    () => PathWatch(
      () => _session.read(path),
      (onChange) => _session.listen(path, onChange),
    ),
  );

  /// Sets the `env` field [key]; the nodes that read it, in this screen and
  /// in its `defer` children, rebuild.
  ///
  /// `env` is what the app tells every screen (user, locale, theme, feature
  /// flags). Screens read it (`env.user.name`) but never write it.
  ///
  /// ```dart
  /// controller.setEnv('user', {'name': 'Grace'});
  /// ```
  void setEnv(String key, Object? value) => _session.setEnv(key, value);

  /// Runs the named action of the document (its `actions` map, a
  /// `NamedAction` in the DSL) and returns the value of its `return`.
  ///
  /// [args] become the parameters of the action.
  ///
  /// ```dart
  /// final added = await controller.run('addItem', args: {'id': 'p1'});
  /// ```
  Future<Object?> run(String action, {Map<String, Object?> args = const {}}) =>
      _session.run(action, args: args, context: _context);

  /// Runs `on.<event>` of the document with `event = data`. An event without
  /// a handler is ignored, so the app can send events the screen may or may
  /// not handle.
  ///
  /// This is how native code talks to an open screen: a refresh button in
  /// the app bar, a push notification, a value from a native picker.
  ///
  /// ```dart
  /// await controller.dispatch('balance.updated', {'value': 10});
  /// ```
  ///
  /// The screen side (DSL), in the screen class:
  ///
  /// ```dart
  /// @override
  /// Map<String, Action> get on => {
  ///   'balance.updated': balance.set(event['value']),
  /// };
  /// ```
  Future<void> dispatch(String event, [Object? data]) =>
      _session.dispatch(event, data, _context);

  /// Calls the method [method] of the node with id [target], as the step
  /// `{"do": method, "target": target}` does, and completes with what it
  /// returns: scroll the list of the screen to the top from a button of the
  /// page.
  ///
  /// ```dart
  /// await controller.call('orderList', 'animateTo', {
  ///   'offset': 0,
  ///   'duration': 300,
  /// });
  /// ```
  ///
  /// Fails with an [ActionException] when the node is not on screen
  /// (`target-unknown`) or does not expose [method] (`method-unknown`).
  Future<Object?> call(
    String target,
    String method, [
    Map<String, Object?> args = const {},
  ]) => _session.callMethod(target, method, args: args, context: _context);

  /// Checks the document against the catalog and the validators of the
  /// registry, without running it; an empty list means it is valid. Handy
  /// in tests of local screens.
  List<TramaIssue> validate() => registry.validate(document);

  /// Loads again every `defer` part of this screen whose load failed (the
  /// ones showing their `error` slot), as after the network comes back.
  /// Parts that loaded are kept.
  void retryDeferred() {
    if (!_disposed) _deferRetries.value++;
  }

  /// How many state subscriptions are active; for tests.
  @visibleForTesting
  int get subscriptionCount => _session.subscriptionCount;

  /// Whether the user may leave the screen now (`canPop` of the
  /// document), or `null` when the document does not guard its exit.
  bool? canPop() => _session.canPop();

  /// Runs `on.popRequest`; completes with whether the screen may close
  /// (`true` only when the handler ends with `return true`). `TramaView`
  /// calls it when the user presses back on a guarded screen.
  Future<bool> requestPop() => _session.requestPop(context: _context);

  /// Swaps the document; with [keepState] the state is kept, otherwise it
  /// restarts from the new document. Runs `on.init` again once started
  /// (outside the build, like the first time).
  ///
  /// Use it for hot updates of an open screen, such as a newer version
  /// downloaded in the background or a document edited live in debug. The
  /// running sequences of the old document are cancelled, and the params
  /// the screen was opened with are checked against the new document
  /// (`TramaSession.replace`): an [ArgumentError] changes nothing.
  void replace(TramaDocument document, {bool keepState = false}) {
    _session.replace(document, keepState: keepState);
    if (_started) _scheduleStart();
    notifyListeners();
  }

  void _scheduleStart() {
    if (_startPending) return;
    _startPending = true;
    runOutsideBuild(() {
      _startPending = false;
      if (_disposed) return;
      unawaited(_session.start(context: _context));
    });
  }

  @override
  void dispose() {
    if (tramaDevToolsEnabled) TramaDevToolsAgent.instance?.closed(this);
    _disposed = true;
    _buildContext = null;
    _deferRetries.dispose();
    for (final watch in _watches.values) {
      watch.stop();
    }
    _watches.clear();
    _session.dispose();
    unawaited(_events?.close());
    super.dispose();
  }

  static void Function(T value) _outsideBuild<T>(void Function(T value) sink) =>
      (value) => runOutsideBuild(() => sink(value));

  static void _defaultOnError(TramaError error) => debugPrint('$error');

  /// The issues of [document], with their messages redacted for DevTools.
  static List<TramaIssue> _redacted(
    RegistrySnapshot<ComponentBuilder> registry,
    TramaDocument document,
  ) => [
    for (final issue in registry.validate(document))
      TramaIssue(
        issue.code,
        issue.path,
        registry.redactor.text(issue.message),
        severity: issue.severity,
      ),
  ];

  static Widget _defaultUnknown(BuildContext context, String type) => kDebugMode
      ? _DebugNote('unknown component: $type')
      : const SizedBox.shrink();

  static Widget _defaultError(BuildContext context, Object error) =>
      kDebugMode ? _DebugNote('$error') : const SizedBox.shrink();
}

/// What the view and `defer` use from the controller. Not exported.
extension TramaControllerInternals on TramaController {
  /// The session of the screen.
  TramaSession get session => _session;

  /// Whether the controller belongs to a `defer` part of another screen.
  bool get isChild => _parent != null;

  /// The controller of the screen this `defer` part belongs to, or `null`.
  TramaController? get parentController => _parent;

  /// The context of the `TramaView` that shows the screen, or `null`.
  BuildContext? get screenContext => _buildContext;

  /// Notifies when [TramaController.retryDeferred] is called.
  Listenable get deferRetries => _deferRetries;

  /// [TramaController.canPop], recording what it read in [tracker].
  bool? canPopTracked(Tracker tracker) => _session.canPop(tracker: tracker);

  /// Attaches the screen to the view built under [context] and to
  /// [navigator] and, the first time, starts the session (`on.init`) right
  /// after the current frame.
  void attach(BuildContext context, {TramaNavigator? navigator}) {
    if (_disposed) return;
    _buildContext = context;
    _navigator = navigator;
    if (_started) return;
    _started = true;
    if (tramaDevToolsEnabled) {
      TramaDevToolsAgent.instance?.attached(this);
    }
    _scheduleStart();
  }

  /// Forgets [context] when its view goes away, so later actions do not
  /// run against a disposed widget.
  void detach(BuildContext context) {
    if (identical(_buildContext, context)) _buildContext = null;
  }

  /// Controller of a child document, such as the one of a `defer` coming
  /// from [source]. The child follows the `env` of this controller, uses
  /// its navigator and its session is disposed together with this one.
  TramaController createChild(
    TramaDocument document, {
    String? source,
    Map<String, Object?> params = const {},
  }) {
    final agent = tramaDevToolsEnabled ? TramaDevToolsAgent.instance : null;
    final clock = agent == null ? null : (Stopwatch()..start());
    final child = TramaController._(
      _session.child(document, source: source, params: params),
      registry: registry,
      unknownBuilder: unknownBuilder,
      errorBuilder: errorBuilder,
      parent: this,
    );
    agent?.opened(
      child,
      session: child._session,
      redactor: registry.redactor,
      sessionTime: clock!.elapsed,
      validate: () => TramaController._redacted(registry, document),
      parent: this,
    );
    return child;
  }
}

/// Carries the controller of the screen to inner widgets, such as `defer`.
class TramaControllerScope extends InheritedWidget {
  /// Exposes [controller] to [child].
  const TramaControllerScope({
    super.key,
    required this.controller,
    required super.child,
  });

  /// The controller of the enclosing screen.
  final TramaController controller;

  /// The nearest controller, or `null` outside a `TramaView`.
  static TramaController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TramaControllerScope>()
      ?.controller;

  @override
  bool updateShouldNotify(TramaControllerScope oldWidget) =>
      !identical(oldWidget.controller, controller);
}

class _DebugNote extends StatelessWidget {
  const _DebugNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    textDirection: TextDirection.ltr,
    style: const TextStyle(color: Color(0xFFB00020), fontSize: 12),
  );
}

/// The `ActionContext` of an action fired inside Flutter: the
/// `BuildContext` of whoever fired it, the one of its screen, the
/// navigator of the screen and its controller.
///
/// `TramaView` creates it for every event of a node (`tap`, `change`...)
/// and for the document handlers (`on.init`, `dispatch`, `popRequest`). An
/// action of the app reads it through `call.buildContext` (the
/// [FlutterActionCall] extension) and the navigation actions use its
/// [navigator]. You only build one yourself to run an action by hand, as in
/// a test.
final class FlutterActionContext implements ActionContext {
  /// The context of the node built under [context], inside the screen
  /// built under [screenContext], navigating with [navigator] (the
  /// `FlutterNavigator` of the screen, given by `TramaView`); [controller]
  /// is the screen.
  const FlutterActionContext(
    BuildContext context, {
    this.navigator,
    this.screenContext,
    this.controller,
  }) : _context = context;

  final BuildContext _context;

  /// The context of the node that fired the action (or of the `TramaView`,
  /// for document handlers).
  ///
  /// A sequence belongs to the screen, not to the node: it goes on after
  /// the node leaves the tree (an `if` that turned false, an item removed
  /// from a list). From then on this is the [screenContext], so an action
  /// that runs after an `await` still finds the `ScaffoldMessenger`, the
  /// theme and the navigator. Check `mounted` before using it after an
  /// `await`: it is `false` only when the whole screen is gone.
  BuildContext get buildContext {
    final screen = screenContext;
    if (_context.mounted || screen == null || !screen.mounted) return _context;
    return screen;
  }

  /// The context of the `TramaView` that shows the screen, or `null`.
  final BuildContext? screenContext;

  @override
  final TramaNavigator? navigator;

  /// The controller of the screen that fired the action, or `null`. A
  /// dialog that shows a node of the screen (`showGeneralDialog` with
  /// `child`) renders it with this controller, so it reads and writes the
  /// same state.
  final TramaController? controller;
}

/// Gives an action of the app the `BuildContext` of whoever fired it.
///
/// Use it for anything that needs the widget tree: a `SnackBar`, a dialog,
/// a theme, a `Provider`. It is `null` when the action runs outside
/// Flutter (a `TramaSession` on a server, a unit test with
/// `ActionContext.none`), so always handle that case:
///
/// ```dart
/// final class ShowToastHandler extends TramaActionHandler<ShowToast> {
///   const ShowToastHandler();
///
///   @override
///   Object? handle(ShowToast action, ActionCall call) {
///     final context = call.buildContext;
///     if (context != null && context.mounted) {
///       ScaffoldMessenger.of(context).showSnackBar(
///         SnackBar(content: Text(action.message.value ?? '')),
///       );
///     }
///     return null;
///   }
/// }
///
/// registry.handler(ShowToast.fromJson, const ShowToastHandler());
/// ```
extension FlutterActionCall on ActionCall {
  /// The `BuildContext` of the node that fired the action (of its screen,
  /// once the node left the tree), or `null` outside Flutter.
  BuildContext? get buildContext => switch (context) {
    FlutterActionContext(:final buildContext) => buildContext,
    _ => null,
  };
}
