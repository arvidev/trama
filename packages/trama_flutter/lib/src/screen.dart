import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'controller.dart';
import 'dev/banner.dart';
import 'dev/hub.dart';
import 'dev/reload.dart';
import 'devtools/agent.dart';
import 'devtools/guard.dart';
import 'frame.dart';
import 'hybrid.dart';
import 'presentation.dart';
import 'scope.dart';
import 'style.dart';
import 'view.dart';

/// Renders the document of [controller], a controller you own: to embed a
/// screen whose document the page already has. To load a screen by id,
/// use `TramaScreen` (its `onController` also hands you the controller).
///
/// ```dart
/// class BalanceCard extends StatefulWidget {
///   const BalanceCard({super.key, required this.document});
///
///   final TramaDocument document;
///
///   @override
///   State<BalanceCard> createState() => _BalanceCardState();
/// }
///
/// class _BalanceCardState extends State<BalanceCard> {
///   late final controller = TramaScope.of(context).controller(widget.document);
///
///   @override
///   void dispose() {
///     controller.dispose();
///     super.dispose();
///   }
///
///   @override
///   Widget build(BuildContext context) => TramaView(controller: controller);
/// }
/// ```
///
/// Each node of the document becomes its own widget, which subscribes to
/// exactly the state paths its builder read: a `set` on `count` rebuilds
/// the texts that show `count`, not the whole screen. The session starts
/// (`on.init`) right after the first frame in which a view shows it.
///
/// The navigation actions use [navigator]. Without one, the view uses the
/// navigator `TramaFlutter.navigators` or `TramaFlutter.navigator` give for
/// the screen id, else a [FlutterNavigator] over its own route; the view of
/// a `defer` child uses the navigator of its parent screen.
///
/// The view is wrapped in a [PopScope] whose `canPop` follows the `canPop`
/// of the document (`true` when the document does not guard its exit).
/// When the user presses back (or calls `Navigator.maybePop`) while
/// `canPop` is false, the view runs `on.popRequest`; when it ends with
/// `return true`, the view closes its route. A `pop` inside
/// `on.popRequest` already closes the screen (with a value), so the route
/// is closed only once. When another [PopScope] of the app blocked the pop
/// and the document allows it, `on.popRequest` does not run.
class TramaView extends StatefulWidget {
  /// A view of [controller], navigating with [navigator] and filling the
  /// `hostSlot` nodes with [hostSlots].
  const TramaView({
    super.key,
    required this.controller,
    this.navigator,
    this.hostSlots,
  });

  /// The controller of the screen; the caller owns and disposes it. A new
  /// controller swaps the screen shown.
  final TramaController controller;

  /// The navigator of the navigation actions of this screen; when `null`,
  /// the one of `TramaFlutter.navigators` or `TramaFlutter.navigator` for
  /// the screen id, else a [FlutterNavigator] over the route of the view
  /// (or, for the child of a `defer`, the navigator of its parent screen).
  final TramaNavigator? navigator;

  /// Widgets of the page for the `hostSlot` nodes of the screen, by name:
  /// a native widget inside the trama screen, in the place the screen
  /// chose. A slot the page does not fill shows the child of the node.
  ///
  /// ```dart
  /// TramaView(
  ///   controller: controller,
  ///   hostSlots: {'promo': const PromoCarousel()},
  /// )
  /// ```
  ///
  /// The `defer` parts of the screen see the same slots. When `null`, the
  /// view of a `defer` part uses the slots of its screen and any other
  /// view fills none.
  final Map<String, Widget>? hostSlots;

  @override
  State<TramaView> createState() => _TramaViewState();
}

class _TramaViewState extends State<TramaView> with NodeViewHost<TramaView> {
  ModalRoute<Object?>? _route;
  TramaNavigator? _ownNavigator;

  @override
  TramaController get controller => widget.controller;

  TramaNavigator? get _navigator {
    final given = widget.navigator;
    if (given != null || controller.isChild) return given;
    return _ownNavigator ??=
        context.getInheritedWidgetOfExactType<TramaScope>()?.trama.navigatorFor(
          context,
          controller.documentId,
        ) ??
        FlutterNavigator._probed(context, () => _route);
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(_documentChanged);
    controller.attach(context, navigator: _navigator);
  }

  @override
  void didUpdateWidget(TramaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, controller)) {
      oldWidget.controller
        ..removeListener(_documentChanged)
        ..detach(context);
      cancelSubscription();
      _ownNavigator = null;
      controller
        ..addListener(_documentChanged)
        ..attach(context, navigator: _navigator);
    } else if (!identical(oldWidget.navigator, widget.navigator)) {
      controller.attach(context, navigator: _navigator);
    }
  }

  @override
  void dispose() {
    controller
      ..removeListener(_documentChanged)
      ..detach(context);
    super.dispose();
  }

  void _documentChanged() {
    if (mounted) setState(() {});
  }

  void _popInvoked(bool didPop, Object? result) {
    if (didPop || controller.canPop() != false) return;
    unawaited(
      controller.requestPop().then((close) {
        if (close && mounted) _closeRoute(result);
      }),
    );
  }

  void _closeRoute(Object? result) {
    final route = _route;
    final navigator = route?.navigator;
    if (route == null || navigator == null) return;
    if (route.isCurrent) {
      navigator.pop(result);
    } else if (route.isActive) {
      navigator.removeRoute(route, result);
    }
  }

  @override
  Widget build(BuildContext context) => RouteProbe(
    onRoute: (route) {
      _route = route;
      if (tramaDevToolsEnabled) {
        TramaDevToolsAgent.instance?.routed(
          controller,
          route?.settings.name,
          page: context.findAncestorWidgetOfExactType<TramaPage>() != null,
        );
      }
    },
    child: TramaControllerScope(
      controller: controller,
      child: tracked((tracker) {
        final content = singleWidget(
          expandNodes(
            controller.session,
            [controller.document.root],
            TramaSession.rootScope,
            tracker,
          ),
        );
        return PopScope<Object?>(
          canPop: controller.canPopTracked(tracker) ?? true,
          onPopInvokedWithResult: _popInvoked,
          child: content,
        );
      }),
    ),
  ).withHostSlots(widget.hostSlots, inherit: controller.isChild);
}

