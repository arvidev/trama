import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:market_contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'components.dart';
import 'pages/address_picker_page.dart';
import 'pages/login_page.dart';
import 'pages/shell_page.dart';
import 'session.dart';

/// Where the app finds the server: `--dart-define=MARKET_SERVER=...`.
const defaultServer = String.fromEnvironment(
  'MARKET_SERVER',
  defaultValue: 'http://localhost:8790',
);

/// The account the login screen opens filled with, in debug builds only:
/// `--dart-define=MARKET_EMAIL=... --dart-define=MARKET_PASSWORD=...`
/// (`./run.sh project` passes a test account of the local back end).
const devEmail = String.fromEnvironment('MARKET_EMAIL');

/// See [devEmail].
const devPassword = String.fromEnvironment('MARKET_PASSWORD');

/// The composition root of Tramarket: the registry, where screens come
/// from, the session and everything the screens share.
///
/// Production builds it with [MarketHost.new] defaults: the screens and the
/// API of [server], the cache in [cacheDir], the copy of the screens bundled
/// in `assets/trama`. The screens come from trama_server behind the token
/// of the sign-in ([BearerAuthSource]): before sign-in the server lists
/// only the login screen, and the sign-in and sign-out read the manifest
/// again. Tests replace any part: `remote` (the screens), `api` (the JSON
/// API), `bundled`, `storage` (the disk of the cache), `cacheKey` (the key
/// that encrypts it), [legacy] (an app 1.0 build), `capabilities` and
/// `negotiate` (send the capabilities hash so the server answers with the
/// candidates this app opens), and `requestHeaders` (headers added to
/// every request to [server]: the integration tests send the `x-test-*`
/// headers of the gateway with it).
class MarketHost {
  /// Builds the registry and the [TramaFlutter] root.
  MarketHost({
    Uri? server,
    Directory? cacheDir,
    TramaSource? remote,
    TramaSource? bundled,
    TramaService? api,
    TramaStorage? storage,
    List<int>? cacheKey,
    this.legacy = false,
    Capabilities? capabilities,
    bool negotiate = false,
    Map<String, String> Function()? requestHeaders,
    List<TramaObserver> observers = const [],
    this.printLogs = true,
    DateTime Function()? clock,
  }) : server = server ?? Uri.parse(defaultServer),
       cacheDir = cacheDir ?? Directory('${Directory.systemTemp.path}/market'),
       _clock = clock ?? DateTime.now {
    final service =
        api ??
        (_ownedService = HttpTramaService(
          this.server.resolve('api'),
          timeout: const Duration(seconds: 10),
        ));
    cache = StorageCache(
      storage ?? FileStorage(this.cacheDir),
      key: cacheKey ?? processCacheKey,
    );
    final widgets = TramaWidgets()
      ..use(materialComponents)
      ..use(marketComponents(withDeliveryEta: !legacy))
      ..function(
        FunctionDefinition(
          formatMoney,
          (args) => formatCents(args.firstOrNull),
        ),
      )
      ..handler(ShowToast.fromJson, const ShowToastHandler())
      ..handler(SignIn.fromJson, SignInHandler(this))
      ..handler(SignOut.fromJson, SignOutHandler(this))
      ..service(marketApi, service)
      ..serviceMiddleware(AuthHeader(session), service: marketApi.name)
      ..observer(LoggingObserver(_log));
    if (requestHeaders != null) {
      widgets.serviceMiddleware(
        ExtraHeaders(requestHeaders),
        service: marketApi.name,
      );
    }
    for (final observer in observers) {
      widgets.observer(observer);
    }
    final registry = widgets.freeze();
    TramaSource? source = remote;
    if (source == null) {
      source = _ownedSource = HttpTramaSource(
        this.server.resolve('trama/'),
        timeout: const Duration(seconds: 5),
      );
      if (requestHeaders != null) {
        source = ExtraHeadersSource(source, requestHeaders);
      }
      // With negotiate, the server picks the candidates of this app.
      if (negotiate) {
        source = CapabilitiesHeader(
          source,
          capabilities ?? registry.capabilities,
        );
      }
      // trama_server serves the screens to the token of the sign-in.
      source = BearerAuthSource(source, token: () => session.token);
      source = TramaDev.sourceOr(source);
    }
    final today = _clock();
    trama = TramaFlutter(
      registry: registry,
      remote: source,
      bundled: bundled ?? const AssetSource('assets/trama'),
      cache: cache,
      capabilities: capabilities,
      envListenable: sessionEnv,
      env: {
        'app': {'version': legacy ? '1.0' : '2.0'},
        // The key `password` is redacted from logs, DevTools and errors.
        'devLogin': kDebugMode && devEmail.isNotEmpty
            ? {'email': devEmail, 'password': devPassword}
            : null,
        'today': _day(today),
        'lastDay': _day(today.add(const Duration(days: 30))),
      },
      onError: _onError,
      onEvent: _onEvent,
      onRoute: _route,
      placeholder: const Center(child: CircularProgressIndicator()),
      errorBuilder: screenError,
      pageRoute: (page, settings) => MaterialPageRoute(
        settings: settings,
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(screenTitles[settings.name] ?? '')),
          body: SafeArea(child: page),
        ),
      ),
    );
  }

  /// The titles of the app bar of the screens opened as pages.
  static const screenTitles = {
    'market/product': 'Product',
    'market/catalog': 'Catalog',
    'market/checkout': 'Checkout',
  };

  /// The key that encrypts the cache when the host is built without one.
  ///
  /// A real app generates it once with `EncryptedStorage.newKey()` and
  /// keeps it in the platform keystore (`flutter_secure_storage`), never in
  /// the source code. Tramarket keeps no plugin for that: the key lives as
  /// long as the process, so the hosts of one test run share the cache and
  /// a new launch of the app finds the old cache unreadable, drops it and
  /// reads the server again.
  static final List<int> processCacheKey = EncryptedStorage.newKey();

  /// The base of the screens (`trama/`) and the API (`api/`).
  final Uri server;

  /// Where the screens are cached between runs.
  final Directory cacheDir;

  /// Whether this is app 1.0, without `market.deliveryEta`.
  final bool legacy;

  /// Whether log lines and errors also go to `debugPrint`.
  final bool printLogs;

  final DateTime Function() _clock;

  HttpTramaSource? _ownedSource;
  HttpTramaService? _ownedService;

  /// The signed-in user.
  final Session session = Session();

  /// The state every screen of the app may share (`cart`): above the
  /// `MaterialApp`, so every route sees it.
  final TramaSharedState shared = TramaSharedState();

  /// The part of `env` that changes while the app runs: `env.user`, set by
  /// the sign-in. Open screens get it without loading again.
  final ValueNotifier<Map<String, Object?>> sessionEnv = ValueNotifier({
    'user': null,
  });

  /// The cache of manifests and screen files.
  late final StorageCache cache;

  /// The composition root.
  late final TramaFlutter trama;

  /// For pages and snack bars opened outside a screen.
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey();

  /// For snack bars of the whole app.
  final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey();

  /// Every line of the [LoggingObserver].
  final List<String> logs = [];

  /// Every error the screens reported, already redacted.
  final List<TramaError> errors = [];

  /// Every event the screens emitted.
  final List<TramaEvent> events = [];

  /// The screen repository.
  TramaRepository get repository => trama.repository!;

  /// Closes the HTTP clients this host opened.
  void close() {
    _ownedSource?.close(force: true);
    _ownedService?.close(force: true);
  }

  static String _day(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  void _log(String line) {
    logs.add(line);
    if (printLogs) debugPrint(line);
  }

  /// Every error ends here. A failed action without `onError` in its screen
  /// shows a native snack bar.
  void _onError(TramaError error) {
    errors.add(error);
    if (printLogs) debugPrint('$error');
    if (error.kind == ErrorKind.action) {
      messengerKey.currentState?.showSnackBar(
        SnackBar(
          key: const ValueKey('global-error'),
          content: Text('Something went wrong: ${error.message}'),
        ),
      );
    }
  }

  void _onEvent(TramaEvent event) {
    events.add(event);
    if (event.name == 'order.placed' && event.data is Map) {
      final order = event.data! as Map;
      messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('Order ${order['number']} is on its way')),
      );
    }
  }

  /// The native pages screens open with `Do.pushNamed`.
  Route<Object?>? _route(RouteSettings settings) => switch (settings.name) {
    '/shell' => MaterialPageRoute(
      settings: settings,
      builder: (_) => ShellPage(host: this),
    ),
    '/login' => LoginPage.route(settings: settings),
    '/address-picker' => MaterialPageRoute<Object?>(
      settings: settings,
      builder: (_) => AddressPickerPage(
        current: switch (settings.arguments) {
          {'current': final String current} => current,
          _ => '',
        },
      ),
    ),
    _ => null,
  };
}

