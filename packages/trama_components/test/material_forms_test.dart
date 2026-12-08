import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

/// A text button that runs [steps] when pressed.
Map<String, Object?> button(String text, List<Object?> steps) => {
  'type': 'textButton',
  'on': {'pressed': steps},
  'children': [label(text)],
};

/// A form with the id `signup` around a column of [children], plus the
/// buttons `validate`, `save` and `clear` that call its methods.
Map<String, Object?> signup(
  List<Object?> children, {
  String? autovalidateMode,
}) => {
  'type': 'form',
  'id': 'signup',
  'autovalidateMode': ?autovalidateMode,
  'on': {
    'changed': [emit('formChanged')],
  },
  'children': [
    {
      'type': 'column',
      'children': [
        ...children,
        button('validate', [
          {'do': 'validate', 'target': 'signup', 'as': 'ok'},
          emit('validate', expr('ok')),
        ]),
        button('save', [method('signup', 'save')]),
        button('clear', [method('signup', 'reset')]),
      ],
    },
  ],
};

void main() {
  testWidgets('textFormField: JSON validator, validate, save and reset', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'textFormField',
          'id': 'email',
          'bind': 'email',
          'decoration': {'labelText': 'E-mail'},
          'validator': expr(
            "trim(value) == '' ? 'Enter the email' : "
            "(contains(value, '@') ? null : 'Invalid email')",
          ),
          'on': {
            'saved': [emit('saved', expr('event'))],
            'changed': [emit('typed', expr('event'))],
          },
        },
      ]),
      state: {'email': 'ana'},
    );
    final field = one<TextFormField>(tester);
    expect(field.controller!.text, 'ana');
    expect(find.text('Invalid email'), findsNothing);

    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Invalid email'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ana@example.com');
    await tester.pump();
    expect(s.read('email'), 'ana@example.com');
    expect(s.data('typed'), ['ana@example.com']);
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, true]);
    expect(find.text('Invalid email'), findsNothing);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(s.data('saved'), ['ana@example.com']);

    await tester.tap(find.text('clear'));
    await tester.pumpAndSettle();
    expect(s.read('email'), 'ana');
    expect(one<TextFormField>(tester).controller!.text, 'ana');
    expect(find.text('Invalid email'), findsNothing);
    expect(s.names, contains('formChanged'));
    expect(s.errors, isEmpty);
  });

  testWidgets(
    'textFormField: autovalidateMode and a field that reads another field',
    (
      tester,
    ) async {
      await show(
        tester,
        signup(autovalidateMode: 'onUserInteraction', [
          {
            'type': 'textFormField',
            'bind': 'password',
            'validator': expr("len(value) < 4 ? 'At least 4' : null"),
          },
          {
            'type': 'textFormField',
            'bind': 'confirm',
            'validator': expr("value == password ? null : 'Mismatch'"),
          },
        ]),
        state: {'password': '', 'confirm': ''},
      );
      expect(find.text('At least 4'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, 'abc');
      await tester.pumpAndSettle();
      expect(find.text('At least 4'), findsOneWidget);
      expect(find.text('Mismatch'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).last, 'abcd');
      await tester.pumpAndSettle();
      expect(find.text('Mismatch'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'abcd');
      await tester.pumpAndSettle();
      expect(find.text('At least 4'), findsNothing);
      expect(find.text('Mismatch'), findsNothing);
    },
  );

  testWidgets('textFormField: follows state, forceErrorText and error', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'textFormField',
          'id': 'coupon',
          'bind': 'coupon',
          'forceErrorText': expr('errors.coupon'),
          'slots': {
            'error': {
              'type': 'text',
              'data': expr("'Error:' + errorText"),
            },
          },
        },
        button('fill', [set('coupon', 'XMAS')]),
        button('server', [
          set('errors', {'coupon': 'Coupon expired'}),
        ]),
        button('validate field', [
          {'do': 'validate', 'target': 'coupon', 'as': 'ok'},
          emit('field', expr('ok')),
        ]),
      ]),
      state: {'coupon': '', 'errors': <String, Object?>{}},
    );
    await tester.tap(find.text('fill'));
    await tester.pumpAndSettle();
    expect(one<TextFormField>(tester).controller!.text, 'XMAS');
    expect(
      tester.state<FormFieldState<String>>(find.byType(TextFormField)).value,
      'XMAS',
    );

    await tester.tap(find.text('server'));
    await tester.pumpAndSettle();
    expect(find.text('Error:Coupon expired'), findsOneWidget);
    await tester.tap(find.text('validate field'));
    await tester.pumpAndSettle();
    expect(s.data('field'), [false]);
    expect(s.errors, isEmpty);
  });

  testWidgets(
    'textFormField: props, focus, unbound initialValue and fieldSubmitted',
    (
      tester,
    ) async {
      final s = await show(
        tester,
        {
          'type': 'column',
          'children': [
            {
              'type': 'textFormField',
              'id': 'name',
              'initialValue': 'Ana',
              'maxLength': 10,
              'obscureText': true,
              'autovalidateMode': 'always',
              'validator': expr("value == '' ? 'Empty' : null"),
              'inputFormatters': [
                {'type': 'lengthLimit', 'maxLength': 10},
              ],
              'on': {
                'fieldSubmitted': [emit('submitted', expr('event'))],
              },
            },
            button('focus', [method('name', 'requestFocus')]),
          ],
        },
      );
      final field = one<TextField>(tester);
      expect(field.controller!.text, 'Ana');
      expect(field.maxLength, 10);
      expect(field.obscureText, isTrue);
      expect(field.maxLines, 1);
      expect(field.inputFormatters, hasLength(1));
      await tester.tap(find.text('focus'));
      await tester.pumpAndSettle();
      expect(one<TextField>(tester).focusNode!.hasFocus, isTrue);
      await tester.enterText(find.byType(TextFormField), '');
      await tester.pumpAndSettle();
      expect(find.text('Empty'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(s.data('submitted'), ['']);
    },
  );

  testWidgets('dropdownButtonFormField: items, validator and reset', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'dropdownButtonFormField',
          'bind': 'size',
          'isExpanded': true,
          'decoration': {'labelText': 'Size'},
          'validator': expr("value == null ? 'Pick a size' : null"),
          'on': {
            'changed': [emit('choice', expr('event'))],
            'saved': [emit('saved', expr('event'))],
          },
          'slots': {
            'items': [
              for (final size in ['P', 'M'])
                {
                  'type': 'dropdownMenuItem',
                  'value': size,
                  'children': [label('Size $size')],
                },
            ],
          },
        },
      ]),
      state: {'size': null},
    );
    expect(find.text('Size'), findsOneWidget);
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Pick a size'), findsOneWidget);

    await tester.tap(find.text('Size'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Size M').last);
    await tester.pumpAndSettle();
    expect(s.read('size'), 'M');
    expect(s.data('choice'), ['M']);

    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, true]);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(s.data('saved'), ['M']);

    await tester.tap(find.text('clear'));
    await tester.pumpAndSettle();
    expect(s.read('size'), isNull);
    expect(find.text('Size M'), findsNothing);
    expect(s.errors, isEmpty);
  });

  testWidgets('dropdownMenuFormField: choice, validator, state and reset', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'dropdownMenuFormField',
          'id': 'color',
          'bind': 'color',
          'requestFocusOnTap': true,
          'validator': expr("value == 'green' ? 'Sold out' : null"),
          'on': {
            'selected': [emit('selected', expr('event'))],
          },
          'slots': {
            'label': label('Color'),
            'error': {'type': 'text', 'data': expr("'! ' + errorText")},
            'dropdownMenuEntries': [
              {'type': 'dropdownMenuEntry', 'value': 'blue', 'label': 'Blue'},
              {
                'type': 'dropdownMenuEntry',
                'value': 'green',
                'label': 'Green',
              },
            ],
          },
        },
        button('green', [set('color', 'green')]),
      ]),
      state: {'color': 'blue'},
    );
    expect(one<DropdownMenu<Object?>>(tester).initialSelection, 'blue');

    await tester.tap(find.text('green'));
    await tester.pumpAndSettle();
    expect(one<DropdownMenu<Object?>>(tester).initialSelection, 'green');
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('! Sold out'), findsOneWidget);

    await tester.tap(find.text('clear'));
    await tester.pumpAndSettle();
    expect(s.read('color'), 'blue');
    expect(find.text('! Sold out'), findsNothing);

    await tester.tap(find.byType(DropdownMenu<Object?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Green').last);
    await tester.pumpAndSettle();
    expect(s.read('color'), 'green');
    expect(s.data('selected'), contains('green'));
    expect(s.errors, isEmpty);
  });

  testWidgets('inputDatePickerFormField: ISO bind and Flutter validation', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'inputDatePickerFormField',
          'bind': 'birth',
          'firstDate': '1900-01-01',
          'lastDate': '2026-12-31',
          'fieldLabelText': 'Birth date',
          'errorFormatText': 'Invalid date',
          'errorInvalidText': 'Out of range',
          'selectableDayPredicate': expr("day != '2000-01-01'"),
          'on': {
            'dateSaved': [emit('saved', expr('event'))],
          },
        },
      ]),
      state: {'birth': '1990-05-20'},
    );
    expect(find.text('Birth date'), findsOneWidget);
    expect(find.text('05/20/1990'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '13/45/1990');
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Invalid date'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '01/01/2000');
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(find.text('Out of range'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '07/04/1991');
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, false, true]);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(s.read('birth'), '1991-07-04');
    expect(s.data('saved'), ['1991-07-04']);
  });

  testWidgets('formField around a checkboxListTile bound to the same '
      'path', (tester) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'formField',
          'bind': 'terms',
          'validator': expr("value == true ? null : 'Accept the terms'"),
          'children': [
            {
              'type': 'checkboxListTile',
              'bind': 'terms',
              'isError': expr('field.hasError'),
              'slots': {
                'title': label('I read the terms'),
                'subtitle': {
                  'type': 'text',
                  'if': 'field.hasError',
                  'data': expr('field.errorText'),
                },
              },
            },
          ],
        },
      ]),
      state: {'terms': false},
    );
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Accept the terms'), findsOneWidget);
    expect(one<CheckboxListTile>(tester).isError, isTrue);

    await tester.tap(find.text('I read the terms'));
    await tester.pumpAndSettle();
    expect(s.read('terms'), true);
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, true]);
    expect(find.text('Accept the terms'), findsNothing);
    expect(s.errors, isEmpty);
  });

  test('the checker validates form nodes', () {
    final screen = Shown({
      'type': 'form',
      'id': 'f',
      'autovalidateMode': 'sometimes',
      'children': [
        {
          'type': 'column',
          'children': [
            {
              'type': 'textFormField',
              'validator': expr("value == '' ? 'x' : null"),
              'slots': {
                'error': {'type': 'text', 'data': expr('errorText')},
              },
            },
            {
              'type': 'dropdownButtonFormField',
              'slots': {
                'items': [
                  {
                    'type': 'dropdownMenuItem',
                    'value': 1,
                    'children': [label('1')],
                  },
                ],
              },
            },
            {'type': 'text', 'data': expr('value')},
          ],
        },
      ],
    });
    expect(screen.issues.map((issue) => issue.path), [
      'root.autovalidateMode',
      'root.children[0].children[2].data',
    ]);
  });
}