extension on Widget {
  Widget withHostSlots(Map<String, Widget>? slots, {required bool inherit}) {
    if (slots == null && inherit) return this;
    return HostSlotScope(slots: slots ?? const {}, child: this);
  }
}

/// A trama screen loaded by id through the repository of the nearest
/// [TramaScope]: the usual way to show a screen that comes from the server.
///
/// ```dart
/// Scaffold(
///   appBar: AppBar(title: const Text('Offers')),
///   body: TramaScreen(
///     'shop/offers',
///     params: {'category': 'coffee'},
///     env: {'user': {'name': user.name}},
///     placeholder: const Center(child: CircularProgressIndicator()),
///     errorBuilder: (context, error) => const Center(
///       child: Text('Could not load the offers'),
///     ),
///   ),
/// )
/// ```
///
/// Shows [placeholder] while the screen loads and [errorBuilder] when it
/// cannot be loaded or opened (the error also goes to
/// `TramaFlutter.onError`); without them, the `placeholder` and
/// `errorBuilder` of the [TramaFlutter]. Owns the controller: it is created
/// with [params] and [env] and disposed with the widget. A new [id] or new
/// [params] load and open the screen again; a new [env] is applied to the
/// open screen.
///
/// To talk to the screen from the page (`dispatch`, `setEnv`, `read`,
/// `write`, `run`), take its controller with [onController]:
///
/// ```dart
/// TramaController? catalog;
///
/// AppBar(actions: [
///   IconButton(
///     icon: const Icon(Icons.refresh),
///     onPressed: () => catalog?.dispatch('refresh'),
///   ),
/// ]),
/// TramaScreen(
///   'shop/catalog',
///   onController: (controller) => setState(() => catalog = controller),
/// )
/// ```
///
/// Its actions navigate with [navigator] or, without one, with the
/// navigator of `TramaFlutter.navigators` (by the namespace of the id) or
/// `TramaFlutter.navigator`, else with a [FlutterNavigator] over the route
/// of the screen: `push` opens a [TramaPage] or an app route, `pop` closes
/// the route.
///
/// There is no `onResult` callback: the value of `pop` completes the
/// `Future` of whoever pushed the route that holds the screen
/// ([TramaPage.route], [openTramaScreen] or the `as` of a `push`). Push
/// the screen as its own route to receive it.
///
/// | You want to | Use |
/// |---|---|
/// | show a screen from the server inside a page | `TramaScreen('ns/id')` |
/// | show a document built in memory (DSL, tests) | `TramaScreen.document(doc)` or `TramaScreen.json(json)` |
/// | push a screen and wait for its `pop` value | [openTramaScreen], [TramaPage.route] or [TramaPage.documentRoute] |
/// | talk to the screen from native code | [onController] |
/// | hear what the screen emits | [onEvent] |
/// | put a native widget inside the screen | [hostSlots] |
/// | share state with other screens of the page | a `TramaSharedScope` above it |
class TramaScreen extends StatefulWidget {
  /// The screen [id], as `ns/home`: the namespace (the folder on the CDN)
  /// and the name of the screen file in the screens package.
  const TramaScreen(
    String this.id, {
    super.key,
    this.params = const {},
    this.env = const {},
    this.placeholder,
    this.errorBuilder,
    this.onController,
    this.onEvent,
    this.navigator,
    this.hostSlots,
  }) : document = null,
       json = null;

  /// A screen built in memory, without the repository: for screens the app
  /// builds itself, debug overrides of screens written with the DSL, and
  /// tests.
  ///
  /// The screen is opened again (with fresh state) only when [document] is
  /// another instance, so parse it once (a top-level `final`, a
  /// `late final` field or `initState`), not in `build`. To build the
  /// screen in `build`, pass its JSON to [TramaScreen.json] instead.
  ///
  /// ```dart
  /// import 'package:trama_core/widgets.dart' as dsl;
  ///
  /// final class ThanksScreen extends dsl.Screen {
  ///   ThanksScreen() : super('local/thanks');
  ///
  ///   @override
  ///   dsl.Widget build() => const dsl.Center(child: dsl.Text('Thank you!'));
  /// }
  ///
  /// final thanks = TramaDocument.parse(ThanksScreen().toJson());
  ///
  /// TramaScreen.document(thanks)
  /// ```
  const TramaScreen.document(
    TramaDocument this.document, {
    super.key,
    this.params = const {},
    this.env = const {},
    this.placeholder,
    this.errorBuilder,
    this.onController,
    this.onEvent,
    this.navigator,
    this.hostSlots,
  }) : id = null,
       json = null;

  /// A screen from its JSON, such as `HelloScreen().toJson()` of the DSL. The
  /// screen is opened again only when the JSON changes (deep equality), so
  /// a new map with the same content, built on every `build`, keeps the
  /// open screen and its state. A JSON that is not a valid document is an
  /// error shown by [errorBuilder].
  ///
  /// ```dart
  /// TramaScreen.json(HelloScreen(name).toJson())
  /// ```
  const TramaScreen.json(
    Map<String, Object?> this.json, {
    super.key,
    this.params = const {},
    this.env = const {},
    this.placeholder,
    this.errorBuilder,
    this.onController,
    this.onEvent,
    this.navigator,
    this.hostSlots,
  }) : id = null,
       document = null;

