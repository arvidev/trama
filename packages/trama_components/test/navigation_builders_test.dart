// Group (g) of the component split: bars and navigation. What the builders
// of the group do on their own: they rebuild only when a value they watch
// changes, read their items as data with a scope of their own, keep the
// destinations of a drawer in step with `for` and `if`, fire their events
// with the payload of Flutter and fall back to the defaults of Flutter.

import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/material.dart';
import 'package:trama_components/src/components/navigation.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/material_harness.dart' show emit, expr, label, one;

/// How many times each counted builder ran.
final _builds = <String, int>{};

/// A builder of the group that counts its builds under [name].
final class _Counted<N extends t.TramaWidget> extends TramaBuilder<N> {
  const _Counted(this.name, this.inner);

  final String name;
  final TramaBuilder<N> inner;

  @override
  Widget build(BuildContext context, N node, TramaBuildScope s) {
    _builds[name] = (_builds[name] ?? 0) + 1;
    return inner.build(context, node, s);
  }
}

/// A screen of `materialComponents`, with the builders of `scaffold` and
/// `navigationBar` counted, in a `MaterialApp`.
final class _Screen {
  _Screen(Map<String, Object?> root, {Map<String, Object?> state = const {}}) {
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': state,
      'root': root,
    });
    final registry =
        (TramaWidgets()
              ..use(materialComponents)
              ..node(
                t.Scaffold.fromJson,
                const _Counted('scaffold', ScaffoldBuilder()),
                override: true,
              )
              ..node(
                t.NavigationBar.fromJson,
                const _Counted('navigationBar', NavigationBarBuilder()),
                override: true,
              ))
            .freeze();
    issues = [
      for (final issue in tramaValidate(document, registry.catalog))
        if (issue.severity == Severity.error) issue,
    ];
    controller = TramaController(
      document: document,
      registry: registry,
      onError: errors.add,
      onEvent: events.add,
    );
  }

  late final TramaController controller;
  late final List<TramaIssue> issues;
  final errors = <TramaError>[];
  final events = <TramaEvent>[];

  List<Object?> data(String name) => [
    for (final event in events)
      if (event.name == name) event.data,
  ];
}

Future<_Screen> _show(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  bool scaffold = true,
}) async {
  _builds.clear();
  final screen = _Screen(root, state: state);
  expect(screen.issues, isEmpty, reason: '${screen.issues}');
  addTearDown(screen.controller.dispose);
  final Widget view = TramaView(controller: screen.controller);
  await tester.pumpWidget(
    MaterialApp(home: scaffold ? Scaffold(body: view) : view),
  );
  return screen;
}

Map<String, Object?> _icon(IconData icon) => {
  'type': 'icon',
  'icon': {
    'codePoint': icon.codePoint,
    'fontFamily': icon.fontFamily,
    if (icon.matchTextDirection) 'matchTextDirection': true,
  },
};

Map<String, Object?> _destination(String text) => {
  'type': 'navigationDestination',
  'label': text,
  'slots': {'icon': _icon(Icons.home)},
};

