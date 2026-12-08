import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/trama.dart';

import 'component.dart';
import 'controller.dart';
import 'dev/hub.dart';
import 'devtools/agent.dart';
import 'devtools/guard.dart';
import 'frame.dart';

/// Builds the route of a trama screen page, as `TramaFlutter.pageRoute`:
/// to use `MaterialPageRoute` or `CupertinoPageRoute` transitions, or to
/// wrap every trama page in the same frame (a `Scaffold` with an app bar).
///
/// [page] is the `TramaPage` to show; [settings] carry the screen id as
/// `name` and the params as `arguments`.
///
/// ```dart
/// pageRoute: (page, settings) => MaterialPageRoute(
///   settings: settings,
///   builder: (_) => Scaffold(appBar: AppBar(), body: page),
/// ),
/// ```
typedef TramaPageRouteBuilder = Route<Object?> Function(
  Widget page,
  RouteSettings settings,
);

/// Builds the route of a navigation with `route`, as `TramaFlutter.onRoute`
/// and the `onGenerateRoute` of a `Navigator`: [settings] carry the route
/// name and the `arguments`. `null` falls back to `TramaFlutter.pages` and
/// then to `Navigator.pushNamed(name, arguments: arguments)`.
///
/// The value the native page pops (`Navigator.pop(context, value)`) goes
/// back to the screen, in the `as` of the `push`.
///
/// ```dart
/// onRoute: (settings) => switch (settings.name) {
///   '/details' => MaterialPageRoute(
///     settings: settings,
///     builder: (_) => DetailsPage(args: settings.arguments),
///   ),
///   _ => null,
/// },
/// ```
typedef TramaRouteResolver = Route<Object?>? Function(RouteSettings settings);

/// A Flutter page of the app by name, as `TramaFlutter.pages`: what a
/// trama screen opens with `route` as a page, a dialog or a sheet.
/// [arguments] are the `arguments` of the call.
///
/// ```dart
/// pages: {
///   '/payment': (context, arguments) => PaymentPage(total: arguments),
/// },
/// ```
typedef TramaPageBuilder = Widget Function(
  BuildContext context,
  Object? arguments,
);

/// Builds the [TramaNavigator] of a screen shown under [context], as
/// `TramaFlutter.navigator` and `TramaFlutter.navigators`: to navigate with
/// the router the app already uses instead of the `Navigator`.
///
/// ```dart
/// navigator: (context) => AppRouterNavigator(context),
/// ```
typedef TramaNavigatorBuilder = TramaNavigator Function(BuildContext context);

