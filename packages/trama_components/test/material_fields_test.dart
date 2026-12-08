import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

void main() {
  testWidgets('dropdownButton: items, bind, hint and selectedItems', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'dropdownButton',
            'id': 'size',
            'bind': 'size',
            'isExpanded': true,
            'elevation': 4,
            'iconSize': 30,
            'dropdownColor': '#FFEEEEEE',
            'menuMaxHeight': 300,
            'borderRadius': 8,
            'on': {
              'changed': [emit('changed', expr('event'))],
              'tap': [emit('opened')],
            },
            'slots': {
              'hint': label('Choose'),
              'items': [
                {
                  'type': 'dropdownMenuItem',
                  'for': {'each': 'sizes', 'as': 't'},
                  'value': expr('t'),
                  'on': {
                    'tap': [emit('item', expr('t'))],
                  },
                  'children': [
                    {'type': 'text', 'data': expr("'Size ' + t")},
                  ],
                },
                {
                  'type': 'dropdownMenuItem',
                  'value': 'GG',
                  'enabled': false,
                  'children': [label('Sold out')],
                },
              ],
            },
          },
        ],
      },
      state: {
        'size': 'X',
        'sizes': ['P', 'M'],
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
    expect(find.text('Choose'), findsOneWidget);

    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Size M').last);
    await tester.pumpAndSettle();
    expect(s.read('size'), 'M');
    expect(s.names, ['opened', 'item', 'changed']);
    expect(s.data('changed'), ['M']);
    dropdown = one<DropdownButton<Object?>>(tester);
    expect(dropdown.value, 'M');
    expect(find.text('Size M'), findsOneWidget);
  });

  testWidgets('dropdownButton: selectedItems and enabled', (tester) async {
    await show(
      tester,
      {
        'type': 'dropdownButton',
        'bind': 'size',
        'enabled': false,
        'slots': {
          'disabledHint': label('Unavailable'),
          'items': [
            {
              'type': 'dropdownMenuItem',
              'value': 'P',
              'children': [label('Small')],
            },
          ],
          'selectedItems': [label('P!')],
        },
      },
      state: {'size': 'P'},
    );
    final dropdown = one<DropdownButton<Object?>>(tester);
    expect(dropdown.onChanged, isNull);
    expect(dropdown.selectedItemBuilder, isNotNull);
  });

  test('dropdownMenuItem outside a dropdownButton is rejected', () {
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

  testWidgets('dropdownMenu: entries, bind, menu style and methods', (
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
              'pressed': [method('color', 'open')],
            },
            'children': [label('open')],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('color', 'close')],
            },
            'children': [label('close')],
          },
          {
            'type': 'dropdownMenu',
            'id': 'color',
            'bind': 'color',
            'width': 240,
            'hintText': 'Pick a color',
            'helperText': 'Product color',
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
              'label': label('Color'),
              'dropdownMenuEntries': [
                {
                  'type': 'dropdownMenuEntry',
                  'value': 'blue',
                  'label': 'Blue',
                },
                {
                  'type': 'dropdownMenuEntry',
                  'value': 'green',
                  'label': 'Green',
                  'enabled': false,
                  'style': {'foregroundColor': '#FF00FF00'},
                },
              ],
            },
          },
        ],
      },
      state: {'color': 'blue'},
    );
    final menu = one<DropdownMenu<Object?>>(tester);
    expect(menu.width, 240);
    expect(menu.initialSelection, 'blue');
    expect(menu.enableFilter, isTrue);
    expect(menu.dropdownMenuEntries.map((entry) => entry.label), [
      'Blue',
      'Green',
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
    expect(find.text('Blue'), findsWidgets);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(one<DropdownMenu<Object?>>(tester).menuController!.isOpen, isTrue);
    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    expect(one<DropdownMenu<Object?>>(tester).menuController!.isOpen, isFalse);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue').last);
    await tester.pumpAndSettle();
    expect(s.data('selected'), ['blue']);
    expect(s.read('color'), 'blue');
  });

  testWidgets('textField: all the constructor props', (tester) async {
    await show(
      tester,
      {
        'type': 'textField',
        'bind': 'name',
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
      state: {'name': ''},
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

  testWidgets('textField: formatters on typed text and on bind', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'textField',
        'bind': 'taxId',
        'inputFormatters': [
          {'type': 'digitsOnly'},
          {'type': 'lengthLimit', 'maxLength': 4},
        ],
      },
      state: {'taxId': ''},
    );
    await tester.enterText(find.byType(TextField), '12a3456');
    await tester.pump();
    expect(s.read('taxId'), '1234');
  });

  testWidgets('unbound textField keeps its text when the node rebuilds', (
    tester,
  ) async {
    await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'textField',
            'decoration': {'labelText': expr('caption')},
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [set('caption', 'New')],
            },
            'children': [label('swap')],
          },
        ],
      },
      state: {'caption': 'Name'},
    );
    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.tap(find.text('swap'));
    await tester.pump();
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('textField: tapOutside, expands and animateTo/jumpTo', (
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
                'id': 'memo',
                'bind': 'memo',
                'expands': true,
                'on': {
                  'tapOutside': [emit('outside', expr('event.kind'))],
                },
              },
            ],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [
                method('memo', 'jumpTo', {'value': 0}),
                method('memo', 'animateTo', {
                  'offset': 0,
                  'duration': 10,
                  'curve': 'linear',
                }),
              ],
            },
            'children': [label('scroll')],
          },
        ],
      },
      state: {'memo': 'a\nb\nc\nd\ne\nf'},
    );
    final field = one<TextField>(tester);
    expect(field.expands, isTrue);
    expect(field.maxLines, isNull);
    expect(field.scrollController, isNotNull);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.text('scroll'));
    await tester.pumpAndSettle();
    expect(s.data('outside'), ['touch']);
    expect(s.errors, isEmpty);
  });

  testWidgets('dropdownMenu: filterCallback and searchCallback with locals', (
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
          {'type': 'dropdownMenuEntry', 'value': 'a', 'label': 'Blue'},
          {'type': 'dropdownMenuEntry', 'value': 'b', 'label': 'White'},
        ],
      },
    });
    final menu = one<DropdownMenu<Object?>>(tester);
    final entries = menu.dropdownMenuEntries;
    expect(menu.filterCallback!(entries, ''), entries);
    expect(menu.filterCallback!(entries, 'x').map((e) => e.label), ['Blue']);
    expect(menu.searchCallback!(entries, ''), isNull);
    expect(menu.searchCallback!(entries, 'b'), 1);
  });
}
