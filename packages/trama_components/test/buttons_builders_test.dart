// The builders of group (e), buttons and chips, as classes: what each one
// does on its own (tracking, the menu entries, segments read as data) on
// top of the behaviour material_buttons_test and material_chips_test check
// through documents.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/material.dart';
import 'package:trama_components/src/components/buttons.dart'
    show ChoiceChipBuilder, ElevatedButtonBuilder;
import 'package:trama_flutter/trama_flutter.dart';

import 'support/material_harness.dart';

final _builds = <String, int>{};

/// The builder of `elevatedButton` of the SDK, counting its builds.
final class _CountedButton extends TramaBuilder<t.ElevatedButton> {
  const _CountedButton();

  @override
  Widget build(BuildContext context, t.ElevatedButton node, TramaBuildScope s) {
    _builds['button'] = (_builds['button'] ?? 0) + 1;
    return const ElevatedButtonBuilder().build(context, node, s);
  }
}

/// The builder of `choiceChip` of the SDK, counting its builds.
final class _CountedChip extends TramaBuilder<t.ChoiceChip> {
  const _CountedChip();

  @override
  Widget build(BuildContext context, t.ChoiceChip node, TramaBuildScope s) {
    _builds['chip'] = (_builds['chip'] ?? 0) + 1;
    return const ChoiceChipBuilder().build(context, node, s);
  }
}

Future<TramaController> _pumpCounted(
  WidgetTester tester,
  Map<String, Object?> root,
  Map<String, Object?> state,
) async {
  final registry =
      (TramaWidgets()
            ..use(materialComponents)
            ..node(
              t.ElevatedButton.fromJson,
              const _CountedButton(),
              override: true,
            )
            ..node(t.ChoiceChip.fromJson, const _CountedChip(), override: true))
          .freeze();
  final controller = TramaController(
    document: TramaDocument.parse({'sdui': 1, 'state': state, 'root': root}),
    registry: registry,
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
  setUp(_builds.clear);

  testWidgets('a button and a chip rebuild only when what they read changes', (
    tester,
  ) async {
    final controller = await _pumpCounted(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'elevatedButton',
            'enabled': expr('open'),
            'on': {
              'pressed': [set('count', 1)],
            },
            'children': [label('Save')],
          },
          {
            'type': 'choiceChip',
            'selected': expr("size == 'M'"),
            'slots': {'label': label('M')},
          },
          {'type': 'text', 'data': expr("'other ' + other")},
        ],
      },
      {'open': true, 'size': 'S', 'other': 0, 'count': 0},
    );
    expect(_builds, {'button': 1, 'chip': 1});

    controller.write('other', 1);
    await tester.pump();
    expect(find.text('other 1'), findsOneWidget);
    expect(_builds, {'button': 1, 'chip': 1});

    controller.write('open', false);
    await tester.pump();
    expect(_builds, {'button': 2, 'chip': 1});
    expect(one<ElevatedButton>(tester).onPressed, isNull);

    controller.write('size', 'M');
    await tester.pump();
    expect(_builds, {'button': 2, 'chip': 2});
    expect(one<ChoiceChip>(tester).selected, isTrue);
  });

  testWidgets('popupMenuButton: entries of any node, with the data of '
      'the items and dividers', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'popupMenuButton',
        'initialValue': 'b',
        'on': {
          'selected': [emit('selected', expr('event'))],
        },
        'slots': {
          'items': [
            {
              'type': 'popupMenuItem',
              'for': {'each': 'names', 'as': 'name'},
              'value': expr('name'),
              'height': 30,
              'children': [
                {'type': 'text', 'data': expr('name')},
              ],
            },
            {'type': 'popupMenuDivider', 'height': 6},
            label('free text'),
          ],
        },
        'children': [label('open')],
      },
      state: {
        'names': ['a', 'b'],
      },
    );
    final button = one<PopupMenuButton<Object?>>(tester);
    expect(button.initialValue, 'b');
    final entries = button.itemBuilder(tester.element(find.text('open')));
    expect(entries.map((e) => e.height), [30, 30, 6, kMinInteractiveDimension]);
    expect(entries[0].represents('a'), isTrue);
    expect(entries[1].represents('b'), isTrue);
    expect(entries[2].represents(null), isFalse);
    expect(entries[3].represents('a'), isFalse);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(PopupMenuDivider), findsOneWidget);
    expect(find.text('free text'), findsOneWidget);
    await tester.tap(find.text('a').last);
    await tester.pumpAndSettle();
    expect(s.data('selected'), ['a']);
  });

  testWidgets('popupMenuDivider and buttonSegment drawn on their own', (
    tester,
  ) async {
    await show(tester, {
      'type': 'column',
      'children': [
        {'type': 'popupMenuDivider', 'color': '@primary'},
        {
          'type': 'buttonSegment',
          'value': 'a',
          'slots': {'label': label('Label')},
        },
        {
          'type': 'buttonSegment',
          'value': 'b',
          'slots': {
            'icon': {
              'type': 'icon',
              'icon': {'codePoint': 58986, 'fontFamily': 'MaterialIcons'},
            },
          },
        },
      ],
    });
    final divider = one<PopupMenuDivider>(tester);
    expect(divider.height, 16);
    expect(
      divider.color,
      Theme.of(tester.element(find.byType(TramaView))).colorScheme.primary,
    );
    expect(find.text('Label'), findsOneWidget);
    expect(find.byIcon(Icons.today), findsOneWidget);
  });

  testWidgets('segmentedButton: segments of a for, other nodes skipped, '
      'selected without bind and enabled: false', (tester) async {
    await show(
      tester,
      {
        'type': 'segmentedButton',
        'selected': ['y'],
        'enabled': false,
        'slots': {
          'segments': [
            {
              'type': 'buttonSegment',
              'for': {'each': 'options', 'as': 'option'},
              'value': expr('option'),
              'tooltip': expr("'pick ' + option"),
              'slots': {
                'label': {'type': 'text', 'data': expr('option')},
              },
            },
            label('not a segment'),
          ],
        },
      },
      state: {
        'options': ['x', 'y'],
      },
    );
    final button = one<SegmentedButton<Object?>>(tester);
    expect(button.segments.map((segment) => segment.value), ['x', 'y']);
    expect(button.segments[1].tooltip, 'pick y');
    expect(button.selected, {'y'});
    expect(button.onSelectionChanged, isNull);
    expect(find.text('not a segment'), findsNothing);
  });

  testWidgets('chips without bind fire selected with the new value', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'filterChip',
          'selected': true,
          'on': {
            'selected': [emit('filter', expr('event'))],
          },
          'slots': {'label': label('Open')},
        },
        {
          'type': 'choiceChip',
          'variant': 'elevated',
          'slots': {'label': label('Nothing happens')},
        },
      ],
    });
    expect(one<FilterChip>(tester).selected, isTrue);
    expect(one<ChoiceChip>(tester).onSelected, isNull);
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(s.data('filter'), [false]);
  });
}
