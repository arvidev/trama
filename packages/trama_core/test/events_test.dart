import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

class _TestScreen {
  _TestScreen(
    Map<String, Object?> json, {
    Map<String, ActionHandler> actions = const {},
  }) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      functions: coreFunctionMap,
      actions: tramaActions({
        for (final MapEntry(:key, :value) in actions.entries)
          key: ActionDefinition(ActionSpec(key), value),
      }),
      onError: errors.add,
    );
  }

  late final TramaSession session;
  final List<TramaError> errors = [];

  EventHandler handler(String event) => session.document.on[event]!;

  Future<void> fire(String event, [Object? payload, Object? owner]) =>
      session.handle(
        handler(event),
        TramaSession.rootScope.child({'event': payload}),
        owner: owner,
      );

  Object? read(String path) => session.read(path);
}

Map<String, Object?> _handler(String policy, {int? debounce}) => {
  'do': [
    {
      'do': 'set',
      'path': 'starts',
      'value': {r'$': 'starts + [event]'},
    },
    {
      'do': 'app.wait',
      'finally': {
        'do': 'set',
        'path': 'ends',
        'value': {r'$': 'ends + [event]'},
      },
    },
    {
      'do': 'set',
      'path': 'finished',
      'value': {r'$': 'finished + [event]'},
    },
  ],
  'policy': policy,
  'debounce': ?debounce,
};

