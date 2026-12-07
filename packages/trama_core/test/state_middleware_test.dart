import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/screen.dart';

StateMiddleware _upper = StateMiddleware.of(
  (write, next) => next(
    write.value is String
        ? write.withValue((write.value! as String).toUpperCase())
        : write,
  ),
);

StateMiddleware _noNegative = StateMiddleware.of(
  (write, next) => write.value is num && (write.value! as num) < 0
      ? StateWrite.veto
      : next(write),
);

TestScreen _screen({List<StateMiddleware> middlewares = const []}) =>
    TestScreen(
      {
        'id': 'ns/form',
        'state': {
          'nome': 'a',
          'n': 0,
          'itens': [
            {'q': 1},
          ],
        },
        'actions': {
          'nome': {
            'do': 'set',
            'path': 'nome',
            'value': {r'$': 'event'},
          },
          'n': {
            'do': 'set',
            'path': 'n',
            'value': {r'$': 'event'},
          },
          'host': {
            'do': 'app.escreve',
            'path': {r'$': 'event.path'},
            'value': {r'$': 'event.value'},
          },
        },
      },
      setup: (r) {
        r.action(
          action('app.escreve', (call) {
            call.state.write(call.string('path')!, call['value']);
            return null;
          }),
        );
        for (final middleware in middlewares) {
          r.stateMiddleware(middleware);
        }
      },
    );

void main() {
  group('transformação', () {
    test('em set', () async {
      final tela = _screen(middlewares: [_upper]);
      await tela.run('nome', {'event': 'maria'});
      expect(tela.read('nome'), 'MARIA');
    });

    test('em bind (assign)', () {
      final tela = _screen(middlewares: [_upper]);
      final stored = tela.session.assign(
        TramaExpr.parse('nome'),
        TramaSession.rootScope,
        'joão',
      );
      expect(tela.read('nome'), 'JOÃO');
      expect(stored, 'JOÃO');
    });

    test('em state.write de ação e em write do app', () async {
      final tela = _screen(middlewares: [_upper]);
      await tela.run('host', {
        'event': {'path': 'nome', 'value': 'ana'},
      });
      expect(tela.read('nome'), 'ANA');
      tela.session.write('nome', 'bia');
      expect(tela.read('nome'), 'BIA');
    });

    test('vê caminho, valor antigo e tela', () {
      final writes = <StateWrite>[];
      Object? during;
      final tela = _screen(
        middlewares: [
          StateMiddleware.of((write, next) {
            writes.add(write);
            during = write.state.read('itens[0].q');
            return next(write);
          }),
        ],
      );
      tela.session.write('itens[0].q', 2);
      final write = writes.single;
      expect(write.path, 'itens[0].q');
      expect(write.segments, ['itens', 0, 'q']);
      expect(write.key, 'itens');
      expect(write.old, 1);
      expect(write.value, 2);
      expect(write.screen, 'ns/form');
      expect(during, 1);
      expect(tela.read('itens[0].q'), 2);
    });
  });

  group('veto', () {
    test('em set a escrita não acontece', () async {
      final tela = _screen(middlewares: [_noNegative]);
      await tela.run('n', {'event': 3});
      await tela.run('n', {'event': -1});
      expect(tela.read('n'), 3);
    });

    test('em bind a escrita não acontece e ninguém é notificado', () {
      final tela = _screen(middlewares: [_noNegative]);
      var notified = 0;
      tela.session.subscribe(const [
        ['state', 'n'],
      ], () => notified++);
      final target = TramaExpr.parse('n');
      expect(tela.session.assign(target, TramaSession.rootScope, -5), 0);
      expect(tela.read('n'), 0);
      expect(notified, 0);
      expect(tela.session.assign(target, TramaSession.rootScope, 5), 5);
      expect(notified, 1);
    });

    test('em state.write de ação', () async {
      final tela = _screen(middlewares: [_noNegative]);
      await tela.run('host', {
        'event': {'path': 'n', 'value': -2},
      });
      expect(tela.read('n'), 0);
    });
  });

  test('ordem: o primeiro registrado é o mais externo', () {
    final log = <String>[];
    StateMiddleware trace(String name) => StateMiddleware.of((write, next) {
      log.add('$name>${write.value}');
      final value = next(write);
      log.add('<$name$value');
      return value;
    });
    final tela = _screen(middlewares: [trace('a'), _upper, trace('b')]);
    tela.session.write('nome', 'x');
    expect(log, ['a>x', 'b>X', '<bX', '<aX']);
  });

  test('exceção do middleware falha a escrita, que cai no onError', () async {
    final tela = TestScreen(
      {
        'state': {'n': 0},
        'actions': {
          'a': {
            'do': 'set',
            'path': 'n',
            'value': 1,
            'onError': {
              'do': 'set',
              'path': 'erro',
              'value': {r'$': 'error.message'},
            },
          },
        },
      },
      setup: (r) => r.stateMiddleware(
        StateMiddleware.of(
          (write, next) =>
              write.key == 'n' ? throw StateError('bloqueado') : next(write),
        ),
      ),
    );
    await tela.run('a');
    expect(tela.read('n'), 0);
    expect(tela.read('erro'), 'bloqueado');
  });

  test('setEnv e replace não passam pelo middleware', () {
    final writes = <String>[];
    final tela = _screen(
      middlewares: [
        StateMiddleware.of((write, next) {
          writes.add(write.path);
          return next(write);
        }),
      ],
    );
    tela.session.setEnv('tema', 'escuro');
    expect(tela.read('env.tema'), 'escuro');
    tela.session.replace(tela.session.document);
    expect(writes, isEmpty);
  });

  test('escrita do estado inteiro chega com caminho vazio', () {
    final writes = <StateWrite>[];
    final tela = _screen(
      middlewares: [
        StateMiddleware.of((write, next) {
          writes.add(write);
          return next(write);
        }),
      ],
    );
    tela.session.write('state', {'nome': 'z'});
    expect(writes.single.key, isNull);
    expect(writes.single.path, '');
    expect(tela.read('nome'), 'z');
  });

  test('sem middleware nem observador, não há pipeline de estado', () {
    final tela = _screen();
    expect(tela.snapshot.extensions.state, isNull);
    tela.session.write('nome', 'b');
    expect(tela.read('nome'), 'b');
  });
}
