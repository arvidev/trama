import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_core/widgets.dart' as dsl;
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

/// A component written as a class, with a field of each kind.
final class Probe extends dsl.TramaWidget {
  const Probe(
    this.label, {
    super.key,
    this.count,
    this.color,
    this.onTap,
    this.header,
    this.children = const [],
    this.bind,
    this.rowBuilder,
    this.accepts,
  });

  factory Probe.fromJson(dsl.NodeReader r) {
    decodes++;
    return Probe(
      r.requireText('label'),
      count: r.integer('count'),
      color: r.color('color'),
      onTap: r.event('tap'),
      header: r.slot('header'),
      children: r.children(),
      bind: r.bind<String?>(PropType.string),
      rowBuilder: r.template('row', const ['index']),
      accepts: r.lambda('accepts', PropType.boolean, const ['value']),
    );
  }

  static var decodes = 0;

  final String label;
  final dsl.Value<int>? count;
  final dsl.Color? color;
  final dsl.Action? onTap;
  final dsl.Widget? header;
  final List<dsl.Widget> children;
  final dsl.Ref<String?>? bind;
  final dsl.Widget Function(dsl.BuildContext, dsl.Expr<Object?>)? rowBuilder;
  final Object? Function(dsl.Expr<Object?> value)? accepts;

  @override
  String get type => 'test.probe';

  @override
  void encode(dsl.NodeWriter w) {}
}

/// A child read as data by its parent.
final class Item extends dsl.TramaWidget {
  const Item(this.text, {super.key, this.onTap});

  factory Item.fromJson(dsl.NodeReader r) =>
      Item(r.requireText('text'), onTap: r.event('tap'));

  final String text;
  final dsl.Action? onTap;

  @override
  String get type => 'test.item';

  @override
  void encode(dsl.NodeWriter w) {}
}

final builds = <String, int>{};
final bindings = <TramaBinding?>[];

final class ProbeBuilder extends TramaBuilder<Probe> {
  const ProbeBuilder();

  @override
  Widget build(BuildContext context, Probe node, TramaBuildScope s) {
    final label = s.text(node.label) ?? '';
    builds[label.split(' ').first] = (builds[label.split(' ').first] ?? 0) + 1;
    bindings.add(s.binding(node.bind));
    final row = s.template(node.rowBuilder);
    final accepts = s.lambda(node.accepts);
    return GestureDetector(
      onTap: s.handler(node.onTap),
      child: Column(
        children: [
          Text('$label ${s.watch(node.count) ?? '-'} ${s.raw(node.color)}'),
          ?s.child(node.header),
          ...s.children(node.children),
          if (row != null) row.build({'index': 7}),
          if (accepts != null) Text('accepts: ${accepts({'value': 3})}'),
          for (final item in s.items<Item>(node.children))
            GestureDetector(
              onTap: item.scope.handler(item.node.onTap),
              child: Text('item ${item.scope.text(item.node.text)}'),
            ),
        ],
      ),
    );
  }
}

final class ItemBuilder extends TramaBuilder<Item> {
  const ItemBuilder();

  @override
  Widget build(BuildContext context, Item node, TramaBuildScope s) =>
      Text('child ${s.text(node.text)}');
}

Map<String, Object?> expr(String source) => {r'$': source};

Future<TramaController> pump(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
}) async {
  final registry = TramaWidgets()
    ..use(plainWidgets)
    ..nodes(const [
      TramaComponent(Probe.fromJson, ProbeBuilder()),
      TramaComponent(Item.fromJson, ItemBuilder()),
    ]);
  final controller = TramaController(
    document: TramaDocument.parse({'sdui': 1, 'state': state, 'root': root}),
    registry: registry.freeze(),
  );
  await tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
  return controller;
}

