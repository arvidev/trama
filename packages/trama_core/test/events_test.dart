import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

class _Tela {
  _Tela(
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
      actions: {
        for (final MapEntry(:key, :value) in actions.entries)
          key: ActionDefinition(ActionSpec(key), value),
      },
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
      'path': 'inicios',
      'value': {r'$': 'inicios + [event]'},
    },
    {
      'do': 'app.espera',
      'finally': {
        'do': 'set',
        'path': 'fins',
        'value': {r'$': 'fins + [event]'},
      },
    },
    {
      'do': 'set',
      'path': 'feitos',
      'value': {r'$': 'feitos + [event]'},
    },
  ],
  'policy': policy,
  'debounce': ?debounce,
};

_Tela _tela(String policy, List<Completer<Object?>> gates, {int? debounce}) =>
    _Tela(
      {
        'state': {
          'inicios': <Object?>[],
          'fins': <Object?>[],
          'feitos': <Object?>[],
        },
        'on': {'busca': _handler(policy, debounce: debounce)},
      },
      actions: {
        'app.espera': (call) {
          final gate = Completer<Object?>();
          gates.add(gate);
          return gate.future;
        },
      },
    );

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  group('policy', () {
    test('drop é o padrão: lista simples vira handler drop', () {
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

    test('drop ignora disparos enquanto a sequência roda', () async {
      final gates = <Completer<Object?>>[];
      final tela = _tela('drop', gates);
      final primeiro = tela.fire('busca', 1);
      await _tick();
      final segundo = tela.fire('busca', 2);
      await _tick();
      expect(gates, hasLength(1));
      gates.single.complete(null);
      await Future.wait([primeiro, segundo]);
      expect(tela.read('inicios'), [1]);
      expect(tela.read('feitos'), [1]);

      final terceiro = tela.fire('busca', 3);
      await _tick();
      gates.last.complete(null);
      await terceiro;
      expect(tela.read('feitos'), [1, 3]);
      expect(tela.errors, isEmpty);
    });

    test('drop vale por dono: nós diferentes não se bloqueiam', () async {
      final gates = <Completer<Object?>>[];
      final tela = _tela('drop', gates);
      final a = Object();
      final b = Object();
      final runs = [tela.fire('busca', 1, a), tela.fire('busca', 2, b)];
      await _tick();
      expect(gates, hasLength(2));
      for (final gate in gates) {
        gate.complete(null);
      }
      await Future.wait(runs);
      expect(tela.read('feitos'), unorderedEquals([1, 2]));
    });

    test(
      'restart cancela a anterior, roda o finally dela e começa outra',
      () async {
        final gates = <Completer<Object?>>[];
        final cancelled = <bool>[];
        final tela = _Tela(
          {
            'state': {
              'inicios': <Object?>[],
              'fins': <Object?>[],
              'feitos': <Object?>[],
            },
            'on': {'busca': _handler('restart')},
          },
          actions: {
            'app.espera': (call) {
              final gate = Completer<Object?>();
              gates.add(gate);
              unawaited(call.cancelled.then((_) => cancelled.add(true)));
              return gate.future;
            },
          },
        );
        final primeiro = tela.fire('busca', 1);
        await _tick();
        final segundo = tela.fire('busca', 2);
        await primeiro;
        await _tick();
        expect(cancelled, [true]);
        expect(tela.read('fins'), [1]);
        expect(tela.read('inicios'), [1, 2]);
        gates.last.complete(null);
        gates.first.complete('tarde');
        await segundo;
        expect(tela.read('feitos'), [2]);
        expect(tela.read('fins'), [1, 2]);
        expect(tela.errors, isEmpty);
      },
    );

    test('restart em rajada só roda o último', () async {
      final gates = <Completer<Object?>>[];
      final tela = _tela('restart', gates);
      final runs = [
        tela.fire('busca', 1),
        tela.fire('busca', 2),
        tela.fire('busca', 3),
      ];
      await _tick();
      await _tick();
      expect(tela.read('inicios'), [1, 3]);
      gates.last.complete(null);
      await Future.wait(runs);
      expect(tela.read('feitos'), [3]);
    });

    test('queue roda um depois do outro, na ordem', () async {
      final gates = <Completer<Object?>>[];
      final tela = _tela('queue', gates);
      final runs = [
        tela.fire('busca', 1),
        tela.fire('busca', 2),
        tela.fire('busca', 3),
      ];
      for (var i = 0; i < 3; i++) {
        await _tick();
        expect(gates, hasLength(i + 1));
        gates.last.complete(null);
        await _tick();
      }
      await Future.wait(runs);
      expect(tela.read('inicios'), [1, 2, 3]);
      expect(tela.read('feitos'), [1, 2, 3]);
    });

    test('dispose cancela a fila e o que estiver rodando', () async {
      final gates = <Completer<Object?>>[];
      final tela = _tela('queue', gates);
      final runs = [tela.fire('busca', 1), tela.fire('busca', 2)];
      await _tick();
      tela.session.dispose();
      await Future.wait(runs);
      expect(tela.read('inicios'), [1]);
      expect(tela.read('fins'), [1]);
      expect(tela.read('feitos'), isEmpty);
      expect(tela.errors, isEmpty);
    });
  });

  group('debounce', () {
    test('agrupa disparos e roda só o último depois do intervalo', () {
      fakeAsync((async) {
        final gates = <Completer<Object?>>[];
        final tela = _tela('restart', gates, debounce: 300);
        var concluidos = 0;
        for (final letra in ['a', 'ab', 'abc']) {
          tela.fire('busca', letra).then((_) => concluidos++);
          async.elapse(const Duration(milliseconds: 100));
        }
        expect(tela.read('inicios'), isEmpty);
        async.elapse(const Duration(milliseconds: 199));
        expect(tela.read('inicios'), isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        expect(tela.read('inicios'), ['abc']);
        gates.single.complete(null);
        async.flushMicrotasks();
        expect(tela.read('feitos'), ['abc']);
        expect(concluidos, 3);
      });
    });

    test('depois do intervalo, um disparo novo abre outro grupo', () {
      fakeAsync((async) {
        final gates = <Completer<Object?>>[];
        final tela = _tela('queue', gates, debounce: 50);
        tela.fire('busca', 1);
        async.elapse(const Duration(milliseconds: 60));
        tela.fire('busca', 2);
        async.elapse(const Duration(milliseconds: 60));
        for (final gate in gates) {
          gate.complete(null);
        }
        async.flushMicrotasks();
        expect(tela.read('inicios'), [1, 2]);
      });
    });

    test('dispose descarta o disparo adiado', () {
      fakeAsync((async) {
        final gates = <Completer<Object?>>[];
        final tela = _tela('drop', gates, debounce: 300);
        var concluido = false;
        tela.fire('busca', 1).then((_) => concluido = true);
        tela.session.dispose();
        async.elapse(const Duration(seconds: 1));
        expect(concluido, true);
        expect(tela.read('inicios'), isEmpty);
      });
    });
  });

  group('dispatch', () {
    test('roda on.<nome> do documento com event = data', () async {
      final tela = _Tela({
        'state': {'saldo': 0},
        'on': {
          'saldo.atualizado': {
            'do': 'set',
            'path': 'saldo',
            'value': {r'$': 'event.valor'},
          },
        },
      });
      await tela.session.dispatch('saldo.atualizado', {'valor': 42});
      expect(tela.read('saldo'), 42);
      expect(tela.errors, isEmpty);
    });

    test('nome sem handler é ignorado', () async {
      final tela = _Tela({});
      await tela.session.dispatch('nada', 1);
      expect(tela.errors, isEmpty);
    });

    test('init e dispose não valem em dispatch', () {
      final tela = _Tela({
        'on': {
          'init': {'do': 'emit', 'name': 'x'},
        },
      });
      expect(() => tela.session.dispatch('init'), throwsArgumentError);
      expect(() => tela.session.dispatch('dispose'), throwsArgumentError);
    });

    test('segue a política do handler', () async {
      final gates = <Completer<Object?>>[];
      final tela = _tela('drop', gates);
      final runs = [
        tela.session.dispatch('busca', 1),
        tela.session.dispatch('busca', 2),
      ];
      await _tick();
      gates.single.complete(null);
      await Future.wait(runs);
      expect(tela.read('feitos'), [1]);
    });

    test('depois do dispose não roda nada', () async {
      final tela = _Tela({
        'on': {
          'x': {'do': 'set', 'path': 'y', 'value': 1},
        },
      });
      tela.session.dispose();
      await tela.session.dispatch('x');
      expect(tela.read('y'), isNull);
    });
  });
}
