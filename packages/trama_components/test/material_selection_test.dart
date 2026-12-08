import 'package:flutter/gestures.dart' show DragStartBehavior;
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
  testWidgets('checkbox: new props, tristate and focus', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'checkbox',
            'id': 'accept',
            'bind': 'accept',
            'tristate': true,
            'fillColor': {'default': '#FF0000FF', 'selected': '#FF00FF00'},
            'isError': true,
            'shape': {'type': 'circle'},
            'side': {'color': '#FFFF0000', 'width': 2},
            'splashRadius': 12,
            'visualDensity': 'compact',
            'materialTapTargetSize': 'shrinkWrap',
            'markInsets': 2,
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('accept', 'requestFocus')],
            },
            'children': [label('focus')],
          },
        ],
      },
      state: {'accept': null},
    );
    final box = one<Checkbox>(tester);
    expect(box.value, isNull);
    expect(box.tristate, isTrue);
    expect(box.fillColor!.resolve({}), const Color(0xFF0000FF));
    expect(
      box.fillColor!.resolve({WidgetState.selected}),
      const Color(0xFF00FF00),
    );
    expect(box.isError, isTrue);
    expect(box.shape, isA<CircleBorder>());
    expect(box.side, const BorderSide(color: Color(0xFFFF0000), width: 2));
    expect(box.splashRadius, 12);
    expect(box.visualDensity, VisualDensity.compact);
    expect(box.materialTapTargetSize, MaterialTapTargetSize.shrinkWrap);
    expect(box.markInsets, const EdgeInsets.all(2));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(s.read('accept'), isFalse);
    await tester.tap(find.text('focus'));
    await tester.pump();
    expect(one<Checkbox>(tester).focusNode!.hasFocus, isTrue);
  });

  testWidgets('checkboxListTile and switchListTile: bind, slots and enabled', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'checkboxListTile',
            'bind': 'terms',
            'controlAffinity': 'leading',
            'tileColor': '#FFEEEEEE',
            'checkboxSemanticLabel': 'Accept',
            'on': {
              'changed': [emit('changed', expr('event'))],
            },
            'slots': {
              'title': label('I accept the terms'),
              'subtitle': label('Read first'),
              'secondary': _icon(Icons.info),
            },
          },
          {
            'type': 'switchListTile',
            'bind': 'alerts',
            'dense': true,
            'thumbIcon': {
              'default': {
                'codePoint': Icons.close.codePoint,
                'fontFamily': 'MaterialIcons',
              },
              'selected': {
                'codePoint': Icons.check.codePoint,
                'fontFamily': 'MaterialIcons',
              },
            },
            'slots': {'title': label('Alerts')},
          },
          {
            'type': 'switchListTile',
            'bind': 'alerts',
            'enabled': false,
            'slots': {'title': label('Locked')},
          },
        ],
      },
      state: {'terms': false, 'alerts': true},
    );
    final tile = one<CheckboxListTile>(tester);
    expect(tile.controlAffinity, ListTileControlAffinity.leading);
    expect(tile.tileColor, const Color(0xFFEEEEEE));
    expect(tile.checkboxSemanticLabel, 'Accept');
    expect(find.text('Read first'), findsOneWidget);
    expect(find.byIcon(Icons.info), findsOneWidget);
    final switches = tester
        .widgetList<SwitchListTile>(find.byType(SwitchListTile))
        .toList();
    expect(switches[0].dense, isTrue);
    expect(
      switches[0].thumbIcon!.resolve({WidgetState.selected})!.icon,
      Icons.check,
    );
    expect(switches[0].thumbIcon!.resolve({})!.icon, Icons.close);
    expect(switches[1].onChanged, isNull);

    await tester.tap(find.text('I accept the terms'));
    await tester.tap(find.text('Alerts'));
    await tester.pump();
    expect(s.read('terms'), isTrue);
    expect(s.data('changed'), [true]);
    expect(s.read('alerts'), isFalse);
  });

  testWidgets('radio and radioListTile: the radioGroup above holds the value', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'radioGroup',
        'bind': 'plan',
        'children': [
          {
            'type': 'column',
            'children': [
              {
                'type': 'radio',
                'value': 'monthly',
                'toggleable': true,
                'activeColor': '#FF00FF00',
                'innerRadius': 4,
              },
              {
                'type': 'radioListTile',
                'value': 'yearly',
                'radioScaleFactor': 1.2,
                'slots': {'title': label('Yearly')},
              },
              {
                'type': 'radio',
                'value': 'lifetime',
                'enabled': false,
              },
            ],
          },
        ],
      },
      state: {'plan': 'monthly'},
    );
    final radios = tester
        .widgetList<Radio<Object?>>(find.byType(Radio<Object?>))
        .toList();
    expect(radios.first.toggleable, isTrue);
    expect(radios.first.activeColor, const Color(0xFF00FF00));
    expect(radios.first.innerRadius!.resolve({}), 4);
    expect(radios.last.enabled, isFalse);
    expect(one<RadioListTile<Object?>>(tester).radioScaleFactor, 1.2);
    await tester.tap(find.text('Yearly'));
    await tester.pump();
    expect(s.read('plan'), 'yearly');
  });

  test('radio outside a radioGroup is rejected', () {
    final screen = Shown({'type': 'radio', 'value': 'a'});
    expect(screen.issues.map((issue) => issue.code), ['ancestor']);
  });

  testWidgets('slider: bind, limits, divisions and events', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'slider',
        'bind': 'volume',
        'min': 0,
        'max': 10,
        'divisions': 10,
        'label': expr("'' + volume"),
        'activeColor': '#FFFF0000',
        'secondaryTrackValue': 8,
        'allowedInteraction': 'tapOnly',
        'showValueIndicator': 'alwaysVisible',
        'on': {
          'changeStart': [emit('start', expr('event'))],
          'changeEnd': [emit('end', expr('event'))],
        },
      },
      state: {'volume': 20},
    );
    final slider = one<Slider>(tester);
    expect(slider.value, 10);
    expect(slider.min, 0);
    expect(slider.max, 10);
    expect(slider.divisions, 10);
    expect(slider.label, '20');
    expect(slider.activeColor, const Color(0xFFFF0000));
    expect(slider.secondaryTrackValue, 8);
    expect(slider.allowedInteraction, SliderInteraction.tapOnly);
    expect(slider.showValueIndicator, ShowValueIndicator.alwaysVisible);
    await tester.tapAt(tester.getCenter(find.byType(Slider)));
    await tester.pump();
    expect(s.read('volume'), 5);
    expect(s.data('start'), isNotEmpty);
    expect(s.data('end'), [5]);
  });

  testWidgets('switch: new props, image and image error', (tester) async {
    final s = await show(tester, {
      'type': 'switch',
      'value': true,
      'trackOutlineWidth': {'default': 1, 'selected': 3},
      'thumbColor': '#FF00FF00',
      'activeThumbImage': 'assets/thumb.png',
      'inactiveThumbImage': 'https://cdn.example.com/t.png',
      'dragStartBehavior': 'down',
      'padding': [4, 0],
      'on': {
        'activeThumbImageError': [emit('error', expr('event'))],
        'inactiveThumbImageError': [emit('error', expr('event'))],
      },
    });
    final control = one<Switch>(tester);
    expect(control.value, isTrue);
    expect(control.onChanged, isNotNull);
    expect(control.trackOutlineWidth!.resolve({WidgetState.selected}), 3);
    expect(control.thumbColor!.resolve({}), const Color(0xFF00FF00));
    expect(control.activeThumbImage, const AssetImage('assets/thumb.png'));
    expect(
      control.inactiveThumbImage,
      const NetworkImage('https://cdn.example.com/t.png'),
    );
    expect(control.dragStartBehavior, DragStartBehavior.down);
    expect(control.padding, const EdgeInsets.symmetric(horizontal: 4));
    await tester.pumpAndSettle();
    expect(s.data('error'), isNotEmpty);
  });

  testWidgets('calendarDatePicker: ISO bind, dateChanged and models', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'calendarDatePicker',
        'bind': 'date',
        'firstDate': '2026-12-01',
        'lastDate': '2026-12-31',
        'currentDate': '2026-12-05',
        'on': {
          'dateChanged': [emit('date', expr('event'))],
          'displayedMonthChanged': [emit('month', expr('event'))],
        },
        'slots': {
          'weekday': {
            'type': 'text',
            'data': expr("'d' + details.weekday"),
          },
          'day': {
            'type': 'container',
            'children': [
              {'type': 'builderChild'},
            ],
          },
        },
      },
      state: {'date': '2026-12-04'},
    );
    final picker = one<CalendarDatePicker>(tester);
    expect(picker.initialDate, DateTime(2026, 12, 4));
    expect(picker.firstDate, DateTime(2026, 12));
    expect(picker.lastDate, DateTime(2026, 12, 31));
    expect(picker.currentDate, DateTime(2026, 12, 5));
    expect(find.text('d1'), findsOneWidget);
    expect(find.text('d7'), findsOneWidget);
    await tester.tap(find.text('10'));
    await tester.pump();
    expect(s.read('date'), '2026-12-10');
    expect(s.data('date'), ['2026-12-10']);
  });

  testWidgets('calendarDatePicker: selectableDayPredicate with the day local', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'calendarDatePicker',
        'bind': 'date',
        'firstDate': '2026-12-01',
        'lastDate': '2026-12-31',
        'selectableDayPredicate': expr('day != blocked'),
      },
      state: {'date': '2026-12-25', 'blocked': '2026-12-25'},
    );
    final picker = one<CalendarDatePicker>(tester);
    expect(picker.selectableDayPredicate!(DateTime(2026, 12, 25)), isFalse);
    expect(picker.selectableDayPredicate!(DateTime(2026, 12, 24)), isTrue);
    expect(picker.initialDate, isNull);
    await tester.tap(find.text('25'));
    await tester.pump();
    expect(s.read('date'), '2026-12-25');
    await tester.tap(find.text('24'));
    await tester.pump();
    expect(s.read('date'), '2026-12-24');
  });

  testWidgets('slider: semanticFormatterCallback with the value local', (
    tester,
  ) async {
    await show(
      tester,
      {
        'type': 'slider',
        'bind': 'volume',
        'max': 100,
        'semanticFormatterCallback': expr("value + ' percent'"),
      },
      state: {'volume': 40},
    );
    final slider = one<Slider>(tester);
    expect(slider.semanticFormatterCallback!(40), '40 percent');
  });
}
