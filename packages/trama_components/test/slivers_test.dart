// The builders of group (c), scrolling and slivers, as classes: the new
// slivers, the events the old tests did not reach and the rebuilds the
// build scope tracks.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SliverAppBar;
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/src/components/scrolling.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/harness.dart';
import 'support/material_harness.dart' show show;

Map<String, Object?> _row(String prefix) => {
  'type': 'text',
  'for': 'items',
  'data': expr("'$prefix ' + item"),
};

/// The builds of the counted nodes, by node id.
final _builds = <String, int>{};

/// The builder of `sliverVisibility`, counting its builds.
final class _CountedVisibility extends TramaBuilder<t.SliverVisibility> {
  const _CountedVisibility();

  @override
  Widget build(
    BuildContext context,
    t.SliverVisibility node,
    TramaBuildScope s,
  ) {
    _builds[s.id] = (_builds[s.id] ?? 0) + 1;
    return const SliverVisibilityBuilder().build(context, node, s);
  }
}

/// The builder of `sliverFixedExtentList`, counting its builds.
final class _CountedFixedList extends TramaBuilder<t.SliverFixedExtentList> {
  const _CountedFixedList();

  @override
  Widget build(
    BuildContext context,
    t.SliverFixedExtentList node,
    TramaBuildScope s,
  ) {
    _builds[s.id] = (_builds[s.id] ?? 0) + 1;
    return const SliverFixedExtentListBuilder().build(context, node, s);
  }
}

/// The only widget of type [T], on screen or not.
T _built<T extends Widget>(WidgetTester tester) =>
    tester.widget<T>(find.byType(T, skipOffstage: false));

