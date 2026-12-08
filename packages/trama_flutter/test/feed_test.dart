import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ActionDefinition, RegistryDefinitions;

import 'support/plain_widgets.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

/// The page action of the tests: each call waits for the test to answer.
final class _Pages {
  final List<Map<String, Object?>> calls = [];
  final List<Completer<Object?>> pending = [];

  ActionDefinition get definition => ActionDefinition(
    const ActionSpec('test.page', args: {'request': Prop(PropType.map)}),
    (call) {
      calls.add(Map.of(call['request']! as Map<String, Object?>));
      final completer = Completer<Object?>();
      pending.add(completer);
      return completer.future;
    },
  );

  Future<void> answer(WidgetTester tester, Object? page) async {
    pending.removeAt(0).complete(page);
    await _frames(tester);
  }

  Future<void> fail(WidgetTester tester, String message) async {
    pending.removeAt(0).completeError(ActionException(message, type: 'http'));
    await _frames(tester);
  }
}

/// The page lands, the list rebuilds and asks for the next one, and the
/// list shows that it is on its way: three frames.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
  }
}

List<Map<String, Object?>> _items(int from, int to) => [
  for (var i = from; i < to; i++) {'id': i, 'name': 'item $i'},
];

Future<(TramaController, _Pages)> _pump(
  WidgetTester tester, {
  Map<String, Object?> list = const {},
  Map<String, Object?> feed = const {},
  List<TramaError>? errors,
}) async {
  final pages = _Pages();
  final controller = TramaController(
    document: TramaDocument.parse({
      'sdui': 1,
      'state': {'reached': 0},
      'feeds': {
        'orders': {
          'load': 'loadOrders',
          'by': 'cursor',
          'pageSize': 2,
          'key': 'item.id',
          ...feed,
        },
      },
      'actions': {
        'loadOrders': [
          {
            'do': 'test.page',
            'request': {'cursor': _expr('cursor')},
            'as': 'r',
          },
          {'do': 'return', 'value': _expr('r')},
        ],
      },
      'on': {
        'more': [
          {'do': 'loadMore', 'feed': 'orders'},
        ],
        'again': [
          {'do': 'refresh', 'feed': 'orders'},
        ],
      },
      'root': {
        'type': 'listView',
        'feed': 'orders',
        'children': [
          {
            'type': 'text',
            'for': {'each': 'orders.items', 'as': 'order', 'key': 'order.id'},
            'data': _expr('order.name'),
          },
        ],
        ...list,
      },
    }),
    registry:
        (TramaWidgets()
              ..use(plainWidgets)
              ..action(pages.definition))
            .freeze(),
    onError: errors?.add,
  );
  await tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
  await tester.pump();
  return (controller, pages);
}

void main() {
  testWidgets(
    'a list bound to the feed loads the first page on its own and the '
    'next one near the end, until the end',
    (tester) async {
      final (controller, pages) = await _pump(
        tester,
        list: {
          'slots': {
            'end': {'type': 'text', 'data': 'the end'},
          },
        },
      );
      expect(find.text('Loading'), findsOneWidget);
      expect(pages.calls, [
        {'cursor': null},
      ]);

      await pages.answer(tester, {'items': _items(0, 2), 'next': 'c2'});
      expect(find.text('item 0'), findsOneWidget);
      expect(find.text('item 1'), findsOneWidget);
      // The last items were built: the next page is on its way.
      expect(pages.calls.last, {'cursor': 'c2'});
      expect(find.text('Loading'), findsOneWidget);

      await pages.answer(tester, {'items': _items(2, 3), 'next': null});
      expect(find.text('item 2'), findsOneWidget);
      expect(find.text('Loading'), findsNothing);
      expect(find.text('the end'), findsOneWidget);
      expect(pages.calls, hasLength(2));
      expect(controller.read('orders.end'), isTrue);
    },
  );

  testWidgets('the node slots win over the placeholder; empty shows empty', (
    tester,
  ) async {
    final (_, pages) = await _pump(
      tester,
      list: {
        'slots': {
          'loading': {'type': 'text', 'data': 'wait'},
          'empty': {'type': 'text', 'data': 'no orders'},
        },
      },
    );
    expect(find.text('wait'), findsOneWidget);
    expect(find.text('Loading'), findsNothing);
    await pages.answer(tester, {'items': <Object?>[], 'next': null});
    expect(find.text('no orders'), findsOneWidget);
  });

  testWidgets('error on the first page: placeholder with the message and Try '
      'again', (tester) async {
    final (controller, pages) = await _pump(tester);
    await pages.fail(tester, 'server down');
    expect(find.text('server down'), findsOneWidget);
    expect(controller.read('orders.status'), 'error');

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(pages.calls, hasLength(2));
    expect(find.text('Loading'), findsOneWidget);
    await pages.answer(tester, {'items': _items(0, 1), 'next': null});
    expect(find.text('item 0'), findsOneWidget);
  });

  testWidgets('error on the next page stays in the footer, without retrying '
      'on its own', (tester) async {
    final (controller, pages) = await _pump(
      tester,
      list: {
        'slots': {
          'moreError': {
            'type': 'text',
            'data': _expr("'failed: ' + orders.error.message"),
          },
        },
      },
    );
    await pages.answer(tester, {'items': _items(0, 2), 'next': 'c2'});
    await pages.fail(tester, 'timeout');
    expect(find.text('item 1'), findsOneWidget);
    expect(find.text('failed: timeout'), findsOneWidget);
    await tester.pump();
    expect(pages.calls, hasLength(2));

    unawaited(controller.dispatch('more'));
    await tester.pump();
    expect(pages.calls.last, {'cursor': 'c2'});
    expect(find.text('Loading'), findsOneWidget);
  });

  testWidgets('without autoload the feed waits for a loadMore', (tester) async {
    final (controller, pages) = await _pump(
      tester,
      feed: {'autoload': false},
    );
    expect(find.text('Loading'), findsOneWidget);
    expect(pages.calls, isEmpty);
    unawaited(controller.dispatch('again'));
    await tester.pump();
    expect(pages.calls, hasLength(1));
  });

  testWidgets('endReached without a feed fires once per list size', (
    tester,
  ) async {
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'state': {
          'rows': [1, 2, 3],
          'reached': 0,
        },
        'root': {
          'type': 'listView',
          'endReachedThreshold': 1,
          'on': {
            'endReached': [
              {'do': 'set', 'path': 'reached', 'value': _expr('reached + 1')},
            ],
          },
          'children': [
            {
              'type': 'text',
              'for': 'rows',
              'data': _expr("'row ' + item"),
            },
          ],
        },
      }),
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
    );
    await tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
    await tester.pump();
    await tester.pump();
    expect(controller.read('reached'), 1);
    controller.write('reached', 1);
    await tester.pump();
    expect(controller.read('reached'), 1);
    controller.write('rows', [1, 2, 3, 4]);
    await tester.pump();
    await tester.pump();
    expect(controller.read('reached'), 2);
  });
}
