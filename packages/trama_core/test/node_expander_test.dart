import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

class _Tela {
  _Tela(Map<String, Object?> root, {Map<String, Object?> extra = const {}}) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': root,
        ...extra,
      }),
      functions: coreFunctionMap,
      onError: errors.add,
    );
  }

  late final TramaSession session;
  final List<TramaError> errors = [];

  List<NodeInstance> expand([Tracker? tracker]) => expandNodes(
    session,
    session.document.root.children,
    TramaSession.rootScope,
    tracker ?? Tracker(),
  );

  Object? prop(NodeInstance instance, String name) => session.resolve(
    instance.node.props[name]!,
    instance.scope,
    nodeId: instance.node.id,
  );
}

Map<String, Object?> _expr(String source) => {r'$': source};

void main() {
  group('expandNodes', () {
    test('if decide se o nó entra; a chave é o id', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'id': 'a', 'if': 'mostra'},
            {'type': 'text', 'id': 'b', 'if': '!mostra'},
            {'type': 'text'},
          ],
        },
        extra: {
          'state': {'mostra': true},
        },
      );
      expect([for (final i in tela.expand()) i.key], ['a', '@root/2']);
      tela.session.write('mostra', false);
      expect([for (final i in tela.expand()) i.key], ['b', '@root/2']);
    });

    test('for repete com as, index e key, e if por item', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'id': 'linha',
              'for': {
                'each': 'itens',
                'as': 'produto',
                'index': 'i',
                'key': 'produto.id',
              },
              'if': '!produto.oculto',
              'text': _expr(r"'${i}: ${produto.nome}'"),
            },
          ],
        },
        extra: {
          'state': {
            'itens': [
              {'id': 7, 'nome': 'sete'},
              {'id': 8, 'nome': 'oito', 'oculto': true},
              {'id': 9, 'nome': 'nove'},
            ],
          },
        },
      );
      final instances = tela.expand();
      expect([for (final i in instances) i.key], ['linha/7', 'linha/9']);
      expect(
        [for (final i in instances) tela.prop(i, 'text')],
        ['0: sete', '2: nove'],
      );
      expect(tela.errors, isEmpty);
    });

    test('sem key, a chave é o índice; for em texto usa item e index', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'id': 'n',
              'for': 'numeros',
              'text': _expr(r"'${index}=${item}'"),
            },
          ],
        },
        extra: {
          'state': {
            'numeros': [10, 20],
          },
        },
      );
      final instances = tela.expand();
      expect([for (final i in instances) i.key], ['n/0', 'n/1']);
      expect(tela.prop(instances[1], 'text'), '1=20');
    });

    test('chave repetida é relatada e ganha o índice', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'id': 'x',
              'for': {'each': 'itens', 'key': 'item.id'},
            },
          ],
        },
        extra: {
          'state': {
            'itens': [
              {'id': 1},
              {'id': 1},
            ],
          },
        },
      );
      expect([for (final i in tela.expand()) i.key], ['x/1', 'x/1#1']);
      expect(tela.errors.single.kind, ErrorKind.build);
      expect(tela.errors.single.nodeId, 'x');
      expect(tela.errors.single.message, contains('repeated'));
    });

    test('for.each que não é lista é relatado; nulo some calado', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'id': 'a', 'for': 'texto'},
            {'type': 'text', 'id': 'b', 'for': 'nada'},
          ],
        },
        extra: {
          'state': {'texto': 'abc'},
        },
      );
      expect(tela.expand(), isEmpty);
      expect(tela.errors.single.kind, ErrorKind.expression);
      expect(tela.errors.single.nodeId, 'a');
    });

    test('o item tem alias de caminho: escrever nele escreve na origem', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {
              'type': 'input',
              'id': 'feita',
              'for': 'tarefas',
              'bind': 'item.feita',
            },
          ],
        },
        extra: {
          'state': {
            'tarefas': [
              {'feita': false},
              {'feita': false},
            ],
          },
        },
      );
      final segunda = tela.expand()[1];
      tela.session.assign(segunda.node.bind!, segunda.scope, true);
      expect(tela.session.read('tarefas[1].feita'), true);
      expect(tela.session.read('tarefas[0].feita'), false);
    });

    test('o tracker registra só o que a expansão leu', () {
      final tela = _Tela(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'if': 'a'},
            {'type': 'text', 'for': 'lista'},
          ],
        },
        extra: {
          'state': {
            'a': true,
            'b': 1,
            'lista': [1],
          },
        },
      );
      final tracker = Tracker();
      tela.expand(tracker);
      var avisos = 0;
      tela.session.subscribe(tracker.deps, () => avisos++);
      tela.session.write('b', 2);
      expect(avisos, 0);
      tela.session.write('lista', [1, 2]);
      tela.session.write('a', false);
      expect(avisos, 2);
    });
  });

  group('instantiateTemplate', () {
    Map<String, Object?> extra({bool mostra = true}) => {
      'state': {
        'produtos': [
          {'nome': 'café', 'favorito': false},
        ],
        'mostra': mostra,
      },
      'templates': {
        'linha': {
          'type': 'button',
          'if': 'visivel',
          'label': _expr(r"'${titulo}: ${produto.nome}'"),
          'bind': 'produto.favorito',
        },
      },
    };

    Map<String, Object?> root() => {
      'type': 'column',
      'children': [
        {
          'use': 'linha',
          'id': 'uso',
          'for': {'each': 'produtos', 'as': 'p'},
          'with': {
            'produto': _expr('p'),
            'titulo': 'Produto',
            'visivel': _expr('mostra'),
          },
        },
      ],
    };

    test('avalia with num escopo novo e expande a raiz do template', () {
      final tela = _Tela(root(), extra: extra());
      final uso = tela.expand().single;
      final instance = instantiateTemplate(
        tela.session,
        uso.node,
        uso.scope,
        Tracker(),
      )!;
      expect(instance.key, '@template.linha');
      expect(instance.scope.has('p'), false);
      expect(tela.prop(instance, 'label'), 'Produto: café');
      tela.session.assign(instance.node.bind!, instance.scope, true);
      expect(tela.session.read('produtos[0].favorito'), true);
    });

    test('if falso na raiz do template devolve null', () {
      final tela = _Tela(root(), extra: extra(mostra: false));
      final uso = tela.expand().single;
      expect(
        instantiateTemplate(tela.session, uso.node, uso.scope, Tracker()),
        isNull,
      );
    });

    test('nó sem use devolve null', () {
      final tela = _Tela(root(), extra: extra());
      expect(
        instantiateTemplate(
          tela.session,
          tela.session.document.root,
          TramaSession.rootScope,
          Tracker(),
        ),
        isNull,
      );
    });
  });
}
