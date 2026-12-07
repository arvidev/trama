import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/screen.dart';

enum _Nivel { alto }

ActionMiddleware _trace(List<String> log, String name) =>
    ActionMiddleware.of((invocation, next) async {
      log.add('$name>${invocation.name}');
      final result = await next(invocation);
      log.add('<$name');
      return result;
    });

Map<String, Object?> _chama(
  String name, {
  Map<String, Object?> args = const {},
}) => {
  'actions': {
    'a': [
      {
        'do': name,
        ...args,
        'as': 'r',
        'onError': {
          'do': 'set',
          'path': 'erro',
          'value': {r'$': 'error'},
        },
      },
      {
        'do': 'return',
        'value': {r'$': 'r'},
      },
    ],
  },
};

void main() {
  test('ordem de registro: o primeiro é o mais externo', () async {
    final log = <String>[];
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r
        ..action(
          action('app.x', (call) {
            log.add('handler');
            return 1;
          }),
        )
        ..actionMiddleware(_trace(log, 'a'))
        ..actionMiddleware(_trace(log, 'b')),
    );
    expect(await tela.run('a'), 1);
    expect(log, ['a>app.x', 'b>app.x', 'handler', '<b', '<a']);
  });

  test('vê nome, spec, args, estado, contexto e cancelamento', () async {
    ActionInvocation? seen;
    final tela = TestScreen(
      {
        'id': 'ns/tela',
        'state': {'n': 5},
        ..._chama(
          'app.x',
          args: {
            'v': {r'$': 'n + 1'},
          },
        ),
      },
      setup: (r) => r
        ..action(
          action(
            'app.x',
            (call) => call['v'],
            timeout: const Duration(seconds: 1),
          ),
        )
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) {
            seen = invocation;
            return next(invocation);
          }),
        ),
    );
    expect(await tela.run('a'), 6);
    final invocation = seen!;
    expect(invocation.name, 'app.x');
    expect(invocation.spec.timeout, const Duration(seconds: 1));
    expect(invocation.args, {'v': 6});
    expect(invocation.state.read('n'), 5);
    expect(invocation.context, same(ActionContext.none));
    expect(invocation.screen, 'ns/tela');
    expect(invocation.isCancelled, isFalse);
  });

  test('curto-circuito: o handler não roda e o valor volta em as', () async {
    var ran = false;
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => ran = true))
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) async => 'negado'),
        ),
    );
    expect(await tela.run('a'), 'negado');
    expect(ran, isFalse);
  });

  test('altera os args que o handler recebe', () async {
    final tela = TestScreen(
      _chama('app.eco', args: {'v': 1}),
      setup: (r) => r
        ..action(action('app.eco', (call) => call.args))
        ..actionMiddleware(
          ActionMiddleware.of(
            (invocation, next) => next(
              invocation.copyWith(args: {...invocation.args, 'extra': true}),
            ),
          ),
        ),
    );
    expect(await tela.run('a'), {'v': 1, 'extra': true});
  });

  test('altera o resultado, que ainda é normalizado para JSON', () async {
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => 1))
        ..actionMiddleware(
          ActionMiddleware.of(
            (invocation, next) async => {
              'antes': await next(invocation),
              'nivel': _Nivel.alto,
            },
          ),
        ),
    );
    expect(await tela.run('a'), {'antes': 1, 'nivel': 'alto'});
  });

  test('exceção do middleware cai no onError do documento', () async {
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => 1))
        ..actionMiddleware(
          ActionMiddleware.of(
            (invocation, next) =>
                throw ActionException('sem permissão', type: 'permission'),
          ),
        ),
    );
    await tela.run('a');
    expect(tela.read('erro'), {
      'type': 'permission',
      'message': 'sem permissão',
      'data': null,
    });
    expect(tela.errors, isEmpty);
  });

  test('middleware vê e trata a exceção do handler', () async {
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => throw ActionException('rede')))
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) async {
            try {
              return await next(invocation);
            } on ActionException catch (error) {
              return 'tratado: ${error.message}';
            }
          }),
        ),
    );
    expect(await tela.run('a'), 'tratado: rede');
  });

  test('retentativa chama o handler de novo', () async {
    var attempts = 0;
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r
        ..action(
          action('app.x', (_) {
            attempts++;
            if (attempts < 3) throw ActionException('instável');
            return attempts;
          }),
        )
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) async {
            for (var i = 0; ; i++) {
              try {
                return await next(invocation);
              } on ActionException {
                if (i == 4) rethrow;
              }
            }
          }),
        ),
    );
    expect(await tela.run('a'), 3);
    expect(attempts, 3);
  });

  test('o timeout fica dentro: cada tentativa ganha prazo novo', () {
    fakeAsync((async) {
      var attempts = 0;
      final cancelled = <bool>[];
      final tela = TestScreen(
        _chama('app.lenta'),
        setup: (r) => r
          ..action(
            action('app.lenta', (call) {
              attempts++;
              final mine = attempts;
              unawaited(call.cancelled.then((_) => cancelled.add(true)));
              return Future<Object?>.delayed(
                Duration(milliseconds: mine == 1 ? 500 : 50),
                () => 'ok $mine',
              );
            }, timeout: const Duration(milliseconds: 100)),
          )
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) async {
              try {
                return await next(invocation);
              } on ActionException catch (error) {
                if (error.type != 'timeout') rethrow;
                return next(invocation);
              }
            }),
          ),
      );
      Object? result;
      unawaited(tela.run('a').then((value) => result = value));
      async.elapse(const Duration(milliseconds: 200));
      expect(result, 'ok 2');
      expect(attempts, 2);
      expect(cancelled, [true]);
    });
  });

  test('um middleware lento não é cortado pelo timeout do spec', () {
    fakeAsync((async) {
      final tela = TestScreen(
        _chama('app.x'),
        setup: (r) => r
          ..action(
            action(
              'app.x',
              (_) => 'feito',
              timeout: const Duration(milliseconds: 100),
            ),
          )
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) async {
              await Future<void>.delayed(const Duration(seconds: 1));
              return next(invocation);
            }),
          ),
      );
      Object? result;
      unawaited(tela.run('a').then((value) => result = value));
      async.elapse(const Duration(seconds: 2));
      expect(result, 'feito');
    });
  });

  test('cancelamento da tela descarta o resultado do pipeline', () async {
    final gate = Completer<Object?>();
    var sawCancel = false;
    final tela = TestScreen(
      {
        'actions': {
          'a': [
            {'do': 'app.x', 'as': 'r'},
            {'do': 'set', 'path': 'depois', 'value': true},
          ],
        },
      },
      setup: (r) => r
        ..action(action('app.x', (_) => gate.future))
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) {
            unawaited(invocation.cancelled.then((_) => sawCancel = true));
            return next(invocation);
          }),
        ),
    );
    final running = tela.run('a');
    await Future<void>.delayed(Duration.zero);
    tela.session.dispose();
    gate.complete(1);
    await running;
    expect(sawCancel, isTrue);
    expect(tela.read('depois'), isNull);
    expect(tela.errors, isEmpty);
  });

  test('sem middleware: handler síncrono roda na hora, sem pipeline', () async {
    final tela = TestScreen(
      _chama('app.x'),
      setup: (r) => r..action(action('app.x', (_) => _Nivel.alto)),
    );
    expect(tela.snapshot.extensions.actions, isNull);
    expect(await tela.run('a'), 'alto');
  });

  test('o pipeline é montado uma vez no freeze e dividido pelas sessões', () {
    final registry = TramaRegistry<void>()
      ..actionMiddleware(ActionMiddleware.of((i, next) => next(i)));
    final snapshot = registry.freeze();
    expect(snapshot.extensions.actions, isNotNull);
    expect(snapshot.extensions.actions!.length, 1);
    expect(
      identical(registry.freeze().extensions, snapshot.extensions),
      isTrue,
    );
    registry.actionMiddleware(ActionMiddleware.of((i, next) => next(i)));
    expect(registry.freeze().extensions.actions!.length, 2);
  });

  test(
    'ações nomeadas (run) e passos do SDK não passam pelo middleware',
    () async {
      final names = <String>[];
      final tela = TestScreen(
        {
          'actions': {
            'a': [
              {'do': 'set', 'path': 'x', 'value': 1},
              {'do': 'run', 'name': 'b'},
            ],
            'b': {'do': 'app.x'},
          },
        },
        setup: (r) => r
          ..action(action('app.x', (_) => null))
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) {
              names.add(invocation.name);
              return next(invocation);
            }),
          ),
      );
      await tela.run('a');
      expect(names, ['app.x']);
    },
  );
}