/// The composition root of trama in a Flutter app: the frozen [registry],
/// the [repository] that loads screens and what every screen shares.
///
/// Build it once in `main` and put it above the app with [TramaScope]; it
/// is immutable and there is no global. Pass a [TramaRepository], or the
/// `remote`, `bundled` and `cache` to build one:
///
/// ```dart
/// final trama = TramaFlutter(
///   registry: (TramaWidgets()..use(coreWidgets)..use(myComponents)).freeze(),
///   remote: CdnSource(client, Uri.parse('https://cdn.example.com/trama')),
///   bundled: const AssetSource('assets/trama'),
///   // Encrypted with a key kept in the platform keystore.
///   cache: StorageCache(MyDiskStorage(), key: cacheKey),
///   env: {'user': {'name': 'Ada'}, 'locale': 'en'},
///   onError: (error) => crashlytics.log('$error'),
///   onEvent: (event) => analytics.track(event.name, event.data),
///   pages: {'/profile': (context, arguments) => const ProfilePage()},
///   pageRoute: (page, settings) =>
///       MaterialPageRoute(settings: settings, builder: (_) => page),
///   placeholder: const Center(child: CircularProgressIndicator()),
///   errorBuilder: (context, error) => const RetryView(),
/// );
/// runApp(TramaScope(trama: trama, child: const MyApp()));
/// ```
///
/// Everything below it reads it with `TramaScope.of(context)`:
/// `TramaScreen`, `TramaPage`, `openTramaScreen` and the `FlutterNavigator`
/// of each screen. To open trama screens by name from Flutter code
/// (`Navigator.pushNamed(context, 'shop/order')`, deep links), hand
/// `onGenerateRoute` ([TramaFlutterRoutes]) to the app:
///
/// ```dart
/// MaterialApp(onGenerateRoute: trama.onGenerateRoute)
/// ``` Tests build one per test, so screens never share state
/// across tests.
final class TramaFlutter {
  /// Creates the root. Without [repository] and without [remote] there is
  /// no repository, and only `TramaScreen.document` works.
  ///
  /// - [registry]: the frozen [TramaWidgets].
  /// - [remote]: where the exported folders live (your CDN); `bundled`: a
  ///   copy shipped with the app (usually an `AssetSource`), the fallback
  ///   when the remote side fails or has no compatible screen; `cache`:
  ///   where manifests and files are kept between runs (`StorageCache`
  ///   over a `TramaStorage`). `capabilities` replace the ones of the
  ///   registry (to simulate an older app) and `manifestMaxAge` says how
  ///   long a remote manifest is used from memory. `pruneCache: false`
  ///   keeps every cached file (by default the repository deletes the
  ///   files no cached manifest selects any more, see
  ///   [TramaRepository.prune]). Or pass a ready [repository] instead of
  ///   all of these; passing both throws [ArgumentError], and so does
  ///   `bundled` without `remote`.
  /// - [defer] defaults to a [RepositoryDeferResolver], which reads each
  ///   `defer.source` as a screen id; pass a resolver of your own (such as
  ///   a [TramaDeferLoader]) to answer them another way.
  /// - [onError], [onEvent], [env], [onRoute], [pages], [allowNamedRoute],
  ///   [pageRoute], [navigator], [navigators], [placeholder],
  ///   [errorBuilder], [unknownBuilder] and [nodeErrorBuilder]: see the
  ///   fields.
  factory TramaFlutter({
    required RegistrySnapshot<ComponentBuilder> registry,
    TramaRepository? repository,
    TramaSource? remote,
    TramaSource? bundled,
    TramaCache? cache,
    Capabilities? capabilities,
    Duration manifestMaxAge = const Duration(minutes: 5),
    bool pruneCache = true,
    DeferResolver? defer,
    void Function(TramaError error)? onError,
    void Function(TramaEvent event)? onEvent,
    Map<String, Object?> env = const {},
    ValueListenable<Map<String, Object?>>? envListenable,
    TramaRouteResolver? onRoute,
    Map<String, TramaPageBuilder> pages = const {},
    bool Function(String name)? allowNamedRoute,
    TramaPageRouteBuilder? pageRoute,
    TramaNavigatorBuilder? navigator,
    Map<String, TramaNavigatorBuilder> navigators = const {},
    Widget? placeholder,
    ErrorBuilder? errorBuilder,
    UnknownBuilder? unknownBuilder,
    ErrorBuilder? nodeErrorBuilder,
  }) {
    if (repository != null &&
        (remote != null ||
            bundled != null ||
            cache != null ||
            capabilities != null ||
            !pruneCache)) {
      throw ArgumentError(
        'pass either a repository or '
        'remote/bundled/cache/capabilities/pruneCache, not both',
      );
    }
    if (repository == null && remote == null && bundled != null) {
      throw ArgumentError.notNull('remote');
    }
    if (tramaDevToolsEnabled) {
      TramaDevToolsAgent.ensure().addSources([?remote, ?bundled]);
    }
    final screens =
        repository ??
        (remote == null
            ? null
            : TramaRepository(
                registry: registry,
                remote: remote,
                bundled: bundled,
                cache: cache,
                capabilities: capabilities,
                manifestMaxAge: manifestMaxAge,
                pruneCache: pruneCache,
              ));
    return TramaFlutter._(
      registry: registry,
      repository: screens,
      defer:
          defer ?? (screens == null ? null : RepositoryDeferResolver(screens)),
      onError: onError,
      onEvent: onEvent,
      env: Map.unmodifiable(env),
      envListenable: envListenable,
      onRoute: onRoute,
      pages: Map.unmodifiable(pages),
      allowNamedRoute: allowNamedRoute,
      pageRoute: pageRoute,
      navigator: navigator,
      navigators: Map.unmodifiable(navigators),
      placeholder: placeholder,
      errorBuilder: errorBuilder,
      unknownBuilder: unknownBuilder,
      nodeErrorBuilder: nodeErrorBuilder,
    );
  }

