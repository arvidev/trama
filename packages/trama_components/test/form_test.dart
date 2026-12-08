import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// A box with [text] that runs [steps] when tapped.
Map<String, Object?> _tap(Object text, List<Object?> steps) => {
  'type': 'gestureDetector',
  'on': {'tap': steps},
  'children': [
    {
      'type': 'sizedBox',
      'width': 200,
      'height': 40,
      'children': [
        {'type': 'text', 'data': text},
      ],
    },
  ],
};

/// A step that calls [method] of the node [target].
Map<String, Object?> _call(
  String target,
  String method, [
  Map<String, Object?> args = const {},
]) => {'do': method, 'target': target, ...args};

void main() {
  testWidgets('formField: the model reads field, didChange and the methods', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'form',
        'id': 'rating',
        'on': {
          'changed': [set('changes', expr('changes + 1'))],
        },
        'children': [
          {
            'type': 'column',
            'children': [
              {
                'type': 'formField',
                'id': 'score',
                'validator': expr(
                  "value == null ? 'Pick a score' : "
                  "(value < 3 ? 'Score too low' : null)",
                ),
                'on': {
                  'saved': [set('saved_score', expr('event'))],
                },
                'children': [
                  {
                    'type': 'text',
                    'data': expr(
                      "'score ' + str(field.value) + ' ' + "
                      "(field.hasError ? field.errorText : 'ok')",
                    ),
                  },
                ],
              },
              _tap('two', [
                _call('score', 'didChange', {'value': 2}),
              ]),
              _tap('five', [
                _call('score', 'didChange', {'value': 5}),
              ]),
              _tap('validate', [
                _call('rating', 'validate', {'as': 'ok'}),
                set('valid', expr('ok')),
              ]),
              _tap('save', [_call('rating', 'save')]),
              _tap('clear', [_call('rating', 'reset')]),
              _tap('no error', [_call('rating', 'clearError')]),
            ],
          },
        ],
      },
      state: {'changes': 0, 'valid': null, 'saved_score': null},
    );
    expect(find.text('score  ok'), findsOneWidget);

    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(screen.read('valid'), false);
    expect(find.text('score  Pick a score'), findsOneWidget);

    await tester.tap(find.text('no error'));
    await tester.pumpAndSettle();
    expect(find.text('score  ok'), findsOneWidget);

    await tester.tap(find.text('two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(find.text('score 2 Score too low'), findsOneWidget);

    await tester.tap(find.text('five'));
    await tester.tap(find.text('validate'));
    await tester.pumpAndSettle();
    expect(screen.read('valid'), true);
    expect(find.text('score 5 ok'), findsOneWidget);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(screen.read('saved_score'), 5);

    await tester.tap(find.text('clear'));
    await tester.pumpAndSettle();
    expect(find.text('score  ok'), findsOneWidget);
    expect(screen.read('changes'), greaterThan(0));
    expect(screen.errors, isEmpty);
  });

  testWidgets(
    'formField with bind follows the state and reset goes back to the start',
    (
      tester,
    ) async {
      final screen = await plain(
        tester,
        {
          'type': 'form',
          'id': 'terms',
          'autovalidateMode': 'onUserInteraction',
          'children': [
            {
              'type': 'column',
              'children': [
                {
                  'type': 'formField',
                  'id': 'accept',
                  'bind': 'accept',
                  'validator': expr(
                    "value == true ? null : 'Accept the terms'",
                  ),
                  'on': {
                    'reset': [set('resets', expr('resets + 1'))],
                  },
                  'children': [
                    _tap(expr("'accept: ' + str(field.value)"), [
                      set('accept', expr('!accept')),
                    ]),
                  ],
                },
                {
                  'type': 'text',
                  'data': expr("'error: ' + str(error)"),
                },
                _tap('validate', [
                  _call('accept', 'validate', {'as': 'ok'}),
                  set('error', expr("ok ? 'none' : 'yes'")),
                ]),
                _tap('clear', [_call('terms', 'reset')]),
              ],
            },
          ],
        },
        state: {'accept': false, 'error': null, 'resets': 0},
      );
      await tester.tap(find.text('validate'));
      await tester.pumpAndSettle();
      expect(find.text('error: yes'), findsOneWidget);

      expect(find.text('accept: false'), findsOneWidget);
      await tester.tap(find.text('accept: false'));
      await tester.pumpAndSettle();
      expect(screen.read('accept'), true);
      expect(find.text('accept: true'), findsOneWidget);
      expect(
        tester
            .state<FormFieldState<Object?>>(find.byType(FormField<Object?>))
            .value,
        true,
      );
      await tester.tap(find.text('validate'));
      await tester.pumpAndSettle();
      expect(find.text('error: none'), findsOneWidget);

      await tester.tap(find.text('clear'));
      await tester.pumpAndSettle();
      expect(screen.read('accept'), false);
      expect(screen.read('resets'), 1);
      expect(screen.errors, isEmpty);
    },
  );

  testWidgets('form: canPop and popInvokedWithResult', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'form',
        'canPop': false,
        'on': {
          'popInvokedWithResult': [set('pop', expr('event.didPop'))],
        },
        'children': [label('draft')],
      },
      state: {'pop': null},
    );
    final form = tester.widget<Form>(find.byType(Form));
    expect(form.canPop, isFalse);
    form.onPopInvokedWithResult!(false, null);
    await tester.pumpAndSettle();
    expect(screen.read('pop'), false);
  });
}
