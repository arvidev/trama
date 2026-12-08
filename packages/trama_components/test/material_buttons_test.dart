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
  testWidgets('elevatedButton: props, icon variant, hover and focus', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'elevatedButton',
          'id': 'save',
          'isSelected': true,
          'autofocus': true,
          'clipBehavior': 'antiAlias',
          'style': {'backgroundColor': '#FF00FF00'},
          'on': {
            'pressed': [emit('pressed')],
            'longPress': [emit('longPress')],
            'focusChange': [emit('focus', expr('event'))],
          },
          'children': [label('Save')],
        },
        {
          'type': 'elevatedButton',
          'variant': 'icon',
          'iconAlignment': 'end',
          'enabled': false,
          'on': {
            'pressed': [emit('never')],
          },
          'slots': {'icon': _icon(Icons.add), 'label': label('New')},
        },
        {
          'type': 'textButton',
          'on': {
            'pressed': [method('save', 'unfocus')],
          },
          'children': [label('drop focus')],
        },
      ],
    });
    await tester.pump();
    final buttons = tester
        .widgetList<ElevatedButton>(
          find.byWidgetPredicate((w) => w is ElevatedButton),
        )
        .toList();
    expect(buttons, hasLength(2));
    expect(buttons[0].clipBehavior, Clip.antiAlias);
    expect(buttons[0].autofocus, isTrue);
    expect(buttons[0].statesController, isNull);
    expect(
      buttons[0].style!.backgroundColor!.resolve({}),
      const Color(0xFF00FF00),
    );
    expect(buttons[1].onPressed, isNull);
    expect(find.text('New'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(s.data('focus'), [true]);

    await tester.tap(find.text('Save'));
    await tester.longPress(find.text('Save'));
    await tester.tap(find.text('drop focus'));
    await tester.pump();
    expect(s.names, containsAllInOrder(['pressed', 'longPress']));
    expect(s.data('focus'), [true, false]);
    expect(s.names, isNot(contains('never')));
  });

  testWidgets('filledButton, outlinedButton and textButton: variants', (
    tester,
  ) async {
    await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'filledButton',
          'variant': 'tonalIcon',
          'slots': {'icon': _icon(Icons.add), 'label': label('tonal')},
        },
        {
          'type': 'outlinedButton',
          'variant': 'icon',
          'slots': {'icon': _icon(Icons.edit), 'label': label('outline')},
        },
        {
          'type': 'textButton',
          'isSemanticButton': false,
          'children': [label('plain')],
        },
      ],
    });
    expect(find.text('tonal'), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsOneWidget);
    final text = one<TextButton>(tester);
    expect(text.isSemanticButton, isFalse);
  });

  testWidgets('floatingActionButton: regular, small, large and extended', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'floatingActionButton',
          'tooltip': 'New',
          'mini': true,
          'backgroundColor': '#FF123456',
          'elevation': 2,
          'shape': {'type': 'circle'},
          'on': {
            'pressed': [emit('created')],
          },
          'children': [_icon(Icons.add)],
        },
        {
          'type': 'floatingActionButton',
          'variant': 'small',
          'children': [_icon(Icons.edit)],
        },
        {
          'type': 'floatingActionButton',
          'variant': 'large',
          'children': [_icon(Icons.done)],
        },
        {
          'type': 'floatingActionButton',
          'variant': 'extended',
          'extendedPadding': [24, 0],
          'slots': {'icon': _icon(Icons.share), 'label': label('Send')},
        },
      ],
    });
    final fabs = tester
        .widgetList<FloatingActionButton>(find.byType(FloatingActionButton))
        .toList();
    expect(fabs, hasLength(4));
    expect(fabs[0].tooltip, 'New');
    expect(fabs[0].mini, isTrue);
    expect(fabs[0].backgroundColor, const Color(0xFF123456));
    expect(fabs[0].elevation, 2);
    expect(fabs[0].shape, isA<CircleBorder>());
    expect(fabs[0].heroTag, isNull);
    expect(fabs[3].isExtended, isTrue);
    expect(
      fabs[3].extendedPadding,
      const EdgeInsets.symmetric(horizontal: 24),
    );
    expect(find.text('Send'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(s.names, ['created']);
  });

  testWidgets('iconButton: variants, isSelected and events', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'row',
        'children': [
          {
            'type': 'iconButton',
            'variant': 'filledTonal',
            'tooltip': 'Favorite',
            'isSelected': expr('fav'),
            'iconSize': 30,
            'color': '#FFFF0000',
            'slots': {
              'icon': _icon(Icons.favorite_border),
              'selectedIcon': _icon(Icons.favorite),
            },
            'on': {
              'pressed': [set('fav', expr('!fav'))],
              'longPress': [emit('long')],
            },
          },
          {
            'type': 'iconButton',
            'enabled': false,
            'slots': {'icon': _icon(Icons.delete)},
            'on': {
              'pressed': [emit('never')],
            },
          },
        ],
      },
      state: {'fav': false},
    );
    final buttons = tester
        .widgetList<IconButton>(find.byType(IconButton))
        .toList();
    expect(buttons[0].tooltip, 'Favorite');
    expect(buttons[0].iconSize, 30);
    expect(buttons[0].color, const Color(0xFFFF0000));
    expect(buttons[0].isSelected, isFalse);
    expect(buttons[1].onPressed, isNull);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(s.read('fav'), isTrue);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tester.longPress(find.byIcon(Icons.favorite));
    await tester.pump();
    expect(s.names, ['long']);
  });

  testWidgets('popupMenuButton: items, divider, bind and showButtonMenu', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'popupMenuButton',
            'id': 'menu',
            'bind': 'order',
            'tooltip': 'Sort',
            'offset': [0, 8],
            'position': 'under',
            'on': {
              'selected': [emit('selected', expr('event'))],
              'opened': [emit('opened')],
              'canceled': [emit('canceled')],
            },
            'slots': {
              'items': [
                {
                  'type': 'popupMenuItem',
                  'value': 'price',
                  'height': 40,
                  'on': {
                    'tap': [emit('tap')],
                  },
                  'children': [label('Price')],
                },
                {'type': 'popupMenuDivider', 'height': 4},
                {
                  'type': 'popupMenuItem',
                  'value': 'name',
                  'enabled': false,
                  'children': [label('Name')],
                },
                {
                  'type': 'popupMenuItem',
                  'for': {'each': 'extras', 'as': 'extra'},
                  'value': expr('extra'),
                  'children': [
                    {'type': 'text', 'data': expr('extra')},
                  ],
                },
              ],
            },
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [method('menu', 'showButtonMenu')],
            },
            'children': [label('open')],
          },
        ],
      },
      state: {
        'order': 'name',
        'extras': ['data'],
      },
    );
    final button = one<PopupMenuButton<Object?>>(tester);
    expect(button.tooltip, 'Sort');
    expect(button.offset, const Offset(0, 8));
    expect(button.position, PopupMenuPosition.under);
    expect(button.initialValue, 'name');

    await tester.tap(find.byType(PopupMenuButton<Object?>));
    await tester.pumpAndSettle();
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('data'), findsOneWidget);
    expect(find.byType(PopupMenuDivider), findsOneWidget);
    final item = tester.widget<PopupMenuItem<Object?>>(
      find.widgetWithText(PopupMenuItem<Object?>, 'Price'),
    );
    expect(item.height, 40);
    await tester.tap(find.text('Price'));
    await tester.pumpAndSettle();
    expect(s.read('order'), 'price');
    expect(s.names, ['opened', 'tap', 'selected']);
    expect(s.data('selected'), ['price']);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('data'), findsOneWidget);
    await tester.tapAt(const Offset(5, 590));
    await tester.pumpAndSettle();
    expect(s.names.last, 'canceled');
  });

  testWidgets('segmentedButton: segments as data and list bind', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'segmentedButton',
        'bind': 'period',
        'multiSelectionEnabled': true,
        'showSelectedIcon': false,
        'on': {
          'selectionChanged': [emit('changed', expr('event'))],
        },
        'slots': {
          'segments': [
            {
              'type': 'buttonSegment',
              'value': 'date',
              'tooltip': 'Today',
              'slots': {'label': label('Day')},
            },
            {
              'type': 'buttonSegment',
              'value': 'week',
              'slots': {'label': label('Week'), 'icon': _icon(Icons.today)},
            },
            {
              'type': 'buttonSegment',
              'value': 'month',
              'enabled': false,
              'slots': {'label': label('Month')},
            },
          ],
        },
      },
      state: {
        'period': ['date'],
      },
    );
    final button = one<SegmentedButton<Object?>>(tester);
    expect(button.segments.map((segment) => segment.value), [
      'date',
      'week',
      'month',
    ]);
    expect(button.segments[0].tooltip, 'Today');
    expect(button.segments[2].enabled, isFalse);
    expect(button.selected, {'date'});
    expect(button.showSelectedIcon, isFalse);

    await tester.tap(find.text('Week'));
    await tester.pump();
    expect(s.read('period'), ['date', 'week']);
    expect(s.data('changed'), [
      ['date', 'week'],
    ]);
    expect(one<SegmentedButton<Object?>>(tester).selected, {'date', 'week'});
  });
}
