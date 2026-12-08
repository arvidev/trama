import 'package:market_contracts/contracts.dart';
import 'package:market_server/market_server.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' show Screen;

/// `market.api` answered in memory by the same [MarketBackend] the Docker
/// server runs.
final class BackendService implements TramaService {
  /// Answers with [backend].
  BackendService(this.backend);

  /// The rules of the API.
  final MarketBackend backend;

  /// Every request, in order.
  final List<TramaRequest> requests = [];

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    requests.add(request);
    final answer = backend.handle(
      ApiRequest(
        request.method,
        request.path,
        query: request.query,
        headers: {
          for (final MapEntry(:key, :value) in request.headers.entries)
            key.toLowerCase(): value,
        },
        body: request.body,
      ),
    );
    return TramaResponse(answer.status, body: answer.body);
  }
}

/// Signs [user] in on [backend] and returns the `authorization` header.
String bearerFor(MarketBackend backend, [User? user]) {
  final who = user ?? MarketBackend.users.first;
  final answer = backend.handle(
    ApiRequest(
      'POST',
      '/auth/login',
      body: {'email': who.email, 'password': who.password},
    ),
  );
  return 'Bearer ${(answer.body! as Map)['token']}';
}

/// [screen] opened in a [TramaSession] whose app is made of fakes and the
/// in-memory back end, signed in as the first user.
final class OpenedScreen {
  /// Opens [screen] with [params].
  OpenedScreen(Screen screen, {Map<String, Object?> params = const {}}) {
    final token = bearerFor(backend);
    final registry =
        (TramaRegistry<void>()
              ..use(coreFunctions)
              ..use(sdkActions)
              // The Material actions as presentations the fake navigator
              // answers by type (`dialog`...).
              ..use(materialPresentations)
              ..service(marketApi, api)
              ..serviceMiddleware(
                ServiceMiddleware.of(
                  (request, next) => next(
                    request.copyWith(
                      headers: {...request.headers, 'authorization': token},
                    ),
                  ),
                ),
                service: marketApi.name,
              )
              ..function(
                FunctionDefinition(
                  formatMoney,
                  (args) =>
                      '\$${((args.first! as num) / 100).toStringAsFixed(2)}',
                ),
              )
              ..handler(ShowToast.fromJson, _ToastRecorder(toasts))
              ..observer(observer))
            .freeze();
    session = TramaSession(
      document: TramaDocument.parse(screen.toJson()),
      params: params,
      functions: registry.functions,
      actions: registry.actions,
      extensions: registry.extensions,
      onError: errors.add,
    );
  }

  /// The rules of the API.
  final backend = MarketBackend();

  /// The `market.api` the screen calls.
  late final api = BackendService(backend);

  /// Where `push`, `pop` and dialogs go.
  final navigator = FakeNavigator();

  /// Every state write, action and request, in order.
  final observer = RecordingObserver();

  /// The messages of `market.toast`.
  final toasts = <String?>[];

  /// The errors the screen reported.
  final errors = <TramaError>[];

  /// The running screen.
  late final TramaSession session;

  /// Runs `on.init`.
  Future<void> start() => session.start(context: navigator.context);

  /// Fires [event] of the node with the key [key].
  Future<void> fire(String key, String event, [Object? data]) {
    TramaNode? found;
    session.document.root.visit((node) {
      if (node.id == key) found = node;
    });
    if (found == null) throw StateError('no node $key');
    return session.handle(
      found!.on[event]!,
      TramaSession.rootScope.child({'event': data}),
      context: navigator.context,
    );
  }
}

/// Records the message of every `market.toast` step.
final class _ToastRecorder extends TramaActionHandler<ShowToast> {
  const _ToastRecorder(this.toasts);

  final List<String?> toasts;

  @override
  Object? handle(ShowToast action, ActionCall call) {
    toasts.add(action.message);
    return null;
  }
}