  const TramaFlutter._({
    required this.registry,
    required this.repository,
    required this.defer,
    required this.onError,
    required this.onEvent,
    required Map<String, Object?> env,
    required this.envListenable,
    required this.onRoute,
    required this.pages,
    required this.allowNamedRoute,
    required this.pageRoute,
    required this.navigator,
    required this.navigators,
    required this.placeholder,
    required this.errorBuilder,
    required this.unknownBuilder,
    required this.nodeErrorBuilder,
  }) : _env = env;

  /// What the screens can use: components, functions, actions, services
  /// and extensions. Its capabilities decide which screen candidates the
  /// repository may open.
  final RegistrySnapshot<ComponentBuilder> registry;

  /// Where `TramaScreen` loads screens from, or `null`. Use it directly to
  /// preload a screen (`repository!.load(ScreenId.parse('shop/home'))`) or
  /// to force a fresh manifest (`repository!.expire()`).
  final TramaRepository? repository;

  /// How the `defer` of every screen is answered.
  final DeferResolver? defer;

  /// Receives the errors of every screen, including load failures; send
  /// them to your logs or crash reporter. `debugPrint` when `null`. They
  /// arrive redacted, as the observers get them: values of keys picked by
  /// `TramaRegistry.redactKeys` and JWT or `Bearer` values in messages are
  /// `[REDACTED]`.
  ///
  /// Never called while Flutter builds the tree: an error found during a
  /// build (an expression, an unknown component, a builder that threw)
  /// arrives right after that frame, so showing a `SnackBar` or calling
  /// `setState` here is safe.
  final void Function(TramaError error)? onError;

  /// Receives the `emit` of every screen: the way a screen tells the app
  /// something happened (an order was placed, a form was sent) without the
  /// app knowing the screen.
  ///
  /// ```dart
  /// onEvent: (event) {
  ///   if (event.name == 'order.placed') orders.refresh();
  /// },
  /// ```
  ///
  /// Like [onError], never called while Flutter builds the tree (an `emit`
  /// in `on.dispose` arrives after the frame that removed the screen).
  final void Function(TramaEvent event)? onEvent;

  /// The `env` of the app now: read-only data that screens read as
  /// `env.<key>` (user, locale, flags). The `env` given to the constructor
  /// with the value of [envListenable] over it.
  ///
  /// `TramaScreen(env:)` and `controller(env:)` add to it for one screen,
  /// a screen opened by another screen (`push`, a dialog or a sheet with a
  /// screen) starts with the `env` of the one that opened it, and
  /// `TramaController.setEnv` changes it on an open screen.
  Map<String, Object?> get env {
    final live = envListenable?.value;
    return live == null || live.isEmpty
        ? _env
        : Map.unmodifiable({..._env, ...live});
  }

  final Map<String, Object?> _env;

  /// The part of [env] that changes while the app runs, such as the user
  /// that signs in after the first screen opened. When its value changes,
  /// every open `TramaScreen` (and so `TramaPage`, the screens of dialogs
  /// and the `defer` parts) gets the new keys, without loading again, and
  /// the nodes that read them rebuild, as with a state. A key that a
  /// screen sets itself (`TramaScreen(env:)`, or inherited from the screen
  /// that opened it) keeps that value.
  ///
  /// ```dart
  /// final session = ValueNotifier<Map<String, Object?>>({'user': null});
  /// final trama = TramaFlutter(registry: registry, envListenable: session);
  /// // after the sign-in:
  /// session.value = {'user': {'name': 'Ada'}};
  /// ```
  final ValueListenable<Map<String, Object?>>? envListenable;

