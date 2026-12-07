// These tests check the JSON of each form of the DSL: ForEach without key,
// requests without onError and parameters only declared, on purpose.
// ignore_for_file: trama_lint/missing_foreach_key, trama_lint/unhandled_request_error, trama_lint/unused_param

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';

const _api = ServiceSpec('teste.api');

final _catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(services: const [_api]),
]);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Map<String, Object?> _x(String source) => {r'$': source};

Map<String, Object?> _roundTrip(
  Screen screen, {
  Map<String, Map<String, Prop>> screens = const {},
}) {
  final json = jsonDecode(jsonEncode(screen.toJson())) as Map<String, Object?>;
  final document = TramaDocument.parse(json);
  expect(tramaValidate(document, _catalog, screens: screens), isEmpty);
  return json;
}

Screen _tap(
  Action actions, {
  List<ParamRef<Object?>> params = const [],
}) => Screen(
  id: 'teste/tela',
  params: params,
  build: () => FilledButton(onPressed: actions, child: const Text('x')),
);

Object? _tapJson(Screen screen) {
  final root = _roundTrip(screen)['root']! as Map<String, Object?>;
  return (root['on']! as Map<String, Object?>)['pressed'];
}

final contador = state('contador', 0);
final quantidade = state('quantidade', 2);

final rotulo = DocFunction<String>(
  'rotulo',
  (Expr<num> n) => when(n.eq(1), '1 clique', '$n cliques'),
);

