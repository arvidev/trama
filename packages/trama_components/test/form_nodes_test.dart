// The builders of group (f), form fields and selection, written as
// TramaBuilder classes: what each node reads makes it rebuild, and the
// items read as data keep the scope of their `for`.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/material.dart';
import 'package:trama_components/src/components/forms.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/material_harness.dart' show emit, expr;

/// How many times each counted builder ran, by type.
final builds = <String, int>{};

/// Counts the builds of [inner] under [name].
final class _Counted<N extends t.TramaWidget> extends TramaBuilder<N> {
  const _Counted(this.name, this.inner);

  final String name;
  final TramaBuilder<N> inner;

  @override
  Widget build(BuildContext context, N node, TramaBuildScope s) {
    builds[name] = (builds[name] ?? 0) + 1;
    return inner.build(context, node, s);
  }
}

Future<TramaController> _pump(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  List<TramaEvent>? events,
}) async {
  builds.clear();
  final registry =
      (TramaWidgets()
            ..use(materialComponents)
            ..node(
              t.Checkbox.fromJson,
              const _Counted('checkbox', CheckboxBuilder()),
              override: true,
            )
            ..node(
              t.Slider.fromJson,
              const _Counted('slider', SliderBuilder()),
              override: true,
            )
            ..node(
              t.TextField.fromJson,
              const _Counted('textField', TextFieldBuilder()),
              override: true,
            ))
          .freeze();
  final document = TramaDocument.parse({
    'sdui': 1,
    'state': state,
    'root': root,
  });
  final issues = [
    for (final issue in tramaValidate(document, registry.catalog))
      if (issue.severity == Severity.error) issue,
  ];
  expect(issues, isEmpty, reason: '$issues');
  final controller = TramaController(
    document: document,
    registry: registry,
    onEvent: events?.add,
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: TramaView(controller: controller)),
    ),
  );
  return controller;
}

void main() {
  testWidgets('each control rebuilds only when what it reads changes', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      {
        'type': 'column',
        'children': [
          {'type': 'checkbox', 'bind': 'done'},
          {'type': 'slider', 'bind': 'level'},
          {
            'type': 'textField',
            'bind': 'name',
            'enabled': expr('!done'),
          },
        ],
      },
      state: {'done': false, 'level': 0.5, 'name': 'Ana'},
    );
    expect(builds, {'checkbox': 1, 'slider': 1, 'textField': 1});

    controller.write('level', 0.8);
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider)).value, 0.8);
    expect(builds, {'checkbox': 1, 'slider': 2, 'textField': 1});

    controller.write('done', true);
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(builds, {'checkbox': 2, 'slider': 2, 'textField': 2});
  });

  testWidgets('the events of the controls write the bind and fire', (
    tester,
  ) async {
    final events = <TramaEvent>[];
    final controller = await _pump(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'checkbox',
            'bind': 'done',
            'on': {
              'changed': [emit('checked', expr('event'))],
            },
          },
          {
            'type': 'textField',
            'bind': 'name',
            'on': {
              'changed': [emit('typed', expr('event'))],
            },
          },
        ],
      },
      state: {'done': false, 'name': ''},
      events: events,
    );
    await tester.tap(find.byType(Checkbox));
    await tester.enterText(find.byType(TextField), 'Bia');
    await tester.pump();
    expect(controller.read('done'), isTrue);
    expect(controller.read('name'), 'Bia');
    expect(
      [for (final e in events) (e.name, e.data)],
      [
        ('checked', true),
        ('typed', 'Bia'),
      ],
    );
  });

  testWidgets('dropdown items of a for keep the scope of their item', (
    tester,
  ) async {
    final events = <TramaEvent>[];
    final controller = await _pump(
      tester,
      {
        'type': 'dropdownButton',
        'bind': 'size',
        'slots': {
          'items': [
            {
              'type': 'dropdownMenuItem',
              'for': {'each': 'sizes', 'as': 's', 'key': 's'},
              'value': expr('s'),
              'on': {
                'tap': [emit('picked', expr('s'))],
              },
              'children': [
                {'type': 'text', 'data': expr("'Size ' + s")},
              ],
            },
          ],
        },
      },
      state: {
        'size': 'M',
        'sizes': ['S', 'M', 'L'],
      },
      events: events,
    );
    final button = tester.widget<DropdownButton<Object?>>(
      find.byType(DropdownButton<Object?>),
    );
    expect([for (final item in button.items!) item.value], ['S', 'M', 'L']);
    expect(button.value, 'M');
    expect(find.text('Size M'), findsOneWidget);
    await tester.tap(find.text('Size M'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Size L').last);
    await tester.pumpAndSettle();
    expect(controller.read('size'), 'L');
    expect([for (final e in events) (e.name, e.data)], [('picked', 'L')]);
  });

  testWidgets('menu entries of a for are read as data', (tester) async {
    await _pump(
      tester,
      {
        'type': 'dropdownMenu',
        'bind': 'color',
        'slots': {
          'dropdownMenuEntries': [
            {
              'type': 'dropdownMenuEntry',
              'for': {'each': 'colors', 'as': 'c', 'key': 'c.id'},
              'value': expr('c.id'),
              'label': expr('c.name'),
              'enabled': expr('c.id != "red"'),
            },
          ],
        },
      },
      state: {
        'color': 'blue',
        'colors': [
          {'id': 'blue', 'name': 'Blue'},
          {'id': 'red', 'name': 'Red'},
        ],
      },
    );
    final menu = tester.widget<DropdownMenu<Object?>>(
      find.byType(DropdownMenu<Object?>),
    );
    expect(
      [
        for (final entry in menu.dropdownMenuEntries)
          (entry.value, entry.label, entry.enabled),
      ],
      [('blue', 'Blue', true), ('red', 'Red', false)],
    );
    expect(menu.initialSelection, 'blue');
  });

  testWidgets('the template of a formField sees the state of the field', (
    tester,
  ) async {
    await _pump(
      tester,
      {
        'type': 'formField',
        'bind': 'terms',
        'autovalidateMode': 'always',
        'validator': expr("value == true ? null : 'Accept the terms'"),
        'children': [
          {
            'type': 'text',
            'data': expr("field.hasError ? field.errorText : 'ok'"),
          },
        ],
      },
      state: {'terms': false},
    );
    await tester.pump();
    expect(find.text('Accept the terms'), findsOneWidget);
  });
}
