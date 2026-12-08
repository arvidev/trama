// These tests check the scopes of ForEach items, not keys: the ForEach has no
// key on purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'package:test/test.dart';
import 'package:trama/widgets.dart';

import 'fixtures/author/catalog.dart' show Toast;
import 'fixtures/author/harness.dart';
import 'support/inline_screen.dart';

extension type Task(Ref<Map<String, Object?>> ref) {
  Ref<int> get id => ref.field('id');
  Ref<String> get title => ref.field('title');
}

final tasks = state<List<Map<String, Object?>>>('tasks', [
  {'id': 1, 'title': 'one'},
  {'id': 2, 'title': 'two'},
  {'id': 3, 'title': 'three'},
]);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Screen _screen(Widget Function() build, {Action? onInit}) =>
    InlineScreen(id: 'test/scope', build: build, onInit: onInit);

void main() {
  group('NamedAction barrier (B2)', () {
    test('a ForEach item captured in the action is an error that teaches the parameter', () {
      final screen = _screen(
        () => Column(
          children: [
            ForEach(
              tasks,
              (t) => FilledButton(
                onPressed: NamedAction(
                  'remove',
                  build: (_) => tasks.set(
                    tasks.where((x) => Task(x).id.neq(Task(t).id)),
                  ),
                ),
                child: const Text('x'),
              ),
            ),
          ],
        ),
      );
      expect(
        screen.toJson,
        throwsA(
          isA<AuthorException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('ForEach item'),
              contains('action "remove"'),
              contains('Pass the value as a parameter'),
              contains("remove({'value': ...})"),
            ),
          ),
        ),
      );
    });

    test('passed as a parameter, remove drops only the tapped item', () async {
      final remove = NamedAction(
        'remove',
        params: ['id'],
        build: (p) =>
            tasks.set(tasks.where((x) => Task(x).id.neq(p<int>('id')))),
      );
      final screen = _screen(
        () => Column(
          children: [
            ForEach(
              tasks,
              (t) => FilledButton(
                onPressed: remove({'id': Task(t).id}),
                child: Text(Task(t).title.asText),
              ),
              key: (t) => Task(t).id,
            ),
          ],
        ),
      );
      final json = screen.toJson();
      expect(json['actions'], {
        'remove': [
          {
            'do': 'set',
            'path': 'tasks',
            'value': {r'$': 'filter(tasks, _1 => _1.id != id)'},
          },
        ],
      });
      final harness = Harness(json);
      expect(harness.validate(), isEmpty);
      final buttons = harness.all((node) => node.type == 'filledButton');
      await harness.fire(buttons[1], 'tap');
      expect(
        [for (final t in harness.read('tasks')! as List) (t as Map)['id']],
        [1, 3],
      );
      expect(harness.errors, isEmpty);
    });

    test('event inside a NamedAction is an error; as a parameter it works', () {
      final text = state('text', '');
      final store = NamedAction(
        'store',
        build: (_) => text.set(event.cast()),
      );
      expect(
        _screen(() => TextField(onChanged: store)).toJson,
        _authorError('"event" was used inside the action "store"'),
      );
      final byParameter = NamedAction(
        'store',
        params: ['value'],
        build: (p) => text.set(p('value')),
      );
      final json = _screen(
        () => TextField(
          onChanged: byParameter({'value': event}),
        ),
      ).toJson();
      expect(Harness(json).validate(), isEmpty);
    });

    test('NamedAction with the same name and different bodies is an error', () {
      final n = state('n', 0);
      final one = NamedAction('change', build: (_) => n.set(const .literal(1)));
      final two = NamedAction('change', build: (_) => n.set(const .literal(2)));
      expect(
        _screen(
          () => Row(
            children: [
              FilledButton(onPressed: one, child: null),
              FilledButton(onPressed: two, child: null),
            ],
          ),
        ).toJson,
        _authorError('different bodies'),
      );
    });

    test('arguments are checked against params', () {
      final n = state('n', 0);
      final add = NamedAction(
        'add',
        params: ['step'],
        build: (p) => n.set(n + p<int>('step')),
      );
      expect(
        _screen(() => FilledButton(onPressed: add, child: null)).toJson,
        _authorError('missing [step]'),
      );
      expect(
        _screen(
          () => FilledButton(
            onPressed: add({
              'step': const .literal(1),
              'x': const .literal(2),
            }),
            child: null,
          ),
        ).toJson,
        _authorError('unexpected [x]'),
      );
      final wrong = NamedAction('wrong', build: (p) => n.set(p<int>('y')));
      expect(
        _screen(() => FilledButton(onPressed: wrong, child: null)).toJson,
        _authorError('does not declare the parameter "y"'),
      );
    });

    test('a parameter named like a state is an error', () {
      final n = state('n', 0);
      final shadow = NamedAction(
        'shadow',
        params: ['n'],
        build: (p) => n.set(p<int>('n')),
      );
      expect(
        _screen(
          () => FilledButton(
            onPressed: shadow({'n': const .literal(1)}),
            child: null,
          ),
        ).toJson,
        _authorError('hides the state'),
      );
    });
  });

  group('lambdas and ForEach', () {
    final xs = state('xs', [1, 2, 3]);
    final ys = state('ys', [2, 3, 4]);

    test('a nested lambda does not shadow the outer one', () {
      final common = xs.where((x) => ys.any((y) => y.eq(x)));
      expect(common.source, 'filter(xs, _1 => any(ys, _2 => _2 == _1))');
      final json = _screen(
        () => Text(common.length.asText, key: const Key('n')),
      ).toJson();
      final harness = Harness(json);
      expect(harness.validate(), isEmpty);
      expect(harness.text('n'), 2);
    });

    test('a lambda inside ForEach uses the name after the item one', () {
      final json = _screen(
        () => Column(
          children: [
            ForEach(xs, (x) => Text(ys.where((y) => y > x).length.asText)),
          ],
        ),
      ).toJson();
      final harness = Harness(json);
      expect(harness.validate(), isEmpty);
      expect(
        [
          for (final e in harness.all((n) => n.type == 'text'))
            harness.prop(e, 'data'),
        ],
        [3, 2, 1],
      );
      final column = (json['root']! as Map)['children'] as List;
      expect((column.single as Map)['data'], {
        r'$': 'len(filter(ys, _3 => _3 > _1))',
      });
    });

    test('a nested ForEach reads the outer item', () {
      final groups = state('groups', [
        {
          'name': 'A',
          'items': ['a1', 'a2'],
        },
        {
          'name': 'B',
          'items': ['b1'],
        },
      ]);
      final json = _screen(
        () => Column(
          children: [
            ForEach(
              groups,
              (g) => Column(
                children: [
                  ForEach(
                    g['items'].cast<List<String>>(),
                    (item) => Text('${g['name']}: $item'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ).toJson();
      final harness = Harness(json);
      expect(harness.validate(), isEmpty);
      expect(
        [
          for (final e in harness.all((n) => n.type == 'text'))
            harness.prop(e, 'data'),
        ],
        ['A: a1', 'A: a2', 'B: b1'],
      );
      final inner =
          ((((json['root']! as Map)['children'] as List).single
                          as Map)['children']
                      as List)
                  .single
              as Map;
      expect(inner['for'], {'each': '_1.items', 'as': '_3', 'index': '_4'});
      expect((inner['data'] as Map)[r'$'], r"'${_1.name}: ${_3}'");
    });

    test('ForEach.indexed index', () {
      final json = _screen(
        () => Column(children: [ForEach.indexed(xs, (x, i) => Text('$i: $x'))]),
      ).toJson();
      final harness = Harness(json);
      expect(
        [
          for (final e in harness.all((n) => n.type == 'text'))
            harness.prop(e, 'data'),
        ],
        ['0: 1', '1: 2', '2: 3'],
      );
    });

    test('a lambda Ref used outside it is an error', () {
      Ref<int>? leaked;
      final filtered = xs.where((x) {
        leaked = x;
        return x > const .literal(1);
      });
      expect(filtered.source, 'filter(xs, _1 => _1 > 1)');
      expect(
        () => (leaked! + const .literal(1)).source,
        _authorError('outside the scope'),
      );
    });

    test('a ForEach item is writable; an action parameter is not', () {
      final checked = state('checked', [
        {'ok': false},
      ]);
      final json = _screen(
        () => Column(
          children: [ForEach(checked, (m) => Checkbox(bind: m.field('ok')))],
        ),
      ).toJson();
      expect(Harness(json).validate(), isEmpty);
      final write = NamedAction(
        'write',
        params: ['target'],
        build: (p) => p<int>('target').set(const .literal(1)),
      );
      expect(
        _screen(
          () => FilledButton(
            onPressed: write({'target': const .literal(1)}),
            child: null,
          ),
        ).toJson,
        _authorError('cannot be written'),
      );
    });
  });

  group('event, error and result', () {
    final n = state('n', 0);

    test('event outside a handler is an error', () {
      expect(
        _screen(() => const Text('x'), onInit: n.set(event.cast())).toJson,
        _authorError('"event" only exists'),
      );
    });

    test(
      'error only in onError; result only in the following actions',
      () async {
        final reply = local<int>('reply');
        final json = _screen(
          () => FilledButton(
            key: const Key('b'),
            onPressed: Do.all([
              Toast(
                message: 'hi',
              ).into(reply).onErrorDo(n.set(error['message'].cast())),
              n.set(reply.orElse(const .literal(7))),
            ]),
            child: null,
          ),
        ).toJson();
        final harness = Harness(json);
        expect(harness.validate(), isEmpty);
        await harness.fire(harness.byId('b'), 'tap');
        expect(harness.toasts, ['hi']);

        expect(
          _screen(() => const Text('x'), onInit: n.set(error.cast())).toJson,
          _authorError('onError'),
        );
        expect(
          _screen(
            () => const Text('x'),
            onInit: Do.all([
              n.set(reply),
              Toast(message: 'x').into(reply),
            ]),
          ).toJson,
          _authorError('actions after the one'),
        );
      },
    );
  });
}