void main() {
  group('DocFunction', () {
    test('é emitida uma vez em functions e chamada por nome', () {
      final total = DocFunction<num>(
        'total',
        (Expr<num> preco, Expr<num> qtd) => preco * qtd,
      );
      final agora = DocFunction<String>('agora', () => 'sempre');
      final json = _roundTrip(
        Screen(
          id: 'teste/funcoes',
          build: () => Column(
            children: [
              Text(rotulo(contador)),
              Text(rotulo(quantidade)),
              Text('Total: ${total(quantidade, 2.5)}'),
              Text(agora()),
            ],
          ),
        ),
      );
      expect(json['functions'], {
        'rotulo': "_1 => _1 == 1 ? '1 clique' : '\${_1} cliques'",
        'total': '(_1, _2) => _1 * _2',
        'agora': "() => 'sempre'",
      });
      final children = (json['root']! as Map)['children'] as List;
      expect(
        [for (final c in children) (c as Map)['data']],
        [
          _x('rotulo(contador)'),
          _x('rotulo(quantidade)'),
          _x(r"'Total: ${total(quantidade, 2.5)}'"),
          _x('agora()'),
        ],
      );
      expect(json['state'], {'contador': 0, 'quantidade': 2});
    });

    test('pode ler estado, chamar outra função e usar lambdas', () {
      final lista = state<List<Object?>>('lista', [1, 2]);
      final dobro = DocFunction<num>('dobro', (Expr<num> n) => n * 2);
      final somaDobros = DocFunction<List<Object?>>(
        'somaDobros',
        (Expr<List<Object?>> xs) => xs.map(dobro.call),
      );
      final json = _roundTrip(
        Screen(
          id: 'teste/funcoes',
          build: () => Text('${somaDobros(lista)} de $contador'),
        ),
      );
      expect(json['functions'], {
        'somaDobros': '_1 => map(_1, _2 => dobro(_2))',
        'dobro': '_1 => _1 * 2',
      });
    });

    test('mesma função usada dentro de NamedAction é emitida uma vez', () {
      final acao = NamedAction(
        'acao',
        build: (_) => contador.set(rotulo(contador)),
      );
      final json = _roundTrip(_tap(acao));
      expect((json['functions']! as Map).keys, ['rotulo']);
    });

    test('erros: aridade, item do ForEach, nome e função embutida', () {
      expect(
        () => _tap(contador.set(rotulo(1, 2))).toJson(),
        _authorError('takes 1 argument and got 2'),
      );
      final captura = DocFunction<Object?>('captura', (Expr<Object?> x) => x);
      final itens = state<List<Object?>>('itens', [1]);
      final usaItem = Screen(
        id: 'teste/tela',
        build: () => Column(
          children: [
            ForEach(
              itens,
              (item) => Text(DocFunction<String>('ruim', () => '$item').call()),
            ),
          ],
        ),
      );
      expect(usaItem.toJson, _authorError('DocFunction "ruim"'));
      expect(captura.arity, 1);
      expect(
        () => DocFunction<num>('len', (Expr<num> n) => n),
        _authorError('built-in function'),
      );
      expect(
        () => DocFunction<num>('a.b', (Expr<num> n) => n),
        _authorError('is invalid'),
      );
      expect(
        () => DocFunction<num>(
          'muitos',
          (
            Expr<num> a,
            Expr<num> b,
            Expr<num> c,
            Expr<num> d,
            Expr<num> e,
            Expr<num> f,
            Expr<num> g,
          ) => a,
        ),
        _authorError('up to six'),
      );
    });

    test('duas funções com o mesmo nome e corpos diferentes', () {
      final a = DocFunction<num>('f', (Expr<num> n) => n + 1);
      final b = DocFunction<num>('f', (Expr<num> n) => n + 2);
      expect(
        () => _tap(Do.all([contador.set(a(1)), contador.set(b(1))])).toJson(),
        _authorError('two DocFunction "f"'),
      );
    });
  });

  group('NamedAction<T> e Return', () {
    test('run ... as recebe o valor do return', () {
      final dobro = NamedAction<int>(
        'dobro',
        params: ['n'],
        build: (p) => Return(p<int>('n') * 2),
      );
      final r = local<int>('r');
      final json = _roundTrip(
        _tap(
          Do.all([
            dobro({'n': contador}, result: r),
            contador.set(r),
          ]),
        ),
      );
      expect(json['actions'], {
        'dobro': [
          {'do': 'return', 'value': _x('n * 2')},
        ],
      });
      final tap = (json['root']! as Map)['on'] as Map;
      expect(tap['pressed'], [
        {
          'do': 'run',
          'name': 'dobro',
          'args': {'n': _x('contador')},
          'as': 'r',
        },
        {'do': 'set', 'path': 'contador', 'value': _x('r')},
      ]);
    });

    test('run com onError e whenComplete', () {
      final falha = NamedAction('falha', build: (_) => Emit('x'));
      expect(
        _tapJson(
          _tap(
            falha(
              {},
              onError: contador.set(error['message']),
              whenComplete: contador.set(0),
            ),
          ),
        ),
        [
          {
            'do': 'run',
            'name': 'falha',
            'onError': [
              {'do': 'set', 'path': 'contador', 'value': _x('error.message')},
            ],
            'finally': [
              {'do': 'set', 'path': 'contador', 'value': 0},
            ],
          },
        ],
      );
    });

    test('Return fora de NamedAction e de onPopRequest é erro', () {
      expect(
        () => _tap(Return(1)).toJson(),
        _authorError('Return only works inside a NamedAction'),
      );
      expect(
        () => Screen(
          id: 'teste/tela',
          onInit: Return(),
          build: () => const Text('x'),
        ).toJson(),
        _authorError('Return only works'),
      );
    });
  });

  group('fetch', () {
    test('todas as opções', () {
      final id = param<String>('id');
      final r = local<Map<String, Object?>>('r');
      final json = _roundTrip(
        _tap(
          params: [id],
          Do.all([
            fetch(
              _api,
              method: HttpMethod.put,
              path: '/itens/$id',
              query: {'pagina': contador, 'fixo': 'a'},
              headers: {'x-canal': 'app'},
              body: {'quantidade': quantidade},
              result: r,
              onError: contador.set(error['data']['status']),
              whenComplete: quantidade.set(0),
            ),
            contador.set(r['body']['total']),
          ]),
        ),
      );
      final tap = ((json['root']! as Map)['on'] as Map)['pressed'];
      expect(tap, [
        {
          'do': 'fetch',
          'service': 'teste.api',
          'method': 'PUT',
          'path': _x(r"'/itens/${params.id}'"),
          'query': {'pagina': _x('contador'), 'fixo': 'a'},
          'headers': {'x-canal': 'app'},
          'body': {'quantidade': _x('quantidade')},
          'as': 'r',
          'onError': [
            {'do': 'set', 'path': 'contador', 'value': _x('error.data.status')},
          ],
          'finally': [
            {'do': 'set', 'path': 'quantidade', 'value': 0},
          ],
        },
        {'do': 'set', 'path': 'contador', 'value': _x('r.body.total')},
      ]);
    });

    test('mínimo: GET implícito e caminho constante', () {
      expect(_tapJson(_tap(fetch(_api, path: '/x'))), [
        {'do': 'fetch', 'service': 'teste.api', 'path': '/x'},
      ]);
    });

    test('erros: caminho absoluto, serviço não constante, result', () {
      expect(
        () => _tap(fetch(_api, path: 'https://x.com/a')).toJson(),
        _authorError('must be relative to the service'),
      );
      expect(
        () => _tap(fetch(_api, path: '//x')).toJson(),
        _authorError('must be relative'),
      );
      expect(
        () => _tap(fetch(ServiceSpec('svc.$contador'), path: '/x')).toJson(),
        _authorError('must be a constant ServiceSpec'),
      );
      expect(
        () => _tap(fetch(_api, path: '/x', result: contador)).toJson(),
        _authorError("must be created with local('name')"),
      );
    });
  });

  group('open e close', () {
    final idParam = param<String>('id');
    final abaParam = param<int?>('aba');
    final destino = Screen(
      id: 'teste/destino',
      params: [idParam, abaParam],
      build: () => Text('$idParam'),
    );

    test('push de Screen confere params e gera as', () {
      final escolha = local<Object?>('escolha');
      expect(
        _tapJson(
          _tap(
            Do.all([
              Do.pushReplacement(
                destino,
                params: {'id': 'a', 'aba': 2},
                into: escolha,
              ),
              contador.set(escolha),
            ]),
          ),
        ),
        [
          {
            'do': 'pushReplacement',
            'screen': 'teste/destino',
            'params': {'id': 'a', 'aba': 2},
            'as': 'escolha',
          },
          {'do': 'set', 'path': 'contador', 'value': _x('escolha')},
        ],
      );
    });

    test('push por id, por expressão e de rota', () {
      expect(
        _tapJson(
          _tap(
            Do.all([
              Do.push('outro/tela', params: {'x': contador}),
              Do.push('teste/${contador}'),
              Do.pushNamed('/perfil', arguments: {'aba': 2}),
            ]),
          ),
        ),
        [
          {
            'do': 'push',
            'screen': 'outro/tela',
            'params': {'x': _x('contador')},
          },
          {'do': 'push', 'screen': _x(r"'teste/${contador}'")},
          {
            'do': 'push',
            'route': '/perfil',
            'arguments': {'aba': 2},
          },
        ],
      );
    });

    test('pop com e sem valor', () {
      expect(
        _tapJson(
          _tap(
            Do.all([
              Do.pop(),
              Do.pop({'ok': contador}),
            ]),
          ),
        ),
        [
          {'do': 'pop'},
          {
            'do': 'pop',
            'result': {'ok': _x('contador')},
          },
        ],
      );
    });

    test('erros de push', () {
      expect(
        () => _tap(Do.push('Inválida')).toJson(),
        _authorError('is not a screen id'),
      );
      expect(
        () => _tap(Do.push(42)).toJson(),
        _authorError('the screen is a Screen'),
      );
      expect(
        () => _tap(Do.push(destino)).toJson(),
        _authorError('requires the parameter "id"'),
      );
      expect(
        () => _tap(Do.push(destino, params: {'id': 'a', 'cor': 1})).toJson(),
        _authorError('does not declare the parameter "cor"'),
      );
      expect(
        () => _tap(Do.push(destino, params: {'id': 1})).toJson(),
        _authorError('expects "string"'),
      );
    });

    test('valor calculado em params não é conferido na DSL', () {
      expect(
        _tapJson(
          _tap(Do.push(destino, params: {'id': contador})),
        ),
        [
          {
            'do': 'push',
            'screen': 'teste/destino',
            'params': {'id': _x('contador')},
          },
        ],
      );
    });
  });

  group('whenComplete em qualquer passo', () {
    test('set, if, emit e ação do host ganham finally', () {
      expect(
        _tapJson(
          _tap(
            Do.all([
              contador.set(1).whenComplete(quantidade.set(1)),
              If(true, then: Emit('a')).whenComplete(Emit('b')),
            ]),
          ),
        ),
        [
          {
            'do': 'set',
            'path': 'contador',
            'value': 1,
            'finally': [
              {'do': 'set', 'path': 'quantidade', 'value': 1},
            ],
          },
          {
            'do': 'if',
            'when': true,
            'then': [
              {'do': 'emit', 'name': 'a'},
            ],
            'finally': [
              {'do': 'emit', 'name': 'b'},
            ],
          },
        ],
      );
    });

    test('finally não vê o resultado do passo', () {
      final r = local<Object?>('r');
      expect(
        () => _tap(
          fetch(_api, path: '/a', result: r).whenComplete(contador.set(r)),
        ).toJson(),
        _authorError('result "r" only exists'),
      );
    });

    test('dois whenComplete no mesmo passo é erro', () {
      expect(
        () => _tap(
          fetch(
            _api,
            path: '/a',
            whenComplete: contador.set(1),
          ).whenComplete(contador.set(2)),
        ).toJson(),
        _authorError('already has whenComplete'),
      );
    });
  });

  group('Handler', () {
    test('policy e debounce viram a forma objeto; lista simples continua', () {
      final busca = state('busca', '');
      final json = _roundTrip(
        Screen(
          id: 'teste/busca',
          build: () => Column(
            children: [
              TextField(
                bind: busca,
                onChanged: Handler(
                  contador.set(busca.length),
                  policy: .restart,
                  debounce: const Duration(milliseconds: 300),
                ),
                onSubmitted: Handler(contador.set(0), policy: .queue),
              ),
              FilledButton(
                onPressed: Handler(contador.set(1)),
                child: const Text('x'),
              ),
            ],
          ),
        ),
      );
      final children = (json['root']! as Map)['children'] as List;
      expect((children[0] as Map)['on'], {
        'changed': {
          'do': [
            {'do': 'set', 'path': 'contador', 'value': _x('len(busca)')},
          ],
          'policy': 'restart',
          'debounce': 300,
        },
        'submitted': {
          'do': [
            {'do': 'set', 'path': 'contador', 'value': 0},
          ],
          'policy': 'queue',
        },
      });
      expect((children[1] as Map)['on'], {
        'pressed': [
          {'do': 'set', 'path': 'contador', 'value': 1},
        ],
      });
    });

    test('guarda a ação e a política e recusa debounce não positivo', () {
      final handler = Handler(Emit('a'), policy: .restart);
      expect(handler.action, isA<Emit>());
      expect(handler.eventPolicy, EventPolicy.restart);
      expect(handler.debounceDelay, isNull);
      expect(
        () => Handler(Do.nothing, debounce: Duration.zero),
        _authorError('positive duration'),
      );
    });
  });

  group('Screen: params, on, canPop e onPopRequest', () {
    test('forma completa', () {
      final id = param<String>('id');
      final pagina = param<int?>('pagina');
      final cor = param<String?>('cor', type: PropType.color);
      final filtros = param<Map<String, Object?>>('filtros');
      final tags = param<List<Object?>?>('tags');
      final ativo = param<bool>('ativo');
      final valor = param<num?>('valor');
      final qualquer = param<Object?>('qualquer');
      final sujo = state('sujo', false);
      final ok = local<bool?>('ok');
      final json = _roundTrip(
        Screen(
          id: 'teste/form',
          params: [id, pagina, cor, filtros, tags, ativo, valor, qualquer],
          canPop: sujo.not(),
          onPopRequest: Do.all([
            Do.push('teste/confirmar', into: ok),
            Return(ok.eq(true)),
          ]),
          onInit: contador.set(pagina.orElse(1)),
          on: {
            'dispose': Emit('saiu'),
            'recarregar': Handler(
              contador.set(event['pagina']),
              policy: .restart,
            ),
          },
          build: () => Text('Item $id ${filtros['ordem']}'),
        ),
      );
      expect(json['params'], {
        'id': {'required': true, 'type': 'string'},
        'pagina': {'type': 'integer'},
        'cor': {'type': 'color'},
        'filtros': {'required': true, 'type': 'map'},
        'tags': {'type': 'list'},
        'ativo': {'required': true, 'type': 'boolean'},
        'valor': {'type': 'number'},
        'qualquer': {'type': 'any'},
      });
      expect(json['canPop'], _x('!sujo'));
      expect(json['on'], {
        'init': [
          {'do': 'set', 'path': 'contador', 'value': _x('params.pagina ?? 1')},
        ],
        'dispose': [
          {'do': 'emit', 'name': 'saiu'},
        ],
        'recarregar': {
          'do': [
            {'do': 'set', 'path': 'contador', 'value': _x('event.pagina')},
          ],
          'policy': 'restart',
        },
        'popRequest': [
          {'do': 'push', 'screen': 'teste/confirmar', 'as': 'ok'},
          {'do': 'return', 'value': _x('ok == true')},
        ],
      });
      expect(
        (json['root']! as Map)['data'],
        _x(r"'Item ${params.id} ${params.filtros.ordem}'"),
      );
    });

    test('canPop constante', () {
      expect(
        _roundTrip(
          Screen(id: 'teste/a', canPop: false, build: () => const Text('x')),
        )['canPop'],
        false,
      );
    });

    test('erros de Screen', () {
      final id = param<String>('id');
      expect(
        () => Screen(
          id: 'teste/a',
          params: [id, param<String>('id')],
          build: () => const Text('x'),
        ),
        _authorError('declares the parameter "id" twice'),
      );
      expect(
        () => Screen(
          id: 'teste/a',
          on: {
            'popRequest': Emit('x'),
          },
          build: () => const Text('x'),
        ),
        _authorError('use Screen(onPopRequest:'),
      );
      expect(
        () => Screen(
          id: 'teste/a',
          onInit: Emit('a'),
          on: {
            'init': Emit('b'),
          },
          build: () => const Text('x'),
        ),
        _authorError('use only one'),
      );
      expect(
        () =>
            Screen(id: 'teste/a', canPop: 'sim', build: () => const Text('x')),
        _authorError('takes a bool or an Expr<bool>'),
      );
      expect(
        () => Screen(id: 'teste/a', build: () => Text('$id')).toJson(),
        _authorError('is not declared by the screen "teste/a"'),
      );
      expect(
        () => Screen(
          id: 'teste/a',
          params: [param<int>('id')],
          build: () => Text('$id'),
        ).toJson(),
        _authorError('with another type'),
      );
      expect(
        () => Screen(
          id: 'teste/a',
          on: {
            'init': Emit('a'),
          },
          build: () => Text('$event'),
        ).toJson(),
        _authorError('"event" only exists'),
      );
      expect(() => param<String>('params'), _authorError('invalid'));
    });

    test('event não existe em init e dispose do documento', () {
      expect(
        () => Screen(
          id: 'teste/a',
          on: {
            'dispose': contador.set(event),
          },
          build: () => const Text('x'),
        ).toJson(),
        _authorError('"event" only exists'),
      );
    });

    test('mesmo nome e tipo em outro param(...) é aceito', () {
      final a = param<String>('id');
      final b = param<String>('id');
      expect(
        _roundTrip(
          Screen(id: 'teste/a', params: [a], build: () => Text('$b')),
        )['root'],
        {'type': 'text', 'data': _x(r"'${params.id}'")},
      );
    });
  });

  group('AuthoringContext', () {
    test('existe só durante a geração', () {
      expect(AuthoringContext.current, isNull);
      AuthoringContext? visto;
      Screen(
        id: 'teste/contexto',
        build: () {
          visto = AuthoringContext.current;
          return const Text('x');
        },
      ).toJson();
      expect(visto, isNotNull);
      expect(visto!.screen, 'teste/contexto');
      expect(AuthoringContext.current, isNull);
    });

    test('a tabela compartilhada não cresce entre gerações', () {
      final itens = state<List<Object?>>('itens', [1, 2]);
      Screen tela() => Screen(
        id: 'teste/vazamento',
        build: () => Column(
          children: [
            Text('Total: ${rotulo(contador * 2)}'),
            Text('${itens.where((x) => x.eq(contador)).length} iguais'),
            ForEach(itens, (item) => Text('Item $item de ${itens.length}')),
          ],
        ),
      );
      final primeiro = jsonEncode(tela().toJson());
      final depois = AuthoringContext.sharedMarkerCount;
      for (var i = 0; i < 50; i++) {
        expect(jsonEncode(tela().toJson()), primeiro);
      }
      expect(AuthoringContext.sharedMarkerCount, depois);
    });

    test('marcadores do item ficam no contexto e somem com ele', () {
      final itens = state<List<Object?>>('itens', [1]);
      int? locais;
      final antes = AuthoringContext.sharedMarkerCount;
      Screen(
        id: 'teste/locais',
        build: () => Column(
          children: [
            ForEach(itens, (item) {
              final texto = Text('Item $item');
              locais = AuthoringContext.current!.markerCount;
              return texto;
            }),
          ],
        ),
      ).toJson();
      expect(locais, 1);
      expect(AuthoringContext.sharedMarkerCount, antes);
    });

    test(
      'texto de nível superior criado durante a geração vale na próxima',
      () {
        final saudacao = _Preguicoso(() => 'Olá, ${contador + 1}');
        final tela = Screen(
          id: 'teste/topo',
          build: () => Text(saudacao.valor),
        );
        final a = jsonEncode(tela.toJson());
        final b = jsonEncode(tela.toJson());
        expect(a, b);
        expect(a, contains(r"'Olá, ${contador + 1}'"));
      },
    );

    test('texto com item guardado para outra geração é erro claro', () {
      final itens = state<List<Object?>>('itens', [1]);
      String? guardado;
      Screen(
        id: 'teste/guardado',
        build: () => Column(
          children: [
            ForEach(itens, (item) {
              guardado ??= 'Item $item';
              return const Text('x');
            }),
          ],
        ),
      ).toJson();
      expect(
        () => Screen(id: 'teste/outro', build: () => Text(guardado!)).toJson(),
        _authorError('only exists inside another generation'),
      );
    });

    test('Expr.source fora da tela imprime params sem conferir', () {
      expect(param<String>('id').source, 'params.id');
      expect(rotulo(3).source, 'rotulo(3)');
    });
  });
}

final class _Preguicoso {
  _Preguicoso(this._criar);

  final String Function() _criar;
  late final String valor = _criar();
}
