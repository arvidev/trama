// These tests check where a ForEach may go, not its key: it has no key on
// purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/widgets.dart';
import 'package:trama_core/widgets.dart' as core show Visibility;

import 'fixtures/author/catalog.dart';

final texto = state('texto', 'olá');
final marcado = state('marcado', false);
final numero = state('numero', 2);
final itens = state('itens', ['a', 'b']);

const _text = ComponentSpec('text', props: {'text': Prop(PropType.string)});
const _check = ComponentSpec(
  'checkbox',
  bind: PropType.boolean,
  events: {'change'},
);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Map<String, Object?> _json(Widget widget) =>
    Screen(id: 'teste/widgets', build: () => widget).toJson();

Map<String, Object?> _root(Widget widget) =>
    _json(widget)['root']! as Map<String, Object?>;

List<Map<String, Object?>> _children(Widget widget) => [
  for (final child
      in _root(Column(children: [widget]))['children'] as List? ?? const [])
    child! as Map<String, Object?>,
];

void main() {
  group('nós', () {
    test('Key vira id', () {
      expect(_root(const Text('a', key: Key('titulo')))['id'], 'titulo');
      expect(() => _json(const Text('a', key: Key(''))), _authorError('Key'));
      expect(() => _json(const Text('a', key: Key('@x'))), _authorError('Key'));
    });

    test('Key de StatelessWidget composto vai para o nó gerado', () {
      expect(_root(const _Aviso(key: Key('aviso')))['id'], 'aviso');
      expect(
        () => _json(const _Aviso(key: Key('x'), interno: Key('y'))),
        _authorError('use only one'),
      );
    });

    test('Visibility põe if; aninhado combina com &&', () {
      final nodes = _children(
        Visibility(
          visible: marcado,
          child: Visibility(visible: numero > 1, child: const Text('a')),
        ),
      );
      expect(nodes.single['if'], 'marcado && numero > 1');
      final ou = _children(
        Visibility(
          visible: marcado.or(numero > 1),
          child: Visibility(
            visible: numero.eq(1).or(marcado),
            child: const Text('a'),
          ),
        ),
      );
      expect(
        ou.single['if'],
        '(marcado || numero > 1) && (numero == 1 || marcado)',
      );
    });

    test('Visibility com replacement gera o par de nós', () {
      final nodes = _children(
        core.Visibility(
          visible: marcado.or(numero > 1),
          child: const Text('sim'),
          replacement: const Text('não'),
        ),
      );
      expect(nodes, [
        {'type': 'text', 'if': 'marcado || numero > 1', 'data': 'sim'},
        {'type': 'text', 'if': '!(marcado || numero > 1)', 'data': 'não'},
      ]);
      expect(
        _children(const Visibility(visible: false, child: Text('a'))),
        isEmpty,
      );
      expect(
        () => _json(
          Container(
            child: core.Visibility(
              visible: marcado,
              child: const Text('a'),
              replacement: const Text('b'),
            ),
          ),
        ),
        _authorError('Visibility with replacement'),
      );
    });

    test('Visibility do trama com replacement gera um nó visibility', () {
      expect(
        _children(
          Visibility(
            visible: marcado,
            child: const Text('a'),
            replacement: const Text('b'),
          ),
        ),
        [
          {
            'type': 'visibility',
            'visible': {r'$': 'marcado'},
            'slots': {
              'replacement': {'type': 'text', 'data': 'b'},
            },
            'children': [
              {'type': 'text', 'data': 'a'},
            ],
          },
        ],
      );
    });

    test('ForEach com key', () {
      final node = _children(ForEach(itens, Text.new, key: (item) => item))
          .single;
      expect(node, {
        'type': 'text',
        'for': {'each': 'itens', 'as': '_1', 'index': '_2', 'key': '_1'},
        'data': {r'$': '_1'},
      });
    });

    test('Node confere prop, obrigatória, evento, slot, filhos e bind', () {
      expect(
        () => _json(const Node(_text, props: {'tamanho': 1})),
        _authorError('prop "tamanho" is not declared in "text"'),
      );
      expect(
        () => _json(const Node(_text, props: {'text': 1})),
        _authorError('prop "text" of "text" expects "string"'),
      );
      expect(() => _json(const Cartao(titulo: 'x')), returnsNormally);
      expect(
        () => _json(const Node(cartao, props: {'descricao': 'x'})),
        _authorError('required prop "titulo" is missing'),
      );
      expect(
        () => _json(
          Node(
            _text,
            on: {
              'tap': marcado.set(true),
            },
          ),
        ),
        _authorError('event "tap" is not declared'),
      );
      expect(
        () => _json(const Node(_text, slots: {'erro': Text('x')})),
        _authorError('slot "erro" is not declared'),
      );
      expect(
        () => _json(const Node(_text, children: [Text('x')])),
        _authorError('accepts no children'),
      );
      expect(
        () => _json(Node(_text, bind: texto)),
        _authorError('does not accept bind'),
      );
      expect(
        () => _json(Node(_check, bind: texto)),
        _authorError('bind of "checkbox" expects "boolean"'),
      );
      expect(_root(Node(_check, bind: marcado))['bind'], 'marcado');
      expect(_root(Node(_check, bind: itens[0]))['bind'], 'itens[0]');
      expect(
        () => _json(Node(_check, bind: env['x'])),
        _authorError('read-only'),
      );
    });

    test('ForEach em posição de filho único é erro (M3)', () {
      expect(
        () => _json(Container(child: ForEach(itens, Text.new))),
        _authorError('accepts a single child, without "for"'),
      );
      expect(() => _json(ForEach(itens, Text.new)), _authorError('root'));
    });

    test('dois ForEach no mesmo nó é erro', () {
      expect(
        () => _json(
          Column(children: [ForEach(itens, (i) => ForEach(itens, Text.new))]),
        ),
        _authorError('two ForEach on the same node'),
      );
    });

    test('.map devolvendo widget é erro que aponta ForEach', () {
      expect(() => itens.map(Text.new).source, _authorError('use ForEach'));
    });

    test('Container com color e decoration é erro (M10)', () {
      expect(
        () => _json(
          const Container(
            color: Color(0xFF000000),
            decoration: BoxDecoration(color: Color(0xFFFFFFFF)),
          ),
        ),
        _authorError('both color and decoration'),
      );
    });

    test('Defer exige id completo de tela', () {
      expect(
        () => _json(const Defer(source: 'ofertas')),
        _authorError('full screen id'),
      );
    });

    test('HostAction confere os argumentos', () {
      expect(
        () => _json(FilledButton(onPressed: toast(1), child: null)),
        _authorError('expects "string"'),
      );
      expect(
        () => _json(
          FilledButton(
            onPressed: HostAction(avisar, args: {'texto': 'x'}),
            child: null,
          ),
        ),
        _authorError('does not declare the argument "texto"'),
      );
      expect(
        () => _json(
          FilledButton(
            onPressed: HostAction(avisar),
            child: null,
          ),
        ),
        _authorError('required argument "message"'),
      );
    });
  });

  group('Screen', () {
    test('coleta o estado usado e aceita state: para forçar', () {
      final extra = state('extra', 1);
      final json = Screen(
        id: 'teste/estado',
        state: [extra],
        build: () => Text(texto),
      ).toJson();
      expect(json['state'], {'extra': 1, 'texto': 'olá'});
    });

    test('mesmo nome com valor inicial diferente é erro (M11)', () {
      final outro = state('texto', 'tchau');
      expect(
        Screen(
          id: 'teste/estado',
          build: () => Column(children: [Text(texto), Text(outro)]),
        ).toJson,
        _authorError('different initial values'),
      );
      final igual = state('texto', 'olá');
      expect(
        Screen(
          id: 'teste/estado',
          build: () => Column(children: [Text(texto), Text(igual)]),
        ).toJson()['state'],
        {'texto': 'olá'},
      );
    });

    test('id no formato namespace/nome', () {
      expect(
        () => Screen(id: 'home', build: () => const Text('a')),
        _authorError('namespace'),
      );
      expect(
        () => Screen(id: 'Ex/home', build: () => const Text('a')),
        _authorError('namespace'),
      );
      expect(
        Screen(id: 'ex/a/b-c', build: () => const Text('a')).id,
        'ex/a/b-c',
      );
    });

    test('onInit vira on.init e a saída é determinística', () {
      final screen = Screen(
        id: 'teste/init',
        onInit: Do.all([numero.set(numero + 1), Emit('pronto')]),
        build: () => Text(numero),
      );
      final json = screen.toJson();
      expect(json['on'], {
        'init': [
          {
            'do': 'set',
            'path': 'numero',
            'value': {r'$': 'numero + 1'},
          },
          {'do': 'emit', 'name': 'pronto'},
        ],
      });
      expect(jsonEncode(screen.toJson()), jsonEncode(json));
      expect(json.keys, ['sdui', 'id', 'state', 'on', 'root']);
    });
  });

  group('Fallback', () {
    const novo = ComponentSpec(
      'loja.novo',
      props: {'nota': Prop(PropType.integer)},
    );

    test('gera o filho com a chave fallback', () {
      expect(
        _root(
          Fallback(
            key: const Key('nota'),
            child: const Node(novo, props: {'nota': 4}),
            fallback: Text(numero),
          ),
        ),
        {
          'type': 'loja.novo',
          'id': 'nota',
          'nota': 4,
          'fallback': {
            'type': 'text',
            'data': {r'$': 'numero'},
          },
        },
      );
    });

    test('Visibility no filho vira o if do nó com fallback', () {
      final child = _children(
        Fallback(
          child: core.Visibility(visible: marcado, child: const Node(novo)),
          fallback: const Text('sem nota'),
        ),
      ).single;
      expect(child['if'], 'marcado');
      expect(child['fallback'], {'type': 'text', 'data': 'sem nota'});
    });

    test('filho ou fallback com mais de um nó é erro', () {
      expect(
        () => _json(
          Fallback(
            child: ForEach(itens, (item) => const Node(novo)),
            fallback: const Text('x'),
          ),
        ),
        _authorError('the child of a Fallback must generate a single node'),
      );
      expect(
        () => _json(
          Fallback(
            child: const Node(novo),
            fallback: core.Visibility(
              visible: marcado,
              child: const Text('a'),
              replacement: const Text('b'),
            ),
          ),
        ),
        _authorError('the fallback of a Fallback must generate a single node'),
      );
    });

    test('Fallback dentro do filho de outro é erro', () {
      expect(
        () => _json(
          const Fallback(
            child: Fallback(child: Node(novo), fallback: Text('a')),
            fallback: Text('b'),
          ),
        ),
        _authorError('Fallback inside the child of another Fallback'),
      );
    });
  });
}

final class _Aviso extends StatelessWidget {
  const _Aviso({super.key, this.interno});

  final Key? interno;

  @override
  Widget build(BuildContext context) => Text('aviso', key: interno);
}