_TestScreen _screen(
  String policy,
  List<Completer<Object?>> gates, {
  int? debounce,
}) => _TestScreen(
  {
    'state': {
      'starts': <Object?>[],
      'ends': <Object?>[],
      'finished': <Object?>[],
    },
    'on': {'search': _handler(policy, debounce: debounce)},
  },
  actions: {
    'app.wait': (call) {
      final gate = Completer<Object?>();
      gates.add(gate);
      return gate.future;
    },
  },
);

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  group('policy', () {
    test('drop is the default: a plain list becomes a drop handler', () {
      final doc = TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'box'},
        'on': {
          'x': {'do': 'emit', 'name': 'a'},
        },
      });
      expect(doc.on['x']!.policy, EventPolicy.drop);
      expect(doc.on['x']!.debounce, isNull);
    });

    test('drop ignores triggers while the sequence runs', () async {
      final gates = <Completer<Object?>>[];
      final screen = _screen('drop', gates);
      final first = screen.fire('search', 1);
      await _tick();
      final second = screen.fire('search', 2);
      await _tick();
      expect(gates, hasLength(1));
      gates.single.complete(null);
      await Future.wait([first, second]);
      expect(screen.read('starts'), [1]);
      expect(screen.read('finished'), [1]);

      final third = screen.fire('search', 3);
      await _tick();
      gates.last.complete(null);
      await third;
      expect(screen.read('finished'), [1, 3]);
      expect(screen.errors, isEmpty);
    });

    test(
      'drop applies per owner: different nodes do not block each other',
      () async {
        final gates = <Completer<Object?>>[];
        final screen = _screen('drop', gates);
        final a = Object();
        final b = Object();
        final runs = [screen.fire('search', 1, a), screen.fire('search', 2, b)];
        await _tick();
        expect(gates, hasLength(2));
        for (final gate in gates) {
          gate.complete(null);
        }
        await Future.wait(runs);
        expect(screen.read('finished'), unorderedEquals([1, 2]));
      },
    );

    test(
      'restart cancels the previous one, runs its finally and starts another',
      () async {
        final gates = <Completer<Object?>>[];
        final cancelled = <bool>[];
        final screen = _TestScreen(
          {
            'state': {
              'starts': <Object?>[],
              'ends': <Object?>[],
              'finished': <Object?>[],
            },
            'on': {'search': _handler('restart')},
          },
          actions: {
            'app.wait': (call) {
              final gate = Completer<Object?>();
              gates.add(gate);
              unawaited(call.cancelled.then((_) => cancelled.add(true)));
              return gate.future;
            },
          },
        );
        final first = screen.fire('search', 1);
        await _tick();
        final second = screen.fire('search', 2);
        await first;
        await _tick();
        expect(cancelled, [true]);
        expect(screen.read('ends'), [1]);
        expect(screen.read('starts'), [1, 2]);
        gates.last.complete(null);
        gates.first.complete('late');
        await second;
        expect(screen.read('finished'), [2]);
        expect(screen.read('ends'), [1, 2]);
        expect(screen.errors, isEmpty);
      },
    );

    test('restart in a burst runs only the last', () async {
      final gates = <Completer<Object?>>[];
      final screen = _screen('restart', gates);
      final runs = [
        screen.fire('search', 1),
        screen.fire('search', 2),
        screen.fire('search', 3),
      ];
      await _tick();
      await _tick();
      expect(screen.read('starts'), [1, 3]);
      gates.last.complete(null);
      await Future.wait(runs);
      expect(screen.read('finished'), [3]);
    });

    test('queue runs one after another, in order', () async {
      final gates = <Completer<Object?>>[];
      final screen = _screen('queue', gates);
      final runs = [
        screen.fire('search', 1),
        screen.fire('search', 2),
        screen.fire('search', 3),
      ];
      for (var i = 0; i < 3; i++) {
        await _tick();
        expect(gates, hasLength(i + 1));
        gates.last.complete(null);
        await _tick();
      }
      await Future.wait(runs);
      expect(screen.read('starts'), [1, 2, 3]);
      expect(screen.read('finished'), [1, 2, 3]);
    });

    test('dispose cancels the queue and whatever is running', () async {
      final gates = <Completer<Object?>>[];
      final screen = _screen('queue', gates);
      final runs = [screen.fire('search', 1), screen.fire('search', 2)];
      await _tick();
      screen.session.dispose();
      await Future.wait(runs);
      expect(screen.read('starts'), [1]);
      expect(screen.read('ends'), [1]);
      expect(screen.read('finished'), isEmpty);
      expect(screen.errors, isEmpty);
    });
  });

  group('debounce', () {
    test('groups triggers and runs only the last after the interval', () {
      fakeAsync((async) {
        final gates = <Completer<Object?>>[];
        final screen = _screen('restart', gates, debounce: 300);
        var completedCount = 0;
        for (final letter in ['a', 'ab', 'abc']) {
          screen.fire('search', letter).then((_) => completedCount++);
          async.elapse(const Duration(milliseconds: 100));
        }
        expect(screen.read('starts'), isEmpty);
        async.elapse(const Duration(milliseconds: 199));
        expect(screen.read('starts'), isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        expect(screen.read('starts'), ['abc']);
        gates.single.complete(null);
        async.flushMicrotasks();
        expect(screen.read('finished'), ['abc']);
        expect(completedCount, 3);
      });
    });

    test('after the interval, a new trigger opens another group', () {
      fakeAsync((async) {
        final gates = <Completer<Object?>>[];
        final screen = _screen('queue', gates, debounce: 50);
        screen.fire('search', 1);
        async.elapse(const Duration(milliseconds: 60));
        screen.fire('search', 2);
        async.elapse(const Duration(milliseconds: 60));
        for (final gate in gates) {
          gate.complete(null);
        }
        async.flushMicrotasks();
        expect(screen.read('starts'), [1, 2]);
      });
    });

    test('dispose discards the deferred trigger', () {
      fakeAsync((async) {
        final gates = <Completer<Object?>>[];
        final screen = _screen('drop', gates, debounce: 300);
        var completed = false;
        screen.fire('search', 1).then((_) => completed = true);
        screen.session.dispose();
        async.elapse(const Duration(seconds: 1));
        expect(completed, true);
        expect(screen.read('starts'), isEmpty);
      });
    });
  });

  group('dispatch', () {
    test('runs on.<name> of the document with event = data', () async {
      final screen = _TestScreen({
        'state': {'balance': 0},
        'on': {
          'balance.updated': {
            'do': 'set',
            'path': 'balance',
            'value': {r'$': 'event.amount'},
          },
        },
      });
      await screen.session.dispatch('balance.updated', {'amount': 42});
      expect(screen.read('balance'), 42);
      expect(screen.errors, isEmpty);
    });

    test('a name without a handler is ignored', () async {
      final screen = _TestScreen({});
      await screen.session.dispatch('nothing', 1);
      expect(screen.errors, isEmpty);
    });

    test('init and dispose do not apply in dispatch', () {
      final screen = _TestScreen({
        'on': {
          'init': {'do': 'emit', 'name': 'x'},
        },
      });
      expect(() => screen.session.dispatch('init'), throwsArgumentError);
      expect(() => screen.session.dispatch('dispose'), throwsArgumentError);
    });

    test('follows the handler policy', () async {
      final gates = <Completer<Object?>>[];
      final screen = _screen('drop', gates);
      final runs = [
        screen.session.dispatch('search', 1),
        screen.session.dispatch('search', 2),
      ];
      await _tick();
      gates.single.complete(null);
      await Future.wait(runs);
      expect(screen.read('finished'), [1]);
    });

    test('nothing runs after dispose', () async {
      final screen = _TestScreen({
        'on': {
          'x': {'do': 'set', 'path': 'y', 'value': 1},
        },
      });
      screen.session.dispose();
      await screen.session.dispatch('x');
      expect(screen.read('y'), isNull);
    });
  });
}
