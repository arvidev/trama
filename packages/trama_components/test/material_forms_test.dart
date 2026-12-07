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
/// buttons `validar`, `salvar` and `limpar` that call its methods.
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
        button('validar', [
          {'do': 'validate', 'target': 'signup', 'as': 'ok'},
          emit('validate', expr('ok')),
        ]),
        button('salvar', [method('signup', 'save')]),
        button('limpar', [method('signup', 'reset')]),
      ],
    },
  ],
};

void main() {
  testWidgets('textFormField: validator do JSON, validate, save e reset', (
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
            "trim(value) == '' ? 'Informe o e-mail' : "
            "(contains(value, '@') ? null : 'E-mail inválido')",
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
    expect(find.text('E-mail inválido'), findsNothing);

    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('E-mail inválido'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ana@example.com');
    await tester.pump();
    expect(s.read('email'), 'ana@example.com');
    expect(s.data('typed'), ['ana@example.com']);
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, true]);
    expect(find.text('E-mail inválido'), findsNothing);

    await tester.tap(find.text('salvar'));
    await tester.pumpAndSettle();
    expect(s.data('saved'), ['ana@example.com']);

    await tester.tap(find.text('limpar'));
    await tester.pumpAndSettle();
    expect(s.read('email'), 'ana');
    expect(one<TextFormField>(tester).controller!.text, 'ana');
    expect(find.text('E-mail inválido'), findsNothing);
    expect(s.names, contains('formChanged'));
    expect(s.errors, isEmpty);
  });

  testWidgets('textFormField: autovalidateMode e campo que lê outro campo', (
    tester,
  ) async {
    await show(
      tester,
      signup(autovalidateMode: 'onUserInteraction', [
        {
          'type': 'textFormField',
          'bind': 'senha',
          'validator': expr("len(value) < 4 ? 'Mínimo de 4' : null"),
        },
        {
          'type': 'textFormField',
          'bind': 'confirma',
          'validator': expr("value == senha ? null : 'Não confere'"),
        },
      ]),
      state: {'senha': '', 'confirma': ''},
    );
    expect(find.text('Mínimo de 4'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'abc');
    await tester.pumpAndSettle();
    expect(find.text('Mínimo de 4'), findsOneWidget);
    expect(find.text('Não confere'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, 'abcd');
    await tester.pumpAndSettle();
    expect(find.text('Não confere'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'abcd');
    await tester.pumpAndSettle();
    expect(find.text('Mínimo de 4'), findsNothing);
    expect(find.text('Não confere'), findsNothing);
  });

  testWidgets('textFormField: segue o estado, forceErrorText e error', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'textFormField',
          'id': 'cupom',
          'bind': 'cupom',
          'forceErrorText': expr('erros.cupom'),
          'slots': {
            'error': {
              'type': 'text',
              'data': expr("'Erro: ' + errorText"),
            },
          },
        },
        button('preencher', [set('cupom', 'NATAL')]),
        button('servidor', [
          set('erros', {'cupom': 'Cupom vencido'}),
        ]),
        button('validar campo', [
          {'do': 'validate', 'target': 'cupom', 'as': 'ok'},
          emit('campo', expr('ok')),
        ]),
      ]),
      state: {'cupom': '', 'erros': <String, Object?>{}},
    );
    await tester.tap(find.text('preencher'));
    await tester.pumpAndSettle();
    expect(one<TextFormField>(tester).controller!.text, 'NATAL');
    expect(
      tester.state<FormFieldState<String>>(find.byType(TextFormField)).value,
      'NATAL',
    );

    await tester.tap(find.text('servidor'));
    await tester.pumpAndSettle();
    expect(find.text('Erro: Cupom vencido'), findsOneWidget);
    await tester.tap(find.text('validar campo'));
    await tester.pumpAndSettle();
    expect(s.data('campo'), [false]);
    expect(s.errors, isEmpty);
  });

  testWidgets(
    'textFormField: props, foco, initialValue sem bind e fieldSubmitted',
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
              'id': 'nome',
              'initialValue': 'Ana',
              'maxLength': 10,
              'obscureText': true,
              'autovalidateMode': 'always',
              'validator': expr("value == '' ? 'Vazio' : null"),
              'inputFormatters': [
                {'type': 'lengthLimit', 'maxLength': 10},
              ],
              'on': {
                'fieldSubmitted': [emit('submitted', expr('event'))],
              },
            },
            button('focar', [method('nome', 'requestFocus')]),
          ],
        },
      );
      final field = one<TextField>(tester);
      expect(field.controller!.text, 'Ana');
      expect(field.maxLength, 10);
      expect(field.obscureText, isTrue);
      expect(field.maxLines, 1);
      expect(field.inputFormatters, hasLength(1));
      await tester.tap(find.text('focar'));
      await tester.pumpAndSettle();
      expect(one<TextField>(tester).focusNode!.hasFocus, isTrue);
      await tester.enterText(find.byType(TextFormField), '');
      await tester.pumpAndSettle();
      expect(find.text('Vazio'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(s.data('submitted'), ['']);
    },
  );

  testWidgets('dropdownButtonFormField: itens, validator e reset', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'dropdownButtonFormField',
          'bind': 'tamanho',
          'isExpanded': true,
          'decoration': {'labelText': 'Tamanho'},
          'validator': expr("value == null ? 'Escolha um tamanho' : null"),
          'on': {
            'changed': [emit('escolha', expr('event'))],
            'saved': [emit('saved', expr('event'))],
          },
          'slots': {
            'items': [
              for (final size in ['P', 'M'])
                {
                  'type': 'dropdownMenuItem',
                  'value': size,
                  'children': [label('Tamanho $size')],
                },
            ],
          },
        },
      ]),
      state: {'tamanho': null},
    );
    expect(find.text('Tamanho'), findsOneWidget);
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Escolha um tamanho'), findsOneWidget);

    await tester.tap(find.text('Tamanho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamanho M').last);
    await tester.pumpAndSettle();
    expect(s.read('tamanho'), 'M');
    expect(s.data('escolha'), ['M']);

    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, true]);
    await tester.tap(find.text('salvar'));
    await tester.pumpAndSettle();
    expect(s.data('saved'), ['M']);

    await tester.tap(find.text('limpar'));
    await tester.pumpAndSettle();
    expect(s.read('tamanho'), isNull);
    expect(find.text('Tamanho M'), findsNothing);
    expect(s.errors, isEmpty);
  });

  testWidgets('dropdownMenuFormField: escolha, validator, estado e reset', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'dropdownMenuFormField',
          'id': 'cor',
          'bind': 'cor',
          'requestFocusOnTap': true,
          'validator': expr("value == 'verde' ? 'Esgotada' : null"),
          'on': {
            'selected': [emit('selected', expr('event'))],
          },
          'slots': {
            'label': label('Cor'),
            'error': {'type': 'text', 'data': expr("'! ' + errorText")},
            'dropdownMenuEntries': [
              {'type': 'dropdownMenuEntry', 'value': 'azul', 'label': 'Azul'},
              {
                'type': 'dropdownMenuEntry',
                'value': 'verde',
                'label': 'Verde',
              },
            ],
          },
        },
        button('verde', [set('cor', 'verde')]),
      ]),
      state: {'cor': 'azul'},
    );
    expect(one<DropdownMenu<Object?>>(tester).initialSelection, 'azul');

    await tester.tap(find.text('verde'));
    await tester.pumpAndSettle();
    expect(one<DropdownMenu<Object?>>(tester).initialSelection, 'verde');
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('! Esgotada'), findsOneWidget);

    await tester.tap(find.text('limpar'));
    await tester.pumpAndSettle();
    expect(s.read('cor'), 'azul');
    expect(find.text('! Esgotada'), findsNothing);

    await tester.tap(find.byType(DropdownMenu<Object?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verde').last);
    await tester.pumpAndSettle();
    expect(s.read('cor'), 'verde');
    expect(s.data('selected'), contains('verde'));
    expect(s.errors, isEmpty);
  });

  testWidgets('inputDatePickerFormField: bind em ISO e checagem do Flutter', (
    tester,
  ) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'inputDatePickerFormField',
          'bind': 'nascimento',
          'firstDate': '1900-01-01',
          'lastDate': '2026-12-31',
          'fieldLabelText': 'Nascimento',
          'errorFormatText': 'Data inválida',
          'errorInvalidText': 'Fora do intervalo',
          'selectableDayPredicate': expr("day != '2000-01-01'"),
          'on': {
            'dateSaved': [emit('saved', expr('event'))],
          },
        },
      ]),
      state: {'nascimento': '1990-05-20'},
    );
    expect(find.text('Nascimento'), findsOneWidget);
    expect(find.text('05/20/1990'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '13/45/1990');
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Data inválida'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '01/01/2000');
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(find.text('Fora do intervalo'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '07/04/1991');
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, false, true]);
    await tester.tap(find.text('salvar'));
    await tester.pumpAndSettle();
    expect(s.read('nascimento'), '1991-07-04');
    expect(s.data('saved'), ['1991-07-04']);
  });

  testWidgets('formField em volta de um checkboxListTile ligado ao mesmo '
      'caminho', (tester) async {
    final s = await show(
      tester,
      signup([
        {
          'type': 'formField',
          'bind': 'termos',
          'validator': expr("value == true ? null : 'Aceite os termos'"),
          'children': [
            {
              'type': 'checkboxListTile',
              'bind': 'termos',
              'isError': expr('field.hasError'),
              'slots': {
                'title': label('Li os termos'),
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
      state: {'termos': false},
    );
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false]);
    expect(find.text('Aceite os termos'), findsOneWidget);
    expect(one<CheckboxListTile>(tester).isError, isTrue);

    await tester.tap(find.text('Li os termos'));
    await tester.pumpAndSettle();
    expect(s.read('termos'), true);
    await tester.tap(find.text('validar'));
    await tester.pumpAndSettle();
    expect(s.data('validate'), [false, true]);
    expect(find.text('Aceite os termos'), findsNothing);
    expect(s.errors, isEmpty);
  });

  test('o checker valida os nós de formulário', () {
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
