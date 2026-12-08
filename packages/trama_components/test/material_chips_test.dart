import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

Map<String, Object?> _icon(IconData icon) => {
  'type': 'icon',
  'icon': {
    'codePoint': icon.codePoint,
    'fontFamily': icon.fontFamily,
    if (icon.matchTextDirection) 'matchTextDirection': true,
  },
};

void main() {
  testWidgets('actionChip and chip: props, events and animation', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'wrap',
      'children': [
        {
          'type': 'actionChip',
          'variant': 'elevated',
          'tooltip': 'Send',
          'elevation': 3,
          'backgroundColor': '#FFEEEEEE',
          'labelPadding': 4,
          'side': {'color': '#FF0000FF', 'width': 2},
          'shape': {'type': 'stadium'},
          'visualDensity': 'compact',
          'iconTheme': {'size': 14},
          'chipAnimationStyle': {
            'enableAnimation': 'noAnimation',
            'selectAnimation': {'duration': 100},
          },
          'on': {
            'pressed': [emit('pressed')],
          },
          'slots': {'avatar': _icon(Icons.share), 'label': label('Send')},
        },
        {
          'type': 'actionChip',
          'enabled': false,
          'on': {
            'pressed': [emit('never')],
          },
          'slots': {'label': label('Off')},
        },
        {
          'type': 'chip',
          'deleteButtonTooltipMessage': 'Remove',
          'deleteIconColor': '#FFFF0000',
          'on': {
            'deleted': [emit('deleted')],
          },
          'slots': {'label': label('Ana'), 'deleteIcon': _icon(Icons.close)},
        },
      ],
    });
    final chips = tester
        .widgetList<ActionChip>(find.byType(ActionChip))
        .toList();
    expect(chips[0].tooltip, 'Send');
    expect(chips[0].elevation, 3);
    expect(chips[0].backgroundColor, const Color(0xFFEEEEEE));
    expect(chips[0].labelPadding, const EdgeInsets.all(4));
    expect(chips[0].side, const BorderSide(color: Color(0xFF0000FF), width: 2));
    expect(chips[0].shape, isA<StadiumBorder>());
    expect(chips[0].visualDensity, VisualDensity.compact);
    expect(chips[0].iconTheme!.size, 14);
    expect(
      chips[0].chipAnimationStyle!.enableAnimation,
      AnimationStyle.noAnimation,
    );
    expect(
      chips[0].chipAnimationStyle!.selectAnimation!.duration,
      const Duration(milliseconds: 100),
    );
    expect(chips[1].onPressed, isNull);
    final chip = one<Chip>(tester);
    expect(chip.deleteButtonTooltipMessage, 'Remove');
    expect(chip.deleteIconColor, const Color(0xFFFF0000));

    await tester.tap(find.text('Send'));
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(s.names, ['pressed', 'deleted']);
  });

  testWidgets('choiceChip and filterChip: bind, selected and enabled', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'wrap',
        'children': [
          {
            'type': 'choiceChip',
            'selected': expr("size == 'M'"),
            'selectedColor': '#FF00FF00',
            'showCheckmark': false,
            'on': {
              'selected': [set('size', 'M')],
            },
            'slots': {'label': label('M')},
          },
          {
            'type': 'choiceChip',
            'variant': 'elevated',
            'selected': expr("size == 'G'"),
            'on': {
              'selected': [set('size', 'G')],
            },
            'slots': {'label': label('G')},
          },
          {
            'type': 'filterChip',
            'bind': 'open',
            'checkmarkColor': '#FF0000FF',
            'on': {
              'selected': [emit('filter', expr('event'))],
              'deleted': [emit('deleted')],
            },
            'slots': {'label': label('Open')},
          },
          {
            'type': 'filterChip',
            'bind': 'open',
            'enabled': false,
            'slots': {'label': label('Locked')},
          },
        ],
      },
      state: {'size': 'G', 'open': false},
    );
    var choices = tester
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .toList();
    expect(choices[0].selected, isFalse);
    expect(choices[0].selectedColor, const Color(0xFF00FF00));
    expect(choices[0].showCheckmark, isFalse);
    expect(choices[1].selected, isTrue);
    final filters = tester
        .widgetList<FilterChip>(find.byType(FilterChip))
        .toList();
    expect(filters[0].checkmarkColor, const Color(0xFF0000FF));
    expect(filters[0].onDeleted, isNotNull);
    expect(filters[1].onSelected, isNull);

    await tester.tap(find.text('M'));
    await tester.pump();
    expect(s.read('size'), 'M');
    choices = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect(choices[0].selected, isTrue);
    expect(choices[1].selected, isFalse);

    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(s.read('open'), isTrue);
    expect(s.data('filter'), [true]);
    expect(
      tester.widgetList<FilterChip>(find.byType(FilterChip)).first.selected,
      isTrue,
    );
  });

  testWidgets('inputChip: selectable, pressable and deletable', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'inputChip',
            'id': 'contact',
            'bind': 'checked',
            'on': {
              'deleted': [emit('deleted')],
            },
            'slots': {
              'avatar': _icon(Icons.person),
              'label': label('ana@example.com'),
              'deleteIcon': _icon(Icons.close),
            },
          },
          {
            'type': 'inputChip',
            'isEnabled': false,
            'on': {
              'pressed': [emit('never')],
            },
            'slots': {'label': label('off')},
          },
        ],
      },
      state: {'checked': false},
    );
    final chips = tester.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips[0].selected, isFalse);
    expect(chips[1].isEnabled, isFalse);
    await tester.tap(find.text('ana@example.com'));
    await tester.pump();
    expect(s.read('checked'), isTrue);
    await tester.tap(find.byIcon(Icons.close));
    await tester.tap(find.text('off'));
    await tester.pump();
    expect(s.names, ['deleted']);
  });
}
