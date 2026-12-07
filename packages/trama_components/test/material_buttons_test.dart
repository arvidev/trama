import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

Map<String, Object?> _icon(String name) => {'type': 'icon', 'icon': name};

void main() {
  testWidgets('elevatedButton: props, variante icon, hover e foco', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'elevatedButton',
          'id': 'salvar',
          'isSelected': true,
          'autofocus': true,
          'clipBehavior': 'antiAlias',
          'style': {'backgroundColor': '#FF00FF00'},
          'on': {
            'pressed': [emit('pressed')],
            'longPress': [emit('longPress')],
            'focusChange': [emit('focus', expr('event'))],
          },
          'children': [label('Salvar')],
        },
        {
          'type': 'elevatedButton',
          'variant': 'icon',
          'iconAlignment': 'end',
          'enabled': false,
          'on': {
            'pressed': [emit('nunca')],
          },
          'slots': {'icon': _icon('add'), 'label': label('Novo')},
        },
        {
          'type': 'textButton',
          'on': {
            'pressed': [method('salvar', 'unfocus')],
          },
          'children': [label('tirar foco')],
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
    expect(find.text('Novo'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(s.data('focus'), [true]);

    await tester.tap(find.text('Salvar'));
    await tester.longPress(find.text('Salvar'));
    await tester.tap(find.text('tirar foco'));
    await tester.pump();
    expect(s.names, containsAllInOrder(['pressed', 'longPress']));
    expect(s.data('focus'), [true, false]);
    expect(s.names, isNot(contains('nunca')));
  });

  testWidgets('filledButton, outlinedButton e textButton: variantes', (
    tester,
  ) async {
    await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'filledButton',
          'variant': 'tonalIcon',
          'slots': {'icon': _icon('add'), 'label': label('tonal')},
        },
        {
          'type': 'outlinedButton',
          'variant': 'icon',
          'slots': {'icon': _icon('edit'), 'label': label('contorno')},
        },
        {
          'type': 'textButton',
          'isSemanticButton': false,
          'children': [label('texto')],
        },
      ],
    });
    expect(find.text('tonal'), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsOneWidget);
    final text = one<TextButton>(tester);
    expect(text.isSemanticButton, isFalse);
  });

  testWidgets('floatingActionButton: comum, small, large e extended', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'floatingActionButton',
          'tooltip': 'Novo',
          'mini': true,
          'backgroundColor': '#FF123456',
          'elevation': 2,
          'shape': {'type': 'circle'},
          'on': {
            'pressed': [emit('novo')],
          },
          'children': [_icon('add')],
        },
        {
          'type': 'floatingActionButton',
          'variant': 'small',
          'children': [_icon('edit')],
        },
        {
          'type': 'floatingActionButton',
          'variant': 'large',
          'children': [_icon('done')],
        },
        {
          'type': 'floatingActionButton',
          'variant': 'extended',
          'extendedPadding': [24, 0],
          'slots': {'icon': _icon('share'), 'label': label('Enviar')},
        },
      ],
    });
    final fabs = tester
        .widgetList<FloatingActionButton>(find.byType(FloatingActionButton))
        .toList();
    expect(fabs, hasLength(4));
    expect(fabs[0].tooltip, 'Novo');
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
    expect(find.text('Enviar'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(s.names, ['novo']);
  });

  testWidgets('iconButton: variantes, isSelected e eventos', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'row',
        'children': [
          {
            'type': 'iconButton',
            'variant': 'filledTonal',
            'tooltip': 'Favorito',
            'isSelected': expr('fav'),
            'iconSize': 30,
            'color': '#FFFF0000',
            'slots': {
              'icon': _icon('favorite_border'),
              'selectedIcon': _icon('favorite'),
            },
            'on': {
              'pressed': [set('fav', expr('!fav'))],
              'longPress': [emit('longo')],
            },
          },
          {
            'type': 'iconButton',
            'enabled': false,
            'slots': {'icon': _icon('delete')},
            'on': {
              'pressed': [emit('nunca')],
            },
          },
        ],
      },
      state: {'fav': false},
    );
    final buttons = tester
        .widgetList<IconButton>(find.byType(IconButton))
        .toList();
    expect(buttons[0].tooltip, 'Favorito');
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
    expect(s.names, ['longo']);
  });

  testWidgets('popupMenuButton: itens, divisor, bind e showButtonMenu', (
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
            'bind': 'ordem',
            'tooltip': 'Ordenar',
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
                  'value': 'preco',
                  'height': 40,
                  'on': {
                    'tap': [emit('tap')],
                  },
                  'children': [label('Preço')],
                },
                {'type': 'popupMenuDivider', 'height': 4},
                {
                  'type': 'popupMenuItem',
                  'value': 'nome',
                  'enabled': false,
                  'children': [label('Nome')],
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
            'children': [label('abrir')],
          },
        ],
      },
      state: {
        'ordem': 'nome',
        'extras': ['data'],
      },
    );
    final button = one<PopupMenuButton<Object?>>(tester);
    expect(button.tooltip, 'Ordenar');
    expect(button.offset, const Offset(0, 8));
    expect(button.position, PopupMenuPosition.under);
    expect(button.initialValue, 'nome');

    await tester.tap(find.byType(PopupMenuButton<Object?>));
    await tester.pumpAndSettle();
    expect(find.text('Preço'), findsOneWidget);
    expect(find.text('data'), findsOneWidget);
    expect(find.byType(PopupMenuDivider), findsOneWidget);
    final item = tester.widget<PopupMenuItem<Object?>>(
      find.widgetWithText(PopupMenuItem<Object?>, 'Preço'),
    );
    expect(item.height, 40);
    await tester.tap(find.text('Preço'));
    await tester.pumpAndSettle();
    expect(s.read('ordem'), 'preco');
    expect(s.names, ['opened', 'tap', 'selected']);
    expect(s.data('selected'), ['preco']);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('data'), findsOneWidget);
    await tester.tapAt(const Offset(5, 590));
    await tester.pumpAndSettle();
    expect(s.names.last, 'canceled');
  });

  testWidgets('segmentedButton: segmentos como dados e bind em lista', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'segmentedButton',
        'bind': 'periodo',
        'multiSelectionEnabled': true,
        'showSelectedIcon': false,
        'on': {
          'selectionChanged': [emit('changed', expr('event'))],
        },
        'slots': {
          'segments': [
            {
              'type': 'buttonSegment',
              'value': 'dia',
              'tooltip': 'Hoje',
              'slots': {'label': label('Dia')},
            },
            {
              'type': 'buttonSegment',
              'value': 'semana',
              'slots': {'label': label('Semana'), 'icon': _icon('today')},
            },
            {
              'type': 'buttonSegment',
              'value': 'mes',
              'enabled': false,
              'slots': {'label': label('Mês')},
            },
          ],
        },
      },
      state: {
        'periodo': ['dia'],
      },
    );
    final button = one<SegmentedButton<Object?>>(tester);
    expect(button.segments.map((segment) => segment.value), [
      'dia',
      'semana',
      'mes',
    ]);
    expect(button.segments[0].tooltip, 'Hoje');
    expect(button.segments[2].enabled, isFalse);
    expect(button.selected, {'dia'});
    expect(button.showSelectedIcon, isFalse);

    await tester.tap(find.text('Semana'));
    await tester.pump();
    expect(s.read('periodo'), ['dia', 'semana']);
    expect(s.data('changed'), [
      ['dia', 'semana'],
    ]);
    expect(one<SegmentedButton<Object?>>(tester).selected, {'dia', 'semana'});
  });
}