  /// The screen id, or `null` for [TramaScreen.document] and
  /// [TramaScreen.json].
  final String? id;

  /// The document of [TramaScreen.document].
  final TramaDocument? document;

  /// The JSON of [TramaScreen.json].
  final Map<String, Object?>? json;

  /// The screen parameters, checked against the declared ones (`params`
  /// of the document, `param<T>()` in the DSL) and read as `params.<name>`.
  /// A missing required parameter or a wrong type is an error shown by
  /// [errorBuilder].
  final Map<String, Object?> params;

  /// Added to the `env` of the [TramaScope] for this screen. A new value is
  /// applied to the open screen without reloading it.
  final Map<String, Object?> env;

  /// Shown while loading; the `placeholder` of the [TramaFlutter] (an
  /// empty box by default) when `null`.
  final Widget? placeholder;

  /// Shown when the screen fails to load or open; the `errorBuilder` of
  /// the [TramaFlutter] (a short note in debug and an empty box in release
  /// by default) when `null`.
  final ErrorBuilder? errorBuilder;

  /// Receives the controller of the screen once it opens, and `null` when
  /// a new [id], [params] or document opens the screen again. It is called
  /// after the frame, never during `build`, and only while this widget is
  /// mounted, so it may call `setState`; when the widget is disposed it is
  /// not called (the page that removed it drops the controller, as with
  /// any state it held). The screen owns the controller: do not dispose
  /// it, and drop it when `null` arrives.
  final ValueChanged<TramaController?>? onController;

  /// Receives every `emit` of the screen (and of its `defer` parts), after
  /// `TramaFlutter.onEvent`: the simple way to hear one fragment of the
  /// page. For more, take the `events` stream of the controller with
  /// [onController].
  ///
  /// ```dart
  /// TramaScreen(
  ///   'cart/items',
  ///   onEvent: (event) {
  ///     if (event.name == 'cart.checkout') Navigator.of(context).pushNamed('/pay');
  ///   },
  /// )
  /// ```
  final ValueChanged<TramaEvent>? onEvent;

  /// Widgets of the page for the `hostSlot` nodes of the screen, by name;
  /// see `TramaView.hostSlots`.
  final Map<String, Widget>? hostSlots;

  /// The navigator of the navigation actions of this screen, the most
  /// specific choice: it wins over `TramaFlutter.navigators` and
  /// `TramaFlutter.navigator`. A [FlutterNavigator] over the route of the
  /// screen when nothing else is given.
  final TramaNavigator? navigator;

  @override
  State<TramaScreen> createState() => _TramaScreenState();
}

class _TramaScreenState extends State<TramaScreen> {
  late final FlutterNavigator _flutterNavigator = FlutterNavigator._probed(
    context,
    () => _route,
  );
  TramaNavigator? _appNavigator;
  ModalRoute<Object?>? _route;
  TramaFlutter? _trama;
  TramaSharedState? _shared;
  TramaController? _controller;
  StreamSubscription<TramaEvent>? _events;
  StreamSubscription<DevChange>? _dev;
  Object? _error;
  String? _hash;
  int _generation = 0;

