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
  testWidgets('formField: o modelo lê field, didChange e os métodos', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'form',
        'id': 'avaliacao',
        'on': {
          'changed': [set('mudou', expr('mudou + 1'))],
        },
        'children': [
          {
            'type': 'column',
            'children': [
              {
                'type': 'formField',
                'id': 'nota',
                'validator': expr(
                  "value == null ? 'Escolha uma nota' : "
                  "(value < 3 ? 'Nota baixa' : null)",
                ),
                'on': {
                  'saved': [set('salva', expr('event'))],
                },
                'children': [
                  {
                    'type': 'text',
                    'data': expr(
                      "'nota ' + str(field.value) + ' ' + "
                      "(field.hasError ? field.errorText : 'ok')",
                    ),
                  },
                ],
              },
              _tap('dois', [
                _call('nota', 'didChange', {'value': 2}),
              ]),
              _tap('cinco', [
                _call('nota', 'didChange', {'value': 5}),
              ]),
              _tap('validar', [
                _call('avaliacao', 'validate', {'as': 'ok'}),
                set('valido', expr('ok')),
              ]),
              _tap('salvar', [_call('avaliacao', 'save')]),
              _tap('limpar', [_call('avaliacao', 'reset')]),
              _tap('sem erro', [_call('avaliacao', 'clearError')]),
            ],
          },
        ],
      },
      state: {'mudou': 0, 'valido': null, 'salva': null},
    );
    expect(find.text('nota  ok'), findsOneWidget);

    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(screen.read('valido'), false);
    expect(find.text('nota  Escolha uma nota'), findsOneWidget);

    await tester.tap(find.text('sem erro'));
    await tester.pumpAndSettle();
    expect(find.text('nota  ok'), findsOneWidget);

    await tester.tap(find.text('dois'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(find.text('nota 2 Nota baixa'), findsOneWidget);

    await tester.tap(find.text('cinco'));
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(screen.read('valido'), true);
    expect(find.text('nota 5 ok'), findsOneWidget);

    await tester.tap(find.text('salvar'));
    await tester.pumpAndSettle();
    expect(screen.read('salva'), 5);

    await tester.tap(find.text('limpar'));
    await tester.pumpAndSettle();
    expect(find.text('nota  ok'), findsOneWidget);
    expect(screen.read('mudou'), greaterThan(0));
    expect(screen.errors, isEmpty);
  });

  testWidgets('formField com bind segue o estado e o reset volta ao início', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'form',
        'id': 'termos',
        'autovalidateMode': 'onUserInteraction',
        'children': [
          {
            'type': 'column',
            'children': [
              {
                'type': 'formField',
                'id': 'aceite',
                'bind': 'aceite',
                'validator': expr("value == true ? null : 'Aceite os termos'"),
                'on': {
                  'reset': [set('resets', expr('resets + 1'))],
                },
                'children': [
                  _tap(expr("'aceite: ' + str(field.value)"), [
                    set('aceite', expr('!aceite')),
                  ]),
                ],
              },
              {
                'type': 'text',
                'data': expr("'erro: ' + str(erro)"),
              },
              _tap('validar', [
                _call('aceite', 'validate', {'as': 'ok'}),
                set('erro', expr("ok ? 'nenhum' : 'sim'")),
              ]),
              _tap('limpar', [_call('termos', 'reset')]),
            ],
          },
        ],
      },
      state: {'aceite': false, 'erro': null, 'resets': 0},
    );
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(find.text('erro: sim'), findsOneWidget);

    expect(find.text('aceite: false'), findsOneWidget);
    await tester.tap(find.text('aceite: false'));
    await tester.pumpAndSettle();
    expect(screen.read('aceite'), true);
    expect(find.text('aceite: true'), findsOneWidget);
    expect(
      tester
          .state<FormFieldState<Object?>>(find.byType(FormField<Object?>))
          .value,
      true,
    );
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(find.text('erro: nenhum'), findsOneWidget);

    await tester.tap(find.text('limpar'));
    await tester.pumpAndSettle();
    expect(screen.read('aceite'), false);
    expect(screen.read('resets'), 1);
    expect(screen.errors, isEmpty);
  });

  testWidgets('form: canPop e popInvokedWithResult', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'form',
        'canPop': false,
        'on': {
          'popInvokedWithResult': [set('pop', expr('event.didPop'))],
        },
        'children': [label('rascunho')],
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
