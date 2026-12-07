import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

Map<String, Object?> _doc({
  Object? root,
  Map<String, Object?>? templates,
  Map<String, Object?>? actions,
  Map<String, Object?>? functions,
  Map<String, Object?>? state,
  Object? version = 1,
}) => {
  'sdui': ?version,
  'state': ?state,
  'functions': ?functions,
  'actions': ?actions,
  'templates': ?templates,
  'root': root ?? <String, Object?>{'type': 'box'},
};

Matcher _formatError(String path, {ErrorKind kind = ErrorKind.format}) =>
    throwsA(
      isA<TramaFormatException>()
          .having((e) => e.path, 'path', path)
          .having((e) => e.kind, 'kind', kind),
    );

const _completo = '''
{
  "sdui": 1,
  "id": "carrinho",
  "state": { "itens": [], "cupom": "" },
  "functions": {
    "total": "() => sum(map(itens, i => i.preco * i.qtd))"
  },
  "actions": {
    "limpar": [ { "do": "set", "path": "itens", "value": [] } ],
    "um": { "do": "emit", "name": "x" }
  },
  "templates": {
    "linha": { "type": "text", "text": { "\$": "produto.nome" } }
  },
  "on": { "init": [ { "do": "emit", "name": "tela_aberta" } ] },
  "root": {
    "type": "column",
    "children": [
      {
        "type": "text",
        "id": "titulo",
        "if": "len(itens) > 0",
        "bind": "cupom",
        "on": { "tap": [ { "do": "run", "name": "limpar" } ] },
        "slots": { "leading": { "type": "icon", "name": "close" } },
        "fallback": { "type": "text", "text": "indisponível" },
        "text": { "\$": "'Total: \${total()}'" },
        "size": 16
      },
      { "for": { "each": "itens", "as": "p", "index": "i", "key": "p.id" }, "use": "linha", "with": { "produto": { "\$": "p" } } },
      { "for": "itens", "type": "text" }
    ]
  }
}
''';

