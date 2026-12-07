import 'package:flutter_test/flutter_test.dart';

import 'support/material_harness.dart';

/// A form `login` with a field whose server error comes from `errors.email`
/// and a button that clears the errors and validates in one sequence.
Map<String, Object?> _form() => {
  'type': 'form',
  'id': 'login',
  'children': [
    {
      'type': 'column',
      'children': [
        {
          'type': 'textFormField',
          'id': 'email',
          'bind': 'email',
          'forceErrorText': expr('errors.email'),
        },
        {
          'type': 'textButton',
          'on': {
            'pressed': [
              set('errors', <String, Object?>{}),
              {'do': 'validate', 'target': 'login', 'as': 'ok'},
              emit('form', expr('ok')),
              {'do': 'validate', 'target': 'email', 'as': 'field'},
              emit('field', expr('field')),
            ],
          },
          'children': [label('submit')],
        },
      ],
    },
  ],
};

void main() {
  testWidgets('validate sees a forceErrorText cleared earlier in the same '
      'sequence', (tester) async {
    final s = await show(
      tester,
      _form(),
      state: {
        'email': 'ada@example.com',
        'errors': {'email': 'No account with this e-mail'},
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('No account with this e-mail'), findsOneWidget);

    await tester.tap(find.text('submit'));
    await tester.pumpAndSettle();

    expect(s.data('form'), [true]);
    expect(s.data('field'), [true]);
    expect(find.text('No account with this e-mail'), findsNothing);
    expect(s.errors, isEmpty);
  });
}