void main() {
  testWidgets('the new slivers: group, pinned header, fixed extent, safe '
      'area, visibility and fill remaining', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverMainAxisGroup',
            'children': [
              {
                'type': 'pinnedHeaderSliver',
                'children': [label('header')],
              },
              {
                'type': 'sliverFixedExtentList',
                'itemExtent': 40,
                'children': [_row('row')],
              },
            ],
          },
          {
            'type': 'sliverSafeArea',
            'top': false,
            'minimum': 4,
            'children': [
              {
                'type': 'sliverVisibility',
                'visible': expr('shown'),
                'slots': {
                  'replacementSliver': {
                    'type': 'sliverToBoxAdapter',
                    'children': [label('hidden')],
                  },
                },
                'children': [
                  {
                    'type': 'sliverToBoxAdapter',
                    'children': [label('shown')],
                  },
                ],
              },
            ],
          },
          {
            'type': 'sliverFillRemaining',
            'hasScrollBody': false,
            'children': [label('rest')],
          },
        ],
      },
      state: {
        'shown': true,
        'items': [for (var i = 0; i < 40; i++) '$i'],
      },
    );
    expect(one<SliverMainAxisGroup>(tester).children, hasLength(2));
    expect(find.byType(PinnedHeaderSliver), findsOneWidget);
    expect(find.text('header'), findsOneWidget);
    expect(one<SliverFixedExtentList>(tester).itemExtent, 40);
    expect(find.text('row 0'), findsOneWidget);
    expect(find.text('row 39'), findsNothing);
    expect(tester.getSize(find.text('row 0')).height, 40);
    final safe = _built<SliverSafeArea>(tester);
    expect(safe.top, isFalse);
    expect(safe.left, isTrue);
    expect(safe.minimum, const EdgeInsets.all(4));
    expect(_built<SliverVisibility>(tester).visible, isTrue);
    expect(_built<SliverVisibility>(tester).maintainState, isFalse);
    final fill = _built<SliverFillRemaining>(tester);
    expect(fill.hasScrollBody, isFalse);
    expect(fill.fillOverscroll, isFalse);

    screen.controller.write('shown', false);
    await tester.pump();
    expect(
      _built<SliverVisibility>(tester).visible,
      isFalse,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('hidden'), findsOneWidget);
    expect(find.text('shown'), findsNothing);
    expect(find.text('rest'), findsOneWidget);
    // The header stays pinned while the end of its group is on screen.
    expect(find.text('row 0'), findsNothing);
    expect(find.text('header'), findsOneWidget);
    expect(screen.errors, isEmpty);
  });

  testWidgets('sliverVisibility maintain keeps the sliver while hidden', (
    tester,
  ) async {
    await plain(
      tester,
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverVisibility',
            'variant': 'maintain',
            'visible': false,
            'children': [
              {
                'type': 'sliverToBoxAdapter',
                'children': [label('kept')],
              },
            ],
          },
        ],
      },
    );
    final visibility = _built<SliverVisibility>(tester);
    expect(visibility.visible, isFalse);
    expect(visibility.maintainState, isTrue);
    expect(visibility.maintainSize, isTrue);
    expect(find.text('kept', skipOffstage: false), findsOneWidget);
  });

  testWidgets('sliverFixedExtentList: list variant and endReached near the '
      'end', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverFixedExtentList',
            'variant': 'list',
            'itemExtent': 50,
            'endReachedThreshold': 2,
            'addAutomaticKeepAlives': false,
            'on': {
              'endReached': [set('reached', expr('reached + 1'))],
            },
            'children': [_row('item')],
          },
        ],
      },
      state: {
        'reached': 0,
        'items': [for (var i = 0; i < 30; i++) '$i'],
      },
    );
    final list = one<SliverFixedExtentList>(tester);
    final delegate = list.delegate as SliverChildBuilderDelegate;
    expect(delegate.addAutomaticKeepAlives, isFalse);
    expect(delegate.childCount, 30);
    expect(screen.read('reached'), 0);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(find.text('item 29'), findsOneWidget);
    expect(screen.read('reached'), 1);
  });

  testWidgets('a sliver rebuilds only when a value it watches changes', (
    tester,
  ) async {
    _builds.clear();
    final screen = await plain(
      tester,
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverVisibility',
            'id': 'visibility',
            'visible': expr('shown'),
            'children': [
              {
                'type': 'sliverToBoxAdapter',
                'children': [
                  {'type': 'text', 'data': expr("'n = ' + other")},
                ],
              },
            ],
          },
          {
            'type': 'sliverFixedExtentList',
            'id': 'list',
            'itemExtent': 30,
            'children': [label('a')],
          },
        ],
      },
      state: {'shown': true, 'other': 0},
      setup: (registry) => registry
        ..node(
          t.SliverVisibility.fromJson,
          const _CountedVisibility(),
          override: true,
        )
        ..node(
          t.SliverFixedExtentList.fromJson,
          const _CountedFixedList(),
          override: true,
        ),
    );
    expect(_builds, {'visibility': 1, 'list': 1});

    screen.controller.write('other', 1);
    await tester.pump();
    expect(find.text('n = 1'), findsOneWidget);
    expect(_builds, {'visibility': 1, 'list': 1});

    screen.controller.write('shown', false);
    await tester.pump();
    expect(
      _built<SliverVisibility>(tester).visible,
      isFalse,
    );
    expect(_builds, {'visibility': 2, 'list': 1});
  });

  testWidgets('dismissible: update reports the drag and resize fires', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'dismissible',
            'id': 'item',
            'resizeDuration': 50,
            'movementDuration': 50,
            'on': {
              'update': [set('direction', expr('event.direction'))],
              'resize': [set('resized', true)],
              'dismissed': [set('gone', true)],
            },
            'children': [
              {
                'type': 'sizedBox',
                'width': 300,
                'height': 50,
                'children': [
                  {
                    'type': 'visibility',
                    'visible': expr('!gone'),
                    'children': [label('drag me')],
                  },
                ],
              },
            ],
          },
        ],
      },
      state: {'direction': null, 'resized': false, 'gone': false},
    );
    expect(one<Dismissible>(tester).key, const ValueKey<String>('item'));
    expect(one<Dismissible>(tester).direction, DismissDirection.horizontal);
    await tester.drag(find.text('drag me'), const Offset(500, 0));
    await tester.pump();
    expect(screen.read('direction'), 'startToEnd');
    await tester.pumpAndSettle();
    expect(screen.read('resized'), isTrue);
    expect(screen.read('gone'), isTrue);
    expect(screen.errors, isEmpty);
  });

  testWidgets('sliverAppBar: stretchTrigger runs its steps; no handler, no '
      'callback', (tester) async {
    final screen = await show(
      tester,
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverAppBar',
            'id': 'with',
            'stretch': true,
            'on': {
              'stretchTrigger': [set('stretched', true)],
            },
            'slots': {'title': label('With')},
          },
          {
            'type': 'sliverAppBar',
            'id': 'without',
            'primary': false,
            'slots': {'title': label('Without')},
          },
        ],
      },
      state: {'stretched': false},
      scaffold: false,
    );
    final bars = tester
        .widgetList<SliverAppBar>(find.byType(SliverAppBar))
        .toList();
    expect(bars, hasLength(2));
    expect(bars.first.stretch, isTrue);
    expect(bars.first.onStretchTrigger, isNotNull);
    expect(bars.last.onStretchTrigger, isNull);
    expect(bars.last.primary, isFalse);
    await tester.runAsync(() => bars.first.onStretchTrigger!());
    await tester.pump();
    expect(screen.read('stretched'), isTrue);
  });
}