  /// The root `env` the open screen got last, to apply only what changes.
  Map<String, Object?> _rootEnv = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final trama = TramaScope.of(context);
    final shared = TramaSharedScope.maybeOf(context);
    if (!identical(trama, _trama) || !identical(shared, _shared)) {
      if (!identical(trama.envListenable, _trama?.envListenable)) {
        _trama?.envListenable?.removeListener(_rootEnvChanged);
        trama.envListenable?.addListener(_rootEnvChanged);
      }
      _trama = trama;
      _shared = shared;
      if (kDebugMode) _listenToDev();
      _reload();
    }
  }

  /// Under `trama dev`: reloads the screen when the server says it
  /// changed.
  void _listenToDev() {
    final hub = DevHub.instance;
    if (!hub.active) return;
    hub.track(_trama?.repository);
    _dev ??= hub.changes.listen((change) {
      final id = widget.id;
      if (id != null && change.affects(id)) unawaited(_devReload(id));
    });
  }

  Future<void> _devReload(String id) async {
    final generation = _generation;
    final repository = _trama?.repository;
    if (repository == null || !ScreenId.isValid(id)) return;
    final LoadedScreen loaded;
    try {
      loaded = await repository.load(ScreenId.parse(id));
    } catch (error, stackTrace) {
      // An open screen stays as it is; a failed one shows the new error.
      if (generation != _generation || !mounted || _controller != null) return;
      setState(() => _fail(error, stackTrace));
      return;
    }
    if (generation != _generation || !mounted || loaded.hash == _hash) return;
    _hash = loaded.hash;
    final controller = _controller;
    if (controller != null &&
        replaceKeepingState(controller, loaded.document)) {
      return;
    }
    // Not compatible (or not open yet): open it as a new screen.
    setState(() {
      _generation++;
      _close();
      _error = null;
      _open(loaded.document);
    });
  }

  @override
  void didUpdateWidget(TramaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        !identical(oldWidget.document, widget.document) ||
        !tramaEquals(oldWidget.json, widget.json) ||
        !tramaEquals(oldWidget.params, widget.params)) {
      _reload();
    } else if (!tramaEquals(oldWidget.env, widget.env)) {
      final controller = _controller;
      if (controller != null) {
        final base = _trama!.env;
        for (final key in {...oldWidget.env.keys, ...widget.env.keys}) {
          final value = widget.env.containsKey(key)
              ? widget.env[key]
              : base[key];
          controller.setEnv(key, value);
        }
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    _trama?.envListenable?.removeListener(_rootEnvChanged);
    unawaited(_dev?.cancel());
    _close();
    super.dispose();
  }

  /// The root `env` changed (`TramaFlutter.envListenable`): the open screen
  /// gets the keys that changed, except those it sets itself, and the
  /// nodes that read them rebuild. Nothing loads again.
  void _rootEnvChanged() {
    final controller = _controller;
    final next = _trama?.env ?? const <String, Object?>{};
    if (controller != null) {
      for (final key in {..._rootEnv.keys, ...next.keys}) {
        if (widget.env.containsKey(key)) continue;
        if (!tramaEquals(_rootEnv[key], next[key])) {
          controller.setEnv(key, next[key]);
        }
      }
    }
    _rootEnv = next;
  }

  void _close() {
    final controller = _controller;
    if (controller == null) return;
    _controller = null;
    unawaited(_events?.cancel());
    _events = null;
    _announce(null);
    controller.dispose();
  }

  /// Hands [controller] to `onController` after the frame, while this
  /// screen is still mounted: once it is disposed the page around it may
  /// be gone too, so the `setState` of the documented pattern stays safe.
  void _announce(TramaController? controller) {
    final listener = widget.onController;
    if (listener == null) return;
    runOutsideBuild(() {
      if (mounted) listener(controller);
    });
  }

  void _reload() {
    final generation = ++_generation;
    _close();
    _error = null;
    _hash = null;
    final document = widget.document;
    final json = widget.json;
    if (document != null) {
      _open(document);
    } else if (json != null) {
      try {
        _open(TramaDocument.parse(json));
      } catch (error, stackTrace) {
        _fail(error, stackTrace);
      }
    } else {
      unawaited(_load(generation));
    }
  }

  Future<void> _load(int generation) async {
    final trama = _trama!;
    final id = widget.id!;
    try {
      final repository = trama.repository;
      if (repository == null) {
        throw TramaError(
          kind: ErrorKind.load,
          message:
              'TramaScreen("$id") needs a repository; give TramaFlutter a '
              'remote source or a TramaRepository',
          documentId: id,
        );
      }
      if (!ScreenId.isValid(id)) {
        throw TramaError(
          kind: ErrorKind.load,
          message: '"$id" is not a screen id, such as "ns/home"',
          documentId: id,
        );
      }
      final loaded = await repository.load(ScreenId.parse(id));
      if (generation != _generation || !mounted) return;
      _hash = loaded.hash;
      setState(() => _open(loaded.document));
    } catch (error, stackTrace) {
      if (generation != _generation || !mounted) return;
      setState(() => _fail(error, stackTrace));
    }
  }

  void _open(TramaDocument document) {
    try {
      _rootEnv = _trama!.env;
      final controller = _trama!.controller(
        document,
        params: widget.params,
        env: widget.env,
        shared: _shared,
      );
      _controller = controller;
      _events = controller.events.listen(
        (event) => widget.onEvent?.call(event),
      );
      _appNavigator = _trama!.navigatorFor(context, document.id ?? widget.id);
      _announce(controller);
    } catch (error, stackTrace) {
      _fail(error, stackTrace);
    }
  }

  void _fail(Object error, StackTrace stackTrace) {
    _error = error;
    _trama!.report(
      error is TramaError
          ? error
          : TramaError(
              kind: ErrorKind.load,
              message: 'could not open the screen: $error',
              documentId:
                  widget.id ??
                  widget.document?.id ??
                  (widget.json?['id'] is String
                      ? widget.json!['id']! as String
                      : null),
              cause: error,
              stackTrace: stackTrace,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _body(context);
    final id = widget.id;
    return RouteProbe(
      onRoute: (route) => _route = route,
      child: kDebugMode && id != null && DevHub.instance.active
          ? DevBanner(namespace: id.split('/').first, child: body)
          : body,
    );
  }

  Widget _body(BuildContext context) {
    final controller = _controller;
    if (controller != null) {
      return TramaView(
        key: ObjectKey(controller),
        controller: controller,
        navigator: widget.navigator ?? _appNavigator ?? _flutterNavigator,
        hostSlots: widget.hostSlots,
      );
    }
    final trama = _trama!;
    final error = _error;
    if (error != null) {
      final builder = widget.errorBuilder ?? trama.errorBuilder;
      return builder?.call(context, error) ?? _defaultError(context, error);
    }
    return widget.placeholder ?? trama.placeholder ?? const SizedBox.shrink();
  }

  static Widget _defaultError(BuildContext context, Object error) => kDebugMode
      ? Center(
          child: Text(
            error is TramaError ? error.message : '$error',
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: Color(0xFFB00020), fontSize: 12),
          ),
        )
      : const SizedBox.shrink();
}

/// A page with a trama screen, loaded through the nearest [TramaScope]:
/// the screen [id] from the repository or, with [TramaPage.document], a
/// document built in memory. Push it with [TramaPage.route],
/// [TramaPage.documentRoute] or [openTramaScreen]; the `Future` of the
/// push completes with the value of the screen `pop`.
///
/// It is also what `push` with `screen` pushes, so a trama screen opened
/// from another one and a trama screen opened from native code are the
/// same kind of route. `TramaFlutter.pageRoute` decides the route around it
/// (transition, `Scaffold`).
///
/// ```dart
/// final result = await Navigator.of(context).push(
///   TramaPage.route(
///     'shop/product',
///     params: {'id': 'p1'},
///     trama: TramaScope.of(context),
///   ),
/// );
/// ```
class TramaPage extends StatelessWidget {
  /// The page of the screen [id] opened with [params].
  const TramaPage(
    String this.id, {
    super.key,
    this.params = const {},
    this.env = const {},
    this.placeholder,
    this.errorBuilder,
  }) : document = null;

  /// The page of a [document] built in memory (a local screen written with
  /// the DSL), opened with [params]. Parse the document once, as for
  /// [TramaScreen.document].
  const TramaPage.document(
    TramaDocument this.document, {
    super.key,
    this.params = const {},
    this.env = const {},
    this.placeholder,
    this.errorBuilder,
  }) : id = null;

  /// The screen id, as `ns/detail`, or `null` for [TramaPage.document].
  final String? id;

  /// The document of [TramaPage.document].
  final TramaDocument? document;

  /// The screen parameters, checked against the declared ones.
  final Map<String, Object?> params;

  /// Added to the `env` of the [TramaScope] for this screen, as
  /// `TramaScreen.env`. A screen opened by another screen gets the `env`
  /// of the one that opened it here.
  final Map<String, Object?> env;

  /// Shown while the screen loads; the `placeholder` of the [TramaFlutter]
  /// when `null`.
  final Widget? placeholder;

  /// Shown when the screen cannot be loaded or opened; the `errorBuilder`
  /// of the [TramaFlutter] when `null`.
  final ErrorBuilder? errorBuilder;

  /// A route with the page of [id]. [settings] defaults to the name [id]
  /// with [params] as arguments. With [trama], its `pageRoute` builds the
  /// route; otherwise it is a plain [PageRouteBuilder] without transition.
  /// [placeholder] and [errorBuilder] go to the page.
  ///
  /// [openTramaScreen] passes the [trama] of the nearest [TramaScope] for
  /// you; pass it yourself to get the same transitions here:
  ///
  /// ```dart
  /// Navigator.of(context).push(
  ///   TramaPage.route('shop/cart', trama: TramaScope.of(context)),
  /// );
  /// ```
  static Route<Object?> route(
    String id, {
    Map<String, Object?> params = const {},
    Map<String, Object?> env = const {},
    RouteSettings? settings,
    TramaFlutter? trama,
    Widget? placeholder,
    ErrorBuilder? errorBuilder,
  }) => _route(
    TramaPage(
      id,
      params: params,
      env: env,
      placeholder: placeholder,
      errorBuilder: errorBuilder,
    ),
    settings ?? RouteSettings(name: id, arguments: params),
    trama,
  );

  /// A route with the page of [document], like [route]. [settings]
  /// defaults to the `id` of the document with [params] as arguments.
  ///
  /// ```dart
  /// final answer = await Navigator.of(context).push(
  ///   TramaPage.documentRoute(confirm, trama: TramaScope.of(context)),
  /// );
  /// ```
  static Route<Object?> documentRoute(
    TramaDocument document, {
    Map<String, Object?> params = const {},
    RouteSettings? settings,
    TramaFlutter? trama,
    Widget? placeholder,
    ErrorBuilder? errorBuilder,
  }) => _route(
    TramaPage.document(
      document,
      params: params,
      placeholder: placeholder,
      errorBuilder: errorBuilder,
    ),
    settings ?? RouteSettings(name: document.id, arguments: params),
    trama,
  );

  static Route<Object?> _route(
    TramaPage page,
    RouteSettings settings,
    TramaFlutter? trama,
  ) {
    if (trama != null) return trama.pageRouteOf(page, settings);
    return PageRouteBuilder<Object?>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, animation, secondary) => page,
    );
  }

  @override
  Widget build(BuildContext context) {
    final document = this.document;
    if (document != null) {
      return TramaScreen.document(
        document,
        params: params,
        env: env,
        placeholder: placeholder,
        errorBuilder: errorBuilder,
      );
    }
    return TramaScreen(
      id!,
      params: params,
      env: env,
      placeholder: placeholder,
      errorBuilder: errorBuilder,
    );
  }
}

