import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

class _Contexto implements ActionContext {
  const _Contexto(this.nome);
  final String nome;

  @override
  TramaNavigator? get navigator => null;
}

class _Harness {
  _Harness(
    Map<String, Object?> json, {
    Map<String, ActionHandler> actions = const {},
    Map<String, Object?> env = const {},
  }) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      env: env,
      functions: coreFunctionMap,
      actions: {
        for (final MapEntry(:key, :value) in actions.entries)
          key: ActionDefinition(ActionSpec(key), value),
      },
      onError: errors.add,
      onEvent: events.add,
    );
  }

  late final TramaSession session;
  final List<TramaError> errors = [];
  final List<TramaEvent> events = [];

  Future<void> run(String name, [Map<String, Object?> args = const {}]) =>
      session.run(name, args: args);

  Object? read(String path) => session.read(path);
}

void main() {
  group('set', () {
    test('escreve no estado avaliando o valor', () async {
      final h = _Harness({
        'state': {'contador': 0},
        'actions': {
          'inc': {
            'do': 'set',
            'path': 'contador',
            'value': {r'$': 'contador + 1'},
          },
        },
      });
      await h.run('inc');
      await h.run('inc');
      expect(h.read('contador'), 2);
      expect(h.errors, isEmpty);
    });

    test('caminho composto e índice vindo de variável', () async {
      final h = _Harness({
        'state': {
          'user': {'name': 'A'},
          'itens': [
            {'n': 0},
            {'n': 0},
          ],
        },
        'actions': {
          'a': [
            {'do': 'set', 'path': 'user.name', 'value': 'B'},
            {
              'do': 'set',
              'path': 'itens[i].n',
              'value': {r'$': 'i * 10'},
            },
          ],
        },
      });
      await h.run('a', {'i': 1});
      expect(h.read('user.name'), 'B');
      expect(h.read('itens[1].n'), 10);
      expect(h.read('itens[0].n'), 0);
    });

    test('valor composto com expressões em profundidade', () async {
      final h = _Harness({
        'state': {'x': 2},
        'actions': {
          'a': {
            'do': 'set',
            'path': 'obj',
            'value': {
              'fixo': 1,
              'lista': [
                {r'$': 'x'},
                {r'$': 'x * 2'},
              ],
            },
          },
        },
      });
      await h.run('a');
      expect(h.read('obj'), {
        'fixo': 1,
        'lista': [2, 4],
      });
    });

    test('set em variável com alias escreve na origem', () async {
      final h = _Harness({
        'state': {
          'itens': [
            {'nome': 'a'},
          ],
        },
        'actions': {
          'a': {'do': 'set', 'path': 'produto.nome', 'value': 'b'},
        },
      });
      final scope = TramaSession.rootScope.child(
        {'produto': h.read('itens[0]')},
        aliases: {
          'produto': ['state', 'itens', 0],
        },
      );
      await h.session.handle(
        EventHandler(h.session.document.actions['a']!),
        scope,
      );
      expect(h.read('itens[0].nome'), 'b');
      expect(h.errors, isEmpty);
    });
  });

  group('handleReturning', () {
    test('responde com o valor do return, lendo event', () async {
      final h = _Harness({
        'state': {'n': 0},
        'actions': {
          'a': [
            {
              'do': 'set',
              'path': 'n',
              'value': {r'$': 'n + 1'},
            },
            {
              'do': 'return',
              'value': {r'$': "event == 'endToStart'"},
            },
          ],
          'b': {'do': 'set', 'path': 'n', 'value': 10},
        },
      });
      final a = EventHandler(h.session.document.actions['a']!);
      expect(
        await h.session.handleReturning(
          a,
          TramaSession.rootScope.child({'event': 'endToStart'}),
        ),
        isTrue,
      );
      expect(
        await h.session.handleReturning(
          a,
          TramaSession.rootScope.child({'event': 'startToEnd'}),
        ),
        isFalse,
      );
      expect(h.read('n'), 2);
      expect(
        await h.session.handleReturning(
          EventHandler(h.session.document.actions['b']!),
          TramaSession.rootScope,
        ),
        isNull,
      );
      h.session.dispose();
      expect(
        await h.session.handleReturning(a, TramaSession.rootScope),
        isNull,
      );
    });
  });

  group('if', () {
    Map<String, Object?> doc() => {
      'state': {'x': 0, 'r': ''},
      'actions': {
        'a': {
          'do': 'if',
          'when': {r'$': 'x > 1'},
          'then': [
            {'do': 'set', 'path': 'r', 'value': 'then'},
          ],
          'else': {'do': 'set', 'path': 'r', 'value': 'else'},
        },
      },
    };

    test('executa then quando verdadeiro', () async {
      final h = _Harness(doc());
      h.session.write('x', 5);
      await h.run('a');
      expect(h.read('r'), 'then');
    });

    test('executa else quando falso', () async {
      final h = _Harness(doc());
      await h.run('a');
      expect(h.read('r'), 'else');
    });

    test('0 e texto vazio são verdadeiros', () async {
      final h = _Harness({
        'state': {'r': ''},
        'actions': {
          'a': {
            'do': 'if',
            'when': '0',
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'then');
    });

    test('sem else não faz nada quando falso', () async {
      final h = _Harness({
        'state': {'r': 'inicial'},
        'actions': {
          'a': {
            'do': 'if',
            'when': 'null',
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'inicial');
    });
  });

  group('if com when em texto', () {
    test(r'"when": "x > 1" com x = 0 executa o else', () async {
      final h = _Harness({
        'state': {'x': 0, 'r': ''},
        'actions': {
          'a': {
            'do': 'if',
            'when': 'x > 1',
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
            'else': {'do': 'set', 'path': 'r', 'value': 'else'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'else');
      h.session.write('x', 2);
      await h.run('a');
      expect(h.read('r'), 'then');
    });

    test('isNotEmpty(trim(nova)) com texto vazio não executa o then', () async {
      final h = _Harness({
        'state': {'nova': '  ', 'itens': <Object?>[]},
        'actions': {
          'adicionar': {
            'do': 'if',
            'when': 'isNotEmpty(trim(nova))',
            'then': {
              'do': 'set',
              'path': 'itens',
              'value': {r'$': 'append(itens, nova)'},
            },
          },
        },
      });
      await h.run('adicionar');
      expect(h.read('itens'), isEmpty);
    });

    test('false constante executa o else', () async {
      final h = _Harness({
        'actions': {
          'a': {
            'do': 'if',
            'when': false,
            'else': {'do': 'set', 'path': 'r', 'value': 'else'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'else');
    });

    test('erro na condição faz a ação falhar', () async {
      final h = _Harness({
        'actions': {
          'a': {
            'do': 'if',
            'when': "-'a'",
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), isNull);
      expect(h.errors.single.kind, ErrorKind.action);
      expect(h.errors.single.source, 'actions.a');
    });
  });

  group('run', () {
    test('executa ação nomeada com args como variáveis locais', () async {
      final h = _Harness({
        'state': {'x': 5, 'total': 0},
        'actions': {
          'soma': {
            'do': 'set',
            'path': 'total',
            'value': {r'$': 'a + b'},
          },
          'chama': {
            'do': 'run',
            'name': 'soma',
            'args': {
              'a': 1,
              'b': {r'$': 'x'},
            },
          },
        },
      });
      await h.run('chama');
      expect(h.read('total'), 6);
      expect(h.errors, isEmpty);
    });

    test('args avaliados no escopo de quem chama', () async {
      final h = _Harness({
        'state': {'total': 0},
        'actions': {
          'dobra': {
            'do': 'set',
            'path': 'total',
            'value': {r'$': 'v * 2'},
          },
          'chama': {
            'do': 'run',
            'name': 'dobra',
            'args': {
              'v': {r'$': 'event'},
            },
          },
        },
      });
      await h.run('chama', {'event': 21});
      expect(h.read('total'), 42);
    });

    test('a ação chamada roda antes da próxima', () async {
      final ordem = <String>[];
      final h = _Harness(
        {
          'actions': {
            'interna': {'do': 'marca', 'v': 'interna'},
            'externa': [
              {'do': 'run', 'name': 'interna'},
              {'do': 'marca', 'v': 'depois'},
            ],
          },
        },
        actions: {
          'marca': (call) async {
            await Future<void>.delayed(Duration.zero);
            ordem.add(call.string('v')!);
            return null;
          },
        },
      );
      await h.run('externa');
      expect(ordem, ['interna', 'depois']);
    });

    test('run para ação inexistente lança ArgumentError', () {
      final h = _Harness({});
      expect(() => h.run('nada'), throwsArgumentError);
    });
  });

  group('return', () {
    test('run com as recebe o valor do return', () async {
      final h = _Harness({
        'state': {'total': 0},
        'actions': {
          'dobro': {
            'do': 'return',
            'value': {r'$': 'n * 2'},
          },
          'usa': [
            {
              'do': 'run',
              'name': 'dobro',
              'args': {'n': 21},
              'as': 'r',
            },
            {
              'do': 'set',
              'path': 'total',
              'value': {r'$': 'r'},
            },
          ],
        },
      });
      await h.run('usa');
      expect(h.read('total'), 42);
      expect(h.errors, isEmpty);
    });

    test('return encerra só a ação nomeada, inclusive dentro de if', () async {
      final h = _Harness({
        'state': {'passos': <Object?>[]},
        'actions': {
          'escolhe': [
            {
              'do': 'if',
              'when': {r'$': 'n > 0'},
              'then': [
                {'do': 'return', 'value': 'positivo'},
              ],
            },
            {
              'do': 'set',
              'path': 'passos',
              'value': {r'$': "append(passos, 'não positivo')"},
            },
            {'do': 'return', 'value': 'outro'},
          ],
          'usa': [
            {
              'do': 'run',
              'name': 'escolhe',
              'args': {'n': 1},
              'as': 'a',
            },
            {
              'do': 'run',
              'name': 'escolhe',
              'args': {'n': 0},
              'as': 'b',
            },
            {
              'do': 'set',
              'path': 'passos',
              'value': {r'$': 'append(append(passos, a), b)'},
            },
          ],
        },
      });
      await h.run('usa');
      expect(h.read('passos'), ['não positivo', 'positivo', 'outro']);
    });

    test('sem return, run com as recebe null', () async {
      final h = _Harness({
        'state': {'r': 'antes'},
        'actions': {
          'vazia': <Object?>[],
          'usa': [
            {'do': 'run', 'name': 'vazia', 'as': 'x'},
            {
              'do': 'set',
              'path': 'r',
              'value': {r'$': 'x'},
            },
          ],
        },
      });
      await h.run('usa');
      expect(h.read('r'), isNull);
    });

    test('run devolve o valor do return', () async {
      final h = _Harness({
        'actions': {
          'soma': {
            'do': 'return',
            'value': {r'$': 'a + b'},
          },
        },
      });
      expect(await h.session.run('soma', args: {'a': 1, 'b': 2}), 3);
    });

    test('return num evento encerra a lista', () async {
      final h = _Harness({
        'state': {'x': 0},
        'on': {
          'init': [
            {'do': 'return'},
            {'do': 'set', 'path': 'x', 'value': 1},
          ],
        },
      });
      await h.session.start();
      expect(h.read('x'), 0);
      expect(h.errors, isEmpty);
    });

    test('return não cai no onError', () async {
      final h = _Harness({
        'actions': {
          'a': [
            {
              'do': 'return',
              'value': 1,
              'onError': {'do': 'emit', 'name': 'erro'},
            },
          ],
        },
      });
      expect(await h.session.run('a'), 1);
      expect(h.events, isEmpty);
    });
  });

  group('emit', () {
    test('entrega evento com nome e dado ao host', () async {
      final h = _Harness({
        'state': {'id': 7},
        'actions': {
          'a': {
            'do': 'emit',
            'name': 'compra',
            'data': {
              'produto': {r'$': 'id'},
            },
          },
          'b': {'do': 'emit', 'name': 'simples'},
        },
      });
      await h.run('a');
      await h.run('b');
      expect(h.events, hasLength(2));
      expect(h.events[0].name, 'compra');
      expect(h.events[0].data, {'produto': 7});
      expect(h.events[1].name, 'simples');
      expect(h.events[1].data, isNull);
    });
  });

  group('ações do host', () {
    test('assíncrona com as alimentando a ação seguinte', () async {
      ActionCall? recebida;
      final h = _Harness(
        {
          'state': {'cupom': 'ABC', 'desconto': 0},
          'actions': {
            'aplicar': [
              {
                'do': 'http',
                'url': '/cupom',
                'body': {
                  'codigo': {r'$': 'cupom'},
                },
                'as': 'r',
              },
              {
                'do': 'if',
                'when': {r'$': 'r.valido'},
                'then': [
                  {
                    'do': 'set',
                    'path': 'desconto',
                    'value': {r'$': 'r.valor'},
                  },
                ],
              },
            ],
          },
        },
        actions: {
          'http': (call) async {
            recebida = call;
            await Future<void>.delayed(const Duration(milliseconds: 1));
            return {'valido': true, 'valor': 10};
          },
        },
      );
      await h.run('aplicar');
      expect(recebida!.name, 'http');
      expect(recebida!.string('url'), '/cupom');
      expect(recebida!['body'], {'codigo': 'ABC'});
      expect(h.read('desconto'), 10);
      expect(h.errors, isEmpty);
    });

    test('ação síncrona também alimenta as', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {'do': 'pega', 'as': 'v'},
              {
                'do': 'set',
                'path': 'r',
                'value': {r'$': 'v + 1'},
              },
            ],
          },
        },
        actions: {'pega': (_) => 41},
      );
      await h.run('a');
      expect(h.read('r'), 42);
    });

    test('helpers de ActionCall', () async {
      ActionCall? recebida;
      final h = _Harness(
        {
          'actions': {
            'a': {'do': 'x', 'n': 2.5, 's': 3, 'f': 0, 'nada': null},
          },
        },
        actions: {'x': (call) => recebida = call},
      );
      await h.session.run('a', context: const _Contexto('ctx'));
      expect(recebida!.number('n'), 2.5);
      expect(recebida!.number('s'), 3);
      expect(recebida!.string('s'), '3');
      expect(recebida!.string('nada'), isNull);
      expect(recebida!.flag('f'), true);
      expect(recebida!.flag('nada'), false);
      expect((recebida!.context as _Contexto).nome, 'ctx');
    });
  });

  group('ActionCall.state', () {
    test('o handler lê e escreve no estado da tela', () async {
      final h = _Harness(
        {
          'state': {
            'user': {'name': 'Ana'},
            'total': 1,
          },
          'actions': {
            'a': {'do': 'app.copia'},
          },
        },
        env: {'locale': 'pt'},
        actions: {
          'app.copia': (call) {
            call.state.write(
              'copia',
              '${call.state.read('user.name')}/${call.state.read('env.locale')}',
            );
            call.state.write('total', (call.state.read('total')! as int) + 1);
            return null;
          },
        },
      );
      await h.run('a');
      expect(h.read('copia'), 'Ana/pt');
      expect(h.read('total'), 2);
      expect(h.errors, isEmpty);
    });

    test('write em env falha como erro da ação', () async {
      final h = _Harness(
        {
          'actions': {
            'a': {'do': 'app.env'},
          },
        },
        actions: {'app.env': (call) => call.state.write('env.locale', 'en')},
      );
      await h.run('a');
      expect(h.errors.single.kind, ErrorKind.action);
    });
  });

  group('documentId', () {
    test('a sessão preenche o id da tela nos erros que reporta', () async {
      final h = _Harness({
        'id': 'exemplo/home',
        'actions': {
          'a': {'do': 'falha'},
        },
      });
      await h.run('a');
      h.session.evaluateSafe(TramaExpr.parse("-'a'"), TramaSession.rootScope);
      h.session.report(
        const TramaError(kind: ErrorKind.build, message: 'do renderizador'),
      );
      expect(h.errors, hasLength(3));
      expect(h.errors.map((e) => e.documentId), everyElement('exemplo/home'));
      expect(h.errors.last.message, 'do renderizador');
      expect(h.errors.last.kind, ErrorKind.build);
      expect('${h.errors.last}', contains('screen exemplo/home'));
    });

    test('mantém o documentId de quem já preencheu', () {
      final h = _Harness({'id': 'exemplo/home'});
      h.session.report(
        const TramaError(
          kind: ErrorKind.defer,
          message: 'filho',
          documentId: 'ofertas/destaque',
        ),
      );
      expect(h.errors.single.documentId, 'ofertas/destaque');
    });

    test('documento sem id deixa documentId nulo', () async {
      final h = _Harness({
        'actions': {
          'a': {'do': 'falha'},
        },
      });
      await h.run('a');
      expect(h.errors.single.documentId, isNull);
    });
  });

  group('erros em ações', () {
    test('onError recebe error.message e a sequência continua', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {
                'do': 'http',
                'as': 'r',
                'onError': [
                  {
                    'do': 'set',
                    'path': 'erro',
                    'value': {r'$': 'error.message'},
                  },
                ],
              },
              {
                'do': 'set',
                'path': 'depois',
                'value': {r'$': 'r ?? "sem resultado"'},
              },
            ],
          },
        },
        actions: {'http': (_) async => throw ActionException('cupom inválido')},
      );
      await h.run('a');
      expect(h.read('erro'), 'cupom inválido');
      expect(h.read('depois'), 'sem resultado');
      expect(h.errors, isEmpty);
    });

    test('onError recebe data da ActionException', () async {
      final h = _Harness(
        {
          'actions': {
            'a': {
              'do': 'http',
              'onError': {
                'do': 'set',
                'path': 'codigo',
                'value': {r'$': 'error.data.status'},
              },
            },
          },
        },
        actions: {
          'http': (_) => throw ActionException('falhou', data: {'status': 404}),
        },
      );
      await h.run('a');
      expect(h.read('codigo'), 404);
    });

    test('falha sem onError interrompe a sequência e reporta', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {'do': 'http'},
              {'do': 'set', 'path': 'depois', 'value': true},
            ],
          },
        },
        actions: {'http': (_) async => throw StateError('rede caiu')},
      );
      await h.run('a');
      expect(h.read('depois'), isNull);
      expect(h.errors, hasLength(1));
      expect(h.errors.single.kind, ErrorKind.action);
      expect(h.errors.single.message, contains('rede caiu'));
      expect(h.errors.single.source, 'actions.a[0]');
      expect(h.errors.single.cause, isA<StateError>());
    });

    test('falha dentro de run interrompe também quem chamou', () async {
      final h = _Harness(
        {
          'actions': {
            'interna': {'do': 'falha'},
            'externa': [
              {'do': 'run', 'name': 'interna'},
              {'do': 'set', 'path': 'depois', 'value': true},
            ],
          },
        },
        actions: {'falha': (_) => throw ActionException('x')},
      );
      await h.run('externa');
      expect(h.read('depois'), isNull);
      expect(h.errors, hasLength(1));
    });

    test('ação desconhecida é reportada como action', () async {
      final h = _Harness({
        'actions': {
          'a': [
            {'do': 'navegar', 'to': '/x'},
            {'do': 'set', 'path': 'depois', 'value': true},
          ],
        },
      });
      await h.run('a');
      expect(h.read('depois'), isNull);
      expect(h.errors.single.kind, ErrorKind.action);
      expect(h.errors.single.message, contains('navegar'));
    });

    test('erro de expressão em argumento faz a ação falhar', () async {
      final h = _Harness({
        'actions': {
          'a': {
            'do': 'set',
            'path': 'x',
            'value': {r'$': "-'a'"},
            'onError': {
              'do': 'set',
              'path': 'erro',
              'value': {r'$': 'error.message'},
            },
          },
        },
      });
      await h.run('a');
      expect(h.read('x'), isNull);
      expect(h.read('erro'), isA<String>());
      expect(h.read('erro'), isNotEmpty);
    });

    test('falha dentro de onError é reportada', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {
                'do': 'falha',
                'onError': {'do': 'falha'},
              },
              {'do': 'set', 'path': 'depois', 'value': true},
            ],
          },
        },
        actions: {'falha': (_) => throw ActionException('x')},
      );
      await h.run('a');
      expect(h.errors, hasLength(1));
      expect(h.read('depois'), isNull);
    });
  });

  group('read, write e setEnv', () {
    test('read avalia caminho e write escreve', () {
      final h = _Harness({
        'state': {
          'user': {'name': 'A'},
        },
      });
      expect(h.read('user.name'), 'A');
      h.session.write('user.name', 'B');
      expect(h.read('user.name'), 'B');
      h.session.write('novo.campo', 1);
      expect(h.read('novo'), {'campo': 1});
    });

    test('write notifica quem leu o caminho', () {
      final h = _Harness({
        'state': {
          'user': {'name': 'A'},
          'm': {'1': 'um'},
        },
      });
      final tracker = Tracker();
      h.session.evaluate(
        TramaExpr.parse('user.name + m[1]'),
        TramaSession.rootScope,
        tracker: tracker,
      );
      var calls = 0;
      h.session.subscribe(tracker.deps, () => calls++);
      h.session.write('user.name', 'B');
      expect(calls, 1);
      h.session.write('m[1]', 'one');
      expect(h.read('m[1]'), 'one');
      expect(calls, 2);
    });

    test('setEnv altera env e notifica', () {
      final h = _Harness({}, env: {'locale': 'pt'});
      expect(h.read('env.locale'), 'pt');
      var calls = 0;
      h.session.subscribe([
        ['env', 'locale'],
      ], () => calls++);
      h.session.setEnv('locale', 'en');
      expect(h.read('env.locale'), 'en');
      expect(calls, 1);
    });

    test('env é somente leitura para o documento', () async {
      final h = _Harness(
        {
          'actions': {
            'a': {'do': 'set', 'path': 'env.locale', 'value': 'en'},
          },
        },
        env: {'locale': 'pt'},
      );
      expect(
        () => h.session.write('env.locale', 'en'),
        throwsA(isA<ExpressionException>()),
      );
      await h.run('a');
      expect(h.read('env.locale'), 'pt');
      expect(h.errors.single.kind, ErrorKind.action);
    });

    test('variável local não pode ser escrita', () async {
      final h = _Harness({
        'actions': {
          'a': {'do': 'set', 'path': 'v', 'value': 2},
        },
      });
      await h.run('a', {'v': 1});
      expect(h.read('v'), isNull);
      expect(h.errors.single.kind, ErrorKind.action);
    });
  });

  group('replace', () {
    Map<String, Object?> v1() => {
      'sdui': 1,
      'state': {'a': 1, 'b': 1},
      'functions': {'f': '() => "v1"'},
      'root': {'type': 'box'},
    };

    Map<String, Object?> v2() => {
      'sdui': 1,
      'state': {'b': 2, 'c': 2},
      'functions': {'f': '() => "v2"'},
      'actions': {
        'x': {'do': 'emit', 'name': 'v2'},
      },
      'root': {'type': 'text'},
    };

    TramaSession build() => TramaSession(
      document: TramaDocument.parse(v1()),
      functions: coreFunctionMap,
    );

    test('sem keepState volta ao estado inicial do novo documento', () {
      final session = build()..write('a', 10);
      final novo = TramaDocument.parse(v2());
      session.replace(novo);
      expect(identical(session.document, novo), true);
      expect(session.read('state'), {'b': 2, 'c': 2});
      expect(
        session.evaluate(TramaExpr.parse('f()'), TramaSession.rootScope),
        'v2',
      );
    });

    test('com keepState mantém valores e acrescenta chaves novas', () {
      final session = build()..write('b', 10);
      session.replace(TramaDocument.parse(v2()), keepState: true);
      expect(session.read('b'), 10);
      expect(session.read('c'), 2);
      expect(
        session.evaluate(TramaExpr.parse('f()'), TramaSession.rootScope),
        'v2',
      );
    });

    test('replace notifica assinantes do estado', () {
      final session = build();
      var calls = 0;
      session.subscribe([
        ['state', 'a'],
      ], () => calls++);
      session.replace(TramaDocument.parse(v2()));
      expect(calls, 1);
    });

    test('ações do novo documento ficam disponíveis', () async {
      final events = <TramaEvent>[];
      final session = TramaSession(
        document: TramaDocument.parse(v1()),
        onEvent: events.add,
      )..replace(TramaDocument.parse(v2()));
      await session.run('x');
      expect(events.single.name, 'v2');
    });
  });

  group('ciclo de vida', () {
    test('start executa on.init', () async {
      final h = _Harness({
        'on': {
          'init': [
            {'do': 'emit', 'name': 'tela_aberta'},
            {'do': 'set', 'path': 'iniciado', 'value': true},
          ],
        },
      });
      await h.session.start();
      expect(h.events.single.name, 'tela_aberta');
      expect(h.read('iniciado'), true);
    });

    test('start sem on.init não faz nada', () async {
      final h = _Harness({});
      await h.session.start();
      expect(h.events, isEmpty);
      expect(h.errors, isEmpty);
    });

    test('dispose executa on.dispose', () async {
      final h = _Harness({
        'on': {
          'dispose': {'do': 'emit', 'name': 'saindo'},
        },
      });
      h.session.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(h.events.single.name, 'saindo');
      expect(h.session.isDisposed, true);
    });

    test(
      'sequência em andamento para no próximo passo depois de dispose',
      () async {
        final gate = Completer<Object?>();
        final h = _Harness(
          {
            'state': {'x': 0},
            'actions': {
              'seq': [
                {'do': 'pausa'},
                {'do': 'set', 'path': 'x', 'value': 1},
              ],
            },
          },
          actions: {'pausa': (_) => gate.future},
        );
        final running = h.run('seq');
        await Future<void>.delayed(Duration.zero);
        h.session.dispose();
        expect(h.session.isDisposed, true);
        gate.complete(null);
        await running;
        expect(h.read('x'), 0);
        expect(h.errors, isEmpty);
      },
    );

    test(
      'sequência para depois de dispose mesmo com on.dispose assíncrono',
      () async {
        final gate = Completer<Object?>();
        final nunca = Completer<Object?>();
        final h = _Harness(
          {
            'state': {'x': 0},
            'actions': {
              'seq': [
                {'do': 'pausa'},
                {'do': 'set', 'path': 'x', 'value': 1},
              ],
            },
            'on': {
              'dispose': {'do': 'salvar'},
            },
          },
          actions: {'pausa': (_) => gate.future, 'salvar': (_) => nunca.future},
        );
        final running = h.run('seq');
        await Future<void>.delayed(Duration.zero);
        h.session.dispose();
        gate.complete(null);
        await running;
        expect(h.read('x'), 0);
      },
    );

    test('nova sequência depois de dispose não executa nada', () async {
      final h = _Harness({
        'actions': {
          'a': {'do': 'emit', 'name': 'x'},
        },
      });
      h.session.dispose();
      await h.run('a');
      expect(h.events, isEmpty);
    });

    test('dispose duas vezes executa on.dispose uma vez', () async {
      final h = _Harness({
        'on': {
          'dispose': {'do': 'emit', 'name': 'saindo'},
        },
      });
      h.session
        ..dispose()
        ..dispose();
      await Future<void>.delayed(Duration.zero);
      expect(h.events, hasLength(1));
    });
  });

  group('avaliação', () {
    test('evaluateSafe devolve null e reporta', () {
      final h = _Harness({});
      final value = h.session.evaluateSafe(
        TramaExpr.parse("-'a'"),
        TramaSession.rootScope,
        nodeId: 'titulo',
      );
      expect(value, isNull);
      final error = h.errors.single;
      expect(error.kind, ErrorKind.expression);
      expect(error.nodeId, 'titulo');
      expect(error.source, "-'a'");
      expect(error.message, isNotEmpty);
    });

    test('evaluateSafe devolve o valor quando não há erro', () {
      final h = _Harness({
        'state': {'x': 2},
      });
      expect(
        h.session.evaluateSafe(
          TramaExpr.parse('x * 2'),
          TramaSession.rootScope,
        ),
        4,
      );
      expect(h.errors, isEmpty);
    });

    test('evaluateSafe com recursão sem fim devolve null e reporta', () {
      final h = _Harness({
        'functions': {'f': '() => f()'},
      });
      expect(
        h.session.evaluateSafe(TramaExpr.parse('f()'), TramaSession.rootScope),
        isNull,
      );
      expect(h.errors.single.kind, ErrorKind.expression);
    });

    test('resolve avalia valores compostos e isola erros por item', () {
      final h = _Harness({
        'state': {'x': 3},
        'root': {
          'type': 'box',
          'estilo': {
            'a': {r'$': 'x'},
            'b': [
              1,
              {r'$': "-'a'"},
            ],
          },
        },
      });
      final value = h.session.resolve(
        h.session.document.root.props['estilo']!,
        TramaSession.rootScope,
        nodeId: 'r',
      );
      expect(value, {
        'a': 3,
        'b': [1, null],
      });
      expect(h.errors.single.kind, ErrorKind.expression);
    });

    test('resolve estrito lança', () {
      final h = _Harness({
        'root': {
          'type': 'box',
          'v': {r'$': "-'a'"},
        },
      });
      expect(
        () => h.session.resolve(
          h.session.document.root.props['v']!,
          TramaSession.rootScope,
          strict: true,
        ),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('estado inicial da sessão não é o mapa do documento', () {
      final doc = TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'state': {'a': 1},
        'root': {'type': 'box'},
      });
      TramaSession(document: doc).write('a', 2);
      expect(doc.initialState, {'a': 1});
      expect(TramaSession(document: doc).read('a'), 1);
    });
  });
}
