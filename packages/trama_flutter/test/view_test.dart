import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ActionDefinition, ComponentDefinition, RegistryDefinitions;
import 'package:trama_flutter/src/component.dart' show TramaContext;

import 'support/plain_widgets.dart';

class _Resolver implements DeferResolver {
  _Resolver(this.load);

  final Future<List<Object?>> Function(List<DeferRequest> requests) load;

  @override
  Future<List<Object?>> resolve(List<DeferRequest> requests) => load(requests);
}

DeferResolver bySource(
  Future<Map<String, Object?>> Function(List<DeferRequest> requests) load,
) => _Resolver((requests) async {
  final found = await load(requests);
  return [for (final request in requests) found[request.source]];
});

class Harness {
  Harness(
    Map<String, Object?> json, {
    Map<String, Object?> env = const {},
    DeferResolver? loader,
    void Function(TramaWidgets registry)? setup,
  }) {
    registry
      ..use(plainWidgets)
      ..component(
        ComponentDefinition(probe, (c) {
          final name = c.string('name') ?? c.id;
          builds[name] = (builds[name] ?? 0) + 1;
          return Text(c.string('text') ?? '');
        }),
      );
    setup?.call(registry);
    controller = TramaController(
      document: TramaDocument.parse(json),
      registry: registry.freeze(),
      env: env,
      onError: errors.add,
      onEvent: events.add,
      defer: loader,
    );
  }

  final registry = TramaWidgets();
  final errors = <TramaError>[];
  final events = <TramaEvent>[];
  final builds = <String, int>{};
  late final TramaController controller;

  Future<void> pump(WidgetTester tester) =>
      tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
}

const probe = ComponentSpec(
  't.probe',
  props: {'name': Prop(PropType.string), 'text': Prop(PropType.string)},
);

const broken = ComponentSpec('t.broken');

Widget _breaks(TramaContext c) => throw StateError('boom');

Map<String, Object?> doc(
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?> extra = const {},
}) => {'sdui': 1, 'state': state, 'root': root, ...extra};

Map<String, Object?> expr(String source) => {r'$': source};

