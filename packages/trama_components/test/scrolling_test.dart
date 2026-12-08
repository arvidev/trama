import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

Map<String, Object?> _item(String prefix) => {
  'type': 'sizedBox',
  'for': 'items',
  'height': 100,
  'children': [
    {'type': 'text', 'data': expr("'$prefix ' + item")},
  ],
};

void main() {
  testWidgets('gridView: count, extent and gridDelegate, lazy', (
    tester,
  ) async {
    await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'sizedBox',
            'height': 200,
            'children': [
              {
                'type': 'gridView',
                'variant': 'count',
                'crossAxisCount': 3,
                'mainAxisSpacing': 4,
                'crossAxisSpacing': 2,
                'childAspectRatio': 2,
                'physics': 'neverScrollable',
                'addAutomaticKeepAlives': false,
                'children': [_item('count')],
              },
            ],
          },
          {
            'type': 'sizedBox',
            'height': 100,
            'children': [
              {
                'type': 'gridView',
                'variant': 'extent',
                'maxCrossAxisExtent': 150,
                'mainAxisExtent': 50,
                'children': [_item('extent')],
              },
            ],
          },
          {
            'type': 'sizedBox',
            'height': 100,
            'children': [
              {
                'type': 'gridView',
                'gridDelegate': {'crossAxisCount': 2},
                'scrollDirection': 'horizontal',
                'children': [_item('delegate')],
              },
            ],
          },
        ],
      },
      state: {
        'items': [for (var i = 0; i < 60; i++) '$i'],
      },
    );
    final grids = all<GridView>(tester);
    final count =
        grids[0].gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(count.crossAxisCount, 3);
    expect(count.mainAxisSpacing, 4);
    expect(count.crossAxisSpacing, 2);
    expect(count.childAspectRatio, 2);
    expect(grids[0].physics, isA<NeverScrollableScrollPhysics>());
    final extent =
        grids[1].gridDelegate as SliverGridDelegateWithMaxCrossAxisExtent;
    expect(extent.maxCrossAxisExtent, 150);
    expect(extent.mainAxisExtent, 50);
    expect(
      (grids[2].gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      2,
    );
    expect(grids[2].scrollDirection, Axis.horizontal);
    expect(find.text('count 0'), findsOneWidget);
    expect(find.text('count 59'), findsNothing);
  });

  testWidgets('listView: physics, prototypeItem and cache', (tester) async {
    await plain(
      tester,
      {
        'type': 'listView',
        'physics': 'bouncing',
        'scrollCacheExtent': {'viewport': 0.5},
        'hitTestBehavior': 'translucent',
        'slots': {
          'prototypeItem': {'type': 'sizedBox', 'height': 40},
        },
        'children': [
          {
            'type': 'text',
            'for': 'items',
            'data': expr('item'),
          },
        ],
      },
      state: {
        'items': ['a', 'b'],
      },
    );
    final list = one<ListView>(tester);
    expect(list.physics, isA<BouncingScrollPhysics>());
    expect(list.scrollCacheExtent, const ScrollCacheExtent.viewport(0.5));
    expect(list.hitTestBehavior, HitTestBehavior.translucent);
    expect(tester.getSize(find.text('a')).height, lessThanOrEqualTo(40));
    expect(
      tester.getTopLeft(find.text('b')).dy -
          tester.getTopLeft(find.text('a')).dy,
      40,
    );
  });

  testWidgets('pageView: bind, pageChanged and the page methods', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'pageView',
        'id': 'pages',
        'bind': 'page',
        'padEnds': false,
        'on': {
          'pageChanged': [set('changed', expr('event'))],
        },
        'children': [
          {
            'type': 'text',
            'for': 'items',
            'data': expr("'page ' + item"),
          },
        ],
      },
      state: {
        'page': 1,
        'changed': null,
        'items': ['0', '1', '2', '3'],
      },
      actions: {
        'next': {
          'do': 'nextPage',
          'target': 'pages',
          'duration': 100,
          'curve': 'linear',
        },
        'jump': {'do': 'jumpToPage', 'target': 'pages', 'page': 0},
        'animate': {
          'do': 'animateToPage',
          'target': 'pages',
          'page': 3,
          'duration': 100,
          'curve': 'easeOut',
        },
        'back': {
          'do': 'previousPage',
          'target': 'pages',
          'duration': 100,
          'curve': 'linear',
        },
      },
    );
    expect(find.text('page 1'), findsOneWidget);
    expect(one<PageView>(tester).padEnds, isFalse);

    final next = screen.controller.run('next');
    await tester.pumpAndSettle();
    await next;
    expect(find.text('page 2'), findsOneWidget);
    expect(screen.read('page'), 2);
    expect(screen.read('changed'), 2);

    await screen.controller.run('jump');
    await tester.pumpAndSettle();
    expect(screen.read('page'), 0);

    final animate = screen.controller.run('animate');
    await tester.pumpAndSettle();
    await animate;
    expect(screen.read('page'), 3);

    final back = screen.controller.run('back');
    await tester.pumpAndSettle();
    await back;
    expect(screen.read('page'), 2);

    screen.controller.write('page', 1);
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);

    await tester.drag(find.text('page 1'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(screen.read('page'), 2);
    expect(screen.errors, isEmpty);
  });

  testWidgets('customScrollView with slivers, separator and center', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'customScrollView',
        'id': 'feed',
        'physics': 'clamping',
        'center': 'body',
        'anchor': 0,
        'children': [
          {
            'type': 'sliverToBoxAdapter',
            'children': [label('before')],
          },
          {
            'type': 'sliverPadding',
            'id': 'body',
            'padding': [8, 0],
            'children': [
              {
                'type': 'sliverList',
                'slots': {
                  'separator': {
                    'type': 'text',
                    'data': expr("'sep ' + index"),
                  },
                },
                'children': [_item('row')],
              },
            ],
          },
          {
            'type': 'sliverGrid',
            'variant': 'count',
            'crossAxisCount': 2,
            'children': [_item('cell')],
          },
        ],
      },
      state: {
        'items': ['a', 'b', 'c'],
      },
      actions: {
        'down': {'do': 'jumpTo', 'target': 'feed', 'value': 250},
      },
    );
    final view = one<CustomScrollView>(tester);
    expect(view.center, const ValueKey<String>('body'));
    expect(view.physics, isA<ClampingScrollPhysics>());
    expect(
      one<SliverPadding>(tester).padding,
      const EdgeInsets.symmetric(
        horizontal: 8,
      ),
    );
    expect(find.text('row a'), findsOneWidget);
    expect(find.text('sep 0'), findsOneWidget);
    expect(find.text('sep 2'), findsNothing);
    await screen.controller.run('down');
    await tester.pump();
    expect(find.text('cell a'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sliverList list and sliverGrid with gridDelegate', (
    tester,
  ) async {
    await plain(
      tester,
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverList',
            'variant': 'list',
            'addSemanticIndexes': false,
            'children': [_item('list')],
          },
          {
            'type': 'sliverGrid',
            'gridDelegate': {'maxCrossAxisExtent': 400},
            'children': [_item('grid')],
          },
        ],
      },
      state: {
        'items': ['a'],
      },
    );
    expect(find.text('list a'), findsOneWidget);
    expect(find.text('grid a'), findsOneWidget);
    expect(
      (one<SliverGrid>(tester).gridDelegate
              as SliverGridDelegateWithMaxCrossAxisExtent)
          .maxCrossAxisExtent,
      400,
    );
  });

  testWidgets('dismissible: confirmDismiss answers and dismissed removes', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'dismissible',
            'for': {'each': 'items', 'key': 'item'},
            'direction': 'endToStart',
            'movementDuration': 50,
            'resizeDuration': 50,
            'dismissThresholds': {'endToStart': 0.2},
            'slots': {'background': label('bg')},
            'on': {
              'confirmDismiss': [
                set('asked', expr('event')),
                {'do': 'return', 'value': expr("item != 'keep'")},
              ],
              'dismissed': [
                set(
                  'items',
                  expr('filter(items, (i) => i != item)'),
                ),
              ],
            },
            'children': [
              {
                'type': 'sizedBox',
                'width': 300,
                'height': 50,
                'children': [
                  {'type': 'text', 'data': expr('item')},
                ],
              },
            ],
          },
        ],
      },
      state: {
        'asked': null,
        'items': ['keep', 'drop'],
      },
    );
    final dismissible = all<Dismissible>(tester).first;
    expect(dismissible.direction, DismissDirection.endToStart);
    expect(dismissible.dismissThresholds, {DismissDirection.endToStart: 0.2});
    expect(dismissible.movementDuration, const Duration(milliseconds: 50));

    await tester.drag(find.text('keep'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(screen.read('asked'), 'endToStart');
    expect(find.text('keep'), findsOneWidget);

    await tester.drag(find.text('drop'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(screen.read('items'), ['keep']);
    expect(find.text('drop'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(screen.errors, isEmpty);
  });

  testWidgets('customScrollView: endReached without a feed when the end of the '
      'scroll is near', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'customScrollView',
        'on': {
          'endReached': [set('vezes', expr('vezes + 1'))],
        },
        'children': [
          {
            'type': 'sliverList',
            'children': [_item('row')],
          },
        ],
      },
      state: {
        'vezes': 0,
        'items': [for (var i = 0; i < 10; i++) '$i'],
      },
    );
    await tester.pump();
    expect(screen.read('vezes'), 0);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pump();
    await tester.pump();
    expect(screen.read('vezes'), 1);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -100));
    await tester.pump();
    expect(screen.read('vezes'), 1);
  });
}
