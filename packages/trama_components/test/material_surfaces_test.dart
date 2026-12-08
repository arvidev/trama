import 'dart:async';
import 'dart:ui' show BoxHeightStyle;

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
  testWidgets('card: variants and props', (tester) async {
    await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'card',
          'color': '#FFFFF3E0',
          'elevation': 6,
          'margin': 12,
          'clipBehavior': 'antiAlias',
          'borderOnForeground': false,
          'semanticContainer': false,
          'shape': {'type': 'roundedRectangle', 'borderRadius': 20},
          'children': [label('regular')],
        },
        {
          'type': 'card',
          'variant': 'outlined',
          'children': [label('outline')],
        },
        {
          'type': 'card',
          'variant': 'filled',
          'children': [label('filled')],
        },
      ],
    });
    final cards = tester.widgetList<Card>(find.byType(Card)).toList();
    expect(cards, hasLength(3));
    expect(cards[0].color, const Color(0xFFFFF3E0));
    expect(cards[0].elevation, 6);
    expect(cards[0].margin, const EdgeInsets.all(12));
    expect(cards[0].clipBehavior, Clip.antiAlias);
    expect(cards[0].borderOnForeground, isFalse);
    expect(cards[0].semanticContainer, isFalse);
    expect(
      (cards[0].shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(20),
    );
    expect(find.text('outline'), findsOneWidget);
    expect(find.text('filled'), findsOneWidget);
  });

  testWidgets('divider and verticalDivider', (tester) async {
    await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'divider',
          'height': 9,
          'thickness': 2,
          'indent': 4,
          'endIndent': 6,
          'color': '#FFFF0000',
          'radius': 2,
        },
        {
          'type': 'sizedBox',
          'height': 30,
          'children': [
            {
              'type': 'verticalDivider',
              'width': 7,
              'thickness': 3,
              'indent': 1,
              'endIndent': 2,
              'color': '#FF00FF00',
            },
          ],
        },
      ],
    });
    final divider = one<Divider>(tester);
    expect(divider.height, 9);
    expect(divider.thickness, 2);
    expect(divider.indent, 4);
    expect(divider.endIndent, 6);
    expect(divider.color, const Color(0xFFFF0000));
    expect(divider.radius, BorderRadius.circular(2));
    final vertical = one<VerticalDivider>(tester);
    expect(vertical.width, 7);
    expect(vertical.thickness, 3);
    expect(vertical.indent, 1);
    expect(vertical.endIndent, 2);
    expect(vertical.color, const Color(0xFF00FF00));
  });

  testWidgets('expansionTile: bind, expansionChanged and expand/collapse', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'expansionTile',
            'id': 'faq',
            'bind': 'open',
            'tilePadding': 8,
            'childrenPadding': 4,
            'backgroundColor': '#FFEEEEEE',
            'iconColor': '#FF0000FF',
            'controlAffinity': 'leading',
            'expandedCrossAxisAlignment': 'start',
            'visualDensity': 'compact',
            'expansionAnimationStyle': 'noAnimation',
            'maintainState': true,
            'on': {
              'expansionChanged': [emit('changed', expr('event'))],
            },
            'slots': {
              'title': label('How to pay?'),
              'subtitle': label('Shapes'),
              'leading': _icon(Icons.help),
            },
            'children': [label('With card.')],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [set('open', true)],
            },
            'children': [label('open by state')],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('faq', 'collapse')],
            },
            'children': [label('close by method')],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('faq', 'expand')],
            },
            'children': [label('open by method')],
          },
        ],
      },
      state: {'open': false},
    );
    final tile = one<ExpansionTile>(tester);
    expect(tile.tilePadding, const EdgeInsets.all(8));
    expect(tile.childrenPadding, const EdgeInsets.all(4));
    expect(tile.backgroundColor, const Color(0xFFEEEEEE));
    expect(tile.iconColor, const Color(0xFF0000FF));
    expect(tile.controlAffinity, ListTileControlAffinity.leading);
    expect(tile.expandedCrossAxisAlignment, CrossAxisAlignment.start);
    expect(tile.visualDensity, VisualDensity.compact);
    expect(tile.expansionAnimationStyle, AnimationStyle.noAnimation);
    expect(tile.initiallyExpanded, isFalse);
    expect(find.text('With card.').hitTestable(), findsNothing);

    await tester.tap(find.text('How to pay?'));
    await tester.pumpAndSettle();
    expect(s.read('open'), isTrue);
    expect(s.data('changed'), [true]);
    expect(find.text('With card.').hitTestable(), findsOneWidget);

    await tester.tap(find.text('close by method'));
    await tester.pumpAndSettle();
    expect(s.read('open'), isFalse);
    expect(find.text('With card.').hitTestable(), findsNothing);

    await tester.tap(find.text('open by state'));
    await tester.pumpAndSettle();
    expect(find.text('With card.').hitTestable(), findsOneWidget);

    await tester.tap(find.text('How to pay?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open by method'));
    await tester.pumpAndSettle();
    expect(s.read('open'), isTrue);
    expect(s.data('changed'), [true, false, true, false, true]);
  });

  testWidgets('inkWell: events with details, props and focus', (tester) async {
    final s = await show(tester, {
      'type': 'center',
      'children': [
        {
          'type': 'inkWell',
          'id': 'ink',
          'splashColor': '#FFFF0000',
          'hoverColor': '#FF00FF00',
          'radius': 20,
          'borderRadius': 8,
          'enableFeedback': false,
          'customBorder': {'type': 'circle'},
          'overlayColor': {'pressed': '#FF0000FF'},
          'hoverDuration': 50,
          'on': {
            'tap': [emit('tap')],
            'tapDown': [emit('tapDown', expr('event.localPosition'))],
            'longPress': [emit('longPress')],
            'doubleTap': [emit('doubleTap')],
            'focusChange': [emit('focus', expr('event'))],
          },
          'children': [
            {
              'type': 'sizedBox',
              'width': 100,
              'height': 40,
              'children': [label('tap me')],
            },
          ],
        },
      ],
    });
    final ink = one<InkWell>(tester);
    expect(ink.splashColor, const Color(0xFFFF0000));
    expect(ink.hoverColor, const Color(0xFF00FF00));
    expect(ink.radius, 20);
    expect(ink.borderRadius, BorderRadius.circular(8));
    expect(ink.enableFeedback, isFalse);
    expect(ink.customBorder, isA<CircleBorder>());
    expect(
      ink.overlayColor!.resolve({WidgetState.pressed}),
      const Color(0xFF0000FF),
    );
    expect(ink.hoverDuration, const Duration(milliseconds: 50));
    await tester.longPress(find.text('tap me'));
    await tester.pumpAndSettle();
    expect(s.names, containsAll(['tapDown', 'longPress']));
    expect(s.data('tapDown').first, [50.0, 20.0]);
    s.events.clear();
    await tester.tap(find.text('tap me'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('tap me'));
    await tester.pumpAndSettle();
    expect(s.names, contains('doubleTap'));
    unawaited(s.controller.call('ink', 'requestFocus'));
    await tester.pump();
    expect(s.data('focus'), [true]);
  });

  testWidgets('listTile: slots, props, events and selection', (tester) async {
    final s = await show(tester, {
      'type': 'listTile',
      'id': 'tile',
      'selected': true,
      'dense': true,
      'isThreeLine': true,
      'visualDensity': 'comfortable',
      'selectedTileColor': '#FFE0E0E0',
      'selectedColor': '#FF0000FF',
      'contentPadding': [16, 4],
      'horizontalTitleGap': 12,
      'minLeadingWidth': 24,
      'titleAlignment': 'top',
      'shape': {'type': 'stadium'},
      'titleTextStyle': {'fontSize': 17},
      'style': 'drawer',
      'on': {
        'tap': [emit('tap')],
        'longPress': [emit('longPress')],
        'focusChange': [emit('focus', expr('event'))],
      },
      'slots': {
        'leading': _icon(Icons.receipt),
        'title': label('Order 42'),
        'subtitle': label('R\$ 10.00'),
        'trailing': _icon(Icons.chevron_right),
      },
    });
    final tile = one<ListTile>(tester);
    expect(tile.selected, isTrue);
    expect(tile.dense, isTrue);
    expect(tile.isThreeLine, isTrue);
    expect(tile.visualDensity, VisualDensity.comfortable);
    expect(tile.selectedTileColor, const Color(0xFFE0E0E0));
    expect(tile.selectedColor, const Color(0xFF0000FF));
    expect(
      tile.contentPadding,
      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
    expect(tile.horizontalTitleGap, 12);
    expect(tile.minLeadingWidth, 24);
    expect(tile.titleAlignment, ListTileTitleAlignment.top);
    expect(tile.shape, isA<StadiumBorder>());
    expect(tile.titleTextStyle!.fontSize, 17);
    expect(tile.style, ListTileStyle.drawer);
    await tester.tap(find.text('Order 42'));
    await tester.longPress(find.text('Order 42'));
    await tester.pumpAndSettle();
    expect(s.names, ['tap', 'longPress']);
    unawaited(s.controller.call('tile', 'requestFocus'));
    await tester.pump();
    expect(s.data('focus'), [true]);
  });

  testWidgets('listTile with enabled false does not fire', (tester) async {
    final s = await show(tester, {
      'type': 'listTile',
      'enabled': false,
      'on': {
        'tap': [emit('tap')],
      },
      'slots': {'title': label('off')},
    });
    await tester.tap(find.text('off'));
    await tester.pump();
    expect(s.names, isEmpty);
  });

  testWidgets('selectableText: text, rich, props and tap', (tester) async {
    final s = await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'selectableText',
          'data': 'PIX-1234',
          'style': {'fontSize': 18},
          'textAlign': 'center',
          'maxLines': 2,
          'showCursor': true,
          'cursorWidth': 3,
          'cursorRadius': 2,
          'cursorColor': '#FFFF0000',
          'selectionHeightStyle': 'max',
          'semanticsLabel': 'code',
          'on': {
            'tap': [emit('tap')],
          },
        },
        {
          'type': 'selectableText',
          'variant': 'rich',
          'slots': {
            'textSpan': {
              'type': 'textSpan',
              'text': 'Total ',
              'children': [
                {
                  'type': 'textSpan',
                  'text': 'R\$ 10',
                  'style': {'fontWeight': 'bold'},
                },
              ],
            },
          },
        },
      ],
    });
    final texts = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .toList();
    expect(texts[0].data, 'PIX-1234');
    expect(texts[0].style!.fontSize, 18);
    expect(texts[0].textAlign, TextAlign.center);
    expect(texts[0].maxLines, 2);
    expect(texts[0].showCursor, isTrue);
    expect(texts[0].cursorWidth, 3);
    expect(texts[0].cursorRadius, const Radius.circular(2));
    expect(texts[0].cursorColor, const Color(0xFFFF0000));
    expect(texts[0].selectionHeightStyle, BoxHeightStyle.max);
    expect(texts[0].semanticsLabel, 'code');
    expect(texts[1].textSpan!.toPlainText(), r'Total R$ 10');
    await tester.tap(find.byWidget(texts[0]));
    await tester.pump(const Duration(milliseconds: 500));
    expect(s.names, ['tap']);
  });

  testWidgets('tooltip: message, richMessage, props and triggered', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'row',
      'children': [
        {
          'type': 'tooltip',
          'message': 'Refresh',
          'preferBelow': false,
          'verticalOffset': 30,
          'waitDuration': 10,
          'showDuration': 100,
          'triggerMode': 'tap',
          'textStyle': {'fontSize': 12},
          'decoration': {'color': '#FF000000', 'borderRadius': 4},
          'on': {
            'triggered': [emit('triggered')],
          },
          'children': [_icon(Icons.refresh)],
        },
        {
          'type': 'tooltip',
          'slots': {
            'richMessage': {
              'type': 'textSpan',
              'text': 'Rich ',
              'children': [
                {'type': 'textSpan', 'text': 'indeed'},
              ],
            },
          },
          'children': [_icon(Icons.info)],
        },
      ],
    });
    final tips = tester.widgetList<Tooltip>(find.byType(Tooltip)).toList();
    expect(tips[0].message, 'Refresh');
    expect(tips[0].preferBelow, isFalse);
    expect(tips[0].verticalOffset, 30);
    expect(tips[0].waitDuration, const Duration(milliseconds: 10));
    expect(tips[0].showDuration, const Duration(milliseconds: 100));
    expect(tips[0].triggerMode, TooltipTriggerMode.tap);
    expect(tips[0].textStyle!.fontSize, 12);
    expect(
      (tips[0].decoration! as BoxDecoration).color,
      const Color(0xFF000000),
    );
    expect(tips[1].message, isNull);
    expect(tips[1].richMessage!.toPlainText(), 'Rich indeed');
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump(const Duration(milliseconds: 20));
    expect(s.names, ['triggered']);
    expect(find.text('Refresh'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });
}