void main() {
  group('documento válido', () {
    test('a partir de texto JSON', () {
      final doc = TramaDocument.parse(_completo);
      expect(doc.version, 1);
      expect(doc.id, 'carrinho');
      expect(doc.initialState, {'itens': <Object?>[], 'cupom': ''});
      expect(doc.functions.keys, ['total']);
      expect(doc.functions['total']!.isLambda, true);
      expect(doc.actions.keys, ['limpar', 'um']);
      expect(doc.actions['limpar']!.single.name, 'set');
      expect(doc.actions['um']!.single.name, 'emit');
      expect(doc.templates['linha']!.type, 'text');
      expect(doc.on['init']!.steps.single.name, 'emit');
      expect(doc.root.type, 'column');
      expect(doc.root.children, hasLength(3));

      final titulo = doc.root.children[0];
      expect(titulo.id, 'titulo');
      expect(titulo.condition!.source, 'len(itens) > 0');
      expect(titulo.bind!.source, 'cupom');
      expect(titulo.on['tap']!.steps.single.name, 'run');
      expect(titulo.slots['leading']!.type, 'icon');
      expect(titulo.fallback!.type, 'text');
      expect(titulo.props.keys, unorderedEquals(['text', 'size']));
      expect(titulo.props['text'], isA<TramaExprValue>());
      expect(titulo.props['size'], isA<TramaConstant>());
      expect((titulo.props['size']! as TramaConstant).value, 16);

      final repetido = doc.root.children[1];
      expect(repetido.template, 'linha');
      expect(repetido.type, isNull);
      expect(repetido.repeat!.each.source, 'itens');
      expect(repetido.repeat!.item, 'p');
      expect(repetido.repeat!.index, 'i');
      expect(repetido.repeat!.key!.source, 'p.id');
      expect(repetido.withArgs['produto'], isA<TramaExprValue>());

      final simples = doc.root.children[2];
      expect(simples.repeat!.item, 'item');
      expect(simples.repeat!.index, 'index');
      expect(simples.repeat!.key, isNull);
    });

    test('a partir de Map', () {
      final doc = TramaDocument.parse(jsonDecode(_completo) as Object);
      expect(doc.root.children, hasLength(3));
      expect(doc.id, 'carrinho');
    });

    test('Map com chaves não tipadas', () {
      final doc = TramaDocument.parse(<Object?, Object?>{
        'sdui': 1,
        'root': <Object?, Object?>{'type': 'box', 'cor': '#fff'},
      });
      expect(doc.root.props.keys, ['cor']);
    });

    test('campos opcionais ausentes', () {
      final doc = TramaDocument.parse(_doc());
      expect(doc.id, isNull);
      expect(doc.initialState, isEmpty);
      expect(doc.functions, isEmpty);
      expect(doc.actions, isEmpty);
      expect(doc.templates, isEmpty);
      expect(doc.on, isEmpty);
    });

    test(
      'chave de topo desconhecida é recusada (o SDK lê só o protocolo atual)',
      () {
        expect(
          () => TramaDocument.parse({..._doc(), 'novidade': 1}),
          _formatError('novidade'),
        );
        expect(
          () => TramaDocument.parse({..._doc(), 'temas': <String, Object?>{}}),
          throwsA(
            isA<TramaFormatException>().having(
              (e) => e.message,
              'message',
              contains('unknown key "temas"'),
            ),
          ),
        );
      },
    );

    test('JSON inválido', () {
      expect(
        () => TramaDocument.parse('{ nada'),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => TramaDocument.parse('[1]'),
        throwsA(isA<TramaFormatException>()),
      );
    });
  });

  group('ids', () {
    test('automáticos pela posição', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'column',
            'children': [
              {'type': 'text'},
              {
                'type': 'row',
                'children': [
                  {'type': 'text'},
                ],
                'slots': {
                  'leading': {'type': 'icon'},
                },
                'fallback': {'type': 'text'},
              },
            ],
          },
          templates: {
            'linha': {
              'type': 'row',
              'children': [
                {'type': 'text'},
              ],
            },
          },
        ),
      );
      final ids = <String>[];
      doc.visitNodes((node) => ids.add(node.id));
      expect(ids.toSet(), hasLength(ids.length));
      expect(doc.root.id, isNotEmpty);
      expect(doc.root.children[0].id, isNot(doc.root.children[1].id));
      expect(doc.templates['linha']!.id, isNot(doc.root.id));
    });

    test('explícitos são mantidos e os automáticos vêm da posição', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'column',
            'id': 'tela',
            'children': [
              {'type': 'text', 'id': 'titulo'},
              {'type': 'text'},
            ],
          },
        ),
      );
      expect(doc.root.id, 'tela');
      expect(doc.root.children[0].id, 'titulo');
      expect(doc.root.children[1].id, '@root/1');
    });

    test('id repetido é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'type': 'text', 'id': 'a'},
                {'type': 'text', 'id': 'a'},
              ],
            },
          ),
        ),
        _formatError('root.children[1].id'),
      );
    });

    test('id repetido entre raiz e template é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {'type': 'text', 'id': 'a'},
            templates: {
              't': {'type': 'text', 'id': 'a'},
            },
          ),
        ),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('id vazio ou que não é texto é erro', () {
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'id': ''})),
        _formatError('root.id'),
      );
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'id': 3})),
        _formatError('root.id'),
      );
    });

    test('ids automáticos não colidem com ids explícitos válidos', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'column',
                  'id': 'lista',
                  'children': [
                    {
                      'type': 'column',
                      'children': [
                        {'type': 'text'},
                      ],
                    },
                  ],
                },
                {
                  'type': 'column',
                  'id': 'lista/0',
                  'children': [
                    {'type': 'text'},
                  ],
                },
              ],
            },
          ),
        ),
        returnsNormally,
      );
    });
  });

  group('type e use', () {
    test('os dois juntos é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {'type': 'text', 'use': 'linha'},
            templates: {
              'linha': {'type': 'text'},
            },
          ),
        ),
        _formatError('root'),
      );
    });

    test('nenhum dos dois é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'text': 'oi'},
              ],
            },
          ),
        ),
        _formatError('root.children[0]'),
      );
    });

    test('with sem use é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(root: {'type': 'text', 'with': <String, Object?>{}}),
        ),
        _formatError('root.with'),
      );
    });

    test('template inexistente é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'use': 'nada'},
              ],
            },
          ),
        ),
        _formatError('root.children[0].use'),
      );
    });

    test('ciclo de templates é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            templates: {
              'a': {
                'type': 'column',
                'children': [
                  {'use': 'b'},
                ],
              },
              'b': {
                'type': 'column',
                'children': [
                  {'use': 'a'},
                ],
              },
            },
          ),
        ),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('template que usa a si mesmo é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            templates: {
              'a': {
                'type': 'column',
                'slots': {
                  's': {'use': 'a'},
                },
              },
            },
          ),
        ),
        _formatError('templates.a'),
      );
    });

    test('templates encadeados sem ciclo são válidos', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {'use': 'a'},
          templates: {
            'a': {
              'type': 'column',
              'children': [
                {'use': 'b'},
                {'use': 'b'},
              ],
            },
            'b': {'type': 'text'},
          },
        ),
      );
      expect(doc.root.template, 'a');
    });
  });

  group('for e bind', () {
    test('for na raiz é erro', () {
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'for': 'itens'})),
        _formatError('root.for'),
      );
    });

    test('for sem each é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'for': {'as': 'x'},
                },
              ],
            },
          ),
        ),
        _formatError('root.children[0].for.each'),
      );
    });

    test('bind que não é caminho é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'type': 'input', 'bind': 'a + b'},
              ],
            },
          ),
        ),
        _formatError('root.children[0].bind'),
      );
    });

    test('bind com caminho composto é aceito', () {
      final doc = TramaDocument.parse(
        _doc(root: {'type': 'input', 'bind': 'form.itens[i].nome'}),
      );
      expect(doc.root.bind!.isPath, true);
    });
  });

  group('expressões inválidas', () {
    test('em prop reporta o caminho no JSON', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'lista',
                  'itens': [
                    1,
                    {
                      'rotulo': {r'$': '1 +'},
                    },
                  ],
                },
              ],
            },
          ),
        ),
        _formatError('root.children[0].itens[1].rotulo'),
      );
    });

    test('em if, for e key', () {
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'if': '(('})),
        _formatError('root.if'),
      );
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'for': {'each': 'itens', 'key': 'a ='},
                },
              ],
            },
          ),
        ),
        _formatError('root.children[0].for.key'),
      );
    });

    test('em argumento de ação', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'button',
              'on': {
                'tap': [
                  {
                    'do': 'set',
                    'path': 'x',
                    'value': {r'$': "'aberto"},
                  },
                ],
              },
            },
          ),
        ),
        _formatError('root.on.tap[0].value'),
      );
    });

    test('em função', () {
      expect(
        () => TramaDocument.parse(_doc(functions: {'f': '() =>'})),
        _formatError('functions.f'),
      );
    });

    test('marcação com valor que não é texto', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'text',
              'text': {r'$': 1},
            },
          ),
        ),
        _formatError('root.text'),
      );
    });
  });

  group('versão', () {
    test('ausente é erro de formato', () {
      expect(
        () => TramaDocument.parse(_doc(version: null)),
        throwsA(
          isA<TramaFormatException>().having((e) => e.path, 'path', 'sdui'),
        ),
      );
    });

    test('que não é inteiro é erro', () {
      expect(
        () => TramaDocument.parse(_doc(version: '1')),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('maior que a suportada tem kind version', () {
      expect(
        () => TramaDocument.parse(_doc(version: Protocol.maxVersion + 1)),
        _formatError('sdui', kind: ErrorKind.version),
      );
      expect(
        () => TramaDocument.parse('{"sdui": 99, "root": {"type": "box"}}'),
        _formatError('sdui', kind: ErrorKind.version),
      );
    });
  });

  group('ações', () {
    test('run para ação inexistente é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'button',
              'on': {
                'tap': {'do': 'run', 'name': 'nada'},
              },
            },
          ),
        ),
        _formatError('root.on.tap.name'),
      );
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': [
                {
                  'do': 'if',
                  'when': true,
                  'then': [
                    {'do': 'run', 'name': 'nada'},
                  ],
                },
              ],
            },
          ),
        ),
        _formatError('actions.a[0].then[0].name'),
      );
    });

    test('run para ação existente é aceito', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': [
              {'do': 'run', 'name': 'b'},
            ],
            'b': <Object?>[],
          },
        ),
      );
      final run = doc.actions['a']!.single as RunStep;
      expect(run.action, 'b');
      expect(run.args, isNull);
      expect(run.name, 'run');
    });

    test('ação sem do é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': [
                {'path': 'x'},
              ],
            },
          ),
        ),
        _formatError('actions.a[0].do'),
      );
    });

    test('set exige caminho e valor', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': {'do': 'set', 'path': 'f(x)', 'value': 1},
            },
          ),
        ),
        _formatError('actions.a.path'),
      );
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': {'do': 'set', 'path': 'x'},
            },
          ),
        ),
        _formatError('actions.a.value'),
      );
    });

    test('campos comuns as e onError', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'http',
              'url': '/x',
              'as': 'r',
              'onError': {'do': 'emit', 'name': 'erro'},
            },
          },
        ),
      );
      final action = doc.actions['a']!.single as CallStep;
      expect(action.resultName, 'r');
      expect(action.onError!.single, isA<EmitStep>());
      expect(action.args.keys, ['url']);
    });

    test('if separa then e else', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'if',
              'when': {r'$': 'x > 1'},
              'then': {'do': 'emit', 'name': 'sim'},
              'else': [
                {'do': 'emit', 'name': 'não'},
                {'do': 'emit', 'name': 'nunca'},
              ],
            },
          },
        ),
      );
      final action = doc.actions['a']!.single as IfStep;
      expect(action.then, hasLength(1));
      expect(action.otherwise, hasLength(2));
      expect(action.condition.source, 'x > 1');
    });

    test('return com e sem valor; run com as', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'dobro': [
              {
                'do': 'return',
                'value': {r'$': 'n * 2'},
              },
            ],
            'nada': {'do': 'return'},
            'usa': {
              'do': 'run',
              'name': 'dobro',
              'args': {'n': 2},
              'as': 'r',
            },
          },
        ),
      );
      final value = (doc.actions['dobro']!.single as ReturnStep).value;
      expect((value! as TramaExprValue).expr.source, 'n * 2');
      expect((doc.actions['nada']!.single as ReturnStep).value, isNull);
      final run = doc.actions['usa']!.single as RunStep;
      expect(run.resultName, 'r');
      expect(run.args, isA<TramaConstant>());
    });

    test('emit separa name e data', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'emit',
              'name': 'salvo',
              'data': {r'$': 'x'},
            },
          },
        ),
      );
      final emit = doc.actions['a']!.single as EmitStep;
      expect((emit.event as TramaConstant).value, 'salvo');
      expect(emit.data, isA<TramaExprValue>());
    });

    test('chave desconhecida em ação de controle é erro', () {
      for (final (step, key) in [
        ({'do': 'set', 'path': 'x', 'value': 1, 'valor': 2}, 'valor'),
        ({'do': 'if', 'when': true, 'senao': <Object?>[]}, 'senao'),
        ({'do': 'return', 'valor': 1}, 'valor'),
        ({'do': 'emit', 'name': 'e', 'payload': 1}, 'payload'),
      ]) {
        expect(
          () => TramaDocument.parse(_doc(actions: {'a': step})),
          _formatError('actions.a.$key'),
          reason: '$step',
        );
      }
    });

    test('as só vale em run e em ações registradas', () {
      for (final step in [
        {'do': 'set', 'path': 'x', 'value': 1, 'as': 'r'},
        {'do': 'emit', 'name': 'e', 'as': 'r'},
        {'do': 'return', 'as': 'r'},
      ]) {
        expect(
          () => TramaDocument.parse(_doc(actions: {'a': step})),
          _formatError('actions.a.as'),
          reason: '$step',
        );
      }
    });

    test('visit percorre then, else e onError', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'if',
              'when': true,
              'then': {
                'do': 'app.x',
                'onError': {'do': 'emit', 'name': 'erro'},
              },
              'else': {'do': 'return'},
            },
          },
        ),
      );
      final names = <String>[];
      doc.visitActions((step) => names.add(step.name));
      expect(names, ['if', 'app.x', 'emit', 'return']);
    });
  });

  group('funções', () {
    test('função que não é lambda é erro', () {
      expect(
        () => TramaDocument.parse(_doc(functions: {'f': '1 + 1'})),
        _formatError('functions.f'),
      );
      expect(
        () => TramaDocument.parse(_doc(functions: {'f': 3})),
        _formatError('functions.f'),
      );
    });

    test('lambdas em todas as formas', () {
      final doc = TramaDocument.parse(
        _doc(
          functions: {'a': '() => 1', 'b': 'x => x', 'c': '(x, y) => x + y'},
        ),
      );
      expect(doc.functions.values.every((f) => f.isLambda), true);
    });
  });

  group('estado', () {
    test('state e env são nomes reservados', () {
      expect(
        () => TramaDocument.parse(_doc(state: {'env': 1})),
        _formatError('state.env'),
      );
      expect(
        () => TramaDocument.parse(_doc(state: {'state': 1})),
        _formatError('state.state'),
      );
    });
  });

  group('valores de prop', () {
    test(r'{"$": ...} em profundidade dentro de listas e mapas', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'box',
            'estilo': {
              'cores': [
                '#fff',
                {r'$': 'cor'},
              ],
              'borda': {
                'largura': {r'$': 'w * 2'},
                'raio': 4,
              },
              'fixo': 1,
            },
          },
        ),
      );
      final estilo = doc.root.props['estilo'];
      expect(estilo, isA<TramaMapValue>());
      final entries = (estilo! as TramaMapValue).entries;
      expect(entries['fixo'], isA<TramaConstant>());
      final cores = entries['cores'];
      expect(cores, isA<TramaListValue>());
      final items = (cores! as TramaListValue).items;
      expect(items[0], isA<TramaConstant>());
      expect(items[1], isA<TramaExprValue>());
      expect((items[1] as TramaExprValue).expr.source, 'cor');
      final borda = entries['borda']! as TramaMapValue;
      expect(borda.entries['largura'], isA<TramaExprValue>());
      expect(borda.entries['raio'], isA<TramaConstant>());

      final sources = <String>[];
      estilo.visitExpressions((e) => sources.add(e.source));
      expect(sources, unorderedEquals(['cor', 'w * 2']));
    });

    test('mapa e lista de props sem expressão viram TramaConstant', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'box',
            'padding': [1, 2, 3, 4],
            'estilo': {
              'cor': '#fff',
              'sombra': {
                'x': 1,
                'lista': [1, 2],
              },
            },
            'nulo': null,
          },
        ),
      );
      final estilo = doc.root.props['estilo'];
      expect(estilo, isA<TramaConstant>());
      expect((estilo! as TramaConstant).value, {
        'cor': '#fff',
        'sombra': {
          'x': 1,
          'lista': [1, 2],
        },
      });
      expect(doc.root.props['padding'], isA<TramaConstant>());
      expect((doc.root.props['padding']! as TramaConstant).value, [1, 2, 3, 4]);
      expect(doc.root.props['nulo'], isA<TramaConstant>());
    });

    test(r'mapa com "$" e outras chaves não é expressão', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'box',
            'x': {r'$': 'a', 'b': 1},
          },
        ),
      );
      expect(doc.root.props['x'], isA<TramaConstant>());
    });

    test(r'{"$": ...} em profundidade nos argumentos de ação', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'http',
              'body': {
                'codigo': {r'$': 'cupom'},
                'itens': [
                  {r'$': 'x'},
                ],
              },
            },
          },
        ),
      );
      final body = (doc.actions['a']!.single as CallStep).args['body'];
      expect(body, isA<TramaMapValue>());
      expect((body! as TramaMapValue).entries['itens'], isA<TramaListValue>());
    });

    test('visitExpressions percorre o documento inteiro', () {
      final doc = TramaDocument.parse(_completo);
      final sources = <String>{};
      doc.visitExpressions((e) => sources.add(e.source));
      expect(
        sources,
        containsAll([
          'len(itens) > 0',
          'cupom',
          'itens',
          'p.id',
          'p',
          'produto.nome',
          r"'Total: ${total()}'",
        ]),
      );
      expect(sources, contains('() => sum(map(itens, i => i.preco * i.qtd))'));
    });
  });

  group('when da ação if', () {
    IfStep ifWith(Object? when) =>
        TramaDocument.parse(
              _doc(
                actions: {
                  'a': {'do': 'if', 'when': when},
                },
              ),
            ).actions['a']!.single
            as IfStep;

    test('texto é expressão', () {
      expect(ifWith('x > 1').condition.source, 'x > 1');
    });

    test(r'{"$": ...} é expressão', () {
      expect(ifWith({r'$': 'x > 1'}).condition.source, 'x > 1');
    });

    test('true e false são constantes', () {
      expect(ifWith(true).condition.source, 'true');
      expect(ifWith(false).condition.source, 'false');
    });

    test('qualquer outro valor é erro de formato', () {
      for (final when in <Object?>[
        0,
        1.5,
        null,
        <Object?>[],
        {'a': 1},
        {r'$': 'x', 'b': 1},
      ]) {
        expect(
          () => ifWith(when),
          _formatError('actions.a.when'),
          reason: '$when',
        );
      }
    });

    test('ausente é erro', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': {'do': 'if'},
            },
          ),
        ),
        _formatError('actions.a.when'),
      );
    });

    test('expressão inválida é erro com o caminho', () {
      expect(() => ifWith('x >'), _formatError('actions.a.when'));
    });
  });

  group(r'chaves reservadas com $', () {
    test('no nó: são ignoradas e não viram prop', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'text',
            'text': 'Oi',
            r'$a11y': {'label': 'saudação'},
            r'$': 1,
          },
        ),
      );
      expect(doc.root.props.keys, ['text']);
      expect(doc.root.ignoredKeys, [r'$a11y', r'$']);
    });

    test('na ação: são ignoradas e não viram argumento', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {'do': 'app.x', 'v': 1, r'$novo': true},
          },
        ),
      );
      final action = doc.actions['a']!.single as CallStep;
      expect(action.args.keys, ['v']);
      expect(action.ignoredKeys, [r'$novo']);
    });

    test('no documento: são ignoradas e registradas', () {
      final doc = TramaDocument.parse({..._doc(), r'$meta': 1});
      expect(doc.ignoredKeys, [r'$meta']);
    });

    test(r'{"$": expr} como valor continua sendo expressão', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'text',
            'text': {r'$': 'nome'},
          },
        ),
      );
      expect(doc.root.props['text'], isA<TramaExprValue>());
      expect(doc.root.ignoredKeys, isEmpty);
    });
  });

  group('location do nó', () {
    test('é o caminho JSON de cada nó', () {
      final doc = TramaDocument.parse(_completo);
      expect(doc.root.location, 'root');
      final titulo = doc.root.children[0];
      expect(titulo.location, 'root.children[0]');
      expect(
        titulo.slots['leading']!.location,
        'root.children[0].slots.leading',
      );
      expect(titulo.fallback!.location, 'root.children[0].fallback');
      expect(doc.root.children[2].location, 'root.children[2]');
      expect(doc.templates['linha']!.location, 'templates.linha');
    });
  });

  group('funções do documento', () {
    test('nome com ponto é erro', () {
      expect(
        () => TramaDocument.parse(_doc(functions: {'app.f': '() => 1'})),
        _formatError('functions.app.f'),
      );
    });
  });

  group('handlers de evento', () {
    TramaDocument parse(Object? handler, {String where = 'node'}) =>
        TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          if (where == 'doc') 'on': {'x': handler},
          'root': <String, Object?>{
            'type': 'button',
            if (where == 'node') 'on': {'tap': handler},
          },
        });

    test('forma objeto com do, policy e debounce', () {
      final handler = parse({
        'do': [
          {'do': 'emit', 'name': 'a'},
          {'do': 'emit', 'name': 'b'},
        ],
        'policy': 'restart',
        'debounce': 300,
      }).root.on['tap']!;
      expect(handler.steps.map((s) => s.name), ['emit', 'emit']);
      expect(handler.steps.first.location, 'root.on.tap.do[0]');
      expect(handler.policy, EventPolicy.restart);
      expect(handler.debounce, const Duration(milliseconds: 300));
    });

    test('forma objeto vale também no on do documento', () {
      final handler = parse({
        'do': <Object?>[],
        'policy': 'queue',
      }, where: 'doc').on['x']!;
      expect(handler.policy, EventPolicy.queue);
      expect(handler.steps, isEmpty);
      expect(handler.debounce, isNull);
    });

    test('lista e passo único continuam valendo, com drop', () {
      for (final handler in [
        {'do': 'emit', 'name': 'a'},
        [
          {'do': 'emit', 'name': 'a'},
        ],
      ]) {
        final parsed = parse(handler).root.on['tap']!;
        expect(parsed.steps.single.name, 'emit');
        expect(parsed.policy, EventPolicy.drop);
      }
    });

    test('debounce 0 equivale a sem debounce', () {
      expect(
        parse({'do': <Object?>[], 'debounce': 0}).root.on['tap']!.debounce,
        isNull,
      );
    });

    test('policy, debounce ou chave inválidos são erro de formato', () {
      expect(
        () => parse({'do': <Object?>[], 'policy': 'last'}),
        _formatError('root.on.tap.policy'),
      );
      expect(
        () => parse({'do': <Object?>[], 'debounce': -1}),
        _formatError('root.on.tap.debounce'),
      );
      expect(
        () => parse({'do': <Object?>[], 'debounce': '300'}),
        _formatError('root.on.tap.debounce'),
      );
      expect(
        () => parse({'do': <Object?>[], 'actions': <Object?>[]}),
        _formatError('root.on.tap.actions'),
      );
    });
  });

  group('finally', () {
    test('é campo comum de qualquer passo', () {
      final doc = TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'actions': {
          'a': [
            {
              'do': 'set',
              'path': 'x',
              'value': 1,
              'finally': {'do': 'emit', 'name': 'f'},
            },
            {
              'do': 'app.busca',
              'as': 'r',
              'finally': [
                {'do': 'set', 'path': 'carregando', 'value': false},
              ],
            },
          ],
        },
        'root': <String, Object?>{'type': 'box'},
      });
      final steps = doc.actions['a']!;
      expect(steps[0].finallySteps!.single.name, 'emit');
      expect(steps[0].finallySteps!.single.location, 'actions.a[0].finally');
      final call = steps[1] as CallStep;
      expect(call.args.keys, isEmpty);
      expect(call.finallySteps!.single.location, 'actions.a[1].finally[0]');
      final visited = <String>[];
      doc.visitActions((step) => visited.add(step.location));
      expect(visited, contains('actions.a[1].finally[0]'));
    });
  });
}
