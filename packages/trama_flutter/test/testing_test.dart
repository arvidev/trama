import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/widgets.dart' as dsl;
import 'package:trama_flutter/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

const _api = ServiceSpec('test.api');

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _text(Object? data, {String? id}) => {
  'type': 'text',
  'id': ?id,
  'data': data,
};

Map<String, Object?> _button(String id, String label, List<Object?> steps) => {
  'type': 'filledButton',
  'id': id,
  'on': {'pressed': steps},
  'children': [_text(label)],
};

Map<String, Object?> _page(int from, int to, Object? next) => {
  'items': [
    for (var i = from; i < to; i++) {'id': i, 'name': 'order $i'},
  ],
  'next': next,
};

void main() {
  testWidgets('a JSON screen with a fake service: settle waits for the '
      'request, tap and enterText find nodes by id', (tester) async {
    final api = FakeService()
      ..replyJson(
        'GET',
        '/me',
        200,
        {'name': 'Ana'},
        const {},
        const Duration(seconds: 2),
      );
    final screen = await pumpTramaScreen(
      tester,
      {
        'sdui': 1,
        'state': {'name': '', 'note': '', 'taps': 0},
        'on': {
          'init': [
            {'do': 'fetch', 'service': 'test.api', 'path': '/me', 'as': 'r'},
            {'do': 'set', 'path': 'name', 'value': _expr('r.body.name')},
          ],
          'app.ping': [
            {'do': 'emit', 'name': 'pong', 'data': _expr('event')},
          ],
        },
        'root': {
          'type': 'column',
          'children': [
            _text(_expr(r"'hi ${name}'"), id: 'greeting'),
            {'type': 'textField', 'id': 'note', 'bind': 'note'},
            _button('more', 'more', [
              {'do': 'set', 'path': 'taps', 'value': _expr('taps + 1')},
              {'do': 'push', 'screen': 'test/next', 'as': 'back'},
              {'do': 'emit', 'name': 'back', 'data': _expr('back')},
            ]),
          ],
        },
      },
      components: plainWidgets,
      services: {_api: api},
    );
    expect(screen.read('name'), 'Ana');
    expect(
      find.descendant(
        of: screen.node('greeting'),
        matching: find.text('hi Ana'),
      ),
      findsOneWidget,
    );

    await screen.enterText('note', 'gift');
    expect(screen.read('note'), 'gift');

    screen.navigator!.results['test/next'] = 'done';
    await screen.tap('more');
    expect(screen.read('taps'), 1);
    expect(screen.navigator!.pushed, ['test/next']);

    await screen.dispatch('app.ping', 7);
    expect(screen.eventNames, ['back', 'pong']);
    expect(screen.events.last.data, 7);

    await screen.write('name', 'Bea');
    expect(find.text('hi Bea'), findsOneWidget);
    expect(screen.errors, isEmpty);
  });

  testWidgets('a DSL Screen, and an invalid screen fails the test', (
    tester,
  ) async {
    final count = dsl.state('count', 3);
    final screen = await pumpTramaScreen(
      tester,
      _CountScreen(count),
      components: plainWidgets,
    );
    expect(screen.read('count'), 3);
    expect(find.text('count 3'), findsOneWidget);

    await expectLater(
      pumpTramaScreen(tester, {
        'sdui': 1,
        'root': {'type': 'nothing'},
      }, components: plainWidgets),
      throwsA(isA<TestFailure>()),
    );
  });

  testWidgets('feeds: loadMore, refresh and scrollToEnd', (tester) async {
    final api = FakeService();
    for (final (from, to, next) in [
      (0, 10, 'c2'),
      (10, 20, 'c3'),
      (20, 25, null),
      (0, 3, 'c2'),
    ]) {
      api.replyJson(
        'GET',
        '/orders',
        200,
        _page(from, to, next),
        const {},
        const Duration(milliseconds: 300),
      );
    }
    final screen = await pumpTramaScreen(
      tester,
      {
        'sdui': 1,
        'feeds': {
          'orders': {
            'load': 'loadOrders',
            'by': 'cursor',
            'pageSize': 10,
            'key': 'item.id',
          },
        },
        'actions': {
          'loadOrders': [
            {
              'do': 'fetch',
              'service': 'test.api',
              'path': '/orders',
              'query': {'cursor': _expr('cursor')},
              'as': 'r',
            },
            {'do': 'return', 'value': _expr('r.body')},
          ],
        },
        'root': {
          'type': 'listView',
          'id': 'list',
          'feed': 'orders',
          'children': [
            {
              'type': 'container',
              'id': 'order',
              'height': 200,
              'for': {'each': 'orders.items', 'as': 'o', 'key': 'o.id'},
              'children': [_text(_expr('o.name'))],
            },
          ],
        },
      },
      components: plainWidgets,
      services: {_api: api},
    );
    expect(screen.feed('orders')!['status'], 'ready');
    expect((screen.feed('orders')!['items']! as List).length, 10);
    expect(screen.node('order/1'), findsOneWidget);

    await screen.loadMore('orders');
    expect((screen.feed('orders')!['items']! as List).length, 20);

    await screen.scrollToEnd('list');
    expect(screen.feed('orders')!['end'], isTrue);
    expect((screen.feed('orders')!['items']! as List).length, 25);

    await screen.refresh('orders');
    expect((screen.feed('orders')!['items']! as List).length, 3);
    expect(
      [for (final request in api.requests.take(4)) request.query['cursor']],
      [null, 'c2', 'c3', null],
    );
    expect(screen.errors, isEmpty);
  });

  testWidgets('TramaTester.of takes the fragment of a Flutter page', (
    tester,
  ) async {
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'state': {'count': 0},
        'root': _button('add', 'add', [
          {'do': 'set', 'path': 'count', 'value': _expr('count + 1')},
          {'do': 'emit', 'name': 'added', 'data': _expr('count')},
        ]),
      }),
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      plainApp(
        home: Column(
          children: [
            const Text('native header'),
            Expanded(child: TramaView(controller: controller)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fragment = TramaTester.of(tester, find.text('add'));
    expect(fragment.controller, same(controller));
    await fragment.tap('add');
    expect(fragment.read('count'), 1);
    expect(fragment.eventNames, ['added']);
  });
}

/// A DSL screen that shows [count].
final class _CountScreen extends dsl.Screen {
  _CountScreen(this.count) : super('test/dsl');

  final dsl.StateRef<int> count;

  @override
  dsl.Widget build() => dsl.Text('count $count');
}