/// Pushes the trama screen [id] over the route of [context] and completes
/// with the value of its `pop` (`null` when the user goes back).
///
/// The way native code opens a trama screen and gets an answer: the route
/// is built by `TramaFlutter.pageRoute` of the nearest [TramaScope], and
/// the page shows [placeholder] while loading and [errorBuilder] on
/// failure (the defaults of the [TramaFlutter] when `null`).
///
/// ```dart
/// FilledButton(
///   onPressed: () async {
///     final result = await openTramaScreen(
///       context,
///       'journey/offer',
///       params: {'name': 'Ada'},
///     );
///     if (!context.mounted) return;
///     ScaffoldMessenger.of(context).showSnackBar(
///       SnackBar(content: Text('The offer returned $result')),
///     );
///   },
///   child: const Text('See the offer'),
/// )
/// ```
///
/// The value is the JSON the screen passed to `pop` (maps, lists,
/// strings, numbers, booleans or `null`).
Future<Object?> openTramaScreen(
  BuildContext context,
  String id, {
  Map<String, Object?> params = const {},
  Widget? placeholder,
  ErrorBuilder? errorBuilder,
}) => Navigator.of(context).push<Object?>(
  TramaPage.route(
    id,
    params: params,
    trama: context.getInheritedWidgetOfExactType<TramaScope>()?.trama,
    placeholder: placeholder,
    errorBuilder: errorBuilder,
  ),
);

