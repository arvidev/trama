import 'package:trama/trama.dart' show basicCatalog, basicComponentSpecs;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'design_system.dart';

/// The app side of the example: what a Flutter app does in its `main`,
/// without Flutter.
///
/// It declares the components of the design system (no builders: it
/// renders to the console), registers the handler of every app action,
/// the named service with a middleware, an observer and state persistence,
/// and loads the screens from a "CDN" through a [TramaRepository].
final class ShopApp {
  /// An app whose screens come from [cdn], answered by [api].
  ShopApp({required TramaSource cdn, TramaStorage? storage})
    : storage = storage ?? MemoryStorage() {
    final registry = TramaRegistry<void>()
      ..use(coreFunctions)
      ..use(sdkActions)
      ..use(_basicComponents)
      ..declare(OrderLine.fromJson)
      ..function(const FunctionDefinition(moneySpec, _money))
      ..handler(ShowToast.fromJson, _ToastHandler(toasts))
      ..service(ordersApi, api)
      ..serviceMiddleware(
        Middleware.of(
          (request, next) => next(
            request.copyWith(
              headers: {...request.headers, 'authorization': 'Bearer demo'},
            ),
          ),
        ),
        service: ordersApi.name,
      )
      ..stateMiddleware(
        PersistedState(this.storage, keys: ['note'], prefix: 'shop/'),
      )
      ..observer(observer);
    snapshot = registry.freeze();
    repository = TramaRepository(
      registry: snapshot,
      remote: cdn,
      // In memory only: an app that keeps the cache on disk passes the
      // key: it keeps in the platform keystore instead of encrypt: false.
      cache: StorageCache(MemoryStorage(), encrypt: false),
    );
  }

  /// The fake API, programmed by the walkthrough and the tests.
  final FakeService api = FakeService();

  /// The fake navigator: records `open` and `close` and answers them.
  final FakeNavigator navigator = FakeNavigator();

  /// Everything the SDK reported, for assertions.
  final RecordingObserver observer = RecordingObserver();

  /// Where [PersistedState] keeps the note for the courier.
  final TramaStorage storage;

  /// The messages of `shop.toast`, in order.
  final List<String> toasts = [];

  /// The events the screens emitted with `emit`.
  final List<TramaEvent> events = [];

  /// The errors the screens reported (none are expected).
  final List<TramaError> errors = [];

  /// The environment every screen reads as `env`.
  final Map<String, Object?> env = {
    'user': {'name': 'Ada'},
    'currency': 'USD',
  };

  /// The frozen registry: contracts, implementations and pipelines.
  late final RegistrySnapshot<void> snapshot;

  /// Loads screens: manifest, compatible candidate, file by hash, cache.
  late final TramaRepository repository;

  /// Loads [id] and opens it with [params], ready for `start`.
  Future<TramaSession> open(
    String id, {
    Map<String, Object?> params = const {},
  }) async {
    final loaded = await repository.load(ScreenId.parse(id));
    return TramaSession(
      document: loaded.document,
      params: params,
      env: env,
      functions: snapshot.functions,
      actions: snapshot.actions,
      extensions: snapshot.extensions,
      defer: RepositoryDeferResolver(repository),
      onError: errors.add,
      onEvent: events.add,
    );
  }

  // A renderer of its own (the console): it registers the basic components
  // and the core ones with the definitions renderers use, without builders.
  static void _basicComponents(TramaRegistry<void> registry) {
    registry.reserve(basicCatalog);
    for (final spec in basicComponentSpecs) {
      registry.component(ComponentDefinition(spec, null));
    }
  }

  static Object? _money(List<Object?> args) {
    final amount = args.first;
    if (amount is! num) return '';
    final currency = args.length > 1 ? args[1] : 'USD';
    final symbol = currency == 'EUR' ? '€' : r'$';
    return '$symbol${amount.toStringAsFixed(2)}';
  }
}

/// A renderer without Flutter: expands the tree of a session the way
/// `TramaView` does, evaluates the props and prints one line per node.
///
/// It also subscribes to every path the render read, so [dirty] counts the
/// writes that would rebuild the screen.
final class ConsoleView {
  /// A view of [session] that runs actions with [context].
  ConsoleView(this.session, this.context);

  /// The screen being shown.
  final TramaSession session;

  /// What actions get as context: here, the fake navigator.
  final ActionContext context;

  /// The nodes on screen in the last render, by id.
  final Map<String, NodeInstance> nodes = {};

  /// How many writes touched what the last render read.
  int dirty = 0;

  /// How many paths the last render read.
  int dependencies = 0;

  final Map<String, Object> _owners = {};
  Subscription? _subscription;

  /// Renders the screen as indented lines.
  List<String> render() {
    nodes.clear();
    final tracker = Tracker();
    final lines = <String>[];
    void walk(Iterable<NodeInstance> instances, int depth) {
      for (final instance in instances) {
        final node = instance.node;
        nodes[instance.key] = instance;
        final props = [
          for (final MapEntry(:key, :value) in node.props.entries)
            '$key=${session.resolve(value, instance.scope, tracker: tracker, nodeId: node.id)}',
        ];
        final id = node.id.startsWith('@') ? '' : '#${node.id}';
        lines.add(
          '${'  ' * depth}${node.type}$id ${props.join(' ')}'.trimRight(),
        );
        walk(
          expandNodes(session, node.children, instance.scope, tracker),
          depth + 1,
        );
      }
    }

    walk(
      expandNodes(
        session,
        [session.document.root],
        TramaSession.rootScope,
        tracker,
      ),
      0,
    );
    _subscription?.cancel();
    dirty = 0;
    dependencies = tracker.deps.length;
    _subscription = session.subscribe(tracker.deps, () => dirty++);
    return lines;
  }

  /// The instances of [type] in the last render, in order.
  List<NodeInstance> ofType(String type) => [
    for (final instance in nodes.values)
      if (instance.node.type == type) instance,
  ];

  /// Fires [event] of the node [id] (from the last render) with [data].
  Future<void> fire(String id, String event, [Object? data]) {
    final instance = nodes[id];
    if (instance == null) throw StateError('no node "$id" on screen');
    return fireOn(instance, event, data);
  }

  /// Fires [event] of [instance] with [data], as a component would.
  Future<void> fireOn(NodeInstance instance, String event, [Object? data]) {
    final handler = instance.node.on[event];
    if (handler == null) throw StateError('no "$event" on ${instance.key}');
    return session.handle(
      handler,
      instance.scope.child({'event': data}),
      owner: _owners.putIfAbsent(instance.key, Object.new),
      context: context,
    );
  }

  /// Types [text] in the field [id]: writes its `bind` and fires `changed`.
  Future<void> type(String id, String text) {
    final instance = nodes[id]!;
    session.assign(instance.node.bind!, instance.scope, text);
    return fireOn(instance, 'changed', text);
  }

  /// Stops listening to the state.
  void dispose() => _subscription?.cancel();
}

/// Records the messages of `shop.toast`.
final class _ToastHandler extends TramaActionHandler<ShowToast> {
  const _ToastHandler(this.toasts);

  final List<String> toasts;

  @override
  Object? handle(ShowToast action, ActionCall call) {
    toasts.add(action.message);
    return null;
  }
}
