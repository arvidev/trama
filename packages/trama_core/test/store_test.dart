import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

TramaStore _store() => TramaStore(
  state: {
    'a': {'x': 1, 'y': 2},
    'b': {
      'z': [1, 2],
    },
    'list': [
      {'n': 1},
      {'n': 2},
    ],
    'm': {'1': 'single'},
    'counter': 0,
  },
  env: {'locale': 'fr'},
);

int Function() _listen(TramaStore store, List<TramaPath> deps) {
  var calls = 0;
  store.subscribe(deps, () => calls++);
  return () => calls;
}

void main() {
  group('reading', () {
    test('peek and read', () {
      final store = _store();
      expect(store.peek(['state', 'a', 'x']), 1);
      expect(store.peek(['state', 'list', 1, 'n']), 2);
      expect(store.peek(['state', 'list', 5]), isNull);
      expect(store.peek(['state', 'missing', 'x']), isNull);
      expect(store.peek(['env', 'locale']), 'fr');
    });

    test('read records the path in the tracker', () {
      final store = _store();
      final tracker = Tracker();
      store.read(['state', 'a', 'x'], tracker);
      store.read(['state', 'a', 'x'], tracker);
      expect(tracker.deps, [
        ['state', 'a', 'x'],
      ]);
    });
  });

  group('copy-on-path writes', () {
    test('what is not on the path keeps its identity', () {
      final store = _store();
      final state = store.state;
      final a = state['a'];
      final b = state['b'];
      final list = state['list'];
      store.write(['state', 'a', 'x'], 10);
      expect(store.peek(['state', 'a', 'x']), 10);
      expect(identical(store.state['b'], b), true);
      expect(identical(store.state['list'], list), true);
      expect(identical(store.state['a'], a), false);
      expect(identical(store.state, state), false);
    });

    test('the old value is not changed', () {
      final store = _store();
      final a = store.state['a']! as Map<String, Object?>;
      store.write(['state', 'a', 'x'], 10);
      expect(a['x'], 1);
    });

    test('a sibling inside a list keeps its identity', () {
      final store = _store();
      final list = store.state['list']! as List<Object?>;
      final first = list[0];
      store.write(['state', 'list', 1, 'n'], 20);
      final created = store.state['list']! as List<Object?>;
      expect(identical(created[0], first), true);
      expect(identical(created, list), false);
      expect((list[1]! as Map<String, Object?>)['n'], 2);
    });

    test('creates intermediate maps', () {
      final store = _store();
      store.write(['state', 'fresh', 'x', 'y'], 1);
      expect(store.state['fresh'], {
        'x': {'y': 1},
      });
    });

    test('an index equal to the length appends', () {
      final store = _store();
      store.write(['state', 'b', 'z', 2], 3);
      expect(store.peek(['state', 'b', 'z']), [1, 2, 3]);
    });

    test('an integer index on a missing value creates a list', () {
      final store = _store();
      store.write(['state', 'created', 0], 'a');
      expect(store.state['created'], ['a']);
    });

    test('an index beyond the length is an error', () {
      final store = _store();
      expect(() => store.write(['state', 'b', 'z', 3], 3), throwsStateError);
      expect(() => store.write(['state', 'b', 'z', -1], 3), throwsStateError);
      expect(store.peek(['state', 'b', 'z']), [1, 2]);
    });

    test('a text key on a list is an error', () {
      final store = _store();
      expect(() => store.write(['state', 'b', 'z', 'x'], 1), throwsStateError);
    });

    test('writing inside a primitive is an error', () {
      final store = _store();
      expect(
        () => store.write(['state', 'counter', 'x'], 1),
        throwsStateError,
      );
    });

    test('the root must be a map', () {
      final store = _store();
      expect(() => store.write(['state'], 1), throwsStateError);
      expect(() => store.write([], 1), throwsStateError);
    });
  });

  group('notification', () {
    test('whoever reads the written path is notified', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
    });

    test('whoever reads a prefix of the written path is notified', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      final root = _listen(store, [
        ['state'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
      expect(root(), 1);
    });

    test('whoever reads below the written path is notified', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      final deep = _listen(store, [
        ['state', 'list', 0, 'n'],
      ]);
      store.write(['state', 'a'], {'x': 9});
      store.write(['state', 'list'], <Object?>[]);
      expect(calls(), 1);
      expect(deep(), 1);
    });

    test('a write at the root notifies everyone on that root', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      final env = _listen(store, [
        ['env', 'locale'],
      ]);
      store.write(['state'], {'a': 1});
      expect(calls(), 1);
      expect(env(), 0);
    });

    test('a sibling path is not notified', () {
      final store = _store();
      final y = _listen(store, [
        ['state', 'a', 'y'],
      ]);
      final b = _listen(store, [
        ['state', 'b'],
      ]);
      final other = _listen(store, [
        ['state', 'list', 1],
      ]);
      final env = _listen(store, [
        ['env'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      store.write(['state', 'list', 0, 'n'], 5);
      expect(y(), 0);
      expect(b(), 0);
      expect(other(), 0);
      expect(env(), 0);
    });

    test('a subscriber with several paths is notified once', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
        ['state', 'a', 'x'],
        ['state'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
    });

    test('no notification when the primitive value does not change', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      store.write(['state', 'a', 'x'], 1);
      store.write(['state', 'absent'], null);
      expect(calls(), 0);
    });

    test('no notification when the same object is written', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      store.write(['state', 'a'], store.state['a']);
      expect(calls(), 0);
    });

    test(
      'an integer key on a map notifies whoever reads the same key as text',
      () {
        final store = _store();
        final calls = _listen(store, [
          ['state', 'm', '1'],
        ]);
        store.write(['state', 'm', 1], 'one');
        expect(store.peek(['state', 'm', '1']), 'one');
        expect(calls(), 1);
      },
    );

    test('env notifies only whoever reads env', () {
      final store = _store();
      final env = _listen(store, [
        ['env', 'locale'],
      ]);
      final state = _listen(store, [
        ['state'],
      ]);
      store.write(['env', 'locale'], 'en');
      expect(env(), 1);
      expect(state(), 0);
    });
  });

  group('batch', () {
    test('groups several writes into one notification', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
        ['state', 'b'],
      ]);
      store.batch(() {
        store.write(['state', 'a', 'x'], 5);
        store.write(['state', 'a', 'y'], 6);
        store.write(['state', 'b', 'z'], <Object?>[]);
        expect(calls(), 0);
      });
      expect(calls(), 1);
    });

    test('a nested batch notifies only at the end of the outermost', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      store.batch(() {
        store.batch(() => store.write(['state', 'a', 'x'], 5));
        expect(calls(), 0);
        store.write(['state', 'a', 'x'], 6);
      });
      expect(calls(), 1);
    });

    test('batch notifies even if the body throws', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      expect(
        () => store.batch(() {
          store.write(['state', 'a', 'x'], 5);
          throw StateError('failure');
        }),
        throwsStateError,
      );
      expect(calls(), 1);
    });

    test('whoever cancels inside the batch is not notified', () {
      final store = _store();
      var calls = 0;
      final subscription = store.subscribe([
        ['state', 'a'],
      ], () => calls++);
      store.batch(() {
        store.write(['state', 'a', 'x'], 5);
        subscription.cancel();
      });
      expect(calls, 0);
    });
  });

  group('cancel', () {
    test('after cancelling there is no notification', () {
      final store = _store();
      var calls = 0;
      final subscription = store.subscribe([
        ['state', 'a'],
        ['state', 'b'],
      ], () => calls++);
      expect(store.subscriptionCount, 1);
      subscription.cancel();
      subscription.cancel();
      expect(store.subscriptionCount, 0);
      store.write(['state', 'a', 'x'], 5);
      store.write(['state', 'b', 'z'], <Object?>[]);
      expect(calls, 0);
    });

    test('cancelling one does not affect the others', () {
      final store = _store();
      final s1 = store.subscribe([
        ['state', 'a'],
      ], () {});
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      s1.cancel();
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
      expect(store.subscriptionCount, 1);
    });

    test('cancelling during notification prevents a pending call', () {
      final store = _store();
      late Subscription second;
      var secondCalls = 0;
      store.subscribe([
        ['state', 'a'],
      ], () => second.cancel());
      second = store.subscribe([
        ['state', 'a'],
      ], () => secondCalls++);
      store.subscribe([
        ['state', 'a'],
      ], () => second.cancel());
      store.write(['state', 'a', 'x'], 5);
      expect(secondCalls, 0);
      store.write(['state', 'a', 'x'], 6);
      expect(secondCalls, 0);
    });
  });

  group('reset', () {
    test('replaces state and env and notifies once', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
        ['env', 'locale'],
      ]);
      store.reset(state: {'fresh': 1}, env: {'locale': 'en'});
      expect(store.state, {'fresh': 1});
      expect(store.env, {'locale': 'en'});
      expect(calls(), 1);
    });

    test('a state-only reset keeps env', () {
      final store = _store();
      store.reset(state: {'x': 1});
      expect(store.env, {'locale': 'fr'});
      expect(store.state, {'x': 1});
    });
  });

  test('formatPath', () {
    expect(formatPath(['state', 'a', 0, 'b']), 'state.a[0].b');
    expect(formatPath(['x']), 'x');
  });
}
