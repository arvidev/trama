// Group (g) of the component split: bars and navigation. The nodes of the
// group, written as classes: their derived contract is the one the
// generator wrote, they write the JSON the generated classes wrote, and
// they read it back.

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show TramaDocument, basicCatalog, basicComponentSpecs, tramaValidate;
import 'package:trama/widgets.dart';
import 'package:trama_core/renderer.dart' as rt;

import 'support/inline_screen.dart';

// The specs the generator wrote for the components of the group, before
// they became classes: the derived specs must stay the same.

const _fabLocations = [
  'startTop',
  'miniStartTop',
  'centerTop',
  'miniCenterTop',
  'endTop',
  'miniEndTop',
  'startFloat',
  'miniStartFloat',
  'centerFloat',
  'miniCenterFloat',
  'endFloat',
  'miniEndFloat',
  'startDocked',
  'miniStartDocked',
  'centerDocked',
  'miniCenterDocked',
  'endDocked',
  'miniEndDocked',
  'endContained',
];

const _backButton = ComponentSpec(
  'backButton',
  props: {'color': Prop(PropType.color), 'style': Prop(PropType.buttonStyle)},
  events: {'pressed'},
);

const _bottomAppBar = ComponentSpec(
  'bottomAppBar',
  props: {
    'color': Prop(PropType.color),
    'elevation': Prop(PropType.number),
    'shape': Prop(PropType.oneOf(['circularNotchedRectangle'])),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
    'notchMargin': Prop(PropType.number),
    'padding': Prop(PropType.insets),
    'surfaceTintColor': Prop(PropType.color),
    'shadowColor': Prop(PropType.color),
    'height': Prop(PropType.number),
  },
  children: ChildPolicy.one,
);

const _bottomNavigationBar = ComponentSpec(
  'bottomNavigationBar',
  props: {
    'currentIndex': Prop(PropType.integer),
    'elevation': Prop(PropType.number),
    'fixedColor': Prop(PropType.color),
    'backgroundColor': Prop(PropType.color),
    'iconSize': Prop(PropType.number),
    'selectedItemColor': Prop(PropType.color),
    'unselectedItemColor': Prop(PropType.color),
    'selectedIconTheme': Prop(PropType.iconTheme),
    'unselectedIconTheme': Prop(PropType.iconTheme),
    'selectedFontSize': Prop(PropType.number),
    'unselectedFontSize': Prop(PropType.number),
    'selectedLabelStyle': Prop(PropType.textStyle),
    'unselectedLabelStyle': Prop(PropType.textStyle),
    'showSelectedLabels': Prop(PropType.boolean),
    'showUnselectedLabels': Prop(PropType.boolean),
    'enableFeedback': Prop(PropType.boolean),
    'landscapeLayout': Prop(PropType.oneOf(['spread', 'centered', 'linear'])),
    'useLegacyColorScheme': Prop(PropType.boolean),
  },
  events: {'tap'},
  listSlots: {'items'},
  bind: PropType.integer,
);

const _bottomNavigationBarItem = ComponentSpec(
  'bottomNavigationBarItem',
  props: {
    'label': Prop(PropType.string),
    'backgroundColor': Prop(PropType.color),
    'tooltip': Prop(PropType.string),
    'semanticsLabel': Prop(PropType.string),
  },
  slots: {'icon', 'activeIcon'},
);

const _closeButton = ComponentSpec(
  'closeButton',
  props: {'color': Prop(PropType.color), 'style': Prop(PropType.buttonStyle)},
  events: {'pressed'},
);

const _defaultTabController = ComponentSpec(
  'defaultTabController',
  props: {
    'length': Prop(PropType.integer, required: true),
    'initialIndex': Prop(PropType.integer),
    'animationDuration': Prop(PropType.duration),
  },
  children: ChildPolicy.one,
  methods: {
    'animateTo': MethodSpec(
      args: {
        'value': Prop(PropType.integer, required: true),
        'duration': Prop(PropType.duration),
        'curve': Prop(PropType.curve),
      },
    ),
  },
);

