import 'package:example_contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_components/material.dart';

import 'pages/catalog_page.dart';
import 'pages/dialogs.dart';
import 'pages/help_page.dart';
import 'pages/profile_page.dart';
import 'shop_api.dart';
import 'shop_card.dart';
import 'simulated_remote.dart';

/// Titles of the app bar of trama pages, by screen id.
const screenTitles = {
  'shop/counter': 'Counter',
  'shop/tasks': 'Tasks',
  'shop/checkout_form': 'Checkout',
  'shop/product': 'Product',
  'shop/orders': 'Orders',
};

/// The app side of trama: the registry and the composition root.
///
/// `assets/trama` plays the CDN (through [SimulatedRemote]) and
/// `assets/bundled` the screens shipped with the app. The app never imports
/// the screen packages: it only knows their contracts.
class ShopHost {
  /// Builds the registry and the [TramaFlutter] root.
  ///
  /// The remote side is `assets/trama`, or the server of `trama dev` when
  /// it runs the app (`TramaDev.sourceOr`).
  ///
  /// Every part can be replaced, for tests: [remote] (wrapped in a
  /// [SimulatedRemote]), [bundled], [cache], [drafts] (where
  /// [PersistedState] keeps the checkout draft) and [api]. [withCard]
  /// false and [capabilities] simulate an older app.
  ShopHost({
    ShopApi? api,
    TramaSource? remote,
    TramaSource bundled = const AssetSource('assets/bundled'),
    TramaCache? cache,
    TramaStorage? drafts,
    Capabilities? capabilities,
    bool withCard = true,
    this.printLogs = true,
  }) : api = api ?? ShopApi(),
       remote = SimulatedRemote(
         remote ?? TramaDev.sourceOr(const AssetSource('assets/trama')),
       ),
       drafts = drafts ?? MemoryStorage() {
    final widgets = TramaWidgets()..use(materialComponents);
    if (withCard) widgets.use(shopWidgets);
    widgets
      ..function(const FunctionDefinition(formatMoney, _money))
      ..action(const ActionDefinition(showToast, _toast))
      ..service(shopApi, this.api)
      ..serviceMiddleware(AuthHeader(() => user.value), service: shopApi.name)
      ..actionMiddleware(ActionAnalytics(analytics))
      ..stateMiddleware(PersistedState(this.drafts, keys: ['checkoutDraft']))
      ..observer(LoggingObserver(_log));
    trama = TramaFlutter(
      registry: widgets.freeze(),
      remote: this.remote,
      bundled: bundled,
      cache: cache ?? StorageCache(MemoryStorage()),
      capabilities: capabilities,
      env: {
        'user': {'name': user.value},
      },
      onError: (error) {
        errors.add(error);
        if (printLogs) debugPrint('$error');
      },
      onEvent: _onEvent,
      onRoute: _route,
      placeholder: loadingPlaceholder(),
      errorBuilder: screenError,
      pageRoute: (page, settings) => MaterialPageRoute(
        settings: settings,
        builder: (_) => _scoped(
          ScreenFrame(
            title: screenTitles[settings.name] ?? settings.name ?? '',
            child: page,
          ),
        ),
      ),
    );
  }

  /// The users the profile page switches between.
  static const users = ['Ada', 'Grace'];

  /// The fake `shop.api`.
  final ShopApi api;

  /// The simulated CDN.
  final SimulatedRemote remote;

  /// Where the checkout draft is kept.
  final TramaStorage drafts;

  /// Whether log lines and errors also go to `debugPrint`.
  final bool printLogs;

  /// The signed-in user; the home screen reads it from `env.user.name`.
  final ValueNotifier<String> user = ValueNotifier(users.first);

  /// For messages shown outside a screen, such as an emitted event.
  final GlobalKey<ScaffoldMessengerState> messenger = GlobalKey();

  /// The composition root.
  late final TramaFlutter trama;

  /// Every line written by the [LoggingObserver].
  final List<String> logs = [];

  /// Every action seen by [ActionAnalytics], as `screen action`.
  final List<String> analytics = [];

  /// Every event emitted by a screen.
  final List<TramaEvent> events = [];

  /// Every error reported by a screen.
  final List<TramaError> errors = [];