/// Shows the trama screen [id] with the presenter registered for [type]
/// (`generalDialog`, `dialog`, `modalBottomSheet` or one of your design
/// system) and completes with the value of its `pop` (`null` when it is
/// dismissed).
///
/// The way native code opens a trama screen as a dialog or sheet, the same
/// way a trama screen does it with `showGeneralDialog` and the `show*`
/// actions: the presenters of the registry of the nearest [TramaScope]
/// show it, so it looks the same from both sides. [options] are the
/// options of the presenter as JSON values (`barrierDismissible: true`,
/// `barrierColor: '#80000000'`, durations in milliseconds); the
/// `showTrama*` functions build them from Flutter types.
///
/// A `pop` inside the screen closes the dialog. The screen sees the
/// `TramaSharedScope` of [context].
///
/// ```dart
/// final picked = await presentTramaScreen(
///   context,
///   'cupertinoSheet',
///   'address/picker',
///   params: {'zip': '01000-000'},
/// );
/// ```
///
/// Throws a [FlutterError] when there is no presenter for [type].
Future<Object?> presentTramaScreen(
  BuildContext context,
  String type,
  String id, {
  Map<String, Object?> params = const {},
  Map<String, Object?> options = const {},
}) {
  final trama = TramaScope.of(context);
  final presenter = trama.registry.presenters[type];
  if (presenter is! TramaPresenter) {
    throw FlutterError(
      presenter == null
          ? 'No presenter for "$type". Register one with '
                'registry.presenter(\'$type\', ...) or use a component module '
                'that brings it.'
          : 'The presenter of "$type" is not a TramaPresenter.',
    );
  }
  ModalRoute<Object?>? shown;
  return presenter(
    context,
    TramaPresentation(
      type: type,
      content: _PresentedRoute(
        route: () => shown,
        child: RouteProbe(
          onRoute: (route) => shown = route,
          child: capturePageScopes(context, TramaPage(id, params: params)),
        ),
      ),
      options: options,
      settings: RouteSettings(name: id, arguments: params),
    ),
  );
}

/// Shows the trama screen [id] in a `showGeneralDialog` of Flutter (the
/// `generalDialog` presenter of `coreWidgets`) and completes with the value
/// of its `pop`, or `null` when the barrier dismisses it.
///
/// The same dialog a trama screen opens with `showGeneralDialog`, from
/// native code:
///
/// ```dart
/// final confirmed = await showTramaGeneralDialog(
///   context,
///   'orders/confirm_cancel',
///   params: {'orderId': order.id},
///   barrierDismissible: true,
/// );
/// if (confirmed == true) await orders.cancel(order.id);
/// ```
Future<Object?> showTramaGeneralDialog(
  BuildContext context,
  String id, {
  Map<String, Object?> params = const {},
  bool barrierDismissible = false,
  String? barrierLabel,
  Color? barrierColor,
  Duration? transitionDuration,
}) => presentTramaScreen(
  context,
  'generalDialog',
  id,
  params: params,
  options: {
    'barrierDismissible': barrierDismissible,
    'barrierLabel': ?barrierLabel,
    if (barrierColor != null) 'barrierColor': TramaStyle.hex(barrierColor),
    if (transitionDuration != null)
      'transitionDuration': transitionDuration.inMilliseconds,
  },
);

/// The routes of a [TramaFlutter] for the `onGenerateRoute` of the app.
extension TramaFlutterRoutes on TramaFlutter {
  /// For the `onGenerateRoute` of the app: a route name that is a screen
  /// id (`shop/order`) becomes the [TramaPage.route] of that screen, with
  /// the `arguments` (a map) as its params; a name of [pages] becomes that
  /// page inside [pageRoute]. Any other name gives `null`, so the app
  /// handles it.
  ///
  /// ```dart
  /// MaterialApp(
  ///   onGenerateRoute: (settings) =>
  ///       trama.onGenerateRoute(settings) ?? appRoutes(settings),
  /// )
  /// ```
  Route<Object?>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    if (name == null) return null;
    final page = pages[name];
    if (page != null) {
      return pageRouteOf(
        Builder(builder: (context) => page(context, settings.arguments)),
        settings,
      );
    }
    if (!ScreenId.isValid(name)) return null;
    final arguments = settings.arguments;
    return TramaPage.route(
      name,
      params: {
        if (arguments is Map)
          for (final MapEntry(:key, :value) in arguments.entries) '$key': value,
      },
      settings: settings,
      trama: this,
    );
  }
}

/// The [TramaNavigator] of one trama screen, over the [Navigator] of its
/// route: how `push`, `pop` and the other navigation actions become
/// Flutter navigation, both ways between trama screens and Flutter routes.
///
/// `TramaScreen` creates one per screen, and a `TramaView` without a
/// navigator creates one over its own route; actions get it through
/// `FlutterActionContext.navigator`. Each method calls the method of the
/// same name of the `Navigator` of the node that fired:
///
/// - a `screen` target pushes a [TramaPage] (`RouteSettings.name` is the
///   screen id);
/// - a `route` target asks `TramaFlutter.onRoute`, then
///   `TramaFlutter.pages` (inside `TramaFlutter.pageRoute`), then falls
///   back to `pushNamed` and its siblings, for a name that
///   `TramaFlutter.allowNamedRoute` allows;
/// - `pop` closes the route of the node that fired: the screen, or the
///   dialog when the node is inside one. Unlike `Navigator.pop`, which
///   closes the top route, a slow sequence that ends after a dialog opened
///   closes its own screen, not the dialog;
/// - `popUntil` stops at the first route when no route matches and fails
///   with the name it looked for (Flutter would close every route);
/// - `present` hands the content to the presenter registered for its type
///   (`registry.presenter`), and closes the dialog when the sequence that
///   opened it is cancelled.
///
/// Once the screen leaves the tree, every call fails with an
/// [ActionException]: there is no global navigator to fall back to.
///
/// You create one only to hand a [TramaView] the navigator of another
/// place in the tree:
///
/// ```dart
/// TramaView(controller: controller, navigator: FlutterNavigator(context))
/// ```
///
/// `NavigationMiddleware`s of the registry see every request before it
/// gets here (guards, deep link rewrites, screen analytics).
final class FlutterNavigator extends TramaNavigator {
  /// The navigator of the screen built under [context]; use the context of
  /// the widget that holds the screen, inside the route it lives in.
  FlutterNavigator(this.context) : _routeOf = null;