const _drawer = ComponentSpec(
  'drawer',
  props: {
    'backgroundColor': Prop(PropType.color),
    'elevation': Prop(PropType.number),
    'shadowColor': Prop(PropType.color),
    'surfaceTintColor': Prop(PropType.color),
    'shape': Prop(PropType.shape),
    'width': Prop(PropType.number),
    'semanticLabel': Prop(PropType.string),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.one,
);

const _drawerHeader = ComponentSpec(
  'drawerHeader',
  props: {
    'decoration': Prop(PropType.boxDecoration),
    'margin': Prop(PropType.insets),
    'padding': Prop(PropType.insets),
    'duration': Prop(PropType.duration),
    'curve': Prop(PropType.curve),
  },
  children: ChildPolicy.one,
);

const _navigationBar = ComponentSpec(
  'navigationBar',
  props: {
    'animationDuration': Prop(PropType.duration),
    'selectedIndex': Prop(PropType.integer),
    'backgroundColor': Prop(PropType.color),
    'elevation': Prop(PropType.number),
    'shadowColor': Prop(PropType.color),
    'surfaceTintColor': Prop(PropType.color),
    'indicatorColor': Prop(PropType.color),
    'indicatorShape': Prop(PropType.shape),
    'height': Prop(PropType.number),
    'labelBehavior': Prop(
      PropType.oneOf(['alwaysShow', 'alwaysHide', 'onlyShowSelected']),
    ),
    'overlayColor': Prop(PropType.states(PropType.color)),
    'labelTextStyle': Prop(PropType.states(PropType.textStyle)),
    'labelPadding': Prop(PropType.insets),
    'maintainBottomViewPadding': Prop(PropType.boolean),
  },
  events: {'destinationSelected'},
  listSlots: {'destinations'},
  bind: PropType.integer,
);

const _navigationDestination = ComponentSpec(
  'navigationDestination',
  props: {
    'label': Prop(PropType.string, required: true),
    'tooltip': Prop(PropType.string),
    'enabled': Prop(PropType.boolean),
  },
  slots: {'icon', 'selectedIcon'},
  ancestor: {'navigationBar'},
);

const _navigationDrawer = ComponentSpec(
  'navigationDrawer',
  props: {
    'backgroundColor': Prop(PropType.color),
    'shadowColor': Prop(PropType.color),
    'surfaceTintColor': Prop(PropType.color),
    'elevation': Prop(PropType.number),
    'indicatorColor': Prop(PropType.color),
    'indicatorShape': Prop(PropType.shape),
    'selectedIndex': Prop(PropType.integer),
    'tilePadding': Prop(PropType.insets),
  },
  events: {'destinationSelected'},
  slots: {'header', 'footer'},
  children: ChildPolicy.many,
  bind: PropType.integer,
);

const _navigationDrawerDestination = ComponentSpec(
  'navigationDrawerDestination',
  props: {
    'backgroundColor': Prop(PropType.color),
    'enabled': Prop(PropType.boolean),
  },
  slots: {'icon', 'selectedIcon', 'label'},
  parent: {'navigationDrawer'},
);

const _scaffold = ComponentSpec(
  'scaffold',
  props: {
    'floatingActionButtonLocation': Prop(PropType.oneOf(_fabLocations)),
    'floatingActionButtonAnimator': Prop(
      PropType.oneOf(['scaling', 'noAnimation']),
    ),
    'persistentFooterAlignment': Prop(PropType.alignment),
    'persistentFooterDecoration': Prop(PropType.boxDecoration),
    'backgroundColor': Prop(PropType.color),
    'resizeToAvoidBottomInset': Prop(PropType.boolean),
    'primary': Prop(PropType.boolean),
    'drawerDragStartBehavior': Prop(PropType.oneOf(['down', 'start'])),
    'extendBody': Prop(PropType.boolean),
    'drawerBarrierDismissible': Prop(PropType.boolean),
    'extendBodyBehindAppBar': Prop(PropType.boolean),
    'drawerScrimColor': Prop(PropType.color),
    'drawerEdgeDragWidth': Prop(PropType.number),
    'drawerEnableOpenDragGesture': Prop(PropType.boolean),
    'endDrawerEnableOpenDragGesture': Prop(PropType.boolean),
  },
  events: {'drawerChanged', 'endDrawerChanged'},
  slots: {
    'appBar',
    'body',
    'floatingActionButton',
    'drawer',
    'endDrawer',
    'bottomNavigationBar',
    'bottomSheet',
  },
  listSlots: {'persistentFooterButtons'},
  methods: {
    'openDrawer': MethodSpec(),
    'openEndDrawer': MethodSpec(),
    'closeDrawer': MethodSpec(),
    'closeEndDrawer': MethodSpec(),
  },
);

const _tabSpec = ComponentSpec(
  'tab',
  props: {
    'text': Prop(PropType.string),
    'iconMargin': Prop(PropType.insets),
    'height': Prop(PropType.number),
  },
  slots: {'icon'},
  children: ChildPolicy.one,
);

const _tabBar = ComponentSpec(
  'tabBar',
  props: {
    'isScrollable': Prop(PropType.boolean),
    'padding': Prop(PropType.insets),
    'indicatorColor': Prop(PropType.color),
    'automaticIndicatorColorAdjustment': Prop(PropType.boolean),
    'indicatorWeight': Prop(PropType.number),
    'indicatorPadding': Prop(PropType.insets),
    'indicator': Prop(PropType.boxDecoration),
    'indicatorSize': Prop(PropType.oneOf(['tab', 'label'])),
    'dividerColor': Prop(PropType.color),
    'dividerHeight': Prop(PropType.number),
    'labelColor': Prop(PropType.color),
    'labelStyle': Prop(PropType.textStyle),
    'labelPadding': Prop(PropType.insets),
    'unselectedLabelColor': Prop(PropType.color),
    'unselectedLabelStyle': Prop(PropType.textStyle),
    'dragStartBehavior': Prop(PropType.oneOf(['down', 'start'])),
    'overlayColor': Prop(PropType.states(PropType.color)),
    'enableFeedback': Prop(PropType.boolean),
    'physics': Prop(PropType.scrollPhysics),
    'splashBorderRadius': Prop(PropType.borderRadius),
    'tabAlignment': Prop(
      PropType.oneOf(['start', 'startOffset', 'fill', 'center']),
    ),
    'textScaler': Prop(PropType.number),
    'indicatorAnimation': Prop(PropType.oneOf(['linear', 'elastic'])),
  },
  variants: {
    'secondary': {
      'isScrollable': Prop(PropType.boolean),
      'padding': Prop(PropType.insets),
      'indicatorColor': Prop(PropType.color),
      'automaticIndicatorColorAdjustment': Prop(PropType.boolean),
      'indicatorWeight': Prop(PropType.number),
      'indicatorPadding': Prop(PropType.insets),
      'indicator': Prop(PropType.boxDecoration),
      'indicatorSize': Prop(PropType.oneOf(['tab', 'label'])),
      'dividerColor': Prop(PropType.color),
      'dividerHeight': Prop(PropType.number),
      'labelColor': Prop(PropType.color),
      'labelStyle': Prop(PropType.textStyle),
      'labelPadding': Prop(PropType.insets),
      'unselectedLabelColor': Prop(PropType.color),
      'unselectedLabelStyle': Prop(PropType.textStyle),
      'dragStartBehavior': Prop(PropType.oneOf(['down', 'start'])),
      'overlayColor': Prop(PropType.states(PropType.color)),
      'enableFeedback': Prop(PropType.boolean),
      'physics': Prop(PropType.scrollPhysics),
      'splashBorderRadius': Prop(PropType.borderRadius),
      'tabAlignment': Prop(
        PropType.oneOf(['start', 'startOffset', 'fill', 'center']),
      ),
      'textScaler': Prop(PropType.number),
      'indicatorAnimation': Prop(PropType.oneOf(['linear', 'elastic'])),
    },
  },
  events: {'tap', 'hover', 'focusChange'},
  listSlots: {'tabs'},
  methods: {
    'animateTo': MethodSpec(
      args: {
        'value': Prop(PropType.integer, required: true),
        'duration': Prop(PropType.duration),
        'curve': Prop(PropType.curve),
      },
    ),
  },
  bind: PropType.integer,
);

const _tabBarView = ComponentSpec(
  'tabBarView',
  props: {
    'physics': Prop(PropType.scrollPhysics),
    'dragStartBehavior': Prop(PropType.oneOf(['down', 'start'])),
    'viewportFraction': Prop(PropType.number),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.many,
  methods: {
    'animateTo': MethodSpec(
      args: {
        'value': Prop(PropType.integer, required: true),
        'duration': Prop(PropType.duration),
        'curve': Prop(PropType.curve),
      },
    ),
  },
  bind: PropType.integer,
);

/// Everything a spec says, in a form `expect` compares (with the order of
/// the props and methods, which the catalog descriptions follow).
Map<String, Object?> _describe(ComponentSpec spec) {
  Map<String, Object?> props(Map<String, Prop> props) => {
    for (final MapEntry(:key, :value) in props.entries) key: value.toJson(),
  };
  List<String>? sorted(Iterable<String>? names) =>
      names == null ? null : ([...names]..sort());
  return {
    'name': spec.name,
    'props': props(spec.props),
    'propOrder': spec.props.keys.toList(),
    'variants': {
      for (final MapEntry(:key, :value) in spec.variants.entries)
        key: props(value),
    },
    'events': sorted(spec.events),
    'answers': sorted(spec.answers),
    'slots': sorted(spec.slots),
    'listSlots': sorted(spec.listSlots),
    'locals': {
      for (final MapEntry(:key, :value) in spec.locals.entries)
        key: sorted(value),
    },
    'children': '${spec.children}',
    'childTypes': sorted(spec.childTypes),
    'parent': sorted(spec.parent),
    'ancestor': sorted(spec.ancestor),
    'methods': {
      for (final MapEntry(:key, :value) in spec.methods.entries)
        key: props(value.args),
    },
    'methodOrder': spec.methods.keys.toList(),
    'bind': spec.bind?.toJson(),
    'sensitive': spec.sensitive,
    'version': spec.version,
  };
}

/// The node of [widget] alone, as JSON text: the comparison checks the
/// order of the keys too, which the hashes of the exports depend on.
String _encoded(Widget widget) => jsonEncode((widget as TramaWidget).toJson());

rt.TramaNode _node(Map<String, Object?> json) =>
    rt.DocumentCodec.node(json, 'root');

Map<String, Object?> _text(String data) => {'type': 'text', 'data': data};

final _tab = state('tab', 0);
final _open = state('open', false);
final _wide = state('wide', true);

void main() {
  group('specs derived from fromJson', () {
    final legacy = <(NodeDecoder, ComponentSpec)>[
      (BackButton.fromJson, _backButton),
      (BottomAppBar.fromJson, _bottomAppBar),
      (BottomNavigationBar.fromJson, _bottomNavigationBar),
      (BottomNavigationBarItem.fromJson, _bottomNavigationBarItem),
      (CloseButton.fromJson, _closeButton),
      (DefaultTabController.fromJson, _defaultTabController),
      (Drawer.fromJson, _drawer),
      (DrawerHeader.fromJson, _drawerHeader),
      (NavigationBar.fromJson, _navigationBar),
      (NavigationDestination.fromJson, _navigationDestination),
      (NavigationDrawer.fromJson, _navigationDrawer),
      (NavigationDrawerDestination.fromJson, _navigationDrawerDestination),
      (Scaffold.fromJson, _scaffold),
      (Tab.fromJson, _tabSpec),
      (TabBar.fromJson, _tabBar),
      (TabBarView.fromJson, _tabBarView),
    ];
    for (final (decode, spec) in legacy) {
      test('${spec.name} keeps the contract the generator wrote', () {
        expect(_describe(specOf(decode)), _describe(spec));
      });
    }

    test('basicCatalog has the derived specs, once', () {
      for (final (decode, spec) in legacy) {
        expect(
          basicCatalog.components[spec.name],
          same(specOf(decode)),
          reason: spec.name,
        );
        expect(
          basicComponentSpecs.where((s) => s.name == spec.name),
          hasLength(1),
          reason: spec.name,
        );
      }
    });
  });

  group('encode writes what the generated classes wrote', () {
    test('Scaffold: props, events, slots and the list slot in order', () {
      expect(
        _encoded(
          Scaffold(
            key: const Key('page'),
            appBar: const AppBar(title: Text('Orders')),
            body: const Text('body'),
            floatingActionButton: const Text('fab'),
            floatingActionButtonLocation: 'centerDocked',
            floatingActionButtonAnimator: 'noAnimation',
            persistentFooterButtons: const [Text('footer')],
            persistentFooterAlignment: Alignment.center,
            persistentFooterDecoration: const BoxDecoration(
              color: .token('surface'),
            ),
            drawer: const Drawer(child: Text('drawer')),
            onDrawerChanged: Do.set(_open, const .literal(true)),
            endDrawer: const Drawer(child: Text('end')),
            onEndDrawerChanged: Do.set(_open, const .literal(false)),
            bottomNavigationBar: const Text('bar'),
            bottomSheet: const Text('sheet'),
            backgroundColor: const .token('surface'),
            resizeToAvoidBottomInset: false,
            primary: true,
            drawerDragStartBehavior: DragStartBehavior.down,
            extendBody: true,
            drawerBarrierDismissible: false,
            extendBodyBehindAppBar: true,
            drawerScrimColor: const .token('scrim'),
            drawerEdgeDragWidth: 30,
            drawerEnableOpenDragGesture: false,
            endDrawerEnableOpenDragGesture: true,
          ),
        ),
        jsonEncode({
          'type': 'scaffold',
          'id': 'page',
          'floatingActionButtonLocation': 'centerDocked',
          'floatingActionButtonAnimator': 'noAnimation',
          'persistentFooterAlignment': 'center',
          'persistentFooterDecoration': {'color': '@surface'},
          'backgroundColor': '@surface',
          'resizeToAvoidBottomInset': false,
          'primary': true,
          'drawerDragStartBehavior': 'down',
          'extendBody': true,
          'drawerBarrierDismissible': false,
          'extendBodyBehindAppBar': true,
          'drawerScrimColor': '@scrim',
          'drawerEdgeDragWidth': 30,
          'drawerEnableOpenDragGesture': false,
          'endDrawerEnableOpenDragGesture': true,
          'on': {
            'drawerChanged': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
            'endDrawerChanged': [
              {'do': 'set', 'path': 'open', 'value': false},
            ],
          },
          'slots': {
            'appBar': {
              'type': 'appBar',
              'slots': {'title': _text('Orders')},
            },
            'body': _text('body'),
            'floatingActionButton': _text('fab'),
            'drawer': {
              'type': 'drawer',
              'children': [_text('drawer')],
            },
            'endDrawer': {
              'type': 'drawer',
              'children': [_text('end')],
            },
            'bottomNavigationBar': _text('bar'),
            'bottomSheet': _text('sheet'),
            'persistentFooterButtons': [_text('footer')],
          },
        }),
      );
    });

    test('BackButton, CloseButton and BottomAppBar', () {
      expect(
        _encoded(
          BottomAppBar(
            color: const .token('primary'),
            elevation: 2,
            shape: 'circularNotchedRectangle',
            clipBehavior: Clip.antiAlias,
            notchMargin: 6,
            padding: const .all(4),
            surfaceTintColor: const .token('surface'),
            shadowColor: const .token('shadow'),
            height: 70,
            child: Row(
              children: [
                BackButton(
                  color: const .token('onPrimary'),
                  style: const ButtonStyle(iconSize: .all(30)),
                  onPressed: Do.pop(),
                ),
                const CloseButton(style: ButtonStyle(iconSize: .all(20))),
              ],
            ),
          ),
        ),
        jsonEncode({
          'type': 'bottomAppBar',
          'color': '@primary',
          'elevation': 2,
          'shape': 'circularNotchedRectangle',
          'clipBehavior': 'antiAlias',
          'notchMargin': 6,
          'padding': 4,
          'surfaceTintColor': '@surface',
          'shadowColor': '@shadow',
          'height': 70,
          'children': [
            {
              'type': 'row',
              'children': [
                {
                  'type': 'backButton',
                  'color': '@onPrimary',
                  'style': {'iconSize': 30},
                  'on': {
                    'pressed': [
                      {'do': 'pop'},
                    ],
                  },
                },
                {
                  'type': 'closeButton',
                  'style': {'iconSize': 20},
                },
              ],
            },
          ],
        }),
      );
    });

    test('BottomNavigationBar and its items, with bind', () {
      expect(
        _encoded(
          BottomNavigationBar(
            bind: _tab,
            onTap: Do.set(_open, const .literal(true)),
            currentIndex: const .literal(1),
            elevation: 3,
            fixedColor: const .token('primary'),
            backgroundColor: const .token('surface'),
            iconSize: 30,
            selectedItemColor: const .token('primary'),
            unselectedItemColor: const .token('outline'),
            selectedIconTheme: const IconThemeData(size: 32),
            unselectedIconTheme: const IconThemeData(size: 24),
            selectedFontSize: 15,
            unselectedFontSize: 11,
            selectedLabelStyle: const TextStyle(fontSize: 15),
            unselectedLabelStyle: const TextStyle(fontSize: 11),
            showSelectedLabels: true,
            showUnselectedLabels: false,
            enableFeedback: true,
            landscapeLayout: BottomNavigationBarLandscapeLayout.centered,
            useLegacyColorScheme: false,
            items: const [
              BottomNavigationBarItem(
                icon: Text('i'),
                label: 'Home',
                activeIcon: Text('a'),
                backgroundColor: .token('primary'),
                tooltip: 'Go home',
                semanticsLabel: 'Home page',
              ),
            ],
          ),
        ),
        jsonEncode({
          'type': 'bottomNavigationBar',
          'bind': 'tab',
          'currentIndex': 1,
          'elevation': 3,
          'fixedColor': '@primary',
          'backgroundColor': '@surface',
          'iconSize': 30,
          'selectedItemColor': '@primary',
          'unselectedItemColor': '@outline',
          'selectedIconTheme': {'size': 32},
          'unselectedIconTheme': {'size': 24},
          'selectedFontSize': 15,
          'unselectedFontSize': 11,
          'selectedLabelStyle': {'fontSize': 15},
          'unselectedLabelStyle': {'fontSize': 11},
          'showSelectedLabels': true,
          'showUnselectedLabels': false,
          'enableFeedback': true,
          'landscapeLayout': 'centered',
          'useLegacyColorScheme': false,
          'on': {
            'tap': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
          },
          'slots': {
            'items': [
              {
                'type': 'bottomNavigationBarItem',
                'label': 'Home',
                'backgroundColor': '@primary',
                'tooltip': 'Go home',
                'semanticsLabel': 'Home page',
                'slots': {'icon': _text('i'), 'activeIcon': _text('a')},
              },
            ],
          },
        }),
      );
    });

    test('NavigationBar and NavigationDestination, with expressions', () {
      expect(
        _encoded(
          NavigationBar(
            bind: _tab,
            animationDuration: const Duration(milliseconds: 300),
            selectedIndex: _tab,
            onDestinationSelected: Do.set(_open, const .literal(true)),
            backgroundColor: const .token('surface'),
            elevation: 1,
            shadowColor: const .token('shadow'),
            surfaceTintColor: const .token('surfaceTint'),
            indicatorColor: const .token('primary'),
            indicatorShape: const StadiumBorder(),
            height: 70,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
            overlayColor: const .byState({.pressed: Color.token('primary')}),
            labelTextStyle: const .byState({
              .selected: TextStyle(fontSize: 13),
            }),
            labelPadding: const .all(2),
            maintainBottomViewPadding: true,
            destinations: [
              NavigationDestination(
                icon: const Text('i'),
                selectedIcon: const Text('s'),
                label: 'Tab $_tab',
                tooltip: 'Tip',
                enabled: _wide,
              ),
            ],
          ),
        ),
        jsonEncode({
          'type': 'navigationBar',
          'bind': 'tab',
          'animationDuration': 300,
          'selectedIndex': {r'$': 'tab'},
          'backgroundColor': '@surface',
          'elevation': 1,
          'shadowColor': '@shadow',
          'surfaceTintColor': '@surfaceTint',
          'indicatorColor': '@primary',
          'indicatorShape': {'type': 'stadium'},
          'height': 70,
          'labelBehavior': 'alwaysHide',
          'overlayColor': {'pressed': '@primary'},
          'labelTextStyle': {
            'selected': {'fontSize': 13},
          },
          'labelPadding': 2,
          'maintainBottomViewPadding': true,
          'on': {
            'destinationSelected': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
          },
          'slots': {
            'destinations': [
              {
                'type': 'navigationDestination',
                'label': {r'$': r"'Tab ${tab}'"},
                'tooltip': 'Tip',
                'enabled': {r'$': 'wide'},
                'slots': {'icon': _text('i'), 'selectedIcon': _text('s')},
              },
            ],
          },
        }),
      );
    });

    test('NavigationDrawer, its destinations and other children', () {
      expect(
        _encoded(
          NavigationDrawer(
            bind: _tab,
            header: const Text('header'),
            footer: const Text('footer'),
            backgroundColor: const .token('surface'),
            shadowColor: const .token('shadow'),
            surfaceTintColor: const .token('surfaceTint'),
            elevation: 1,
            indicatorColor: const .token('primary'),
            indicatorShape: const StadiumBorder(),
            onDestinationSelected: Do.set(_open, const .literal(false)),
            selectedIndex: const .literal(0),
            tilePadding: const .all(4),
            children: const [
              NavigationDrawerDestination(
                backgroundColor: .token('surface'),
                icon: Text('i'),
                selectedIcon: Text('s'),
                label: Text('Inbox'),
                enabled: .literal(false),
              ),
              Text('other'),
            ],
          ),
        ),
        jsonEncode({
          'type': 'navigationDrawer',
          'bind': 'tab',
          'backgroundColor': '@surface',
          'shadowColor': '@shadow',
          'surfaceTintColor': '@surfaceTint',
          'elevation': 1,
          'indicatorColor': '@primary',
          'indicatorShape': {'type': 'stadium'},
          'selectedIndex': 0,
          'tilePadding': 4,
          'on': {
            'destinationSelected': [
              {'do': 'set', 'path': 'open', 'value': false},
            ],
          },
          'slots': {'header': _text('header'), 'footer': _text('footer')},
          'children': [
            {
              'type': 'navigationDrawerDestination',
              'backgroundColor': '@surface',
              'enabled': false,
              'slots': {
                'icon': _text('i'),
                'selectedIcon': _text('s'),
                'label': _text('Inbox'),
              },
            },
            _text('other'),
          ],
        }),
      );
    });

    test('Drawer and DrawerHeader', () {
      expect(
        _encoded(
          const Drawer(
            backgroundColor: .token('surface'),
            elevation: 4,
            shadowColor: .token('shadow'),
            surfaceTintColor: .token('surfaceTint'),
            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
            width: 250,
            semanticLabel: 'Menu',
            clipBehavior: Clip.hardEdge,
            child: DrawerHeader(
              decoration: BoxDecoration(color: .token('primary')),
              margin: .zero,
              padding: .all(12),
              duration: Duration(milliseconds: 100),
              curve: Curves.easeIn,
              child: Text('Menu'),
            ),
          ),
        ),
        jsonEncode({
          'type': 'drawer',
          'backgroundColor': '@surface',
          'elevation': 4,
          'shadowColor': '@shadow',
          'surfaceTintColor': '@surfaceTint',
          'shape': {'type': 'roundedRectangle', 'borderRadius': 12},
          'width': 250,
          'semanticLabel': 'Menu',
          'clipBehavior': 'hardEdge',
          'children': [
            {
              'type': 'drawerHeader',
              'decoration': {'color': '@primary'},
              'margin': 0,
              'padding': 12,
              'duration': 100,
              'curve': 'easeIn',
              'children': [_text('Menu')],
            },
          ],
        }),
      );
    });

    test('DefaultTabController, TabBar.secondary, Tab and TabBarView', () {
      expect(
        _encoded(
          DefaultTabController(
            key: const Key('tabs'),
            length: 2,
            initialIndex: 1,
            animationDuration: const Duration(milliseconds: 200),
            child: Column(
              children: [
                TabBar.secondary(
                  bind: _tab,
                  isScrollable: true,
                  padding: const .all(1),
                  indicatorColor: const .token('primary'),
                  automaticIndicatorColorAdjustment: false,
                  indicatorWeight: 3,
                  indicatorPadding: const .all(2),
                  indicator: const BoxDecoration(color: .token('primary')),
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor: const .token('outline'),
                  dividerHeight: 0,
                  labelColor: const .token('primary'),
                  labelStyle: const TextStyle(fontSize: 14),
                  labelPadding: const .all(3),
                  unselectedLabelColor: const .token('outline'),
                  unselectedLabelStyle: const TextStyle(fontSize: 12),
                  dragStartBehavior: DragStartBehavior.down,
                  overlayColor: const .byState({}, orElse: .token('primary')),
                  enableFeedback: false,
                  onTap: Do.set(_open, const .literal(true)),
                  onHover: Do.set(_open, const .literal(false)),
                  onFocusChange: Do.set(_open, const .literal(true)),
                  physics: 'neverScrollable',
                  splashBorderRadius: const .circular(8),
                  tabAlignment: TabAlignment.start,
                  textScaler: 1.5,
                  indicatorAnimation: TabIndicatorAnimation.elastic,
                  tabs: const [
                    Tab(
                      text: 'A',
                      icon: Text('i'),
                      iconMargin: .all(5),
                      height: 40,
                    ),
                    Tab(child: Text('B')),
                  ],
                ),
                const TabBarView(
                  physics: 'bouncing',
                  dragStartBehavior: DragStartBehavior.start,
                  viewportFraction: 0.9,
                  clipBehavior: Clip.none,
                  children: [Text('a'), Text('b')],
                ),
              ],
            ),
          ),
        ),
        jsonEncode({
          'type': 'defaultTabController',
          'id': 'tabs',
          'length': 2,
          'initialIndex': 1,
          'animationDuration': 200,
          'children': [
            {
              'type': 'column',
              'children': [
                {
                  'type': 'tabBar',
                  'variant': 'secondary',
                  'bind': 'tab',
                  'isScrollable': true,
                  'padding': 1,
                  'indicatorColor': '@primary',
                  'automaticIndicatorColorAdjustment': false,
                  'indicatorWeight': 3,
                  'indicatorPadding': 2,
                  'indicator': {'color': '@primary'},
                  'indicatorSize': 'label',
                  'dividerColor': '@outline',
                  'dividerHeight': 0,
                  'labelColor': '@primary',
                  'labelStyle': {'fontSize': 14},
                  'labelPadding': 3,
                  'unselectedLabelColor': '@outline',
                  'unselectedLabelStyle': {'fontSize': 12},
                  'dragStartBehavior': 'down',
                  'overlayColor': {'default': '@primary'},
                  'enableFeedback': false,
                  'physics': 'neverScrollable',
                  'splashBorderRadius': 8,
                  'tabAlignment': 'start',
                  'textScaler': 1.5,
                  'indicatorAnimation': 'elastic',
                  'on': {
                    'tap': [
                      {'do': 'set', 'path': 'open', 'value': true},
                    ],
                    'hover': [
                      {'do': 'set', 'path': 'open', 'value': false},
                    ],
                    'focusChange': [
                      {'do': 'set', 'path': 'open', 'value': true},
                    ],
                  },
                  'slots': {
                    'tabs': [
                      {
                        'type': 'tab',
                        'text': 'A',
                        'iconMargin': 5,
                        'height': 40,
                        'slots': {'icon': _text('i')},
                      },
                      {
                        'type': 'tab',
                        'children': [_text('B')],
                      },
                    ],
                  },
                },
                {
                  'type': 'tabBarView',
                  'physics': 'bouncing',
                  'dragStartBehavior': 'start',
                  'viewportFraction': 0.9,
                  'clipBehavior': 'none',
                  'children': [_text('a'), _text('b')],
                },
              ],
            },
          ],
        }),
      );
    });

    test('the unnamed TabBar writes no variant', () {
      expect(const TabBar(tabs: [Tab(text: 'A')]).toJson(), {
        'type': 'tabBar',
        'slots': {
          'tabs': [
            {'type': 'tab', 'text': 'A'},
          ],
        },
      });
    });
  });

  group('decode', () {
    test('Scaffold: slots, the list slot, events, enums and constants', () {
      final scaffold = rt.decodeNode(
        Scaffold.fromJson,
        _node({
          'type': 'scaffold',
          'floatingActionButtonLocation': 'endDocked',
          'drawerDragStartBehavior': 'down',
          'extendBody': {r'$': 'wide'},
          'drawerEdgeDragWidth': 30,
          'on': {
            'drawerChanged': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
          },
          'slots': {
            'appBar': {'type': 'appBar'},
            'body': _text('body'),
            'persistentFooterButtons': [_text('a'), _text('b')],
          },
        }),
      );
      expect(scaffold.floatingActionButtonLocation, 'endDocked');
      expect(scaffold.drawerDragStartBehavior, DragStartBehavior.down);
      expect(scaffold.extendBody, isNull);
      expect(scaffold.drawerEdgeDragWidth, 30);
      expect((scaffold.appBar! as rt.NodeRef).slot, 'appBar');
      expect((scaffold.body! as rt.NodeRef).slot, 'body');
      expect(scaffold.floatingActionButton, isNull);
      expect(scaffold.persistentFooterButtons, hasLength(2));
      expect((scaffold.onDrawerChanged! as rt.NodeEvent).name, 'drawerChanged');
      expect(scaffold.onEndDrawerChanged, isNull);
      expect(scaffold.primary, isNull);
    });

    test('TabBar: the variant, bind, events and every prop', () {
      final bar = rt.decodeNode(
        TabBar.fromJson,
        _node({
          'type': 'tabBar',
          'variant': 'secondary',
          'bind': 'tab',
          'indicatorSize': 'label',
          'physics': 'neverScrollable',
          'textScaler': 1.5,
          'on': {
            'hover': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
          },
          'slots': {
            'tabs': [
              {'type': 'tab', 'text': 'A'},
            ],
          },
        }),
      );
      expect(bar.variant, 'secondary');
      expect(rt.compiledBindOf(bar.bind)!.source, 'tab');
      expect(bar.indicatorSize, TabBarIndicatorSize.label);
      expect(bar.physics, 'neverScrollable');
      expect(bar.textScaler, 1.5);
      expect((bar.onHover! as rt.NodeEvent).name, 'hover');
      expect(bar.onTap, isNull);
      expect(bar.tabs, hasLength(1));
      expect(
        rt.decodeNode(TabBar.fromJson, _node({'type': 'tabBar'})).variant,
        isNull,
      );
    });

    test('DefaultTabController: required length, child and a duration', () {
      final controller = rt.decodeNode(
        DefaultTabController.fromJson,
        _node({
          'type': 'defaultTabController',
          'length': 3,
          'animationDuration': 150,
          'children': [_text('c')],
        }),
      );
      expect(controller.length, 3);
      expect(
        controller.animationDuration,
        const Duration(milliseconds: 150),
      );
      expect(controller.child, isA<rt.NodeRef>());
      final empty = rt.decodeNode(
        DefaultTabController.fromJson,
        _node({'type': 'defaultTabController'}),
      );
      expect(empty.length, 0);
      expect(empty.child, isA<NoWidget>());
    });

    test('the destinations and items read their required slots', () {
      final destination = rt.decodeNode(
        NavigationDrawerDestination.fromJson,
        _node({
          'type': 'navigationDrawerDestination',
          'enabled': false,
          'slots': {'label': _text('Inbox')},
        }),
      );
      expect(destination.icon, isA<NoWidget>());
      expect(destination.label, isA<rt.NodeRef>());
      expect(destination.enabled!.value, isFalse);
      final item = rt.decodeNode(
        BottomNavigationBarItem.fromJson,
        _node({
          'type': 'bottomNavigationBarItem',
          'label': 'Home',
          'slots': {'icon': _text('i')},
        }),
      );
      expect(item.icon, isA<rt.NodeRef>());
      expect(item.label, 'Home');
      expect(item.activeIcon, isNull);
    });
  });

  test('round trip: a screen of every component validates and decodes', () {
    final json = InlineScreen(
      id: 'test/navigation',
      state: [_tab, _open, _wide],
      build: () => DefaultTabController(
        length: 2,
        child: Scaffold(
          key: const Key('page'),
          appBar: const AppBar(
            leading: BackButton(),
            actions: [CloseButton()],
            bottom: TabBar(
              tabs: [
                Tab(text: 'A'),
                Tab(text: 'B'),
              ],
            ),
          ),
          body: const TabBarView(children: [Text('a'), Text('b')]),
          drawer: Drawer(
            child: Column(
              children: [
                const DrawerHeader(child: Text('Menu')),
                NavigationDrawer(
                  bind: _tab,
                  children: const [
                    NavigationDrawerDestination(
                      icon: Text('i'),
                      label: Text('Inbox'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            bind: _tab,
            destinations: const [
              NavigationDestination(icon: Text('h'), label: 'Home'),
              NavigationDestination(icon: Text('p'), label: 'Profile'),
            ],
          ),
          bottomSheet: BottomAppBar(
            child: BottomNavigationBar(
              currentIndex: _tab,
              items: const [
                BottomNavigationBarItem(icon: Text('h'), label: 'Home'),
                BottomNavigationBarItem(icon: Text('p'), label: 'Profile'),
              ],
            ),
          ),
          onDrawerChanged: Do.set(_open, const .literal(true)),
        ),
      ),
    ).toJson();
    final document = TramaDocument.parse(
      jsonDecode(jsonEncode(json)) as Object,
    );
    expect(tramaValidate(document, basicCatalog), isEmpty);
    final root = json['root']! as Map<String, Object?>;
    final controller = rt.decodeNode(
      DefaultTabController.fromJson,
      _node(root),
    );
    expect(controller.length, 2);
    final scaffoldJson = (root['children']! as List).single as Map;
    final scaffold = rt.decodeNode(
      Scaffold.fromJson,
      _node(scaffoldJson.cast<String, Object?>()),
    );
    expect(scaffold.primary, isNull);
    expect((scaffold.onDrawerChanged! as rt.NodeEvent).name, 'drawerChanged');
    for (final slot in ['appBar', 'body', 'drawer', 'bottomNavigationBar']) {
      expect(
        (scaffoldJson['slots']! as Map).containsKey(slot),
        isTrue,
        reason: slot,
      );
    }
  });
}