  /// The frozen registry.
  RegistrySnapshot<ComponentBuilder> get registry => trama.registry;

  /// The screen repository.
  TramaRepository get repository => trama.repository!;

  /// Puts the shop root above [page].
  ///
  /// When the shop runs inside the journey app, the routes it pushes sit
  /// under the journey's `TramaScope`; wrapping them keeps every shop page
  /// and screen on the shop registry. As a standalone app it is a no-op in
  /// practice: the scope above is already this one.
  Widget _scoped(Widget page) => TramaScope(trama: trama, child: page);

  /// Keeps [line] for the tests and prints it when [printLogs] is on.
  void _log(String line) {
    logs.add(line);
    if (printLogs) debugPrint(line);
  }

  /// Receives every `emit`; `checkout.submitted` shows a snack bar.
  void _onEvent(TramaEvent event) {
    events.add(event);
    if (event.name == 'checkout.submitted' && event.data is Map) {
      final order = event.data! as Map;
      messenger.currentState?.showSnackBar(
        SnackBar(content: Text('Order placed for ${order['name']}')),
      );
    }
  }

  /// The `onRoute` of the shop: the native pages and dialogs that its
  /// screens open with `Do.pushNamed(...)`. `null` falls back to
  /// `Navigator.pushNamed`.
  Route<Object?>? _route(RouteSettings settings) => switch (settings.name) {
    '/profile' => MaterialPageRoute(
      settings: settings,
      builder: (_) => _scoped(ProfilePage(host: this)),
    ),
    '/catalog' => MaterialPageRoute(
      settings: settings,
      builder: (_) => _scoped(const CatalogPage()),
    ),
    '/help' => MaterialPageRoute(
      settings: settings,
      builder: (_) => _scoped(const HelpPage()),
    ),
    '/confirm' => confirmRoute(settings),
    '/step' => stepRoute(settings),
    _ => null,
  };

  /// The host function `shop.money`: a number as `\$12.50`.
  static Object? _money(List<Object?> args) {
    final value = args.isNotEmpty && args.first is num ? args.first! as num : 0;
    return '\$${value.toStringAsFixed(2)}';
  }

  /// The host action `shop.toast`: a snack bar over the current screen.
  static Object? _toast(ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(call.string('message') ?? '')));
    }
    return null;
  }
}

/// Adds the token of the signed-in user to every request of `shop.api`.
/// The screens never see it.
final class AuthHeader implements ServiceMiddleware {
  /// Reads the user name from [user] on every request.
  const AuthHeader(this.user);

  /// The signed-in user.
  final String Function() user;

  @override
  Future<TramaResponse> handle(
    TramaRequest request,
    Next<TramaRequest, TramaResponse> next,
  ) => next(
    request.copyWith(
      headers: {
        ...request.headers,
        'authorization': 'Bearer ${user().toLowerCase()}-token',
      },
    ),
  );
}

/// A minimal analytics middleware: records `screen action` for every
/// registered action (`fetch`, `push`, `pop`, `shop.toast`...) and lets it
/// run.
final class ActionAnalytics implements ActionMiddleware {
  /// Records into [events].
  const ActionAnalytics(this.events);

  /// Where the records go.
  final List<String> events;

  @override
  Future<Object?> handle(
    ActionInvocation invocation,
    Next<ActionInvocation, Object?> next,
  ) {
    events.add('${invocation.screen} ${invocation.name}');
    return next(invocation);
  }
}

/// The Material frame of a page with a trama screen.
class ScreenFrame extends StatelessWidget {
  /// A page titled [title] showing [child].
  const ScreenFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });

  /// The app bar title.
  final String title;

  /// The page content.
  final Widget child;

  /// The app bar actions.
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(child: child),
  );
}

/// The placeholder of a loading screen.
Widget loadingPlaceholder() => const Center(child: CircularProgressIndicator());

/// The error of a screen that cannot be opened. When no version of the
/// screen fits this app (a `TramaLoadError` of kind `version`), it asks for
/// an update.
Widget screenError(BuildContext context, Object error) => Center(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        if (error is TramaLoadError && error.kind == ErrorKind.version)
          const Text(
            'Update the app to open this screen',
            key: Key('update-app'),
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        Text(
          error is TramaError ? error.message : '$error',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  ),
);