  FlutterNavigator._probed(this.context, this._routeOf);

  /// The context of the screen; [pop] closes the route of this context
  /// when the node that fired is not in a route of its own.
  final BuildContext context;

  final ModalRoute<Object?>? Function()? _routeOf;

  /// The context of the node that fired, while mounted; else the context
  /// of the screen.
  BuildContext _origin(String action, ActionContext from) {
    if (from
        case FlutterActionContext(
          :final buildContext,
        )
        when buildContext.mounted) {
      return buildContext;
    }
    if (!context.mounted) {
      throw ActionException('the screen left the tree; "$action" did not run');
    }
    return context;
  }

  NavigatorState _navigator(String action, ActionContext from) =>
      Navigator.of(_origin(action, from));

  /// The route of the node that fired: the dialog that shows it, when it
  /// is inside one, else the route of the screen.
  ModalRoute<Object?>? _routeFor(String action, ActionContext from) {
    final origin = _origin(action, from);
    final presented = origin
        .getInheritedWidgetOfExactType<_PresentedRoute>()
        ?.route();
    if (presented != null) return presented;
    return _routeOf?.call() ?? ModalRoute.of(context);
  }

  TramaFlutter? get _trama =>
      context.getInheritedWidgetOfExactType<TramaScope>()?.trama;

  /// The route of [target], or `null` when it is a route the app resolves
  /// by name (`pushNamed`).
  /// What a screen opened from [from] adds to the root `env`: the `env`
  /// of the screen that fired, without the keys that only repeat the root
  /// (so later changes of the root still reach the new screen).
  Map<String, Object?> _openerEnv(String action, ActionContext from) {
    final controller = switch (from) {
      FlutterActionContext(:final controller?) => controller,
      _ => _origin(
        action,
        from,
      ).getInheritedWidgetOfExactType<TramaControllerScope>()?.controller,
    };
    if (controller == null) return const {};
    final root = _trama?.env ?? const <String, Object?>{};
    return {
      for (final MapEntry(:key, :value) in controller.envSnapshot.entries)
        if (!root.containsKey(key) || !tramaEquals(root[key], value))
          key: value,
    };
  }

