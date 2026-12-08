import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_components/widgets.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import 'support/harness.dart';

/// The page action of the tests: each call waits for the test to answer.
final class _Pages {
  final List<Object?> cursors = [];
  final List<Completer<Object?>> pending = [];

  Future<Object?> next(Object? cursor) {
    cursors.add(cursor);
    final completer = Completer<Object?>();
    pending.add(completer);
    return completer.future;
  }

  Future<void> answer(WidgetTester tester, Object? page) async {
    pending.removeAt(0).complete(page);
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
  }

  Future<void> fail(WidgetTester tester, String message) async {
    pending.removeAt(0).completeError(ActionException(message));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
  }
}

Map<String, Object?> _page(int from, int to, Object? next) => {
  'items': [
    for (var i = from; i < to; i++) {'id': i, 'name': 'order $i'},
  ],
  'next': next,
};

Map<String, Object?> _item(String type) => {
  'type': type,
  'for': {'each': 'orders.items', 'as': 'order', 'key': 'order.id'},
  'data': expr('order.name'),
};

final class _Screen {
  _Screen(Map<String, Object?> root, {bool material = true, int pageSize = 2}) {
    final document = TramaDocument.parse({
      'sdui': 1,
      'feeds': {
        'orders': {
          'load': 'loadOrders',
          'by': 'cursor',
          'pageSize': pageSize,
          'key': 'item.id',
        },
      },
      'actions': {
        'loadOrders': [
          {'do': 'test.page', 'cursor': expr('cursor'), 'as': 'r'},
          {'do': 'return', 'value': expr('r')},
        ],
      },
      'root': root,
    });
    final registry =
        (TramaWidgets()
              ..use(material ? materialComponents : widgetComponents)
              ..handler(_Page.fromJson, _PageHandler(pages)))
            .freeze();
    issues = [
      for (final issue in tramaValidate(document, registry.catalog))
        if (issue.severity == Severity.error) issue,
    ];
    controller = TramaController(
      document: document,
      registry: registry,
      onError: errors.add,
    );
  }

  final pages = _Pages();
  final errors = <TramaError>[];
  late final List<TramaIssue> issues;
  late final TramaController controller;

