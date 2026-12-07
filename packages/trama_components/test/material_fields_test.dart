import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

void main() {
  testWidgets('dropdownButton: itens, bind, hint e selectedItems', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'dropdownButton',
            'id': 'tamanho',
            'bind': 'tamanho',
            'isExpanded': true,
            'elevation': 4,
            'iconSize': 30,
            'dropdownColor': '#FFEEEEEE',
            'menuMaxHeight': 300,
            'borderRadius': 8,
            'on': {
              'changed': [emit('changed', expr('event'))],
              'tap': [emit('aberto')],
            },
            'slots': {
              'hint': label('Escolha'),
              'items': [
                {
                  'type': 'dropdownMenuItem',
                  'for': {'each': 'tamanhos', 'as': 't'},
                  'value': expr('t'),
                  'on': {
                    'tap': [emit('item', expr('t'))],
                  },
                  'children': [
                    {'type': 'text', 'data': expr("'Tamanho ' + t")},
                  ],
                },
                {
                  'type': 'dropdownMenuItem',
                  'value': 'GG',
                  'enabled': false,
                  'children': [label('Esgotado')],
                },
              ],
            },
          },
        ],
      },
      state: {
        'tamanho': 'X',
        'tamanhos': ['P', 'M'],
      },
    );
    var dropdown = one<DropdownButton<Object?>>(tester);
    expect(dropdown.value, isNull);
    expect(dropdown.items!.map((item) => item.value), ['P', 'M', 'GG']);
    expect(dropdown.items!.last.enabled, isFalse);
    expect(dropdown.isExpanded, isTrue);
    expect(dropdown.elevation, 4);
    expect(dropdown.iconSize, 30);
    expect(dropdown.dropdownColor, const Color(0xFFEEEEEE));
    expect(dropdown.menuMaxHeight, 300);
    expect(dropdown.borderRadius, BorderRadius.circular(8));
    expect(find.text('Escolha'), findsOneWidget);

    await tester.tap(find.text('Escolha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamanho M').last);
    await tester.pumpAndSettle();
    expect(s.read('tamanho'), 'M');
    expect(s.names, ['aberto', 'item', 'changed']);
    expect(s.data('changed'), ['M']);
    dropdown = one<DropdownButton<Object?>>(tester);
    expect(dropdown.value, 'M');
    expect(find.text('Tamanho M'), findsOneWidget);
  });

  testWidgets('dropdownButton: selectedItems e enabled', (tester) async {
    await show(
      tester,
      {
        'type': 'dropdownButton',
        'bind': 'tamanho',
        'enabled': false,
        'slots': {
          'disabledHint': label('Indisponível'),
          'items': [
            {
              'type': 'dropdownMenuItem',
              'value': 'P',
              'children': [label('Pequeno')],
            },
          ],
          'selectedItems': [label('P!')],
        },
      },
      state: {'tamanho': 'P'},
    );
    final dropdown = one<DropdownButton<Object?>>(tester);
    expect(dropdown.onChanged, isNull);
    expect(dropdown.selectedItemBuilder, isNotNull);
  });

  test('dropdownMenuItem fora de um dropdownButton é recusado', () {
    final screen = Shown({
      'type': 'column',
      'children': [
        {
          'type': 'dropdownMenuItem',
          'value': 'a',
          'children': [label('A')],
        },
      ],
    });
    expect(screen.issues.map((issue) => issue.code), ['parent']);
  });

  testWidgets('dropdownMenu: entradas, bind, estilo do menu e métodos', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('cor', 'open')],
            },
            'children': [label('abrir')],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('cor', 'close')],
            },
            'children': [label('fechar')],
          },
          {
            'type': 'dropdownMenu',
            'id': 'cor',
            'bind': 'cor',
            'width': 240,
            'hintText': 'Escolha uma cor',
            'helperText': 'Cor do produto',
            'enableFilter': true,
            'requestFocusOnTap': true,
            'menuStyle': {'backgroundColor': '#FFFFFFFF', 'elevation': 3},
            'inputDecorationTheme': {'filled': true, 'fillColor': '#FFEEEEEE'},
            'inputFormatters': [
              {'type': 'lengthLimit', 'maxLength': 10},
            ],
            'closeBehavior': 'self',
            'on': {
              'selected': [emit('selected', expr('event'))],
            },
            'slots': {
              'label': label('Cor'),
              'dropdownMenuEntries': [
                {
                  'type': 'dropdownMenuEntry',
                  'value': 'azul',
                  'label': 'Azul',
                },
                {
                  'type': 'dropdownMenuEntry',
                  'value': 'verde',
                  'label': 'Verde',
                  'enabled': false,
                  'style': {'foregroundColor': '#FF00FF00'},
                },
              ],
            },
          },
        ],
      },
      state: {'cor': 'azul'},
    );
    final menu = one<DropdownMenu<Object?>>(tester);
    expect(menu.width, 240);
    expect(menu.initialSelection, 'azul');
    expect(menu.enableFilter, isTrue);
    expect(menu.dropdownMenuEntries.map((entry) => entry.label), [
      'Azul',
      'Verde',
    ]);
    expect(menu.dropdownMenuEntries.last.enabled, isFalse);
    expect(
      menu.dropdownMenuEntries.last.style!.foregroundColor!.resolve({}),
      const Color(0xFF00FF00),
    );
    expect(menu.menuStyle!.elevation!.resolve({}), 3);
    expect(menu.inputDecorationTheme!.filled, isTrue);
    expect(menu.inputDecorationTheme!.fillColor, const Color(0xFFEEEEEE));
    expect(
      menu.inputFormatters!.single,
      isA<LengthLimitingTextInputFormatter>(),
    );
    expect(menu.closeBehavior, DropdownMenuCloseBehavior.self);
    expect(find.text('Azul'), findsWidgets);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(one<DropdownMenu<Object?>>(tester).menuController!.isOpen, isTrue);
    await tester.tap(find.text('fechar'));
    await tester.pumpAndSettle();
    expect(one<DropdownMenu<Object?>>(tester).menuController!.isOpen, isFalse);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Azul').last);
    await tester.pumpAndSettle();
    expect(s.data('selected'), ['azul']);
    expect(s.read('cor'), 'azul');
  });

  testWidgets('textField: as props completas do construtor', (tester) async {
    await show(
      tester,
      {
        'type': 'textField',
        'bind': 'nome',
        'strutStyle': {'fontSize': 18},
        'textAlignVertical': 'center',
        'textDirection': 'rtl',
        'showCursor': true,
        'obscuringCharacter': '*',
        'smartDashesType': 'disabled',
        'smartQuotesType': 'enabled',
        'enableSuggestions': false,
        'minLines': 2,
        'maxLines': 4,
        'maxLength': 20,
        'maxLengthEnforcement': 'none',
        'inputFormatters': [
          {'type': 'digitsOnly'},
          {'type': 'deny', 'pattern': '9', 'replacementString': '0'},
        ],
        'ignorePointers': false,
        'cursorWidth': 3,
        'cursorHeight': 20,
        'cursorRadius': 2,
        'cursorColor': '#FFFF0000',
        'cursorErrorColor': '#FF0000FF',
        'selectionHeightStyle': 'max',
        'keyboardAppearance': 'dark',
        'scrollPadding': 8,
        'dragStartBehavior': 'down',
        'enableInteractiveSelection': false,
        'selectAllOnFocus': true,
        'onTapAlwaysCalled': true,
        'scrollPhysics': 'neverScrollable',
        'autofillHints': ['telephoneNumber'],
        'clipBehavior': 'none',
        'stylusHandwritingEnabled': false,
        'enableIMEPersonalizedLearning': false,
        'enableInlinePrediction': true,
        'canRequestFocus': true,
        'hintLocales': ['pt-BR', 'zh-Hant-TW'],
      },
      state: {'nome': ''},
    );
    final field = one<TextField>(tester);
    expect(field.strutStyle!.fontSize, 18);
    expect(field.textAlignVertical, TextAlignVertical.center);
    expect(field.textDirection, TextDirection.rtl);
    expect(field.showCursor, isTrue);
    expect(field.obscuringCharacter, '*');
    expect(field.smartDashesType, SmartDashesType.disabled);
    expect(field.smartQuotesType, SmartQuotesType.enabled);
    expect(field.enableSuggestions, isFalse);
    expect(field.minLines, 2);
    expect(field.maxLines, 4);
    expect(field.maxLengthEnforcement, MaxLengthEnforcement.none);
    expect(field.inputFormatters, hasLength(2));
    expect(field.cursorWidth, 3);
    expect(field.cursorHeight, 20);
    expect(field.cursorRadius, const Radius.circular(2));
    expect(field.cursorColor, const Color(0xFFFF0000));
    expect(field.cursorErrorColor, const Color(0xFF0000FF));
    expect(field.selectionHeightStyle, BoxHeightStyle.max);
    expect(field.keyboardAppearance, Brightness.dark);
    expect(field.scrollPadding, const EdgeInsets.all(8));
    expect(field.enableInteractiveSelection, isFalse);
    expect(field.selectAllOnFocus, isTrue);
    expect(field.onTapAlwaysCalled, isTrue);
    expect(field.scrollPhysics, isA<NeverScrollableScrollPhysics>());
    expect(field.autofillHints, ['telephoneNumber']);
    expect(field.clipBehavior, Clip.none);
    expect(field.stylusHandwritingEnabled, isFalse);
    expect(field.enableIMEPersonalizedLearning, isFalse);
    expect(field.enableInlinePrediction, isTrue);
    expect(field.hintLocales, [
      const Locale('pt', 'BR'),
      const Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      ),
    ]);
  });

  testWidgets('textField: formatadores no texto digitado e no bind', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'textField',
        'bind': 'cpf',
        'inputFormatters': [
          {'type': 'digitsOnly'},
          {'type': 'lengthLimit', 'maxLength': 4},
        ],
      },
      state: {'cpf': ''},
    );
    await tester.enterText(find.byType(TextField), '12a3456');
    await tester.pump();
    expect(s.read('cpf'), '1234');
  });

  testWidgets('textField sem bind guarda o texto quando o nó reconstrói', (
    tester,
  ) async {
    await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'textField',
            'decoration': {'labelText': expr('rotulo')},
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [set('rotulo', 'Novo')],
            },
            'children': [label('trocar')],
          },
        ],
      },
      state: {'rotulo': 'Nome'},
    );
    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.tap(find.text('trocar'));
    await tester.pump();
    expect(find.text('Novo'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('textField: tapOutside, expands e animateTo/jumpTo', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'sizedBox',
            'height': 60,
            'children': [
              {
                'type': 'textField',
                'id': 'nota',
                'bind': 'nota',
                'expands': true,
                'on': {
                  'tapOutside': [emit('fora', expr('event.kind'))],
                },
              },
            ],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [
                method('nota', 'jumpTo', {'value': 0}),
                method('nota', 'animateTo', {
                  'offset': 0,
                  'duration': 10,
                  'curve': 'linear',
                }),
              ],
            },
            'children': [label('rolar')],
          },
        ],
      },
      state: {'nota': 'a\nb\nc\nd\ne\nf'},
    );
    final field = one<TextField>(tester);
    expect(field.expands, isTrue);
    expect(field.maxLines, isNull);
    expect(field.scrollController, isNotNull);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.text('rolar'));
    await tester.pumpAndSettle();
    expect(s.data('fora'), ['touch']);
    expect(s.errors, isEmpty);
  });

  testWidgets('dropdownMenu: filterCallback e searchCallback com locais', (
    tester,
  ) async {
    await show(tester, {
      'type': 'dropdownMenu',
      'enableFilter': true,
      'filterCallback': expr(
        "filter == '' ? entries : [entries[0]]",
      ),
      'searchCallback': expr("query == '' ? null : 1"),
      'slots': {
        'dropdownMenuEntries': [
          {'type': 'dropdownMenuEntry', 'value': 'a', 'label': 'Azul'},
          {'type': 'dropdownMenuEntry', 'value': 'b', 'label': 'Branco'},
        ],
      },
    });
    final menu = one<DropdownMenu<Object?>>(tester);
    final entries = menu.dropdownMenuEntries;
    expect(menu.filterCallback!(entries, ''), entries);
    expect(menu.filterCallback!(entries, 'x').map((e) => e.label), ['Azul']);
    expect(menu.searchCallback!(entries, ''), isNull);
    expect(menu.searchCallback!(entries, 'b'), 1);
  });
}
