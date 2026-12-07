// The screens of the shop running without Flutter: each one opens in a
// TramaSession, with fakes in place of the app (the service, the navigator,
// the host function and action), and the tests read its state.
import 'dart:async';

import 'package:example_contracts/contracts.dart';
import 'package:example_screens/screens/catalog.dart' as catalog;
import 'package:example_screens/screens/counter.dart' as counter;
import 'package:example_screens/screens/product.dart' as product;
import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' show Screen;

/// [screen] opened in a [TramaSession] whose app is made of fakes.
final class OpenedScreen {
  /// Opens [screen] with [params].
  OpenedScreen(Screen screen, {Map<String, Object?> params = const {}}) {
    final registry =
        (TramaRegistry<void>()
              ..use(coreFunctions)
              ..use(sdkActions)
              ..service(shopApi, api)
              ..function(
                FunctionDefinition(formatMoney, (args) => '\$${args.first}'),
              )
              ..action(
                ActionDefinition(showToast, (call) {
                  toasts.add(call.string('message'));
                  return null;
                }),
              )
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

  /// The `shop.api` the screen calls.
  final api = FakeService();

  /// Where `push` and `pop` go.
  final navigator = FakeNavigator();

  /// Every state write, action and request, in order.
  final observer = RecordingObserver();

  /// The messages of `shop.toast`.
  final toasts = <String?>[];

  /// The errors the screen reported.
  final errors = <TramaError>[];

  /// The running screen.
  late final TramaSession session;

  /// Runs `on.init`, as the app does when the screen shows up.
  Future<void> start() => session.start(context: navigator.context);

  /// Fires [event] of the node with the key [key], as a tap or a change
  /// in the app would, with [data] as `event`.
  Future<void> fire(String key, String event, [Object? data]) {
    TramaNode? found;
    session.document.root.visit((node) {
      if (node.id == key) found = node;
    });
    return session.handle(
      found!.on[event]!,
      TramaSession.rootScope.child({'event': data}),
      context: navigator.context,
    );
  }
}

void main() {
  group('shop/catalog', () {
    test('init loads the products', () async {
      final screen = OpenedScreen(catalog.screen);
      screen.api.replyJson('GET', '/products', 200, [
        {'id': 'p1', 'name': 'Coffee beans', 'price': 12.5},
      ]);

      await screen.start();

      expect(screen.session.read('products'), [
        {'id': 'p1', 'name': 'Coffee beans', 'price': 12.5},
      ]);
      expect(screen.session.read('loading'), isFalse);
      expect(screen.api.requestsTo('GET', '/products').single.query, {
        'q': '',
      });
      expect(
        screen.observer
            .of<StateChanged>()
            .where((change) => change.path == 'loading')
            .map((change) => change.value),
        [true, false],
      );
      expect(screen.errors, isEmpty);
    });

    test('a 503 shows the message and stops loading', () async {
      final screen = OpenedScreen(catalog.screen);
      screen.api.replyJson('GET', '/products', 503, {'message': 'down'});

      await screen.start();

      expect(
        screen.session.read('failure'),
        'Could not load products (http 503)',
      );
      expect(screen.session.read('loading'), isFalse);
      expect(screen.session.read('products'), isEmpty);
      expect(screen.errors, isEmpty);
    });

    test('the quantity chosen in the product screen comes back to the '
        'cart', () async {
      final screen = OpenedScreen(catalog.screen);
      screen.navigator.results['shop/product'] = 2;

      // The card is a template of `ForEach`: its handler runs in the scope
      // of the item, as the renderer runs it.
      final card = screen.session.document.root.children.single.children.last;
      await screen.session.handle(
        card.on['tap']!,
        TramaSession.rootScope.child({
          card.repeat!.item: {'id': 'p1', 'name': 'Coffee', 'price': 3},
          card.repeat!.index: 0,
        }),
        context: screen.navigator.context,
      );

      final push = screen.navigator.requests.single as Push;
      expect((push.target as ScreenTarget).params, {
        'id': 'p1',
        'name': 'Coffee',
        'price': 3,
      });
      expect(screen.session.read('cart'), 2);
      expect(screen.toasts, ['Added 2 × Coffee']);
    });

    test('typing in the search asks once, after the debounce', () {
      fakeAsync((async) {
        final screen = OpenedScreen(catalog.screen);
        screen.api.replyJson('GET', '/products', 200, []);
        unawaited(screen.start());
        async.flushMicrotasks();

        for (final text in ['t', 'te', 'tea']) {
          screen.session.write('query', text);
          unawaited(screen.fire('search', 'changed', text));
          async.elapse(const Duration(milliseconds: 100));
        }
        async.elapse(const Duration(milliseconds: 199));
        expect(screen.api.requestsTo('GET', '/products'), hasLength(1));

        async.elapse(const Duration(milliseconds: 1));
        final searches = screen.api.requestsTo('GET', '/products');
        expect(searches, hasLength(2));
        expect(searches.last.query, {'q': 'tea'});
      });
    });

    test('loading stays on while the request is in flight', () {
      fakeAsync((async) {
        final screen = OpenedScreen(catalog.screen);
        screen.api.replyJson(
          'GET',
          '/products',
          200,
          [],
          {},
          const Duration(seconds: 1),
        );
        unawaited(screen.start());
        async.flushMicrotasks();
        expect(screen.api.inFlight, 1);
        expect(screen.session.read('loading'), isTrue);

        async.elapse(const Duration(seconds: 1));
        expect(screen.api.inFlight, 0);
        expect(screen.session.read('loading'), isFalse);
      });
    });
  });

  group('shop/counter', () {
    test('the step picked in a native page comes back', () async {
      final screen = OpenedScreen(counter.screen);
      screen.navigator.results['/step'] = 5;

      await screen.fire('pick-step', 'pressed');

      expect(screen.navigator.pushed, ['/step']);
      expect(screen.session.read('step'), 5);
    });

    test('going back from the native page without a value keeps the '
        'step', () async {
      final screen = OpenedScreen(counter.screen);

      await screen.fire('pick-step', 'pressed');

      expect(screen.session.read('step'), 1);
    });
  });

  group('shop/product', () {
    const params = {'id': 'p1', 'name': 'Coffee', 'price': 3};

    test('adding to the cart pops the quantity', () async {
      final screen = OpenedScreen(product.screen, params: params);
      screen.api.replyJson('POST', '/cart/p1', 200, {'items': 2});

      await screen.fire('more', 'pressed');
      await screen.fire('add', 'pressed');

      expect(screen.api.requestsTo('POST', '/cart/p1').single.body, {
        'quantity': 2,
      });
      expect(screen.navigator.popped, [2]);
      expect(screen.session.read('sending'), isFalse);
    });

    test('a failure stays on the screen with its message', () async {
      final screen = OpenedScreen(product.screen, params: params);
      screen.api.fail('POST', '/cart/p1', Exception('offline'));

      await screen.fire('add', 'pressed');

      expect(screen.navigator.popped, isEmpty);
      expect(screen.session.read('failure'), startsWith('Could not add:'));
      expect(screen.session.read('sending'), isFalse);
    });
  });
}
