import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/material_harness.dart';

Map<String, Object?> _button(String text, List<Object?> steps) => {
  'type': 'textButton',
  'on': {'pressed': steps},
  'children': [label(text)],
};

void main() {
  testWidgets('showDatePicker: the chosen day reaches as in ISO', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('data', [
        {
          'do': 'showDatePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDate': expr('date'),
          'helpText': 'Delivery',
          'confirmText': 'Use',
          'as': 'picked',
        },
        set('date', expr('picked ?? date')),
        emit('finish', expr('picked')),
      ]),
      state: {'date': '2026-12-04'},
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(find.text('Delivery'), findsOneWidget);
    await tester.tap(find.text('10'));
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(s.read('date'), '2026-12-10');
    expect(s.data('finish'), ['2026-12-10']);

    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(s.data('finish'), ['2026-12-10', null]);
    expect(s.read('date'), '2026-12-10');
  });

  testWidgets('showDatePicker: input mode, icon and out-of-range date', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('data', [
        {
          'do': 'showDatePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDate': '2027-03-01',
          'initialEntryMode': 'input',
          'fieldLabelText': 'Delivery day',
          'switchToCalendarEntryModeIcon': {
            'codePoint': 57918,
            'fontFamily': 'MaterialIcons',
          },
          'as': 'picked',
        },
        emit('finish', expr('picked')),
      ]),
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(find.text('Delivery day'), findsOneWidget);
    expect(find.byIcon(Icons.event), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(s.data('finish'), ['2026-12-31']);
  });

  testWidgets('showDateRangePicker: the range arrives with start and end', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('period', [
        {
          'do': 'showDateRangePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDateRange': {'start': '2026-12-02', 'end': '2026-12-05'},
          'saveText': 'Save',
          'as': 'period',
        },
        emit('finish', expr('period')),
      ]),
    );
    await tester.tap(find.text('period'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(s.data('finish'), [
      {'start': '2026-12-02', 'end': '2026-12-05'},
    ]);
  });

  testWidgets('showTimePicker: the time arrives as HH:mm', (tester) async {
    final s = await show(
      tester,
      _button('time', [
        {
          'do': 'showTimePicker',
          'initialTime': '08:05',
          'initialEntryMode': 'input',
          'helpText': 'Time',
          'as': 'time',
        },
        emit('finish', expr('time')),
      ]),
    );
    await tester.tap(find.text('time'));
    await tester.pumpAndSettle();
    expect(find.text('Time'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(s.data('finish'), ['08:05']);
  });

  testWidgets('an action without valid dates fails as an action error', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('data', [
        {
          'do': 'showDatePicker',
          'firstDate': expr('start'),
          'lastDate': '2026-12-31',
        },
      ]),
      state: {'start': 'tomorrow'},
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(
      s.errors.map((error) => error.message).join(),
      contains('firstDate'),
    );
  });

  testWidgets('showDatePicker: selectableDayPredicate with the day local', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('data', [
        {
          'do': 'showDatePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'currentDate': '2026-12-10',
          'initialDate': '2026-12-25',
          'selectableDayPredicate': expr('day != blocked'),
          'as': 'picked',
        },
        emit('finish', expr('picked')),
      ]),
      state: {'blocked': '2026-12-25'},
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    final dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.initialDate, isNull);
    expect(dialog.selectableDayPredicate!(DateTime(2026, 12, 25)), isFalse);
    expect(dialog.selectableDayPredicate!(DateTime(2026, 12, 24)), isTrue);
    await tester.tap(find.text('24'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(s.data('finish'), ['2026-12-24']);
    expect(s.errors, isEmpty);
  });

  testWidgets('showDateRangePicker: selectableDayPredicate with day and as '
      'chosen dates', (tester) async {
    final s = await show(
      tester,
      _button('period', [
        {
          'do': 'showDateRangePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDateRange': {'start': '2026-12-02', 'end': '2026-12-25'},
          'selectableDayPredicate': expr(
            "day != '2026-12-25' && (selectedStartDay == null || "
            'day >= selectedStartDay)',
          ),
          'as': 'period',
        },
        emit('finish', expr('period')),
      ]),
    );
    await tester.tap(find.text('period'));
    await tester.pumpAndSettle();
    final dialog = tester.widget<DateRangePickerDialog>(
      find.byType(DateRangePickerDialog),
    );
    // The end of the initial range is refused, so there is none.
    expect(dialog.initialDateRange, isNull);
    final selectable = dialog.selectableDayPredicate!;
    expect(selectable(DateTime(2026, 12, 25), null, null), isFalse);
    expect(
      selectable(DateTime(2026, 12, 3), DateTime(2026, 12, 5), null),
      isFalse,
    );
    expect(
      selectable(DateTime(2026, 12, 8), DateTime(2026, 12, 5), null),
      isTrue,
    );
    expect(s.errors, isEmpty);
  });

  for (final (name, step, shown) in [
    (
      'showDatePicker',
      {
        'do': 'showDatePicker',
        'firstDate': '2026-12-01',
        'lastDate': '2026-12-31',
        'initialDate': '2026-12-04',
      },
      find.byType(DatePickerDialog),
    ),
    (
      'showDateRangePicker',
      {
        'do': 'showDateRangePicker',
        'firstDate': '2026-12-01',
        'lastDate': '2026-12-31',
      },
      find.byType(DateRangePickerDialog),
    ),
    (
      'showTimePicker',
      {'do': 'showTimePicker', 'initialTime': '08:30'},
      find.byType(TimePickerDialog),
    ),
    (
      'showDialog',
      {'do': 'showDialog', 'child': label('in the dialog')},
      find.text('in the dialog'),
    ),
    (
      'showAdaptiveDialog',
      {'do': 'showAdaptiveDialog', 'child': label('in the dialog')},
      find.text('in the dialog'),
    ),
    (
      'showModalBottomSheet',
      {'do': 'showModalBottomSheet', 'child': label('in the sheet')},
      find.text('in the sheet'),
    ),
  ]) {
    testWidgets(
      '$name closes when the screen leaves and the sequence is cancelled',
      (
        tester,
      ) async {
        final s = Shown(
          _button('open', [
            step,
            set('closed', true),
          ]),
          state: {'closed': false},
        );
        expect(s.issues, isEmpty);
        final visible = ValueNotifier(true);
        addTearDown(visible.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: visible,
                builder: (context, on, _) => on
                    ? TramaView(controller: s.controller)
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(shown, findsOneWidget);

        visible.value = false;
        await tester.pump();
        s.controller.dispose();
        await tester.pumpAndSettle();
        expect(shown, findsNothing);
        expect(s.errors, isEmpty);
      },
    );

    testWidgets('$name closes when restart cancels the sequence', (
      tester,
    ) async {
      final s = await show(tester, {
        'type': 'textButton',
        'on': {
          'pressed': {
            'policy': 'restart',
            'do': [step],
          },
        },
        'children': [label('open')],
      });
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);
      // The barrier covers the button: press it by code.
      tester.widget<TextButton>(find.byType(TextButton).first).onPressed!();
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);
      expect(s.errors, isEmpty);
    });

    testWidgets('$name closes when restart arrives before the first frame', (
      tester,
    ) async {
      final s = await show(tester, {
        'type': 'textButton',
        'on': {
          'pressed': {
            'policy': 'restart',
            'do': [step],
          },
        },
        'children': [label('open')],
      });
      final button = tester.widget<TextButton>(find.byType(TextButton));
      button.onPressed!();
      await tester.idle();
      button.onPressed!();
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);
      expect(s.errors, isEmpty);
    });
  }
}