void main() {
  setUp(() {
    builds.clear();
    bindings.clear();
  });

  test('the registry derives the spec from fromJson', () {
    final snapshot =
        (TramaWidgets()..node(Probe.fromJson, const ProbeBuilder())).freeze();
    final spec = snapshot.catalog.components['test.probe']!;
    expect(spec, same(specOf(Probe.fromJson)));
    expect(spec.props.keys, ['label', 'count', 'color', 'accepts']);
    expect(spec.events, {'tap'});
    expect(spec.slots, {'header', 'row'});
    expect(spec.locals, {
      'row': {'index'},
      'accepts': {'value'},
    });
    expect(spec.bind, PropType.string);
    expect(snapshot.capabilities.components['test.probe'], 1);
  });

  testWidgets('values, slots, children, templates and lambdas', (
    tester,
  ) async {
    await pump(
      tester,
      {
        'type': 'test.probe',
        'label': expr("'A ' + name"),
        'count': 2.6,
        'color': '#FF0000',
        'accepts': expr('value > 2'),
        'slots': {
          'header': {'type': 'text', 'data': 'header'},
          'row': {'type': 'text', 'data': expr("'row ' + index")},
        },
        'children': [
          {
            'type': 'test.item',
            'for': {'each': 'items', 'as': 'it', 'key': 'it'},
            'text': expr('it'),
          },
        ],
      },
      state: {
        'name': 'Ana',
        'items': ['x', 'y'],
      },
    );
    expect(find.text('A Ana 3 #FF0000'), findsOneWidget);
    expect(find.text('header'), findsOneWidget);
    expect(find.text('child x'), findsOneWidget);
    expect(find.text('child y'), findsOneWidget);
    expect(find.text('row 7'), findsOneWidget);
    expect(find.text('accepts: true'), findsOneWidget);
    expect(find.text('item x'), findsOneWidget);
    expect(find.text('item y'), findsOneWidget);
  });

  testWidgets('only the nodes whose values changed rebuild', (tester) async {
    final controller = await pump(
      tester,
      {
        'type': 'column',
        'children': [
          {'type': 'test.probe', 'label': expr("'A ' + a")},
          {'type': 'test.probe', 'label': expr("'B ' + b")},
        ],
      },
      state: {'a': 1, 'b': 1},
    );
    expect(builds, {'A': 1, 'B': 1});
    controller.write('a', 2);
    await tester.pump();
    expect(find.text('A 2 - null'), findsOneWidget);
    expect(builds, {'A': 2, 'B': 1});
  });

  testWidgets('a node is decoded once, whatever the rebuilds', (tester) async {
    final controller = await pump(
      tester,
      {
        'type': 'test.probe',
        'label': expr("'A ' + a"),
      },
      state: {'a': 1},
    );
    final decodes = Probe.decodes;
    controller.write('a', 2);
    await tester.pump();
    controller.write('a', 3);
    await tester.pump();
    expect(Probe.decodes, decodes);
  });

  testWidgets('events run the steps, with the scope of each item', (
    tester,
  ) async {
    final controller = await pump(
      tester,
      {
        'type': 'test.probe',
        'label': expr("'A ' + n"),
        'on': {
          'tap': [
            {'do': 'set', 'path': 'n', 'value': expr('n + 1')},
          ],
        },
        'children': [
          {
            'type': 'test.item',
            'for': {'each': 'items', 'as': 'it', 'key': 'it'},
            'text': expr('it'),
            'on': {
              'tap': [
                {'do': 'set', 'path': 'picked', 'value': expr('it')},
              ],
            },
          },
        ],
      },
      state: {
        'n': 0,
        'picked': null,
        'items': ['x', 'y'],
      },
    );
    await tester.tap(find.text('item y'));
    await tester.pump();
    expect(controller.read('picked'), 'y');
    await tester.tap(find.text('A 0 - null'));
    await tester.pump();
    expect(controller.read('n'), 1);
  });

  testWidgets('bind reads and writes the state', (tester) async {
    final controller = await pump(
      tester,
      {'type': 'test.probe', 'label': 'A', 'bind': 'name'},
      state: {'name': 'Ana'},
    );
    final binding = bindings.last!;
    expect(binding.value, 'Ana');
    expect(binding.set('Bea'), 'Bea');
    expect(controller.read('name'), 'Bea');
  });

  testWidgets('if and fallback work as with any component', (tester) async {
    final controller = await pump(
      tester,
      {
        'type': 'column',
        'children': [
          {'type': 'test.probe', 'if': 'show', 'label': 'A'},
          {
            'type': 'test.missing',
            'fallback': {'type': 'test.probe', 'label': 'B'},
          },
        ],
      },
      state: {'show': true},
    );
    expect(find.text('A - null'), findsOneWidget);
    expect(find.text('B - null'), findsOneWidget);
    controller.write('show', false);
    await tester.pump();
    expect(find.text('A - null'), findsNothing);
  });
}
