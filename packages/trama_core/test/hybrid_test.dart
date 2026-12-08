import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/widgets.dart' as dsl;

import 'support/inline_screen.dart';

TramaDocument _doc(Map<String, Object?> extra) => TramaDocument.parse({
  'sdui': 1,
  'root': {'type': 'hostSlot', 'name': 'x'},
  ...extra,
});

TramaDocument _cartDoc({
  String id = 'cart/items',
  Object? cart = const {'items': <Object?>[], 'total': 0},
  List<String> shared = const ['cart'],
}) => _doc({
  'id': id,
  'state': {'cart': cart, 'note': ''},
  'shared': shared,
});

TramaSession _session(
  TramaDocument document, {
  TramaSharedState? shared,
  TramaExtensions extensions = TramaExtensions.none,
}) => TramaSession(document: document, shared: shared, extensions: extensions);

void main() {
  group('TramaStore.link', () {
    test('reads, writes and subscriptions of a linked key go to the other '
        'store', () {
      final shared = TramaStore(
        state: {
          'cart': {'total': 1},
        },
      );
      final a = TramaStore(
        state: {
          'cart': {'total': 0},
          'own': 1,
        },
      )..link('cart', shared);
      final b = TramaStore(state: {'own': 2})..link('cart', shared);

      expect(a.peek(['state', 'cart', 'total']), 1);
      expect(a.stateValue('cart'), {'total': 1});
      expect(a.state, {
        'own': 1,
        'cart': {'total': 1},
      });
      expect(a.linkedKeys, ['cart']);

      var totals = 0;
      var owns = 0;
      b.subscribe([
        ['state', 'cart', 'total'],
      ], () => totals++);
      b.subscribe([
        ['state', 'own'],
      ], () => owns++);
      a.write(['state', 'cart', 'total'], 5);
      expect(b.peek(['state', 'cart', 'total']), 5);
      expect(shared.peek(['state', 'cart', 'total']), 5);
      expect((totals, owns), (1, 0));

      a.write(['state', 'own'], 9);
      expect(b.peek(['state', 'own']), 2);
      expect((totals, owns), (1, 0));
    });

    test('the first store seeds a key the other one does not have', () {
      final shared = TramaStore();
      TramaStore(state: {'cart': 7}).link('cart', shared);
      expect(shared.peek(['state', 'cart']), 7);
      TramaStore(state: {'cart': 8}).link('cart', shared);
      expect(shared.peek(['state', 'cart']), 7);
    });

    test('a subscription to the whole state also hears linked keys', () {
      final shared = TramaStore(state: {'cart': 0});
      final store = TramaStore(state: {'own': 0})..link('cart', shared);
      var calls = 0;
      final subscription = store.subscribe([
        ['state'],
      ], () => calls++);
      expect(store.subscriptionCount, 1);
      shared.write(['state', 'cart'], 1);
      store.write(['state', 'own'], 1);
      expect(calls, 2);
      subscription.cancel();
      expect(store.subscriptionCount, 0);
      expect(shared.subscriptionCount, 0);
    });

    test('writing the whole state keeps linked keys it does not name', () {
      final shared = TramaStore(state: {'cart': 1});
      final store = TramaStore(state: {'own': 0})..link('cart', shared);
      store.write(['state'], {'own': 3});
      expect(store.state, {'own': 3, 'cart': 1});
      store.write(['state'], {'own': 4, 'cart': 2});
      expect(shared.peek(['state', 'cart']), 2);
      expect(store.peek(['state']), {'own': 4, 'cart': 2});
    });

    test('a batch notifies once per store', () {
      final shared = TramaStore(state: {'cart': 0});
      final store = TramaStore(state: {'own': 0})..link('cart', shared);
      var calls = 0;
      store.subscribe([
        ['state', 'cart'],
      ], () => calls++);
      store.batch(() {
        store.write(['state', 'cart'], 1);
        store.write(['state', 'cart'], 2);
      });
      expect(calls, 1);
    });

    test('a link to itself or to a store with links is refused', () {
      final store = TramaStore();
      expect(() => store.link('a', store), throwsArgumentError);
      final linked = TramaStore()..link('a', TramaStore());
      expect(() => TramaStore().link('a', linked), throwsArgumentError);
    });
  });

  group('TramaStore.watch', () {
    test('follows the paths read and notifies only when the value changes', () {
      final store = TramaStore(
        state: {
          'cart': {'total': 1, 'items': <Object?>[]},
        },
      );
      final seen = <Object?>[];
      final subscription = store.watch(
        (tracker) => store.read(['state', 'cart', 'total'], tracker),
        seen.add,
      );
      store.write(['state', 'cart', 'items'], ['a']);
      store.write(['state', 'cart', 'total'], 2);
      store.write(['state', 'cart', 'total'], 2);
      store.write(['state', 'cart'], {'total': 3});
      expect(seen, [2, 3]);
      subscription.cancel();
      store.write(['state', 'cart', 'total'], 4);
      expect(seen, [2, 3]);
      expect(store.subscriptionCount, 0);
    });

    test('a failing evaluation gives null', () {
      final store = TramaStore(state: {'n': 1});
      final seen = <Object?>[];
      store.watch((tracker) {
        final n = store.read(['state', 'n'], tracker);
        if (n == 2) throw StateError('boom');
        return n;
      }, seen.add);
      store.write(['state', 'n'], 2);
      store.write(['state', 'n'], 3);
      expect(seen, [null, 3]);
    });
  });

  group('TramaSharedState', () {
    test('read, write and listen by path', () {
      final shared = TramaSharedState({
        'cart': {'total': 0},
      });
      final seen = <Object?>[];
      final subscription = shared.listen('cart.total', seen.add);
      shared.write('cart.total', 10);
      shared.write('cart.coupon', 'WELCOME');
      expect(shared.read('cart.total'), 10);
      expect(shared.snapshot, {
        'cart': {'total': 10, 'coupon': 'WELCOME'},
      });
      expect(shared.contains('cart'), isTrue);
      expect(shared.contains('user'), isFalse);
      expect(seen, [10]);
      subscription.cancel();
    });

    test('writes outside the state are refused', () {
      final shared = TramaSharedState();
      expect(() => shared.write('env.locale', 'pt'), throwsArgumentError);
    });
  });

  group('sessions with a TramaSharedState', () {
    test('two screens read and write the same keys', () {
      final checkout = TramaSharedState();
      final items = _session(_cartDoc(), shared: checkout);
      final summary = _session(
        _cartDoc(id: 'cart/summary', cart: const {'items': <Object?>[]}),
        shared: checkout,
      );
      expect(checkout.read('cart.total'), 0, reason: 'seeded by the first');
      expect(summary.read('cart.total'), 0);

      items.write('cart.total', 12);
      expect(summary.read('cart.total'), 12);
      checkout.write('cart.coupon', 'OFF');
      expect(items.read('cart.coupon'), 'OFF');

      items.write('note', 'local');
      expect(summary.read('note'), '');
      expect(checkout.contains('note'), isFalse);
    });

    test('a write rebuilds only what reads the same path, in every '
        'screen', () {
      final checkout = TramaSharedState();
      final a = _session(_cartDoc(), shared: checkout);
      final b = _session(_cartDoc(id: 'cart/summary'), shared: checkout);
      var totals = 0;
      var items = 0;
      b.subscribe([
        ['state', 'cart', 'total'],
      ], () => totals++);
      b.subscribe([
        ['state', 'cart', 'items'],
      ], () => items++);
      a.write('cart.total', 3);
      expect((totals, items), (1, 0));
    });

    test('the value given to the shared state wins over the document', () {
      final checkout = TramaSharedState({
        'cart': {'total': 99},
      });
      final session = _session(_cartDoc(), shared: checkout);
      expect(session.read('cart.total'), 99);
      expect(session.stateSnapshot['cart'], {'total': 99});
    });

    test('without a shared state, or for keys not listed, the state is '
        'local', () {
      final alone = _session(_cartDoc());
      alone.write('cart.total', 1);
      expect(alone.read('cart.total'), 1);

      final checkout = TramaSharedState({'cart': 5});
      final unlisted = _session(_cartDoc(shared: const []), shared: checkout);
      unlisted.write('cart', 6);
      expect(checkout.read('cart'), 5);
    });

    test('state middlewares run once, in the screen that wrote', () {
      final calls = <String?>[];
      StateMiddleware trace() => StateMiddleware.of((write, next) {
        calls.add(write.screen);
        return next(write);
      });
      final registry = (TramaRegistry<void>()..stateMiddleware(trace()))
          .freeze();
      final checkout = TramaSharedState();
      final a = _session(
        _cartDoc(),
        shared: checkout,
        extensions: registry.extensions,
      );
      _session(
        _cartDoc(id: 'cart/summary'),
        shared: checkout,
        extensions: registry.extensions,
      );
      a.write('cart.total', 1);
      expect(calls, ['cart/items']);
      checkout.write('cart.total', 2);
      expect(calls, ['cart/items']);
    });

    test('replace keeps the shared keys', () {
      final checkout = TramaSharedState();
      final session = _session(_cartDoc(), shared: checkout);
      session.write('cart.total', 4);
      session.write('note', 'x');
      session.replace(_cartDoc());
      expect(session.read('note'), '');
      expect(session.read('cart.total'), 4);
      expect(checkout.read('cart.total'), 4);
    });

    test('a defer child shares the same state', () {
      final checkout = TramaSharedState();
      final parent = _session(_cartDoc(), shared: checkout);
      final child = parent.child(_cartDoc(id: 'cart/badge'));
      expect(child.shared, same(checkout));
      child.write('cart.total', 8);
      expect(parent.read('cart.total'), 8);
    });
  });

  group('TramaSession', () {
    test('listen follows a path until cancelled', () {
      final session = _session(_cartDoc());
      final seen = <Object?>[];
      final subscription = session.listen('cart.total', seen.add);
      session.write('note', 'x');
      session.write('cart.total', 1);
      subscription.cancel();
      session.write('cart.total', 2);
      expect(seen, [1]);
      expect(session.subscriptionCount, 0);
    });

    test('callMethod calls a method a node exposes', () async {
      final session = _session(_cartDoc());
      final exposed = session.exposeMethods('list', {
        'jumpTo': (args) => 'jumped to ${args['offset']}',
      });
      expect(
        await session.callMethod('list', 'jumpTo', args: {'offset': 0}),
        'jumped to 0',
      );
      await expectLater(
        session.callMethod('list', 'animateTo'),
        throwsA(
          isA<ActionException>().having(
            (e) => e.type,
            'type',
            'method-unknown',
          ),
        ),
      );
      exposed.remove();
      await expectLater(
        session.callMethod('list', 'jumpTo'),
        throwsA(
          isA<ActionException>().having(
            (e) => e.type,
            'type',
            'target-unknown',
          ),
        ),
      );
    });
  });

  group('the document', () {
    test('reads "shared"', () {
      expect(_cartDoc().shared, ['cart']);
      expect(_doc({}).shared, isEmpty);
    });

    test('refuses a "shared" that is not a list of unique keys', () {
      for (final shared in [
        'cart',
        [1],
        [''],
        ['cart', 'cart'],
      ]) {
        expect(
          () => _doc({'shared': shared}),
          throwsA(isA<TramaFormatException>()),
          reason: '$shared',
        );
      }
    });

    test('a shared key not declared in state is shared-unknown', () {
      final issues = tramaValidate(
        _doc({
          'state': {'cart': 0},
          'shared': ['cart', 'user'],
        }),
        coreCatalog,
      );
      expect(
        [for (final issue in issues) (issue.code, issue.path)],
        contains(('shared-unknown', 'shared[1]')),
      );
      expect(issues.where((issue) => issue.path == 'shared[0]'), isEmpty);
    });

    test('a hostSlot takes a name and one child', () {
      final issues = tramaValidate(
        TramaDocument.parse({
          'sdui': 1,
          'root': {
            'type': 'hostSlot',
            'children': [
              {'type': 'hostSlot', 'name': 'a'},
              {'type': 'hostSlot', 'name': 'b'},
            ],
          },
        }),
        coreCatalog,
      );
      expect(
        issues.map((issue) => issue.code),
        containsAll(['missing-prop', 'children']),
      );
    });
  });

  group('DSL', () {
    test('Screen.shared declares the state and lists it', () {
      final cart = dsl.state<Map<String, Object?>>('cart', {'total': 0});
      final json = InlineScreen(
        id: 'cart/summary',
        shared: [cart],
        build: () => const dsl.HostSlot(name: 'promo'),
      ).toJson();
      expect(json['state'], {
        'cart': {'total': 0},
      });
      expect(json['shared'], ['cart']);
      expect(json['root'], {'type': 'hostSlot', 'name': 'promo'});
      expect(TramaDocument.parse(json).shared, ['cart']);
    });

    test('a state shared twice is an AuthorException', () {
      final cart = dsl.state('cart', 0);
      expect(
        () => InlineScreen(
          id: 'cart/summary',
          shared: [cart, cart],
          build: () => const dsl.HostSlot(name: 'promo'),
        ).toJson(),
        throwsA(isA<dsl.AuthorException>()),
      );
    });

    test('HostSlot generates its child as the fallback', () {
      final json = InlineScreen(
        id: 'cart/summary',
        build: () => const dsl.HostSlot(
          name: 'promo',
          child: const dsl.HostSlot(name: 'inner'),
        ),
      ).toJson();
      expect(json['root'], {
        'type': 'hostSlot',
        'name': 'promo',
        'children': [
          {'type': 'hostSlot', 'name': 'inner'},
        ],
      });
      expect(
        () => InlineScreen(
          id: 'cart/summary',
          build: () => const dsl.HostSlot(name: ''),
        ).toJson(),
        throwsA(isA<dsl.AuthorException>()),
      );
    });
  });
}