  /// Builds the whole route of a `push` (and the other `push*`) with
  /// `route`, for apps with routes of their own. Returning `null`, or
  /// leaving it out, tries [pages] and then
  /// `Navigator.pushNamed(name, arguments: arguments)` when
  /// [allowNamedRoute] allows the name.
  final TramaRouteResolver? onRoute;

  /// The Flutter pages of the app by route name. A trama screen opens them
  /// with `route`: as a page (inside the route of [pageRoute]) with
  /// `push`, or as a dialog or sheet with `showGeneralDialog` and the
  /// `show*` of a design system. `onGenerateRoute` serves them too.
  ///
  /// ```dart
  /// pages: {
  ///   '/payment': (context, arguments) => PaymentPage(order: arguments),
  /// },
  /// ```
  final Map<String, TramaPageBuilder> pages;

  /// Which named routes of the app a screen may open by name, when neither
  /// [onRoute] nor [pages] resolves its `route` and the navigation falls
  /// back to `Navigator.pushNamed` (and `pushReplacementNamed`,
  /// `pushNamedAndRemoveUntil`, `popAndPushNamed`). A name it refuses
  /// fails the action with an `ActionException` (`onError` of the screen
  /// gets it) and opens nothing.
  ///
  /// `null` (the default) allows every name, so a screen can open any
  /// named route of the app; give it when screens come from a server you
  /// do not fully control:
  ///
  /// ```dart
  /// allowNamedRoute: const {'/help', '/settings'}.contains,
  /// ```
  ///
  /// The routes of [onRoute] and [pages] are the app's own choice and do
  /// not go through it.
  final bool Function(String name)? allowNamedRoute;

  /// Builds the route that shows a `TramaPage` and the [pages]; a plain
  /// [PageRouteBuilder] without transition by default.
  final TramaPageRouteBuilder? pageRoute;

  /// The navigator of every screen of the app, for an app that navigates
  /// with a router of its own: it receives the context of the screen. A
  /// [FlutterNavigator] over the route of the screen when `null`.
  ///
  /// The order, from the most specific: `TramaScreen(navigator:)` and
  /// `TramaView(navigator:)`, then [navigators] by the namespace of the
  /// screen id, then this one, then the `FlutterNavigator`.
  final TramaNavigatorBuilder? navigator;

  /// The navigator of the screens of a namespace (the part of the id
  /// before the first `/`), as `{'checkout': (context) =>
  /// CheckoutNavigator(context)}`; see [navigator].
  final Map<String, TramaNavigatorBuilder> navigators;

  /// What `TramaScreen` and `TramaPage` show while a screen loads when they
  /// have no `placeholder` of their own, including the pages pushed by
  /// `push` with `screen` and by `openTramaScreen`. An empty box when
  /// `null`.
  final Widget? placeholder;

  /// What `TramaScreen` and `TramaPage` show when a screen cannot be loaded
  /// or opened and they have no `errorBuilder` of their own. A short note
  /// in debug and an empty box in release when `null`.
  final ErrorBuilder? errorBuilder;

  /// Builds the placeholder of a component the registry does not have (in
  /// a node without `fallback`), in every screen of this root. A short
  /// note in debug and an empty box in release when `null`.
  final UnknownBuilder? unknownBuilder;

  /// Builds the placeholder of a node whose builder threw, in every screen
  /// of this root. A short note in debug and an empty box in release when
  /// `null`.
  final ErrorBuilder? nodeErrorBuilder;

