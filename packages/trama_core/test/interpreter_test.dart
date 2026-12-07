import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

enum _Cor { azul }

class _Ponto {
  const _Ponto(this.x, this.cor);
  final int x;
  final _Cor cor;
  Map<String, Object?> toJson() => {'x': x, 'filho': _Filho(x * 2)};
}

class _Filho {
  const _Filho(this.y);
  final int y;
  Map<String, Object?> toJson() => {'y': y};
}

class _Opaco {
  const _Opaco();
}

class _Evento {
  const _Evento();
  Map<String, Object?> toJson() => {
    'cor': _Cor.azul,
    'quando': DateTime.utc(2026, 11, 18),
    'itens': {_Cor.azul: const _Filho(3)},
    'vazio': null,
  };
}

class _Lista {
  const _Lista();
  List<Object?> toJson() => [_Cor.azul, const _Evento()];
}

class _Recursivo {
  const _Recursivo();
  Object toJson() => this;
}

class _ToJsonCampo {
  const _ToJsonCampo();
  final int toJson = 1;
}

class _Tela {
  _Tela(
    Map<String, Object?> json, {
    List<ActionDefinition> actions = const [],
  }) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      functions: coreFunctionMap,
      actions: {for (final action in actions) action.spec.name: action},
      onError: errors.add,
    );
  }

  late final TramaSession session;
  final List<TramaError> errors = [];

  Future<Object?> run(String name) => session.run(name);

  Object? read(String path) => session.read(path);
}

ActionDefinition _action(
  String name,
  ActionHandler handler, {
  bool sensitive = false,
  Duration? timeout,
}) => ActionDefinition(
  ActionSpec(name, sensitive: sensitive, timeout: timeout),
  handler,
);

Map<String, Object?> _guarda(String path) => {
  'do': 'set',
  'path': path,
  'value': {r'$': 'error'},
};

