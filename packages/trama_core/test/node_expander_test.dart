import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

class _TestScreen {
  _TestScreen(
    Map<String, Object?> root, {
    Map<String, Object?> extra = const {},
  }) {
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
    test('if decides whether the node enters; the key is the id', () {
      final screen = _TestScreen(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'id': 'a', 'if': 'shown'},
            {'type': 'text', 'id': 'b', 'if': '!shown'},
            {'type': 'text'},
          ],
        },
        extra: {
          'state': {'shown': true},
        },
      );
      expect([for (final i in screen.expand()) i.key], ['a', '@root/2']);
      screen.session.write('shown', false);
      expect([for (final i in screen.expand()) i.key], ['b', '@root/2']);
    });

    test('for repeats with as, index and key, and if per item', () {
      final screen = _TestScreen(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'id': 'row',
              'for': {
                'each': 'items',
                'as': 'product',
                'index': 'i',
                'key': 'product.id',
              },
              'if': '!product.hidden',
              'text': _expr(r"'${i}: ${product.name}'"),
            },
          ],
        },
        extra: {
          'state': {
            'items': [
              {'id': 7, 'name': 'seven'},
              {'id': 8, 'name': 'eight', 'hidden': true},
              {'id': 9, 'name': 'nine'},
            ],
          },
        },
      );
      final instances = screen.expand();
      expect([for (final i in instances) i.key], ['row/7', 'row/9']);
      expect(
        [for (final i in instances) screen.prop(i, 'text')],
        ['0: seven', '2: nine'],
      );
      expect(screen.errors, isEmpty);
    });

    test(
      'without key, the key is the index; for over text uses item and index',
      () {
        final screen = _TestScreen(
          {
            'type': 'column',
            'children': [
              {
                'type': 'text',
                'id': 'n',
                'for': 'numbers',
                'text': _expr(r"'${index}=${item}'"),
              },
            ],
          },
          extra: {
            'state': {
              'numbers': [10, 20],
            },
          },
        );
        final instances = screen.expand();
        expect([for (final i in instances) i.key], ['n/0', 'n/1']);
        expect(screen.prop(instances[1], 'text'), '1=20');
      },
    );

    test('a repeated key is reported and gets the index', () {
      final screen = _TestScreen(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'id': 'x',
              'for': {'each': 'items', 'key': 'item.id'},
            },
          ],
        },
        extra: {
          'state': {
            'items': [
              {'id': 1},
              {'id': 1},
            ],
          },
        },
      );
      expect([for (final i in screen.expand()) i.key], ['x/1', 'x/1#1']);
      expect(screen.errors.single.kind, ErrorKind.build);
      expect(screen.errors.single.nodeId, 'x');
      expect(screen.errors.single.message, contains('repeated'));
    });

    test(
      'a for.each that is not a list is reported; null disappears silently',
      () {
        final screen = _TestScreen(
          {
            'type': 'column',
            'children': [
              {'type': 'text', 'id': 'a', 'for': 'word'},
              {'type': 'text', 'id': 'b', 'for': 'nothing'},
            ],
          },
          extra: {
            'state': {'word': 'abc'},
          },
        );
        expect(screen.expand(), isEmpty);
        expect(screen.errors.single.kind, ErrorKind.expression);
        expect(screen.errors.single.nodeId, 'a');
      },
    );

    test('the item has a path alias: writing to it writes to the source', () {
      final screen = _TestScreen(
        {
          'type': 'column',
          'children': [
            {
              'type': 'input',
              'id': 'done',
              'for': 'tasks',
              'bind': 'item.done',
            },
          ],
        },
        extra: {
          'state': {
            'tasks': [
              {'done': false},
              {'done': false},
            ],
          },
        },
      );
      final second = screen.expand()[1];
      screen.session.assign(second.node.bind!, second.scope, true);
      expect(screen.session.read('tasks[1].done'), true);
      expect(screen.session.read('tasks[0].done'), false);
    });

    test('the tracker records only what the expansion read', () {
      final screen = _TestScreen(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'if': 'a'},
            {'type': 'text', 'for': 'values'},
          ],
        },
        extra: {
          'state': {
            'a': true,
            'b': 1,
            'values': [1],
          },
        },
      );
      final tracker = Tracker();
      screen.expand(tracker);
      var notices = 0;
      screen.session.subscribe(tracker.deps, () => notices++);
      screen.session.write('b', 2);
      expect(notices, 0);
      screen.session.write('values', [1, 2]);
      screen.session.write('a', false);
      expect(notices, 2);
    });
  });

  group('instantiateTemplate', () {
    Map<String, Object?> extra({bool shown = true}) => {
      'state': {
        'products': [
          {'name': 'coffee', 'favorite': false},
        ],
        'shown': shown,
      },
      'templates': {
        'row': {
          'type': 'button',
          'if': 'visible',
          'label': _expr(r"'${title}: ${product.name}'"),
          'bind': 'product.favorite',
        },
      },
    };

    Map<String, Object?> root() => {
      'type': 'column',
      'children': [
        {
          'use': 'row',
          'id': 'usage',
          'for': {'each': 'products', 'as': 'p'},
          'with': {
            'product': _expr('p'),
            'title': 'Product',
            'visible': _expr('shown'),
          },
        },
      ],
    };

    test('evaluates with in a new scope and expands the template root', () {
      final screen = _TestScreen(root(), extra: extra());
      final usage = screen.expand().single;
      final instance = instantiateTemplate(
        screen.session,
        usage.node,
        usage.scope,
        Tracker(),
      )!;
      expect(instance.key, '@template.row');
      expect(instance.scope.has('p'), false);
      expect(screen.prop(instance, 'label'), 'Product: coffee');
      screen.session.assign(instance.node.bind!, instance.scope, true);
      expect(screen.session.read('products[0].favorite'), true);
    });

    test('a false if on the template root returns null', () {
      final screen = _TestScreen(root(), extra: extra(shown: false));
      final usage = screen.expand().single;
      expect(
        instantiateTemplate(screen.session, usage.node, usage.scope, Tracker()),
        isNull,
      );
    });

    test('a node without use returns null', () {
      final screen = _TestScreen(root(), extra: extra());
      expect(
        instantiateTemplate(
          screen.session,
          screen.session.document.root,
          TramaSession.rootScope,
          Tracker(),
        ),
        isNull,
      );
    });
  });
}