void main() {
  testWidgets('renders text from the state', (tester) async {
    final h = Harness(
      doc(
        {'type': 'text', 'data': expr(r"'Hello, ${name}'")},
        state: {'name': 'Ana'},
      ),
    );
    await h.pump(tester);
    expect(find.text('Hello, Ana'), findsOneWidget);
    expect(h.errors, isEmpty);
  });

  testWidgets('tap runs an action and the condition starts to hold', (
    tester,
  ) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr("'total ' + n")},
            {
              'type': 'filledButton',
              'on': {
                'pressed': {'do': 'set', 'path': 'n', 'value': expr('n + 1')},
              },
              'children': [
                {'type': 'text', 'data': 'more'},
              ],
            },
            {'type': 'text', 'if': 'n >= 2', 'data': 'arrived'},
          ],
        },
        state: {'n': 0},
      ),
    );
    await h.pump(tester);
    expect(find.text('total 0'), findsOneWidget);
    expect(find.text('arrived'), findsNothing);

    await tester.tap(find.text('more'));
    await tester.pump();
    expect(find.text('total 1'), findsOneWidget);
    expect(find.text('arrived'), findsNothing);

    await tester.tap(find.text('more'));
    await tester.pump();
    expect(find.text('total 2'), findsOneWidget);
    expect(find.text('arrived'), findsOneWidget);
  });

  testWidgets('only the node that read the path rebuilds', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 't.probe', 'name': 'a', 'text': expr('a')},
            {'type': 't.probe', 'name': 'b', 'text': expr('b')},
            {'type': 't.probe', 'name': 'fixed', 'text': 'fixed'},
          ],
        },
        state: {'a': 'A1', 'b': 'B1'},
      ),
    );
    await h.pump(tester);
    expect(h.builds, {'a': 1, 'b': 1, 'fixed': 1});

    h.controller.write('a', 'A2');
    await tester.pump();
    expect(find.text('A2'), findsOneWidget);
    expect(h.builds, {'a': 2, 'b': 1, 'fixed': 1});

    h.controller.write('a', 'A2');
    await tester.pump();
    expect(h.builds['a'], 2);
  });

  testWidgets('repetition rebuilds only the changed item', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 't.probe',
              'for': {'each': 'items', 'key': 'item.id'},
              'name': expr("'item' + item.id"),
              'text': expr(r"'${index}: ${item.name}'"),
            },
          ],
        },
        state: {
          'items': [
            {'id': 1, 'name': 'one'},
            {'id': 2, 'name': 'two'},
          ],
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('0: one'), findsOneWidget);
    expect(find.text('1: two'), findsOneWidget);

    h.controller.write('items[1].name', 'TWO');
    await tester.pump();
    expect(find.text('1: TWO'), findsOneWidget);
    expect(h.builds, {'item1': 1, 'item2': 2});

    h.controller.write('items[2]', {'id': 3, 'name': 'three'});
    await tester.pump();
    expect(find.text('2: three'), findsOneWidget);
    expect(h.builds, {'item1': 1, 'item2': 2, 'item3': 1});
    expect(h.errors, isEmpty);
  });

  testWidgets('a repeated item key is reported', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'for': {'each': 'items', 'key': 'item.id'},
              'data': expr('item.name'),
            },
          ],
        },
        state: {
          'items': [
            {'id': 1, 'name': 'one'},
            {'id': 1, 'name': 'other'},
          ],
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('one'), findsOneWidget);
    expect(find.text('other'), findsOneWidget);
    expect(h.errors.single.kind, ErrorKind.build);
    expect(tester.takeException(), isNull);
  });

  testWidgets('input with bind writes and reads the state', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 'textField',
              'bind': 'form.email',
              'on': {
                'changed': {
                  'do': 'emit',
                  'name': 'typed',
                  'data': expr('event'),
                },
              },
            },
            {'type': 'text', 'data': expr("'echo: ' + form.email")},
          ],
        },
        state: {
          'form': {'email': 'a@b'},
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('echo: a@b'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'new@x');
    await tester.pump();
    expect(h.controller.read('form.email'), 'new@x');
    expect(find.text('echo: new@x'), findsOneWidget);
    expect(h.events.single.data, 'new@x');

    h.controller.write('form.email', 'server@x');
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'server@x',
    );
  });

  testWidgets('bind inside repetition and template writes to the source', (
    tester,
  ) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'for': {'each': 'tasks', 'as': 't', 'key': 't.id'},
              'use': 'row',
              'with': {'task': expr('t')},
            },
            {
              'type': 'text',
              'data': expr("'done: ' + len(filter(tasks, x => x.done))"),
            },
          ],
        },
        state: {
          'tasks': [
            {'id': 1, 'done': false},
            {'id': 2, 'done': false},
          ],
        },
        extra: {
          'templates': {
            'row': {'type': 'checkbox', 'bind': 'task.done'},
          },
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('done: 0'), findsOneWidget);

    await tester.tap(find.byType(PlainCheckbox).last);
    await tester.pump();
    expect(h.controller.read('tasks[1].done'), true);
    expect(h.controller.read('tasks[0].done'), false);
    expect(find.text('done: 1'), findsOneWidget);
    expect(
      tester.widget<PlainCheckbox>(find.byType(PlainCheckbox).last).value,
      true,
    );
    expect(h.errors, isEmpty);
  });

  testWidgets('unknown component uses fallback and reports', (tester) async {
    final h = Harness(
      doc({
        'type': 'column',
        'children': [
          {
            'type': 'grafico3d',
            'fallback': {'type': 'text', 'data': 'no chart'},
          },
          {'type': 'hologram'},
          {'type': 'text', 'data': 'rest'},
        ],
      }),
    );
    await h.pump(tester);
    expect(find.text('no chart'), findsOneWidget);
    expect(find.text('rest'), findsOneWidget);
    expect(find.textContaining('hologram'), findsOneWidget);
    expect(
      h.errors.map((e) => e.kind),
      everyElement(ErrorKind.unknownComponent),
    );
    expect(h.errors, hasLength(2));
    expect(
      [
        for (final issue in h.controller.validate())
          (issue.code, issue.path, issue.severity),
      ],
      [
        ('unknown-component', 'root.children[0]', Severity.warning),
        ('unknown-component', 'root.children[1]', Severity.error),
      ],
    );
  });

  testWidgets('build error stays contained in the node', (tester) async {
    final h = Harness(
      doc({
        'type': 'column',
        'children': [
          {'type': 't.broken'},
          {'type': 'text', 'data': 'neighbor'},
        ],
      }),
      setup: (registry) =>
          registry.component(const ComponentDefinition(broken, _breaks)),
    );
    await h.pump(tester);
    expect(find.text('neighbor'), findsOneWidget);
    expect(h.errors.single.kind, ErrorKind.build);
    expect(tester.takeException(), isNull);
  });

  testWidgets('expression error becomes null and the rest goes on', (
    tester,
  ) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr('name * 2')},
            {'type': 'text', 'data': 'ok'},
          ],
        },
        state: {'name': 'Ana'},
      ),
    );
    await h.pump(tester);
    expect(find.text('ok'), findsOneWidget);
    expect(h.errors.single.kind, ErrorKind.expression);
    expect(h.errors.single.nodeId, '@root/0');
  });

  testWidgets('init runs once and the host action receives the context', (
    tester,
  ) async {
    final contexts = <Object?>[];
    final h = Harness(
      doc(
        {'type': 'text', 'data': expr("'v' + version")},
        state: {'version': 0},
        extra: {
          'on': {
            'init': [
              {'do': 'set', 'path': 'version', 'value': 7},
              {'do': 't.registrar'},
            ],
          },
        },
      ),
      setup: (registry) => registry.action(
        ActionDefinition(const ActionSpec('t.registrar'), (call) {
          contexts.add(call.buildContext);
          return null;
        }),
      ),
    );
    await h.pump(tester);
    await tester.pump();
    expect(find.text('v7'), findsOneWidget);
    expect(contexts.single, isA<BuildContext>());

    await h.pump(tester);
    await tester.pump();
    expect(contexts, hasLength(1));
  });

  testWidgets('async host action feeds the next one', (tester) async {
    final gate = Completer<Object?>();
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 'filledButton',
              'on': {
                'pressed': [
                  {'do': 'set', 'path': 'loading', 'value': true},
                  {'do': 't.fetch', 'as': 'r'},
                  {'do': 'set', 'path': 'balance', 'value': expr('r.balance')},
                  {'do': 'set', 'path': 'loading', 'value': false},
                ],
              },
              'children': [
                {'type': 'text', 'data': 'fetch'},
              ],
            },
            {'type': 'circularProgressIndicator', 'if': 'loading'},
            {'type': 'text', 'data': expr("'balance ' + (balance ?? '-')")},
          ],
        },
        state: {'loading': false, 'balance': null},
      ),
      setup: (registry) => registry.action(
        ActionDefinition(const ActionSpec('t.fetch'), (call) => gate.future),
      ),
    );
    await h.pump(tester);
    await tester.tap(find.text('fetch'));
    await tester.pump();
    expect(find.byType(PlainProgress), findsOneWidget);
    expect(find.text('balance -'), findsOneWidget);

    gate.complete({'balance': 42});
    await tester.pump();
    await tester.pump();
    expect(find.byType(PlainProgress), findsNothing);
    expect(find.text('balance 42'), findsOneWidget);
  });

  testWidgets('env updates the screen and replace swaps the document', (
    tester,
  ) async {
    final h = Harness(
      doc({'type': 'text', 'data': expr("'hi ' + env.user.name")}),
      env: {
        'user': {'name': 'Ana'},
      },
    );
    await h.pump(tester);
    expect(find.text('hi Ana'), findsOneWidget);

    h.controller.setEnv('user', {'name': 'Bea'});
    await tester.pump();
    expect(find.text('hi Bea'), findsOneWidget);

    h.controller.replace(
      TramaDocument.parse(doc({'type': 'text', 'data': 'new screen'})),
    );
    await tester.pump();
    expect(find.text('new screen'), findsOneWidget);
    expect(find.text('hi Bea'), findsNothing);
  });

  testWidgets('slots and lazy list', (tester) async {
    final h = Harness(
      doc({
        'type': 'listView',
        'children': [
          {
            'type': 't.card',
            'for': 'range(200)',
            'slots': {
              'title': {'type': 'text', 'data': expr("'row ' + item")},
            },
          },
        ],
      }),
      setup: (registry) => registry.component(
        ComponentDefinition(
          const ComponentSpec('t.card', slots: {'title'}),
          (c) => SizedBox(height: 100, child: c.slot('title')),
        ),
      ),
    );
    await h.pump(tester);
    expect(find.text('row 0'), findsOneWidget);
    expect(find.text('row 199'), findsNothing);
    expect(tester.widgetList(find.byType(Text)).length, lessThan(30));
  });

  testWidgets('subscriptions are cancelled on unmount', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr('a')},
            {'type': 'text', 'if': 'b', 'data': 'b'},
          ],
        },
        state: {'a': 'x', 'b': true},
      ),
    );
    await h.pump(tester);
    expect(h.controller.subscriptionCount, 2);

    await tester.pumpWidget(const SizedBox());
    expect(h.controller.subscriptionCount, 0);
  });

  group('defer', () {
    Map<String, Object?> screen() => doc(
      extra: {'id': 'example/home'},
      {
        'type': 'column',
        'children': [
          {'type': 'text', 'data': 'topo'},
          for (final source in ['offers', 'statement'])
            {
              'type': 'defer',
              'source': source,
              'slots': {
                'placeholder': {
                  'type': 'container',
                  'height': 80,
                  'children': [
                    {'type': 'text', 'data': 'loading $source'},
                  ],
                },
                'error': {'type': 'text', 'data': 'failed $source'},
              },
            },
        ],
      },
    );

    testWidgets('loads in a batch and swaps the placeholder', (tester) async {
      final calls = <List<String>>[];
      final gate = Completer<void>();
      final h = Harness(
        screen(),
        loader: bySource((requests) async {
          calls.add([for (final request in requests) request.source]);
          await gate.future;
          return {
            for (final request in requests)
              request.source: doc(
                {
                  'type': 'filledButton',
                  'on': {
                    'pressed': {
                      'do': 'set',
                      'path': 'n',
                      'value': expr('n + 1'),
                    },
                  },
                  'children': [
                    {'type': 'text', 'data': expr("'${request.source} ' + n")},
                  ],
                },
                state: {'n': 0},
              ),
          };
        }),
      );
      await h.pump(tester);
      expect(find.text('topo'), findsOneWidget);
      expect(find.text('loading offers'), findsOneWidget);
      expect(find.text('loading statement'), findsOneWidget);
      expect(tester.getSize(find.byType(Container).first).height, 80);

      gate.complete();
      await tester.pump();
      await tester.pump();
      expect(calls, [
        ['offers', 'statement'],
      ]);
      expect(find.text('loading offers'), findsNothing);
      expect(find.text('offers 0'), findsOneWidget);
      expect(find.text('statement 0'), findsOneWidget);

      await tester.tap(find.text('offers 0'));
      await tester.pump();
      expect(find.text('offers 1'), findsOneWidget);
      expect(find.text('statement 0'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('failure shows the error slot and reports', (tester) async {
      final h = Harness(
        screen(),
        loader: bySource(
          (requests) async => {
            'offers': doc({'type': 'text', 'data': 'offers ok'}),
          },
        ),
      );
      await h.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(find.text('offers ok'), findsOneWidget);
      expect(find.text('failed statement'), findsOneWidget);
      expect(h.errors.single.kind, ErrorKind.defer);
      expect(h.errors.single.documentId, 'example/home');
      expect(h.errors.single.nodeId, '@root/2');
    });

    testWidgets('errors in children go out with the id of the child document', (
      tester,
    ) async {
      final h = Harness(
        screen(),
        loader: bySource(
          (requests) async => {
            'offers': doc(
              {'type': 't.none'},
              extra: {'id': 'offers/featured'},
            ),
            'statement': doc({'type': 't.none'}),
          },
        ),
      );
      await h.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(
        [for (final error in h.errors) (error.kind, error.documentId)],
        unorderedEquals([
          (ErrorKind.unknownComponent, 'offers/featured'),
          (ErrorKind.unknownComponent, 'statement'),
        ]),
      );
    });

    testWidgets('child follows the parent env and lets go on exit', (
      tester,
    ) async {
      final h = Harness(
        doc({
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr("'parent ' + env.user.name")},
            {'type': 'defer', 'source': 'offers'},
          ],
        }),
        env: {
          'user': {'name': 'Ana'},
          'balance': 10,
        },
        loader: bySource(
          (requests) async => {
            'offers': doc({
              'type': 'column',
              'children': [
                {
                  'type': 't.probe',
                  'name': 'name',
                  'text': expr("'child ' + env.user.name"),
                },
                {
                  'type': 't.probe',
                  'name': 'balance',
                  'text': expr("'balance ' + env.balance"),
                },
              ],
            }),
          },
        ),
      );
      await h.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(find.text('child Ana'), findsOneWidget);
      final saldoBuilds = h.builds['balance'];

      h.controller.setEnv('user', {'name': 'Bea'});
      await tester.pump();
      expect(find.text('parent Bea'), findsOneWidget);
      expect(find.text('child Bea'), findsOneWidget);
      expect(h.builds['balance'], saldoBuilds);

      h.controller.setEnv('balance', 25);
      await tester.pump();
      expect(find.text('balance 25'), findsOneWidget);

      h.controller.replace(
        TramaDocument.parse(doc({'type': 'text', 'data': 'end'})),
      );
      await tester.pump();
      expect(h.controller.subscriptionCount, 0);
      h.controller.setEnv('balance', 30);
      await tester.pump();
      expect(h.errors, isEmpty);
    });
  });

  testWidgets('node errors go out with the document id', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 't.none'},
            {'type': 't.broken'},
            {'type': 'text', 'data': expr('1 / x.y')},
          ],
        },
        extra: {'id': 'example/counter'},
      ),
      setup: (registry) =>
          registry.component(const ComponentDefinition(broken, _breaks)),
    );
    await h.pump(tester);
    expect(
      [for (final error in h.errors) (error.kind, error.documentId)],
      [
        (ErrorKind.unknownComponent, 'example/counter'),
        (ErrorKind.build, 'example/counter'),
        (ErrorKind.expression, 'example/counter'),
      ],
    );
  });

  group('component contract in debug', () {
    const spec = ComponentSpec(
      't.card',
      props: {'title': Prop(PropType.string)},
      events: {'tap'},
      slots: {'footer'},
    );

    Future<Object?> render(
      WidgetTester tester,
      Widget Function(TramaContext c) builder,
    ) async {
      final h = Harness(
        doc({
          'type': 't.card',
          'title': 'Hello',
          'slots': {
            'footer': {'type': 'text', 'data': 'footer'},
          },
        }),
        setup: (registry) =>
            registry.component(ComponentDefinition(spec, builder)),
      );
      await h.pump(tester);
      expect(h.errors, isEmpty);
      return tester.takeException();
    }

    Matcher violation(String fragment) => isA<AssertionError>().having(
      (e) => '${e.message}',
      'message',
      allOf(contains('"t.card"'), contains(fragment)),
    );

    testWidgets('reading only what is declared does not fire', (tester) async {
      final error = await render(
        tester,
        (c) => GestureDetector(
          onTap: c.handler('tap'),
          child: Column(
            children: [Text(c.string('title') ?? ''), ?c.slot('footer')],
          ),
        ),
      );
      expect(error, isNull);
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('footer'), findsOneWidget);
    });

    testWidgets('undeclared prop', (tester) async {
      final error = await render(
        tester,
        (c) => Text(c.string('subtitle') ?? ''),
      );
      expect(error, violation('the prop "subtitle"'));
    });

    testWidgets('undeclared event', (tester) async {
      final error = await render(
        tester,
        (c) => GestureDetector(
          onLongPress: c.handler('longPress'),
          child: const Text('x'),
        ),
      );
      expect(error, violation('the event "longPress"'));
    });

    testWidgets('undeclared slot', (tester) async {
      final error = await render(
        tester,
        (c) => c.slot('topo') ?? const SizedBox(),
      );
      expect(error, violation('the slot "topo"'));
    });

    testWidgets('bind without bind in the spec', (tester) async {
      final error = await render(tester, (c) => Text('${c.binding?.value}'));
      expect(error, violation('the bind'));
    });
  });

  group('concurrency and cancellation', () {
    Map<String, Object?> button(Object? tap) => doc(
      {
        'type': 'column',
        'children': [
          {
            'type': 'filledButton',
            'on': {'pressed': tap},
            'children': [
              {'type': 'text', 'data': 'pay'},
            ],
          },
          {'type': 'text', 'data': expr("'paid ' + paid")},
        ],
      },
      state: {'paid': 0, 'loading': false},
    );

    List<Object?> pay() => [
      {'do': 'set', 'path': 'loading', 'value': true},
      {
        'do': 't.pay',
        'finally': {'do': 'set', 'path': 'loading', 'value': false},
      },
      {'do': 'set', 'path': 'paid', 'value': expr('paid + 1')},
    ];

    testWidgets('double tap with drop pays once', (tester) async {
      final gates = <Completer<Object?>>[];
      final h = Harness(
        button(pay()),
        setup: (registry) => registry.action(
          ActionDefinition(const ActionSpec('t.pay'), (call) {
            final gate = Completer<Object?>();
            gates.add(gate);
            return gate.future;
          }),
        ),
      );
      await h.pump(tester);
      await tester.tap(find.text('pay'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('pay'));
      await tester.pump();
      expect(gates, hasLength(1));
      expect(h.controller.read('loading'), true);

      gates.single.complete(null);
      await tester.pump();
      await tester.pump();
      expect(find.text('paid 1'), findsOneWidget);
      expect(h.controller.read('loading'), false);

      await tester.tap(find.text('pay'));
      await tester.pump();
      gates.last.complete(null);
      await tester.pump();
      await tester.pump();
      expect(gates, hasLength(2));
      expect(find.text('paid 2'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('policy queue in JSON pays each tap, in order', (
      tester,
    ) async {
      final gates = <Completer<Object?>>[];
      final h = Harness(
        button({'do': pay(), 'policy': 'queue'}),
        setup: (registry) => registry.action(
          ActionDefinition(const ActionSpec('t.pay'), (call) {
            final gate = Completer<Object?>();
            gates.add(gate);
            return gate.future;
          }),
        ),
      );
      await h.pump(tester);
      await tester.tap(find.text('pay'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('pay'));
      await tester.pump();
      gates.single.complete(null);
      await tester.pump();
      expect(gates, hasLength(2));
      gates.last.complete(null);
      await tester.pump();
      expect(find.text('paid 2'), findsOneWidget);
    });

    testWidgets(
      'leaving the screen cancels the action, runs the finally and silences the error',
      (
        tester,
      ) async {
        final gate = Completer<Object?>();
        ActionCall? received;
        final h = Harness(
          button([
            ...pay(),
            {'do': 'emit', 'name': 'paid'},
          ]),
          setup: (registry) => registry.action(
            ActionDefinition(const ActionSpec('t.pay'), (call) {
              received = call;
              return gate.future;
            }),
          ),
        );
        await h.pump(tester);
        await tester.tap(find.text('pay'));
        await tester.pump();
        expect(received!.isCancelled, false);
        expect(received!.buildContext, isA<BuildContext>());

        await tester.pumpWidget(const SizedBox());
        h.controller.dispose();
        await tester.pump();
        expect(received!.isCancelled, true);
        gate.completeError(StateError('cancelled'));
        await tester.pump();
        expect(h.controller.read('loading'), false);
        expect(h.controller.read('paid'), 0);
        expect(h.events, isEmpty);
        expect(h.errors, isEmpty);
      },
    );

    testWidgets('app dispatch runs on.<name> of the screen', (tester) async {
      final h = Harness(
        doc(
          {'type': 'text', 'data': expr("'balance ' + balance")},
          state: {'balance': 0},
          extra: {
            'on': {
              'balance.updated': {
                'do': 'set',
                'path': 'balance',
                'value': expr('event'),
              },
            },
          },
        ),
      );
      await h.pump(tester);
      await h.controller.dispatch('balance.updated', 30);
      await tester.pump();
      expect(find.text('balance 30'), findsOneWidget);
      await h.controller.dispatch('other', 1);
      expect(h.errors, isEmpty);
    });
  });

  testWidgets('two defers with the same source and different params', (
    tester,
  ) async {
    final h = Harness(
      doc({
        'type': 'column',
        'children': [
          for (final month in [1, 2])
            {
              'type': 'defer',
              'source': 'invoice',
              'params': {'month': month},
            },
        ],
      }),
      loader: TramaDeferLoader(
        (request) async =>
            doc({'type': 'text', 'data': 'invoice ${request.params['month']}'}),
      ),
    );
    await h.pump(tester);
    await tester.pump();
    await tester.pump();
    expect(find.text('invoice 1'), findsOneWidget);
    expect(find.text('invoice 2'), findsOneWidget);
    expect(h.errors, isEmpty);
  });
}
