import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

Map<String, Object?> _icon(String name) => {'type': 'icon', 'icon': name};

void main() {
  testWidgets('actionChip e chip: props, eventos e animação', (tester) async {
    final s = await show(tester, {
      'type': 'wrap',
      'children': [
        {
          'type': 'actionChip',
          'variant': 'elevated',
          'tooltip': 'Enviar',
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
          'slots': {'avatar': _icon('share'), 'label': label('Enviar')},
        },
        {
          'type': 'actionChip',
          'enabled': false,
          'on': {
            'pressed': [emit('nunca')],
          },
          'slots': {'label': label('Desligado')},
        },
        {
          'type': 'chip',
          'deleteButtonTooltipMessage': 'Tirar',
          'deleteIconColor': '#FFFF0000',
          'on': {
            'deleted': [emit('deleted')],
          },
          'slots': {'label': label('Ana'), 'deleteIcon': _icon('close')},
        },
      ],
    });
    final chips = tester
        .widgetList<ActionChip>(find.byType(ActionChip))
        .toList();
    expect(chips[0].tooltip, 'Enviar');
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
    expect(chip.deleteButtonTooltipMessage, 'Tirar');
    expect(chip.deleteIconColor, const Color(0xFFFF0000));

    await tester.tap(find.text('Enviar'));
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(s.names, ['pressed', 'deleted']);
  });

  testWidgets('choiceChip e filterChip: bind, selected e enabled', (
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
            'bind': 'abertos',
            'checkmarkColor': '#FF0000FF',
            'on': {
              'selected': [emit('filtro', expr('event'))],
              'deleted': [emit('apagado')],
            },
            'slots': {'label': label('Abertos')},
          },
          {
            'type': 'filterChip',
            'bind': 'abertos',
            'enabled': false,
            'slots': {'label': label('Travado')},
          },
        ],
      },
      state: {'size': 'G', 'abertos': false},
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

    await tester.tap(find.text('Abertos'));
    await tester.pump();
    expect(s.read('abertos'), isTrue);
    expect(s.data('filtro'), [true]);
    expect(
      tester.widgetList<FilterChip>(find.byType(FilterChip)).first.selected,
      isTrue,
    );
  });

  testWidgets('inputChip: selecionável, pressionável e apagável', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'inputChip',
            'id': 'contato',
            'bind': 'marcado',
            'on': {
              'deleted': [emit('deleted')],
            },
            'slots': {
              'avatar': _icon('person'),
              'label': label('ana@example.com'),
              'deleteIcon': _icon('close'),
            },
          },
          {
            'type': 'inputChip',
            'isEnabled': false,
            'on': {
              'pressed': [emit('nunca')],
            },
            'slots': {'label': label('desligado')},
          },
        ],
      },
      state: {'marcado': false},
    );
    final chips = tester.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips[0].selected, isFalse);
    expect(chips[1].isEnabled, isFalse);
    await tester.tap(find.text('ana@example.com'));
    await tester.pump();
    expect(s.read('marcado'), isTrue);
    await tester.tap(find.byIcon(Icons.close));
    await tester.tap(find.text('desligado'));
    await tester.pump();
    expect(s.names, ['deleted']);
  });
}