/// `market.toast`: a snack bar over the current screen.
final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  /// The handler.
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(action.message)));
    }
    return null;
  }
}

/// `market.signIn`: keeps the session of the user in [host].
final class SignInHandler extends TramaActionHandler<SignIn> {
  /// The handler of the sessions of [host].
  const SignInHandler(this.host);

  /// The app that keeps the session.
  final MarketHost host;

  @override
  Object? handle(SignIn action, ActionCall call) {
    final user = switch (action.user.value) {
      final Map<Object?, Object?> map => {
        for (final MapEntry(:key, :value) in map.entries) '$key': value,
      },
      _ => <String, Object?>{},
    };
    host.session.signIn(action.token.value ?? '', user);
    host.sessionEnv.value = {'user': user};
    // The server lists more screens to a signed-in user.
    host.trama.repository?.expire();
    return null;
  }
}

/// `market.signOut`: forgets the session of [host] and goes back to the
/// login screen.
final class SignOutHandler extends TramaActionHandler<SignOut> {
  /// The handler of the sessions of [host].
  const SignOutHandler(this.host);

  /// The app that keeps the session.
  final MarketHost host;

  @override
  Object? handle(SignOut action, ActionCall call) {
    host.session.signOut();
    host.sessionEnv.value = {'user': null};
    host.trama.repository?.expire();
    host.shared.write('cart', null);
    unawaited(
      host.navigatorKey.currentState?.pushAndRemoveUntil(
        LoginPage.route(),
        (_) => false,
      ),
    );
    return null;
  }
}