  Route<Object?>? _build(
    NavigationTarget target,
    String action, [
    ActionContext from = ActionContext.none,
  ]) {
    final trama = _trama;
    switch (target) {
      case ScreenTarget(:final id, :final params):
        return TramaPage.route(
          id.value,
          params: params,
          env: _openerEnv(action, from),
          trama: trama,
        );
      case RouteTarget(:final name, :final arguments):
        final settings = RouteSettings(name: name, arguments: arguments);
        final custom = trama?.onRoute?.call(settings);
        if (custom != null) return custom;
        final page = trama?.pages[name];
        if (page == null) {
          // The caller falls back to `pushNamed` and its siblings.
          final allow = trama?.allowNamedRoute;
          if (allow != null && !allow(name)) {
            throw ActionException(
              '"$action" cannot open the route "$name": '
              'TramaFlutter.allowNamedRoute refuses it',
            );
          }
          return null;
        }
        final content = Builder(
          builder: (context) => page(context, arguments),
        );
        return trama!.pageRouteOf(content, settings);
      case NodeTarget():
        throw ActionException(
          '"$action" opens a screen or a route; a node opens in a dialog or '
          'a sheet (showGeneralDialog)',
        );
    }
  }

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) {
    final navigator = _navigator('push', context);
    final route = _build(target, 'push', context);
    if (route != null) return navigator.push<Object?>(route);
    return navigator.pushNamed<Object?>(
      target.name!,
      arguments: (target as RouteTarget).arguments,
    );
  }

  @override
  Future<Object?> pushReplacement(
    NavigationTarget target, {
    Object? result,
    ActionContext context = ActionContext.none,
  }) {
    final navigator = _navigator('pushReplacement', context);
    final route = _build(target, 'pushReplacement', context);
    if (route != null) {
      return navigator.pushReplacement<Object?, Object?>(route, result: result);
    }
    return navigator.pushReplacementNamed<Object?, Object?>(
      target.name!,
      result: result,
      arguments: (target as RouteTarget).arguments,
    );
  }

  @override
  Future<Object?> pushAndRemoveUntil(
    NavigationTarget target,
    RouteMatch until, {
    ActionContext context = ActionContext.none,
  }) {
    final navigator = _navigator('pushAndRemoveUntil', context);
    bool keep(Route<Object?> route) =>
        until.matches(route.settings.name, first: route.isFirst);
    final route = _build(target, 'pushAndRemoveUntil', context);
    if (route != null) {
      return navigator.pushAndRemoveUntil<Object?>(route, keep);
    }
    return navigator.pushNamedAndRemoveUntil<Object?>(
      target.name!,
      keep,
      arguments: (target as RouteTarget).arguments,
    );
  }

  @override
  Future<Object?> popAndPush(
    NavigationTarget target, {
    Object? result,
    ActionContext context = ActionContext.none,
  }) {
    final navigator = _navigator('popAndPush', context);
    final route = _build(target, 'popAndPush', context);
    if (route == null) {
      return navigator.popAndPushNamed<Object?, Object?>(
        target.name!,
        result: result,
        arguments: (target as RouteTarget).arguments,
      );
    }
    navigator.pop(result);
    return navigator.push<Object?>(route);
  }

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) {
    final route = _routeFor('pop', context);
    if (route == null || route.isFirst) {
      throw ActionException(
        '"pop" needs a screen pushed over another route; this one is the '
        'first route of its navigator',
      );
    }
    _close(route, result);
  }

  static void _close(Route<Object?> route, Object? result) {
    final navigator = route.navigator;
    if (navigator == null) return;
    if (route.isCurrent) {
      navigator.pop(result);
    } else if (route.isActive) {
      navigator.removeRoute(route, result);
    }
  }

  /// `Navigator.maybePop` for the route of the node that fired: `true` when
  /// the request was handled (the route closed, or a guard of it took the
  /// request), `false` when there is no route to go back to.
  @override
  Future<bool> maybePop([
    Object? result,
    ActionContext context = ActionContext.none,
  ]) async {
    final route = _routeFor('maybePop', context);
    final navigator = route?.navigator;
    if (route == null || navigator == null || !route.isActive) return false;
    if (route.isCurrent) return navigator.maybePop(result);
    switch (route.popDisposition) {
      case RoutePopDisposition.bubble:
        return false;
      case RoutePopDisposition.pop:
        navigator.removeRoute(route, result);
        return true;
      case RoutePopDisposition.doNotPop:
        route.onPopInvokedWithResult(false, result);
        return true;
    }
  }

  @override
  void popUntil(
    RouteMatch until, {
    ActionContext context = ActionContext.none,
  }) {
    final navigator = _navigator('popUntil', context);
    Route<Object?>? stopped;
    navigator.popUntil((route) {
      if (until.matches(route.settings.name, first: route.isFirst) ||
          route.isFirst) {
        stopped = route;
        return true;
      }
      return false;
    });
    final last = stopped;
    if (last != null &&
        !until.matches(last.settings.name, first: last.isFirst)) {
      throw ActionException(
        '"popUntil" found no route named "${until.name}"; it stopped at the '
        'first route',
        type: 'route-match',
      );
    }
  }

  @override
  bool canPop({ActionContext context = ActionContext.none}) =>
      _navigator('canPop', context).canPop();

  @override
  Future<Object?> present(
    Presentation presentation, {
    ActionContext context = ActionContext.none,
  }) async {
    final origin = _origin('present', context);
    final controller = switch (context) {
      FlutterActionContext(:final controller) => controller,
      _ => null,
    };
    final registry = controller?.registry ?? _trama?.registry;
    final type = presentation.type;
    final presenter = registry?.presenters[type];
    if (presenter is! TramaPresenter) {
      throw ActionException(
        presenter == null
            ? 'no presenter for "$type"; register one with '
                  'registry.presenter(\'$type\', ...)'
            : 'the presenter of "$type" is not a TramaPresenter',
      );
    }
    final content = presentation.content;
    final Widget body;
    switch (content) {
      case NodeTarget(:final node):
        if (controller == null) {
          throw ActionException(
            'a dialog with "child" needs the controller of the screen that '
            'fired the action (a FlutterActionContext with controller)',
          );
        }
        body = capturePageScopes(
          origin,
          TramaControllerScope(
            controller: controller,
            child: TramaTemplateView(
              controller: controller,
              nodes: [node.node],
              scope: node.scope,
            ),
          ),
          hostSlots: true,
        );
      case ScreenTarget(:final id, :final params):
        body = capturePageScopes(
          origin,
          TramaPage(
            id.value,
            params: params,
            env: _openerEnv('present', context),
          ),
        );
      case RouteTarget(:final name, :final arguments):
        final page = _trama?.pages[name];
        if (page == null) {
          throw ActionException(
            'the route "$name" is not in TramaFlutter.pages; a dialog or '
            'sheet shows only the pages registered there',
          );
        }
        body = Builder(builder: (context) => page(context, arguments));
    }
    ModalRoute<Object?>? shown;
    final cancellation = presentation.cancellation;
    unawaited(
      cancellation.cancelled.then((_) {
        final route = shown;
        if (route != null) _close(route, null);
      }),
    );
    final arguments = switch (content) {
      ScreenTarget(:final params) => params,
      RouteTarget(:final arguments) => arguments,
      NodeTarget() => null,
    };
    return presenter(
      origin,
      TramaPresentation(
        type: type,
        content: _PresentedRoute(
          route: () => shown,
          child: RouteProbe(
            onRoute: (route) {
              final first = shown == null;
              shown = route;
              // Cancelled before its first frame: close it once it is built.
              if (first && route != null && cancellation.isCancelled) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _close(route, null),
                );
              }
            },
            child: body,
          ),
        ),
        options: presentation.options,
        settings: RouteSettings(name: content.name, arguments: arguments),
        cancelled: cancellation.cancelled,
      ),
    );
  }
}

/// Marks the content of a dialog or sheet with its route, so a `pop` fired
/// inside it closes it.
class _PresentedRoute extends InheritedWidget {
  const _PresentedRoute({required this.route, required super.child});

  final ModalRoute<Object?>? Function() route;

  @override
  bool updateShouldNotify(_PresentedRoute oldWidget) => false;
}