  Future<void> pump(WidgetTester tester, {bool material = true}) async {
    expect(issues, isEmpty, reason: '$issues');
    addTearDown(controller.dispose);
    final view = TramaView(controller: controller);
    await tester.pumpWidget(
      material
          ? MaterialApp(home: Scaffold(body: view))
          : WidgetsApp(
              color: const Color(0xFF000000),
              pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
                settings: settings,
                pageBuilder: (context, _, _) => builder(context),
              ),
              home: view,
            ),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('listView with Material: indicator, items, footer error and '
      'Try again', (tester) async {
    final s = _Screen({
      'type': 'listView',
      'feed': 'orders',
      'children': [_item('text')],
    });
    await s.pump(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(s.pages.cursors, [null]);

    await s.pages.answer(tester, _page(0, 2, 'c2'));
    expect(find.text('order 0'), findsOneWidget);
    expect(s.pages.cursors, [null, 'c2']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await s.pages.fail(tester, 'server down');
    expect(find.text('server down'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(s.pages.cursors, hasLength(2));

    await tester.tap(find.widgetWithText(TextButton, 'Try again'));
    await tester.pump();
    expect(s.pages.cursors, [null, 'c2', 'c2']);
    await s.pages.answer(tester, _page(2, 3, null));
    expect(find.text('order 2'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(s.errors, isEmpty);
  });

  testWidgets(
    'refreshIndicator with refresh holds the indicator until the page '
    'arrives and swaps the items',
    (tester) async {
      final s = _Screen({
        'type': 'refreshIndicator',
        'on': {
          'refresh': [
            {'do': 'refresh', 'feed': 'orders'},
          ],
        },
        'children': [
          {
            'type': 'listView',
            'feed': 'orders',
            'physics': 'alwaysScrollable',
            'children': [_item('text')],
          },
        ],
      }, pageSize: 10);
      await s.pump(tester);
      await s.pages.answer(tester, _page(0, 2, null));
      expect(find.text('order 1'), findsOneWidget);

      await tester.fling(find.text('order 0'), const Offset(0, 300), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(s.pages.cursors, [null, null]);
      expect(s.controller.read('orders.status'), 'refreshing');
      expect(find.text('order 0'), findsOneWidget);
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);

      await s.pages.answer(tester, _page(7, 8, null));
      await tester.pumpAndSettle();
      expect(find.text('order 7'), findsOneWidget);
      expect(find.text('order 0'), findsNothing);
      expect(find.byType(RefreshProgressIndicator), findsNothing);
    },
  );

  testWidgets('gridView, pageView and sliverList follow the feed', (
    tester,
  ) async {
    for (final root in <Map<String, Object?>>[
      {
        'type': 'gridView',
        'variant': 'count',
        'crossAxisCount': 2,
        'feed': 'orders',
        'children': [_item('text')],
      },
      {
        'type': 'pageView',
        'feed': 'orders',
        'children': [_item('text')],
      },
      {
        'type': 'customScrollView',
        'children': [
          {
            'type': 'sliverList',
            'feed': 'orders',
            'slots': {
              'end': {'type': 'text', 'data': 'no more'},
            },
            'children': [_item('text')],
          },
        ],
      },
    ]) {
      final s = _Screen(root);
      await s.pump(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await s.pages.answer(tester, _page(0, 1, null));
      expect(find.text('order 0'), findsOneWidget, reason: '${root['type']}');
      expect(find.byType(CircularProgressIndicator), findsNothing);
      if (root['type'] == 'customScrollView') {
        expect(find.text('no more'), findsOneWidget);
      }
    }
  });

  testWidgets('without Material, the placeholder is the one of coreWidgets', (
    tester,
  ) async {
    final s = _Screen({
      'type': 'listView',
      'feed': 'orders',
      'children': [_item('text')],
    }, material: false);
    await s.pump(tester, material: false);
    expect(find.text('Loading'), findsOneWidget);
    await s.pages.fail(tester, 'offline');
    expect(find.text('offline'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(s.pages.cursors, [null, null]);
  });

  testWidgets(
    'customScrollView with feed: states in a sliver of their own and the '
    'next page near the end of the scroll',
    (tester) async {
      final s = _Screen({
        'type': 'customScrollView',
        'feed': 'orders',
        'slots': {
          'end': {'type': 'text', 'data': 'no more'},
        },
        'children': [
          {
            'type': 'sliverToBoxAdapter',
            'children': [
              {'type': 'text', 'data': 'header'},
            ],
          },
          {
            'type': 'sliverList',
            'children': [_item('text')],
          },
        ],
      });
      await s.pump(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('header'), findsNothing);
      expect(s.pages.cursors, [null]);

      // The first page is short: the end of the scroll is in sight, so the
      // next page loads by itself, with the placeholder after the slivers.
      await s.pages.answer(tester, _page(0, 2, 'c2'));
      expect(find.text('header'), findsOneWidget);
      expect(find.text('order 1'), findsOneWidget);
      expect(s.pages.cursors, [null, 'c2']);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await s.pages.answer(tester, _page(2, 3, null));
      expect(find.text('order 2'), findsOneWidget);
      expect(find.text('no more'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(s.pages.cursors, hasLength(2));
      expect(s.errors, isEmpty);
    },
  );

  testWidgets('customScrollView with feed asks for the next page only when the '
      'end of the scroll is near', (tester) async {
    final s = _Screen({
      'type': 'customScrollView',
      'feed': 'orders',
      'children': [
        {
          'type': 'sliverList',
          'children': [
            {
              'type': 'sizedBox',
              'height': 100,
              'for': {'each': 'orders.items', 'as': 'order', 'key': 'order.id'},
              'children': [
                {'type': 'text', 'data': expr('order.name')},
              ],
            },
          ],
        },
      ],
    }, pageSize: 10);
    await s.pump(tester);
    await s.pages.answer(tester, _page(0, 10, 'c2'));
    expect(find.text('order 0'), findsOneWidget);
    expect(s.pages.cursors, [null]);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pump();
    expect(s.pages.cursors, [null, 'c2']);
    await s.pages.fail(tester, 'offline');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1000));
    await tester.pump();
    expect(find.text('offline'), findsOneWidget);
    // A page that failed is not asked for again by scrolling.
    expect(s.pages.cursors, [null, 'c2']);
    await tester.tap(find.widgetWithText(TextButton, 'Try again'));
    await tester.pump();
    expect(s.pages.cursors, [null, 'c2', 'c2']);
  });
}

/// The `test.page` action: asks for the page after [cursor].
final class _Page extends t.TramaAction {
  _Page({Object? cursor}) : cursor = cursor as t.Value<Object?>?;

  factory _Page.fromJson(t.ArgsReader r) =>
      _Page(cursor: r.value<Object?>('cursor', PropType.any));

  final t.Value<Object?>? cursor;

  @override
  String get name => 'test.page';

  @override
  void encode(t.ArgsWriter w) => w.value('cursor', cursor);
}

/// Hands each `test.page` to [pages], which the test answers.
final class _PageHandler extends TramaActionHandler<_Page> {
  const _PageHandler(this.pages);

  final _Pages pages;

  @override
  Future<Object?> handle(_Page action, ActionCall call) =>
      pages.next(action.cursor?.value);
}