void main() {
  testWidgets('navigationBar rebuilds only when a value it watches changes', (
    tester,
  ) async {
    final s = await _show(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'navigationBar',
            'height': 70,
            'selectedIndex': expr('selected'),
            'slots': {
              'destinations': [_destination('A'), _destination('B')],
            },
          },
          {'type': 'text', 'data': expr('other')},
        ],
      },
      state: {'selected': 0, 'other': 'x'},
    );
    expect(_builds['navigationBar'], 1);
    expect(one<NavigationBar>(tester).height, 70);

    s.controller.write('other', 'y');
    await tester.pump();
    expect(find.text('y'), findsOneWidget);
    expect(_builds['navigationBar'], 1);

    s.controller.write('selected', 1);
    await tester.pump();
    expect(_builds['navigationBar'], 2);
    expect(one<NavigationBar>(tester).selectedIndex, 1);
    expect(s.errors, isEmpty);
  });

  testWidgets('scaffold does not rebuild when only a slot changes', (
    tester,
  ) async {
    final s = await _show(
      tester,
      {
        'type': 'scaffold',
        'backgroundColor': expr('background'),
        'slots': {
          'body': {'type': 'text', 'data': expr('body')},
        },
      },
      state: {'background': '#FFFFFF', 'body': 'first'},
      scaffold: false,
    );
    expect(_builds['scaffold'], 1);
    s.controller.write('body', 'second');
    await tester.pump();
    expect(find.text('second'), findsOneWidget);
    expect(_builds['scaffold'], 1);
    s.controller.write('background', '#000000');
    await tester.pump();
    expect(_builds['scaffold'], 2);
    expect(one<Scaffold>(tester).backgroundColor, const Color(0xFF000000));
  });

  testWidgets('bottomNavigationBar reads items of a for, each in its scope', (
    tester,
  ) async {
    final s = await _show(
      tester,
      {
        'type': 'bottomNavigationBar',
        'currentIndex': expr('selected'),
        'slots': {
          'items': [
            {
              'type': 'bottomNavigationBarItem',
              'for': {'each': 'tabs', 'as': 'item'},
              'label': expr('item'),
              'tooltip': expr(r"'Go to ${item}'"),
              'slots': {'icon': _icon(Icons.home)},
            },
          ],
        },
      },
      state: {
        'selected': 5,
        'tabs': ['One', 'Two', 'Three'],
      },
    );
    var bar = one<BottomNavigationBar>(tester);
    expect(bar.items.map((item) => item.label), ['One', 'Two', 'Three']);
    expect(bar.items.last.tooltip, 'Go to Three');
    expect(bar.currentIndex, 2);

    s.controller.write('tabs', ['One', 'Two']);
    await tester.pump();
    bar = one<BottomNavigationBar>(tester);
    expect(bar.items.map((item) => item.label), ['One', 'Two']);
    expect(bar.currentIndex, 1);
    expect(s.errors, isEmpty);
  });

  testWidgets('a bottomNavigationBarItem drawn on its own shows its icon', (
    tester,
  ) async {
    await _show(tester, {
      'type': 'bottomNavigationBarItem',
      'label': 'Home',
      'slots': {'icon': label('icon')},
    });
    expect(find.text('icon'), findsOneWidget);
  });

  testWidgets('navigationDrawer counts the destinations an if shows', (
    tester,
  ) async {
    final s = await _show(
      tester,
      {
        'type': 'navigationDrawer',
        'bind': 'section',
        'on': {
          'destinationSelected': [emit('selected', expr('event'))],
        },
        'children': [
          {
            'type': 'navigationDrawerDestination',
            'slots': {'icon': _icon(Icons.inbox), 'label': label('Inbox')},
          },
          {'type': 'divider'},
          {
            'type': 'navigationDrawerDestination',
            'if': 'more',
            'slots': {'icon': _icon(Icons.send), 'label': label('Sent')},
          },
          {
            'type': 'navigationDrawerDestination',
            'slots': {'icon': _icon(Icons.delete), 'label': label('Trash')},
          },
        ],
      },
      state: {'section': 0, 'more': false},
    );
    expect(
      one<NavigationDrawer>(
        tester,
      ).children.whereType<NavigationDrawerDestination>(),
      hasLength(2),
    );
    await tester.tap(find.text('Trash'));
    await tester.pumpAndSettle();
    expect(s.controller.read('section'), 1);

    s.controller.write('more', true);
    await tester.pumpAndSettle();
    final drawer = one<NavigationDrawer>(tester);
    expect(
      drawer.children.whereType<NavigationDrawerDestination>(),
      hasLength(3),
    );
    expect(drawer.children[1], isNot(isA<NavigationDrawerDestination>()));
    await tester.tap(find.text('Trash'));
    await tester.pumpAndSettle();
    expect(s.controller.read('section'), 2);
    expect(s.data('selected'), [1, 2]);
  });

  testWidgets('tabBar fires hover and focusChange with the value and index', (
    tester,
  ) async {
    final s = await _show(tester, {
      'type': 'defaultTabController',
      'length': 2,
      'children': [
        {
          'type': 'tabBar',
          'on': {
            'hover': [emit('hover', expr('event'))],
            'focusChange': [emit('focus', expr('event'))],
          },
          'slots': {
            'tabs': [
              {'type': 'tab', 'text': 'A'},
              {'type': 'tab', 'text': 'B'},
            ],
          },
        },
      ],
    });
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(400, 500));
    await mouse.moveTo(tester.getCenter(find.text('B')));
    await tester.pumpAndSettle();
    expect(s.data('hover'), [
      {'value': true, 'index': 1},
    ]);

    Focus.of(tester.element(find.text('A'))).requestFocus();
    await tester.pumpAndSettle();
    expect(s.data('focus'), [
      {'value': true, 'index': 0},
    ]);
  });

  testWidgets('without props the builders keep the defaults of Flutter', (
    tester,
  ) async {
    await _show(
      tester,
      {
        'type': 'scaffold',
        'slots': {
          'drawer': {
            'type': 'drawer',
            'children': [
              {
                'type': 'drawerHeader',
                'children': [label('Menu')],
              },
            ],
          },
          'body': {
            'type': 'defaultTabController',
            'length': 0,
            'children': [label('no tabs')],
          },
          'bottomNavigationBar': {
            'type': 'bottomAppBar',
            'children': [label('bottom')],
          },
        },
      },
      scaffold: false,
    );
    final scaffold = one<Scaffold>(tester);
    expect(scaffold.primary, isTrue);
    expect(scaffold.persistentFooterAlignment, AlignmentDirectional.centerEnd);
    expect(scaffold.drawerDragStartBehavior, DragStartBehavior.start);
    expect(scaffold.floatingActionButtonLocation, isNull);
    expect(scaffold.appBar, isNull);
    final bar = one<BottomAppBar>(tester);
    expect(bar.notchMargin, 4);
    expect(bar.clipBehavior, Clip.none);
    expect(bar.shape, isNull);
    expect(find.text('no tabs'), findsOneWidget);

    final state = tester.state<ScaffoldState>(find.byType(Scaffold).last);
    state.openDrawer();
    await tester.pumpAndSettle();
    final header = one<DrawerHeader>(tester);
    expect(header.margin, const EdgeInsets.only(bottom: 8));
    expect(header.padding, const EdgeInsets.fromLTRB(16, 16, 16, 8));
    expect(header.duration, const Duration(milliseconds: 250));
    expect(header.curve, Curves.fastOutSlowIn);
  });
}
