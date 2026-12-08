// These tests check where a ForEach may go, not its key: it has no key on
// purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/widgets.dart';
import 'package:trama_core/widgets.dart' as core show Visibility;

import 'support/inline_screen.dart';
import 'support/spec_node.dart';

final text = state('text', 'hello');
final checked = state('checked', false);
final number = state('number', 2);
final items = state('items', ['a', 'b']);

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
    InlineScreen(id: 'test/widgets', build: () => widget).toJson();

Map<String, Object?> _root(Widget widget) =>
    _json(widget)['root']! as Map<String, Object?>;

List<Map<String, Object?>> _children(Widget widget) => [
  for (final child
      in _root(Column(children: [widget]))['children'] as List? ?? const [])
    child! as Map<String, Object?>,
];

void main() {
  group('nodes', () {
    test('Key becomes id', () {
      expect(_root(const Text('a', key: Key('title')))['id'], 'title');
      expect(() => _json(const Text('a', key: Key(''))), _authorError('Key'));
      expect(() => _json(const Text('a', key: Key('@x'))), _authorError('Key'));
    });

    test(
      'the Key of a composite StatelessWidget goes to the generated node',
      () {
        expect(_root(const _Notice(key: Key('notice')))['id'], 'notice');
        expect(
          () => _json(const _Notice(key: Key('x'), inner: Key('y'))),
          _authorError('use only one'),
        );
      },
    );

    test('Visibility sets if; nested ones combine with &&', () {
      final nodes = _children(
        Visibility(
          visible: checked,
          child: Visibility(
            visible: number > const .literal(1),
            child: const Text('a'),
          ),
        ),
      );
      expect(nodes.single['if'], 'checked && number > 1');
      final either = _children(
        Visibility(
          visible: checked.or(number > const .literal(1)),
          child: Visibility(
            visible: number.eq(const .literal(1)).or(checked),
            child: const Text('a'),
          ),
        ),
      );
      expect(
        either.single['if'],
        '(checked || number > 1) && (number == 1 || checked)',
      );
    });

    test('Visibility with replacement generates the pair of nodes', () {
      final nodes = _children(
        core.Visibility(
          visible: checked.or(number > const .literal(1)),
          child: const Text('yes'),
          replacement: const Text('no'),
        ),
      );
      expect(nodes, [
        {'type': 'text', 'if': 'checked || number > 1', 'data': 'yes'},
        {'type': 'text', 'if': '!(checked || number > 1)', 'data': 'no'},
      ]);
      expect(
        _children(const Visibility(visible: .literal(false), child: Text('a'))),
        isEmpty,
      );
      expect(
        () => _json(
          Container(
            child: core.Visibility(
              visible: checked,
              child: const Text('a'),
              replacement: const Text('b'),
            ),
          ),
        ),
        _authorError('Visibility with replacement'),
      );
    });

    test(
      'the trama Visibility with replacement generates a visibility node',
      () {
        expect(
          _children(
            Visibility(
              visible: checked,
              child: const Text('a'),
              replacement: const Text('b'),
            ),
          ),
          [
            {
              'type': 'visibility',
              'visible': {r'$': 'checked'},
              'slots': {
                'replacement': {'type': 'text', 'data': 'b'},
              },
              'children': [
                {'type': 'text', 'data': 'a'},
              ],
            },
          ],
        );
      },
    );

    test('ForEach with key', () {
      final node = _children(
        ForEach(items, (item) => Text(item.asText), key: (item) => item),
      ).single;
      expect(node, {
        'type': 'text',
        'for': {'each': 'items', 'as': '_1', 'index': '_2', 'key': '_1'},
        'data': {r'$': '_1'},
      });
    });

    test('bind writes the path of a state and refuses a read-only root', () {
      expect(_root(SpecNode(_check, bind: checked))['bind'], 'checked');
      expect(
        _root(SpecNode(_check, bind: items.at(const .literal(0))))['bind'],
        'items[0]',
      );
      expect(
        () => _json(SpecNode(_check, bind: env['x'])),
        _authorError('read-only'),
      );
    });

    test('a ForEach as the only child is an error (M3)', () {
      expect(
        () => _json(
          Container(child: ForEach(items, (item) => Text(item.asText))),
        ),
        _authorError(
          '"container" accepts a single child, without "for": a ForEach '
          'generates one node per item; wrap it in a Column, Row or ListView',
        ),
      );
      expect(
        () => _json(ForEach(items, (item) => Text(item.asText))),
        _authorError('root'),
      );
    });

    test('two ForEach on the same node is an error', () {
      expect(
        () => _json(
          Column(
            children: [
              ForEach(
                items,
                (i) => ForEach(items, (item) => Text(item.asText)),
              ),
            ],
          ),
        ),
        _authorError('two ForEach on the same node'),
      );
    });

    test('.map returning a widget is an error that points to ForEach', () {
      expect(
        () => items.map((item) => .literal(Text(item.asText))).source,
        _authorError('use ForEach'),
      );
    });

    test('Container with color and decoration is an error (M10)', () {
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

    test('Defer needs a full screen id', () {
      expect(
        () => _json(const Defer(source: 'offers')),
        _authorError('full screen id'),
      );
    });
  });

  group('Screen', () {
    test('collects the used state and accepts state: to force it', () {
      final extra = state('extra', 1);
      final json = InlineScreen(
        id: 'test/state',
        state: [extra],
        build: () => Text(text.asText),
      ).toJson();
      expect(json['state'], {'extra': 1, 'text': 'hello'});
    });

    test('same name with a different initial value is an error (M11)', () {
      final other = state('text', 'bye');
      expect(
        InlineScreen(
          id: 'test/state',
          build: () =>
              Column(children: [Text(text.asText), Text(other.asText)]),
        ).toJson,
        _authorError('different initial values'),
      );
      final same = state('text', 'hello');
      expect(
        InlineScreen(
          id: 'test/state',
          build: () => Column(children: [Text(text.asText), Text(same.asText)]),
        ).toJson()['state'],
        {'text': 'hello'},
      );
    });

    test('id in the namespace/name format', () {
      expect(
        () => InlineScreen(id: 'home', build: () => const Text('a')),
        _authorError('namespace'),
      );
      expect(
        () => InlineScreen(id: 'Ex/home', build: () => const Text('a')),
        _authorError('namespace'),
      );
      expect(
        InlineScreen(id: 'ex/a/b-c', build: () => const Text('a')).id,
        'ex/a/b-c',
      );
    });

    test('onInit becomes on.init and the output is deterministic', () {
      final screen = InlineScreen(
        id: 'test/init',
        onInit: Do.all([
          number.set(number + const .literal(1)),
          Emit('ready'),
        ]),
        build: () => Text(number.asText),
      );
      final json = screen.toJson();
      expect(json['on'], {
        'init': [
          {
            'do': 'set',
            'path': 'number',
            'value': {r'$': 'number + 1'},
          },
          {'do': 'emit', 'name': 'ready'},
        ],
      });
      expect(jsonEncode(screen.toJson()), jsonEncode(json));
      expect(json.keys, ['sdui', 'id', 'state', 'on', 'root']);
    });
  });

  group('Fallback', () {
    const rated = ComponentSpec(
      'shop.rated',
      props: {'rating': Prop(PropType.integer)},
    );

    test('generates the child with the fallback key', () {
      expect(
        _root(
          Fallback(
            key: const Key('rating'),
            child: const SpecNode(rated, props: {'rating': 4}),
            fallback: Text(number.asText),
          ),
        ),
        {
          'type': 'shop.rated',
          'id': 'rating',
          'rating': 4,
          'fallback': {
            'type': 'text',
            'data': {r'$': 'number'},
          },
        },
      );
    });

    test(
      'Visibility in the child becomes the if of the node with fallback',
      () {
        final child = _children(
          Fallback(
            child: core.Visibility(
              visible: checked,
              child: const SpecNode(rated),
            ),
            fallback: const Text('no rating'),
          ),
        ).single;
        expect(child['if'], 'checked');
        expect(child['fallback'], {'type': 'text', 'data': 'no rating'});
      },
    );

    test('a child or fallback with more than one node is an error', () {
      expect(
        () => _json(
          Fallback(
            child: ForEach(items, (item) => const SpecNode(rated)),
            fallback: const Text('x'),
          ),
        ),
        _authorError('the child of a Fallback must generate a single node'),
      );
      expect(
        () => _json(
          Fallback(
            child: const SpecNode(rated),
            fallback: core.Visibility(
              visible: checked,
              child: const Text('a'),
              replacement: const Text('b'),
            ),
          ),
        ),
        _authorError('the fallback of a Fallback must generate a single node'),
      );
    });

    test('a Fallback inside the child of another is an error', () {
      expect(
        () => _json(
          const Fallback(
            child: Fallback(child: SpecNode(rated), fallback: Text('a')),
            fallback: Text('b'),
          ),
        ),
        _authorError('Fallback inside the child of another Fallback'),
      );
    });
  });
}

final class _Notice extends StatelessWidget {
  const _Notice({super.key, this.inner});

  final Key? inner;

  @override
  Widget build(BuildContext context) => Text('notice', key: inner);
}