  /// A controller for [document] wired to this root: its [registry],
  /// [defer], [onError], [onEvent], [unknownBuilder] and
  /// [nodeErrorBuilder], with [env] over this [env] and the keys of the
  /// document `shared` in [shared]. Throws [ArgumentError] when [params]
  /// do not match the declared ones.
  ///
  /// Use it with `TramaView` when the page already has the document; the
  /// caller owns the controller and disposes it. For a screen loaded by
  /// id, `TramaScreen(onController:)` hands over the controller it owns.
  ///
  /// ```dart
  /// final loaded = await trama.repository!.load(ScreenId.parse('bank/home'));
  /// final controller = trama.controller(loaded.document, env: {'tab': 1});
  /// ```
  TramaController controller(
    TramaDocument document, {
    Map<String, Object?> params = const {},
    Map<String, Object?> env = const {},
    TramaSharedState? shared,
  }) => TramaController(
    document: document,
    registry: registry,
    env: env.isEmpty ? this.env : {...this.env, ...env},
    params: params,
    onError: onError,
    onEvent: onEvent,
    defer: defer,
    unknownBuilder: unknownBuilder,
    errorBuilder: nodeErrorBuilder,
    shared: shared,
  );

  /// The navigator a screen with [screenId] shown under [context] uses
  /// when its widget was given none: the one of [navigators] for the
  /// namespace of the id, else [navigator], else `null` (the screen then
  /// uses a [FlutterNavigator]).
  TramaNavigator? navigatorFor(BuildContext context, String? screenId) {
    final slash = screenId?.indexOf('/') ?? -1;
    final namespace = slash > 0 ? screenId!.substring(0, slash) : null;
    final builder = navigators[namespace] ?? navigator;
    return builder?.call(context);
  }

  /// The route that shows [page] with [settings]: [pageRoute], or a plain
  /// [PageRouteBuilder] without transition.
  Route<Object?> pageRouteOf(Widget page, RouteSettings settings) {
    final custom = pageRoute;
    if (custom != null) return custom(page, settings);
    return PageRouteBuilder<Object?>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, animation, secondary) => page,
    );
  }

  /// Sends [error] to [onError], or to `debugPrint` without one; for code
  /// of the app that loads screens itself. During a build, it is delivered
  /// right after the frame. It arrives redacted by the `TramaRedactor` of
  /// the [registry], as the observers get it.
  void report(TramaError error) {
    final sink = onError;
    final shown = registry.redactor.error(error);
    runOutsideBuild(() {
      if (sink != null) {
        sink(shown);
      } else {
        debugPrint('$shown');
      }
    });
  }
}

/// Puts a [TramaFlutter] in the tree for `TramaScreen` and the app.
///
/// Wrap the app (above `MaterialApp`, so every route sees it):
///
/// ```dart
/// runApp(TramaScope(
///   trama: trama,
///   child: MaterialApp(home: const TramaScreen('shop/home')),
/// ));
/// ```
///
/// A subtree can have its own scope, with another registry or repository
/// (a micro-app, a test).
class TramaScope extends InheritedWidget {
  /// Provides [trama] to [child].
  const TramaScope({super.key, required this.trama, required super.child});

  /// The composition root.
  final TramaFlutter trama;

  /// The nearest root; throws a `FlutterError` that says how to fix it when
  /// there is no [TramaScope] above.
  static TramaFlutter of(BuildContext context) {
    final trama = maybeOf(context);
    if (trama == null) {
      throw FlutterError(
        'No TramaScope found above this widget. Wrap the app in '
        'TramaScope(trama: TramaFlutter(...), child: ...).',
      );
    }
    return trama;
  }

  /// The nearest root, or `null`.
  static TramaFlutter? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TramaScope>()?.trama;

  @override
  bool updateShouldNotify(TramaScope oldWidget) =>
      !identical(oldWidget.trama, trama);

  @override
  InheritedElement createElement() => _TramaScopeElement(this);
}

/// Tells the [DevHub] about hot reloads, so a linked base_sdui is planned
/// again (`TramaDev.link`).
class _TramaScopeElement extends InheritedElement {
  _TramaScopeElement(TramaScope super.widget);

  @override
  void reassemble() {
    if (kDebugMode) DevHub.instance.reassembled();
    super.reassemble();
  }
}