/// Adds the token of the session to every request of `market.api`. The
/// screens never see it.
final class AuthHeader implements ServiceMiddleware {
  /// Reads the token from [session] on every request.
  const AuthHeader(this.session);

  /// The session.
  final Session session;

  @override
  Future<TramaResponse> handle(
    TramaRequest request,
    Next<TramaRequest, TramaResponse> next,
  ) {
    final token = session.token;
    return next(
      token == null
          ? request
          : request.copyWith(
              headers: {...request.headers, 'authorization': 'Bearer $token'},
            ),
    );
  }
}

/// Adds the headers [headers] gives to every request of `market.api`.
final class ExtraHeaders implements ServiceMiddleware {
  /// Asks [headers] on every request.
  const ExtraHeaders(this.headers);

  /// The headers to add.
  final Map<String, String> Function() headers;

  @override
  Future<TramaResponse> handle(
    TramaRequest request,
    Next<TramaRequest, TramaResponse> next,
  ) {
    final extra = headers();
    return next(
      extra.isEmpty
          ? request
          : request.copyWith(headers: {...request.headers, ...extra}),
    );
  }
}

/// Adds the headers [headers] gives to every read of [source].
final class ExtraHeadersSource implements TramaSource {
  /// Reads from [source].
  const ExtraHeadersSource(this.source, this.headers);

  /// Where the reads go.
  final TramaSource source;

  /// The headers to add.
  final Map<String, String> Function() headers;

  @override
  Future<SourceResponse> read(SourceRequest request) {
    final extra = headers();
    return source.read(
      extra.isEmpty
          ? request
          : request.copyWith(metadata: {...request.metadata, ...extra}),
    );
  }
}

/// What a screen shows when it cannot open. When no version fits this app
/// (kind `version`), it asks for an update.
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
            key: ValueKey('update-app'),
          ),
        Text(
          error is TramaError ? error.message : '$error',
          key: const ValueKey('screen-error'),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  ),
);
