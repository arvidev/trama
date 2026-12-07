import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

Map<String, Object?> _icon(String name) => {'type': 'icon', 'icon': name};

void main() {
  testWidgets('scaffold: slots, props e métodos das gavetas', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'scaffold',
        'id': 'page',
        'backgroundColor': '#FFEEEEEE',
        'extendBody': true,
        'extendBodyBehindAppBar': true,
        'floatingActionButtonLocation': 'centerDocked',
        'floatingActionButtonAnimator': 'noAnimation',
        'drawerScrimColor': '#80000000',
        'drawerEdgeDragWidth': 30,
        'drawerEnableOpenDragGesture': false,
        'resizeToAvoidBottomInset': false,
        'persistentFooterAlignment': 'center',
        'on': {
          'drawerChanged': [set('drawer', expr('event'))],
          'endDrawerChanged': [set('endDrawer', expr('event'))],
        },
        'slots': {
          'appBar': {
            'type': 'appBar',
            'slots': {'title': label('Pedidos')},
          },
          'body': {
            'type': 'column',
            'mainAxisAlignment': 'center',
            'children': [
              {
                'type': 'textButton',
                'on': {
                  'pressed': [method('page', 'openDrawer')],
                },
                'children': [label('menu')],
              },
              {
                'type': 'textButton',
                'on': {
                  'pressed': [method('page', 'openEndDrawer')],
                },
                'children': [label('filtros')],
              },
            ],
          },
          'floatingActionButton': label('fab'),
          'drawer': {
            'type': 'drawer',
            'children': [
              {
                'type': 'textButton',
                'on': {
                  'pressed': [method('page', 'closeDrawer')],
                },
                'children': [label('fechar')],
              },
            ],
          },
          'endDrawer': {
            'type': 'drawer',
            'children': [
              {
                'type': 'textButton',
                'on': {
                  'pressed': [method('page', 'closeEndDrawer')],
                },
                'children': [label('fechar fim')],
              },
            ],
          },
          'bottomNavigationBar': label('barra'),
          'bottomSheet': label('folha'),
          'persistentFooterButtons': [label('rodapé')],
        },
      },
      state: {'drawer': null, 'endDrawer': null},
      scaffold: false,
    );
    final scaffold = one<Scaffold>(tester);
    expect(scaffold.backgroundColor, const Color(0xFFEEEEEE));
    expect(scaffold.extendBody, isTrue);
    expect(scaffold.extendBodyBehindAppBar, isTrue);
    expect(
      scaffold.floatingActionButtonLocation,
      FloatingActionButtonLocation.centerDocked,
    );
    expect(
      scaffold.floatingActionButtonAnimator,
      FloatingActionButtonAnimator.noAnimation,
    );
    expect(scaffold.drawerScrimColor, const Color(0x80000000));
    expect(scaffold.drawerEdgeDragWidth, 30);
    expect(scaffold.drawerEnableOpenDragGesture, isFalse);
    expect(scaffold.resizeToAvoidBottomInset, isFalse);
    expect(scaffold.persistentFooterAlignment, AlignmentDirectional.center);
    expect(scaffold.appBar!.preferredSize.height, kToolbarHeight);
    for (final text in ['Pedidos', 'fab', 'barra', 'folha', 'rodapé']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await tester.tap(find.text('menu'));
    await tester.pumpAndSettle();
    expect(s.errors, isEmpty);
    expect(find.text('fechar'), findsOneWidget);
    expect(s.read('drawer'), isTrue);
    await tester.tap(find.text('fechar'));
    await tester.pumpAndSettle();
    expect(find.text('fechar'), findsNothing);
    expect(s.read('drawer'), isFalse);

    await tester.tap(find.text('filtros'));
    await tester.pumpAndSettle();
    expect(s.read('endDrawer'), isTrue);
    await tester.tap(find.text('fechar fim'));
    await tester.pumpAndSettle();
    expect(s.read('endDrawer'), isFalse);
  });

  testWidgets('appBar: props, ações e altura com a tabBar em bottom', (
    tester,
  ) async {
    await show(
      tester,
      {
        'type': 'defaultTabController',
        'length': 2,
        'children': [
          {
            'type': 'scaffold',
            'slots': {
              'appBar': {
                'type': 'appBar',
                'centerTitle': true,
                'toolbarHeight': 70,
                'elevation': 3,
                'backgroundColor': '#FF112233',
                'foregroundColor': '#FFFFFFFF',
                'titleSpacing': 4,
                'automaticallyImplyLeading': false,
                'iconTheme': {'color': '#FFFF0000', 'size': 18},
                'actionsIconTheme': {'opacity': 0.5},
                'systemOverlayStyle': {
                  'statusBarColor': '#00000000',
                  'statusBarIconBrightness': 'light',
                },
                'titleTextStyle': {'fontSize': 22},
                'shape': {'type': 'roundedRectangle', 'borderRadius': 8},
                'actionsPadding': 8,
                'slots': {
                  'leading': _icon('menu'),
                  'title': label('Pedidos'),
                  'actions': [_icon('search'), _icon('more_vert')],
                  'bottom': {
                    'type': 'tabBar',
                    'slots': {
                      'tabs': [
                        {
                          'type': 'tab',
                          'text': 'Um',
                          'slots': {'icon': _icon('inbox')},
                        },
                        {'type': 'tab', 'text': 'Dois'},
                      ],
                    },
                  },
                },
              },
              'body': {
                'type': 'tabBarView',
                'children': [label('a'), label('b')],
              },
            },
          },
        ],
      },
      scaffold: false,
    );
    final scaffold = one<Scaffold>(tester);
    expect(scaffold.appBar!.preferredSize.height, 70 + 72 + 2);
    final appBar = one<AppBar>(tester);
    expect(appBar.centerTitle, isTrue);
    expect(appBar.toolbarHeight, 70);
    expect(appBar.elevation, 3);
    expect(appBar.backgroundColor, const Color(0xFF112233));
    expect(appBar.foregroundColor, const Color(0xFFFFFFFF));
    expect(appBar.titleSpacing, 4);
    expect(appBar.automaticallyImplyLeading, isFalse);
    expect(appBar.iconTheme!.color, const Color(0xFFFF0000));
    expect(appBar.iconTheme!.size, 18);
    expect(appBar.actionsIconTheme!.opacity, 0.5);
    expect(appBar.systemOverlayStyle!.statusBarColor, const Color(0x00000000));
    expect(
      appBar.systemOverlayStyle!.statusBarIconBrightness,
      Brightness.light,
    );
    expect(appBar.titleTextStyle!.fontSize, 22);
    expect(appBar.shape, isA<RoundedRectangleBorder>());
    expect(appBar.actionsPadding, const EdgeInsets.all(8));
    expect(appBar.actions, hasLength(2));
    expect(appBar.bottom!.preferredSize.height, 72 + 2);
    expect(find.text('Um'), findsOneWidget);
    expect(find.text('a'), findsOneWidget);
    await tester.tap(find.text('Dois'));
    await tester.pumpAndSettle();
    expect(find.text('b'), findsOneWidget);
  });

  testWidgets('sliverAppBar: variantes medium e large ficam presas', (
    tester,
  ) async {
    await show(tester, {
      'type': 'customScrollView',
      'children': [
        {
          'type': 'sliverAppBar',
          'variant': 'large',
          'expandedHeight': 180,
          'slots': {'title': label('Grande')},
        },
        {
          'type': 'sliverAppBar',
          'floating': true,
          'snap': true,
          'stretch': true,
          'collapsedHeight': 60,
          'slots': {'title': label('Comum')},
        },
        {
          'type': 'sliverAppBar',
          'variant': 'medium',
          'pinned': false,
          'slots': {'title': label('Média')},
        },
      ],
    });
    final bars = tester
        .widgetList<SliverAppBar>(find.byType(SliverAppBar))
        .toList();
    expect(bars[0].pinned, isTrue);
    expect(bars[0].expandedHeight, 180);
    expect(bars[0].toolbarHeight, 64);
    expect(bars[1].pinned, isFalse);
    expect(bars[1].floating, isTrue);
    expect(bars[1].snap, isTrue);
    expect(bars[1].stretch, isTrue);
    expect(bars[1].collapsedHeight, 60);
    expect(bars[1].toolbarHeight, kToolbarHeight);
    expect(bars[2].pinned, isFalse);
  });

  testWidgets('bottomAppBar, backButton e closeButton', (tester) async {
    final s = await show(tester, {
      'type': 'bottomAppBar',
      'shape': 'circularNotchedRectangle',
      'notchMargin': 6,
      'height': 70,
      'color': '#FF00FF00',
      'clipBehavior': 'antiAlias',
      'padding': [4, 8],
      'children': [
        {
          'type': 'row',
          'children': [
            {
              'type': 'backButton',
              'color': '#FF0000FF',
              'on': {
                'pressed': [emit('back')],
              },
            },
            {
              'type': 'closeButton',
              'style': {'iconSize': 30},
              'on': {
                'pressed': [emit('close')],
              },
            },
          ],
        },
      ],
    });
    final bar = one<BottomAppBar>(tester);
    expect(bar.shape, isA<CircularNotchedRectangle>());
    expect(bar.notchMargin, 6);
    expect(bar.height, 70);
    expect(bar.color, const Color(0xFF00FF00));
    expect(bar.clipBehavior, Clip.antiAlias);
    expect(bar.padding, const EdgeInsets.symmetric(horizontal: 4, vertical: 8));
    expect(one<BackButton>(tester).color, const Color(0xFF0000FF));
    expect(
      one<CloseButton>(tester).style!.iconSize!.resolve(const {}),
      30,
    );
    await tester.tap(find.byType(BackButton));
    await tester.tap(find.byType(CloseButton));
    await tester.pump();
    expect(s.names, ['back', 'close']);
  });

  testWidgets('bottomNavigationBar: itens como dados, bind e tap', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'bottomNavigationBar',
        'bind': 'tab',
        'selectedItemColor': '#FFFF0000',
        'iconSize': 30,
        'selectedFontSize': 15,
        'showUnselectedLabels': false,
        'selectedIconTheme': {'size': 32},
        'on': {
          'tap': [emit('tap', expr('event'))],
        },
        'slots': {
          'items': [
            {
              'type': 'bottomNavigationBarItem',
              'label': 'Início',
              'tooltip': 'Ir ao início',
              'slots': {'icon': _icon('home'), 'activeIcon': _icon('house')},
            },
            {
              'type': 'bottomNavigationBarItem',
              'label': 'Carrinho',
              'slots': {'icon': _icon('shopping_cart')},
            },
          ],
        },
      },
      state: {'tab': 1},
    );
    var bar = one<BottomNavigationBar>(tester);
    expect(bar.currentIndex, 1);
    expect(bar.items.map((item) => item.label), ['Início', 'Carrinho']);
    expect(bar.items.first.tooltip, 'Ir ao início');
    expect(bar.items.first.activeIcon, isNotNull);
    expect(bar.selectedItemColor, const Color(0xFFFF0000));
    expect(bar.iconSize, 30);
    expect(bar.selectedFontSize, 15);
    expect(bar.showUnselectedLabels, isFalse);
    expect(bar.selectedIconTheme!.size, 32);
    await tester.tap(find.text('Início'));
    await tester.pump();
    expect(s.read('tab'), 0);
    expect(s.data('tap'), [0]);
    bar = one<BottomNavigationBar>(tester);
    expect(bar.currentIndex, 0);
  });

  testWidgets('navigationBar: destinos, bind e destinationSelected', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'navigationBar',
        'bind': 'tab',
        'height': 70,
        'indicatorColor': '#FF00FF00',
        'labelBehavior': 'alwaysHide',
        'labelTextStyle': {
          'default': {'fontSize': 11},
          'selected': {'fontSize': 13},
        },
        'on': {
          'destinationSelected': [emit('selected', expr('event'))],
        },
        'slots': {
          'destinations': [
            {
              'type': 'navigationDestination',
              'label': 'Início',
              'slots': {'icon': _icon('home')},
            },
            {
              'type': 'navigationDestination',
              'label': 'Perfil',
              'tooltip': 'Seu perfil',
              'slots': {
                'icon': _icon('person'),
                'selectedIcon': _icon('person_outline'),
              },
            },
          ],
        },
      },
      state: {'tab': 0},
    );
    final bar = one<NavigationBar>(tester);
    expect(bar.selectedIndex, 0);
    expect(bar.height, 70);
    expect(bar.indicatorColor, const Color(0xFF00FF00));
    expect(bar.labelBehavior, NavigationDestinationLabelBehavior.alwaysHide);
    expect(bar.labelTextStyle!.resolve({WidgetState.selected})!.fontSize, 13);
    expect(bar.labelTextStyle!.resolve(const {})!.fontSize, 11);
    final destinations = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .toList();
    expect(destinations.map((d) => d.label), ['Início', 'Perfil']);
    expect(destinations.last.tooltip, 'Seu perfil');
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    expect(s.read('tab'), 1);
    expect(s.data('selected'), [1]);
    expect(one<NavigationBar>(tester).selectedIndex, 1);
  });

  testWidgets('navigationDrawer: destinos lidos como dados e bind', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'navigationDrawer',
        'bind': 'section',
        'tilePadding': 4,
        'indicatorColor': '#FF0000FF',
        'on': {
          'destinationSelected': [emit('selected', expr('event'))],
        },
        'slots': {'header': label('Cabeçalho'), 'footer': label('Rodapé')},
        'children': [
          {
            'type': 'navigationDrawerDestination',
            'slots': {'icon': _icon('inbox'), 'label': label('Caixa')},
          },
          {'type': 'divider'},
          {
            'type': 'navigationDrawerDestination',
            'for': {'each': 'extra', 'as': 'item'},
            'enabled': true,
            'slots': {
              'icon': _icon('send'),
              'label': {'type': 'text', 'data': expr('item')},
            },
          },
        ],
      },
      state: {
        'section': 1,
        'extra': ['Enviados', 'Lixeira'],
      },
    );
    final drawer = one<NavigationDrawer>(tester);
    expect(drawer.selectedIndex, 1);
    expect(drawer.tilePadding, const EdgeInsets.all(4));
    expect(drawer.indicatorColor, const Color(0xFF0000FF));
    expect(
      drawer.children.whereType<NavigationDrawerDestination>(),
      hasLength(3),
    );
    for (final text in ['Cabeçalho', 'Rodapé', 'Caixa', 'Enviados']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.tap(find.text('Lixeira'));
    await tester.pumpAndSettle();
    expect(s.read('section'), 2);
    expect(s.data('selected'), [2]);
  });

  testWidgets('drawer e drawerHeader', (tester) async {
    await show(tester, {
      'type': 'drawer',
      'width': 250,
      'elevation': 4,
      'backgroundColor': '#FFFAFAFA',
      'semanticLabel': 'Menu',
      'shape': {'type': 'roundedRectangle', 'borderRadius': 12},
      'children': [
        {
          'type': 'drawerHeader',
          'decoration': {'color': '#FF0000FF'},
          'margin': 0,
          'padding': 12,
          'duration': 100,
          'curve': 'easeIn',
          'children': [label('Menu')],
        },
      ],
    });
    final drawer = one<Drawer>(tester);
    expect(drawer.width, 250);
    expect(drawer.elevation, 4);
    expect(drawer.backgroundColor, const Color(0xFFFAFAFA));
    expect(drawer.semanticLabel, 'Menu');
    expect(drawer.shape, isA<RoundedRectangleBorder>());
    final header = one<DrawerHeader>(tester);
    expect(
      (header.decoration! as BoxDecoration).color,
      const Color(0xFF0000FF),
    );
    expect(header.margin, EdgeInsets.zero);
    expect(header.padding, const EdgeInsets.all(12));
    expect(header.duration, const Duration(milliseconds: 100));
    expect(header.curve, Curves.easeIn);
  });

  testWidgets('abas: defaultTabController, tabBar, tabBarView e animateTo', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'defaultTabController',
      'id': 'tabs',
      'length': 3,
      'initialIndex': 1,
      'children': [
        {
          'type': 'column',
          'children': [
            {
              'type': 'tabBar',
              'variant': 'secondary',
              'isScrollable': true,
              'indicatorColor': '#FFFF0000',
              'indicatorWeight': 3,
              'labelColor': '#FF00FF00',
              'dividerHeight': 0,
              'tabAlignment': 'start',
              'on': {
                'tap': [emit('tap', expr('event'))],
              },
              'slots': {
                'tabs': [
                  {'type': 'tab', 'text': 'A'},
                  {'type': 'tab', 'text': 'B', 'height': 40},
                  {
                    'type': 'tab',
                    'slots': {'icon': _icon('star')},
                  },
                ],
              },
            },
            {
              'type': 'expanded',
              'children': [
                {
                  'type': 'tabBarView',
                  'physics': 'neverScrollable',
                  'children': [
                    label('página A'),
                    label('página B'),
                    label('página C'),
                  ],
                },
              ],
            },
            {
              'type': 'textButton',
              'on': {
                'pressed': [
                  method('tabs', 'animateTo', {'value': 2, 'duration': 0}),
                ],
              },
              'children': [label('ir para C')],
            },
          ],
        },
      ],
    });
    final bar = one<TabBar>(tester);
    expect(bar.isScrollable, isTrue);
    expect(bar.indicatorColor, const Color(0xFFFF0000));
    expect(bar.indicatorWeight, 3);
    expect(bar.labelColor, const Color(0xFF00FF00));
    expect(bar.dividerHeight, 0);
    expect(bar.tabAlignment, TabAlignment.start);
    expect(
      one<TabBarView>(tester).physics,
      isA<NeverScrollableScrollPhysics>(),
    );
    expect(find.text('página B'), findsOneWidget);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.text('página A'), findsOneWidget);
    expect(s.data('tap'), [0]);
    await tester.tap(find.text('ir para C'));
    await tester.pumpAndSettle();
    expect(find.text('página C'), findsOneWidget);
  });

  testWidgets('abas: tabBar e tabBarView ligados ao estado com bind', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'tabBar',
            'id': 'bar',
            'bind': 'tab',
            'slots': {
              'tabs': [
                {'type': 'tab', 'text': 'A'},
                {'type': 'tab', 'text': 'B'},
              ],
            },
          },
          {
            'type': 'expanded',
            'children': [
              {
                'type': 'tabBarView',
                'bind': 'tab',
                'children': [label('página A'), label('página B')],
              },
            ],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [set('tab', 0)],
            },
            'children': [label('voltar')],
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [
                method('bar', 'animateTo', {'value': 1}),
              ],
            },
            'children': [label('método')],
          },
        ],
      },
      state: {'tab': 1},
    );
    expect(find.text('página B'), findsOneWidget);
    await tester.tap(find.text('voltar'));
    await tester.pumpAndSettle();
    expect(find.text('página A'), findsOneWidget);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(s.read('tab'), 1);
    expect(find.text('página B'), findsOneWidget);
    await tester.drag(find.text('página B'), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(s.read('tab'), 0);
    expect(find.text('página A'), findsOneWidget);
    await tester.tap(find.text('método'));
    await tester.pumpAndSettle();
    expect(s.read('tab'), 1);
    expect(find.text('página B'), findsOneWidget);
  });
}