void main() {
  group('finally', () {
    Map<String, Object?> doc(Map<String, Object?> step) => {
      'state': {'carregando': false, 'ordem': <Object?>[]},
      'actions': {
        'a': [
          {'do': 'set', 'path': 'carregando', 'value': true},
          {
            ...step,
            'finally': [
              {'do': 'set', 'path': 'carregando', 'value': false},
              {
                'do': 'set',
                'path': 'ordem',
                'value': {r'$': "ordem + ['finally']"},
              },
            ],
          },
          {
            'do': 'set',
            'path': 'ordem',
            'value': {r'$': "ordem + ['depois']"},
          },
        ],
      },
    };

    test('roda depois do sucesso, antes do passo seguinte', () async {
      final tela = _Tela(
        doc({'do': 'app.ok'}),
        actions: [_action('app.ok', (_) => 1)],
      );
      await tela.run('a');
      expect(tela.read('carregando'), false);
      expect(tela.read('ordem'), ['finally', 'depois']);
    });

    test('roda depois do onError', () async {
      final tela = _Tela(
        doc({
          'do': 'app.falha',
          'onError': {
            'do': 'set',
            'path': 'ordem',
            'value': {r'$': "ordem + ['onError']"},
          },
        }),
        actions: [_action('app.falha', (_) => throw ActionException('x'))],
      );
      await tela.run('a');
      expect(tela.read('ordem'), ['onError', 'finally', 'depois']);
      expect(tela.errors, isEmpty);
    });

    test('roda quando a falha sem onError encerra a sequência', () async {
      final tela = _Tela(
        doc({'do': 'app.falha'}),
        actions: [_action('app.falha', (_) => throw ActionException('x'))],
      );
      await tela.run('a');
      expect(tela.read('carregando'), false);
      expect(tela.read('ordem'), ['finally']);
      expect(tela.errors.single.kind, ErrorKind.action);
    });

    test('roda quando a sequência é cancelada', () async {
      final gate = Completer<Object?>();
      final tela = _Tela(
        doc({'do': 'app.espera'}),
        actions: [_action('app.espera', (_) => gate.future)],
      );
      final running = tela.run('a');
      await Future<void>.delayed(Duration.zero);
      expect(tela.read('carregando'), true);
      tela.session.dispose();
      await running;
      expect(tela.read('carregando'), false);
      expect(tela.read('ordem'), ['finally']);
      expect(tela.errors, isEmpty);
    });

    test('não vê o resultado do passo e o return passa por ele', () async {
      final tela = _Tela({
        'actions': {
          'a': [
            {
              'do': 'if',
              'when': true,
              'then': {'do': 'return', 'value': 7},
              'finally': {'do': 'set', 'path': 'f', 'value': true},
            },
            {'do': 'set', 'path': 'nunca', 'value': true},
          ],
        },
      });
      expect(await tela.run('a'), 7);
      expect(tela.read('f'), true);
      expect(tela.read('nunca'), isNull);
    });
  });

  group('forma do erro', () {
    Future<Object?> erro(
      ActionHandler handler, {
      bool sensitive = false,
      Map<String, Object?> args = const {},
    }) async {
      final tela = _Tela(
        {
          'actions': {
            'a': {'do': 'app.x', ...args, 'onError': _guarda('erro')},
          },
        },
        actions: [_action('app.x', handler, sensitive: sensitive)],
      );
      await tela.run('a');
      expect(tela.errors, isEmpty);
      return tela.read('erro');
    }

    test('padrão: type action, message e data nulo', () async {
      expect(await erro((_) => throw StateError('quebrou')), {
        'type': 'action',
        'message': 'quebrou',
        'data': null,
      });
    });

    test('ActionException do host leva type e data', () async {
      expect(
        await erro(
          (_) => throw ActionException(
            'não encontrado',
            type: 'http',
            data: {'status': 404},
          ),
        ),
        {
          'type': 'http',
          'message': 'não encontrado',
          'data': {'status': 404},
        },
      );
    });

    test('erro de expressão no argumento tem type expression', () async {
      final value = await erro(
        (_) => null,
        args: {
          'v': {r'$': "-'a'"},
        },
      );
      expect((value! as Map)['type'], 'expression');
    });

    test('ActionException sem type explícito é action', () {
      expect(ActionException('x').type, 'action');
    });
  });

  group('normalização do resultado', () {
    Future<Object?> resultado(Object? value) async {
      final tela = _Tela(
        {
          'actions': {
            'a': [
              {'do': 'app.x', 'as': 'r', 'onError': _guarda('erro')},
              {
                'do': 'set',
                'path': 'saida',
                'value': {r'$': 'r'},
              },
            ],
          },
        },
        actions: [_action('app.x', (_) async => value)],
      );
      await tela.run('a');
      return tela.read('erro') ?? tela.read('saida');
    }

    test('tipos JSON passam sem cópia', () async {
      final mapa = {
        'a': [1, 'b', true, null, 2.5],
      };
      expect(await resultado(mapa), same(mapa));
    });

    test('enum vira name e DateTime vira ISO-8601', () async {
      expect(await resultado(_Cor.azul), 'azul');
      expect(
        await resultado(DateTime.utc(2026, 11, 18, 9, 30)),
        '2026-11-18T09:30:00.000Z',
      );
    });

    test('mapas, conjuntos e chaves não texto, recursivamente', () async {
      expect(
        await resultado({
          _Cor.azul: {1, 2},
          3: [DateTime.utc(2026)],
        }),
        {
          'azul': [1, 2],
          '3': ['2026-01-01T00:00:00.000Z'],
        },
      );
    });

    test('objeto com toJson, inclusive aninhado', () async {
      expect(await resultado(const _Ponto(2, _Cor.azul)), {
        'x': 2,
        'filho': {'y': 4},
      });
      expect(await resultado([const _Filho(1)]), [
        {'y': 1},
      ]);
    });

    test(
      'o retorno de toJson é normalizado: enum e DateTime dentro dele',
      () async {
        expect(await resultado(const _Evento()), {
          'cor': 'azul',
          'quando': '2026-11-18T00:00:00.000Z',
          'itens': {
            'azul': {'y': 3},
          },
          'vazio': null,
        });
        expect(await resultado(const _Lista()), [
          'azul',
          {
            'cor': 'azul',
            'quando': '2026-11-18T00:00:00.000Z',
            'itens': {
              'azul': {'y': 3},
            },
            'vazio': null,
          },
        ]);
      },
    );

    test(
      'toJson que devolve o próprio objeto para no limite de níveis',
      () async {
        final erro = await resultado(const _Recursivo()) as Map;
        expect(erro['type'], 'action');
        expect(erro['message'], contains('levels'));
      },
    );

    test('toJson que não é método vira erro action', () async {
      final erro = await resultado(const _ToJsonCampo()) as Map;
      expect(erro['type'], 'action');
      expect(erro['message'], contains('_ToJsonCampo'));
    });

    test('outro tipo vira erro action claro', () async {
      final erro = await resultado(const _Opaco()) as Map;
      expect(erro['type'], 'action');
      expect(erro['message'], contains('_Opaco'));
      expect(erro['message'], contains('toJson'));
    });

    test('resultado síncrono também é normalizado', () async {
      final tela = _Tela(
        {
          'actions': {
            'b': [
              {'do': 'app.x', 'as': 'r'},
              {
                'do': 'return',
                'value': {r'$': 'r'},
              },
            ],
          },
        },
        actions: [_action('app.x', (_) => _Cor.azul)],
      );
      expect(await tela.run('b'), 'azul');
    });
  });

  group('sensitive', () {
    test('argumentos e resultado ficam fora do erro relatado', () async {
      final tela = _Tela(
        {
          'state': {'senha': 'segredo-123'},
          'actions': {
            'a': {
              'do': 'app.login',
              'senha': {r'$': 'senha'},
            },
          },
        },
        actions: [
          _action(
            'app.login',
            (call) => throw StateError('senha ${call['senha']} recusada'),
            sensitive: true,
          ),
        ],
      );
      await tela.run('a');
      final error = tela.errors.single;
      expect(error.message, isNot(contains('segredo-123')));
      expect(error.message, contains('app.login'));
      expect(error.message, contains('sensitive'));
      expect(error.cause, isNull);
      expect('$error', isNot(contains('segredo-123')));
    });

    test('resultado não JSON não aparece no erro', () async {
      final tela = _Tela(
        {
          'actions': {
            'a': {'do': 'app.token'},
          },
        },
        actions: [_action('app.token', (_) => const _Opaco(), sensitive: true)],
      );
      await tela.run('a');
      expect(tela.errors.single.message, isNot(contains('_Opaco')));
      expect(tela.errors.single.cause, isNull);
    });

    test('onError recebe mensagem genérica, mas a do host passa', () async {
      Future<Object?> erro(Object exception) async {
        final tela = _Tela(
          {
            'actions': {
              'a': {
                'do': 'app.login',
                'senha': 'segredo-123',
                'onError': _guarda('erro'),
              },
            },
          },
          actions: [
            _action('app.login', (_) => throw exception, sensitive: true),
          ],
        );
        await tela.run('a');
        return tela.read('erro');
      }

      expect(await erro(StateError('segredo-123')), {
        'type': 'action',
        'message': 'action "app.login" failed',
        'data': null,
      });
      expect(await erro(ActionException('senha inválida', type: 'auth')), {
        'type': 'auth',
        'message': 'senha inválida',
        'data': null,
      });
    });
  });

  group('timeout', () {
    test('prazo estourado vira erro timeout e cancela a chamada', () {
      fakeAsync((async) {
        ActionCall? recebida;
        final tela = _Tela(
          {
            'actions': {
              'a': [
                {'do': 'app.lenta', 'as': 'r', 'onError': _guarda('erro')},
                {
                  'do': 'set',
                  'path': 'saida',
                  'value': {r'$': 'r'},
                },
              ],
            },
          },
          actions: [
            _action('app.lenta', (call) {
              recebida = call;
              return Completer<Object?>().future;
            }, timeout: const Duration(milliseconds: 300)),
          ],
        );
        var done = false;
        tela.run('a').then((_) => done = true);
        async.elapse(const Duration(milliseconds: 299));
        expect(done, false);
        expect(recebida!.isCancelled, false);
        async.elapse(const Duration(milliseconds: 1));
        expect(done, true);
        expect(recebida!.isCancelled, true);
        expect((tela.read('erro')! as Map)['type'], 'timeout');
        expect((tela.read('erro')! as Map)['message'], contains('300 ms'));
        expect(tela.read('saida'), isNull);
        expect(tela.errors, isEmpty);
      });
    });

    test('sem timeout no spec, a ação pode demorar o quanto for', () {
      fakeAsync((async) {
        final tela = _Tela(
          {
            'actions': {
              'a': [
                {'do': 'app.lenta', 'as': 'r'},
                {
                  'do': 'set',
                  'path': 'saida',
                  'value': {r'$': 'r'},
                },
              ],
            },
          },
          actions: [
            _action(
              'app.lenta',
              (_) => Future<Object?>.delayed(const Duration(hours: 2), () => 1),
            ),
          ],
        );
        tela.run('a');
        async.elapse(const Duration(hours: 2));
        expect(tela.read('saida'), 1);
        expect(tela.errors, isEmpty);
      });
    });
  });

  group('cancelamento', () {
    test(
      'dispose cancela a chamada, descarta o resultado e cala o erro',
      () async {
        final gate = Completer<Object?>();
        ActionCall? recebida;
        var cancelou = false;
        final tela = _Tela(
          {
            'actions': {
              'a': [
                {
                  'do': 'app.espera',
                  'as': 'r',
                  'onError': {'do': 'set', 'path': 'tratou', 'value': true},
                },
                {
                  'do': 'set',
                  'path': 'saida',
                  'value': {r'$': 'r'},
                },
              ],
            },
          },
          actions: [
            _action('app.espera', (call) {
              recebida = call;
              call.cancelled.then((_) => cancelou = true);
              return gate.future;
            }),
          ],
        );
        final running = tela.run('a');
        await Future<void>.delayed(Duration.zero);
        tela.session.dispose();
        expect(recebida!.isCancelled, true);
        await running;
        expect(cancelou, true);
        gate.completeError(StateError('tarde demais'));
        await Future<void>.delayed(Duration.zero);
        expect(tela.read('saida'), isNull);
        expect(tela.read('tratou'), isNull);
        expect(tela.errors, isEmpty);
      },
    );

    test(
      'erro lançado pelo host depois do cancelamento não chama onError',
      () async {
        final tela = _Tela(
          {
            'actions': {
              'a': {
                'do': 'app.x',
                'onError': {'do': 'set', 'path': 'tratou', 'value': true},
              },
            },
          },
          actions: [
            _action('app.x', (call) async {
              await call.cancelled;
              throw ActionException('cancelada');
            }),
          ],
        );
        final running = tela.run('a');
        await Future<void>.delayed(Duration.zero);
        tela.session.dispose();
        await running;
        await Future<void>.delayed(Duration.zero);
        expect(tela.read('tratou'), isNull);
        expect(tela.errors, isEmpty);
      },
    );
  });

  group('ActionCall', () {
    test('state lê e escreve; context vem de quem disparou', () async {
      ActionCall? recebida;
      final tela = _Tela(
        {
          'state': {'n': 1},
          'actions': {
            'a': {'do': 'app.x'},
          },
        },
        actions: [
          _action('app.x', (call) {
            recebida = call;
            call.state.write('n', (call.state.read('n')! as int) + 1);
            return null;
          }),
        ],
      );
      await tela.session.run('a');
      expect(tela.read('n'), 2);
      expect(recebida!.context, same(ActionContext.none));
      expect(recebida!.isCancelled, false);
    });

    test('pode ser montado à mão para testar um handler', () async {
      final token = CancelToken();
      final call = ActionCall(name: 'app.x', args: {'n': 2}, token: token);
      expect(call.number('n'), 2);
      expect(call.state.read('qualquer'), isNull);
      expect(() => call.state.write('x', 1), throwsStateError);
      token.cancel();
      expect(call.isCancelled, true);
      await call.cancelled;
    });
  });
}
