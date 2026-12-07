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
  testWidgets('showDatePicker: o dia escolhido chega em ISO no as', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('data', [
        {
          'do': 'showDatePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDate': expr('dia'),
          'helpText': 'Entrega',
          'confirmText': 'Usar',
          'as': 'escolhido',
        },
        set('dia', expr('escolhido ?? dia')),
        emit('fim', expr('escolhido')),
      ]),
      state: {'dia': '2026-12-04'},
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(find.text('Entrega'), findsOneWidget);
    await tester.tap(find.text('10'));
    await tester.tap(find.text('Usar'));
    await tester.pumpAndSettle();
    expect(s.read('dia'), '2026-12-10');
    expect(s.data('fim'), ['2026-12-10']);

    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(s.data('fim'), ['2026-12-10', null]);
    expect(s.read('dia'), '2026-12-10');
  });

  testWidgets('showDatePicker: modo de entrada, ícone e data fora da faixa', (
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
          'fieldLabelText': 'Dia da entrega',
          'switchToCalendarEntryModeIcon': 'event',
          'as': 'escolhido',
        },
        emit('fim', expr('escolhido')),
      ]),
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(find.text('Dia da entrega'), findsOneWidget);
    expect(find.byIcon(Icons.event), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(s.data('fim'), ['2026-12-31']);
  });

  testWidgets('showDateRangePicker: o intervalo chega com start e end', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('período', [
        {
          'do': 'showDateRangePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDateRange': {'start': '2026-12-02', 'end': '2026-12-05'},
          'saveText': 'Salvar',
          'as': 'periodo',
        },
        emit('fim', expr('periodo')),
      ]),
    );
    await tester.tap(find.text('período'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(s.data('fim'), [
      {'start': '2026-12-02', 'end': '2026-12-05'},
    ]);
  });

  testWidgets('showTimePicker: a hora chega como HH:mm', (tester) async {
    final s = await show(
      tester,
      _button('hora', [
        {
          'do': 'showTimePicker',
          'initialTime': '08:05',
          'initialEntryMode': 'input',
          'helpText': 'Horário',
          'as': 'hora',
        },
        emit('fim', expr('hora')),
      ]),
    );
    await tester.tap(find.text('hora'));
    await tester.pumpAndSettle();
    expect(find.text('Horário'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(s.data('fim'), ['08:05']);
  });

  testWidgets('a ação sem datas válidas falha como erro de ação', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('data', [
        {
          'do': 'showDatePicker',
          'firstDate': expr('inicio'),
          'lastDate': '2026-12-31',
        },
      ]),
      state: {'inicio': 'amanhã'},
    );
    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(
      s.errors.map((error) => error.message).join(),
      contains('firstDate'),
    );
  });

  testWidgets('showDatePicker: selectableDayPredicate com a local day', (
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
          'selectableDayPredicate': expr('day != bloqueado'),
          'as': 'escolhido',
        },
        emit('fim', expr('escolhido')),
      ]),
      state: {'bloqueado': '2026-12-25'},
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
    expect(s.data('fim'), ['2026-12-24']);
    expect(s.errors, isEmpty);
  });

  testWidgets('showDateRangePicker: selectableDayPredicate com day e as '
      'datas escolhidas', (tester) async {
    final s = await show(
      tester,
      _button('período', [
        {
          'do': 'showDateRangePicker',
          'firstDate': '2026-12-01',
          'lastDate': '2026-12-31',
          'initialDateRange': {'start': '2026-12-02', 'end': '2026-12-25'},
          'selectableDayPredicate': expr(
            "day != '2026-12-25' && (selectedStartDay == null || "
            'day >= selectedStartDay)',
          ),
          'as': 'periodo',
        },
        emit('fim', expr('periodo')),
      ]),
    );
    await tester.tap(find.text('período'));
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
      {'do': 'showDialog', 'child': label('no diálogo')},
      find.text('no diálogo'),
    ),
    (
      'showAdaptiveDialog',
      {'do': 'showAdaptiveDialog', 'child': label('no diálogo')},
      find.text('no diálogo'),
    ),
    (
      'showModalBottomSheet',
      {'do': 'showModalBottomSheet', 'child': label('na folha')},
      find.text('na folha'),
    ),
  ]) {
    testWidgets('$name fecha quando a tela sai e a sequência é cancelada', (
      tester,
    ) async {
      final s = Shown(
        _button('abrir', [
          step,
          set('fechou', true),
        ]),
        state: {'fechou': false},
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
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);

      visible.value = false;
      await tester.pump();
      s.controller.dispose();
      await tester.pumpAndSettle();
      expect(shown, findsNothing);
      expect(s.errors, isEmpty);
    });

    testWidgets('$name fecha quando restart cancela a sequência', (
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
        'children': [label('abrir')],
      });
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);
      // The barrier covers the button: press it by code.
      tester.widget<TextButton>(find.byType(TextButton).first).onPressed!();
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);
      expect(s.errors, isEmpty);
    });

    testWidgets('$name fecha quando restart chega antes do primeiro quadro', (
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
        'children': [label('abrir')],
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
