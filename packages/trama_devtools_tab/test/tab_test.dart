import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_devtools_tab/src/breakpoints.dart';
import 'package:trama_devtools_tab/src/describe.dart';
import 'package:trama_devtools_tab/src/protocol.dart';
import 'package:trama_devtools_tab/src/tab.dart';
import 'package:trama_devtools_tab/src/tree.dart';

/// The app as the tab sees it, without DevTools.
final class _FakeClient implements TabClient {
  _FakeClient({this.protocol = 1});

  final int protocol;
  final StreamController<TabEvent> _events = StreamController.broadcast();
  final List<Map<String, String>> writes = [];
  final List<String> resumes = [];
  List<Object?> breakpoints = [];
  Map<String, Object?> state = {'paying': false, 'total': 0};

  void post(String kind, Map<String, Object?> data) =>
      _events.add(TabEvent(kind, data));

  @override
  Stream<TabEvent> get events => _events.stream;

  @override
  Future<Object?> call(String command, [Map<String, String>? args]) async =>
      switch (command) {
        'hello' => {
          'protocol': protocol,
          'trama': '0.1.0',
          'capabilities': ['sessions', 'load'],
        },
        'sessions' => {
          'sessions': [_cart, _badge(2), _badge(3)],
          'groups': [
            {
              'id': 1,
              'sessions': [2, 3],
            },
          ],
        },
        'load' => [_load],
        'actions' => _entries,
        'state' => {
          'session': 1,
          'state': state,
          'env': <String, Object?>{},
          'params': <String, Object?>{},
        },
        'tree' || 'resetRebuilds' => {
          'session': 1,
          'root': {
            'id': '@root',
            'type': 'column',
            'shown': true,
            'instances': 1,
            'rebuilds': 0,
            'errors': 0,
            'children': [
              {
                'id': 'total',
                'type': 'text',
                'shown': true,
                'instances': 1,
                'rebuilds': command == 'tree' ? 14 : 0,
                'reason': command == 'tree' ? 'cart.items' : null,
                'errors': 0,
                'children': <Object?>[],
              },
              {
                'id': 'promo',
                'type': 'hostSlot',
                'shown': true,
                'instances': 1,
                'rebuilds': 0,
                'errors': 1,
                'host': 'PromoCarousel',
                'children': <Object?>[],
              },
            ],
          },
          'templates': <Object?>[],
        },
        'node' => {
          'session': 1,
          'id': args!['node'],
          'json': {
            'id': 'total',
            'type': 'text',
            'data': {r'$': 'cart.total'},
          },
          'instances': [
            {
              'rebuilds': 14,
              'reason': 'cart.items',
              'props': {'data': 120},
            },
          ],
          'errors': <Object?>[],
        },
        'paused' => null,
        'locationsAt' => [
          {'screen': 'shop/cart', 'location': 'root.on.tap[1]'},
        ],
        'breakpoints' => breakpoints,
        'setBreakpoints' => breakpoints = [
          for (final item in jsonDecode(args!['breakpoints']!) as List)
            {...item as Map<String, Object?>, 'hits': 0},
        ],
        'resume' => () {
          resumes.add(args!['mode']!);
          return true;
        }(),
        'eval' => {'value': args!['expression'] == 'total' ? 120 : null},
        'write' => () {
          writes.add(args!);
          state = {...state, args['path']!: jsonDecode(args['value']!)};
          return {'session': 1, 'state': state};
        }(),
        _ => throw StateError('unknown command'),
      };
}

const _cart = <String, Object?>{
  'id': 1,
  'screen': 'shop/cart',
  'route': 'shop/cart',
  'fragment': false,
  'firstDraw': 69000,
  'validate': 9000,
  'issues': <Object?>[],
};

Map<String, Object?> _badge(int id) => {
  'id': id,
  'screen': 'shop/badge',
  'route': '/checkout',
  'fragment': true,
  'group': 1,
  'issues': <Object?>[],
};

const _load = <String, Object?>{
  'id': 7,
  'screen': 'shop/cart',
  'duration': 312000,
  'origin': 'remote',
  'manifestOrigin': 'memory',
  'manifestAge': 40000000,
  'notModified': true,
  'hash': '6cd8',
  'stages': {
    'manifest': 0,
    'fetch': 188000,
    'sha': 2000,
    'parse': 41000,
    'validate': 9000,
    'session': 3000,
    'firstDraw': 69000,
  },
  'candidates': [
    {
      'file': 'v4',
      'selected': false,
      'missing': ['component shop.carousel v2'],
    },
    {'file': 'v3', 'selected': true, 'missing': <Object?>[]},
  ],
  'attempts': [
    {'origin': 'cache', 'path': 'shop/files/v3', 'error': 'HashMismatch'},
  ],
};

const _trigger = {
  'id': 5,
  'event': 'tap',
  'node': 'checkout',
  'location': 'root.on.tap',
};

final _entries = <Map<String, Object?>>[
  {
    'seq': 1,
    'kind': 'step',
    'session': 1,
    'at': 0,
    'invocation': 10,
    'trigger': _trigger,
    'name': 'set',
    'location': 'root.on.tap[0]',
    'source': {
      'package': 'shop_screens',
      'file': 'lib/screens/cart.dart',
      'line': 71,
      'column': 9,
    },
    'args': {'path': 'paying', 'value': true},
    'status': 'ok',
    'duration': 0,
  },
  {
    'seq': 2,
    'kind': 'state',
    'session': 1,
    'at': 0,
    'invocation': 10,
    'path': 'paying',
    'old': false,
    'value': true,
    'author': 'step',
  },
  {
    'seq': 3,
    'kind': 'step',
    'session': 1,
    'at': 0,
    'invocation': 11,
    'trigger': _trigger,
    'name': 'fetch',
    'location': 'root.on.tap[1]',
    'args': {'service': 'api', 'path': '/pay'},
    'status': 'error',
    'error': {'type': 'http', 'message': '500'},
    'duration': 1180000,
  },
  {
    'seq': 4,
    'kind': 'service',
    'session': 1,
    'at': 0,
    'invocation': 11,
    'service': 'api',
    'method': 'GET',
    'path': '/pay',
    'status': 500,
    'duration': 1170000,
  },
  {
    'seq': 5,
    'kind': 'step',
    'session': 1,
    'at': 0,
    'invocation': 12,
    'parent': 11,
    'trigger': _trigger,
    'name': 'set',
    'location': 'root.on.tap[1].onError[0]',
    'args': {'path': 'error', 'value': 'http'},
    'status': 'ok',
    'duration': 0,
  },
];

Widget _app(TabClient client, {SourceOpener? opener}) => MaterialApp(
  home: Scaffold(
    body: TramaTab(client: client, opener: opener),
  ),
);

final class _FakeOpener implements SourceOpener {
  final List<Map<String, Object?>> opened = [];

  @override
  Future<bool> available() async => true;

  @override
  Future<void> open(Map<String, Object?> source) async => opened.add(source);
}

void main() {
  test('a load reads as one line with its stages', () {
    expect(describeLoad(_load), [
      'shop/cart  312 ms  manifest memory (40 s) · file remote 304 · sha ok · '
          'candidate v3 (v4 needs component shop.carousel v2)',
      'manifest 0.0 ms · fetch 188 ms · sha 2 ms · parse 41 ms · '
          'validate 9 ms · session 3 ms · first draw 69 ms',
    ]);
    expect(describeAttempts(_load), ['cache shop/files/v3: HashMismatch']);
    expect(
      describeLoad({'screen': 'shop/x', 'duration': 5000, 'error': 'gone'}),
      ['shop/x  5 ms  failed: gone'],
    );
  });

  testWidgets('Sessions groups by route and shows the shared groups', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_FakeClient()));
    await tester.pumpAndSettle();
    expect(find.text('route shop/cart'), findsOneWidget);
    expect(find.text('route /checkout'), findsOneWidget);
    expect(
      find.text('#1 shop/cart · page · first draw 69 ms · valid'),
      findsOneWidget,
    );
    expect(
      find.text('#2 shop/badge · fragment · shared group 1'),
      findsOneWidget,
    );
    expect(find.text('shared group 1: #2, #3'), findsOneWidget);
  });

  testWidgets('Load shows the loads, newest first, and follows the events', (
    tester,
  ) async {
    final client = _FakeClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load'));
    await tester.pumpAndSettle();
    expect(find.textContaining('candidate v3'), findsOneWidget);

    client.post('trama:load', {
      'id': 8,
      'screen': 'shop/home',
      'duration': 2000,
      'error': 'no source has it',
    });
    await tester.pumpAndSettle();
    expect(
      find.text('shop/home  2 ms  failed: no source has it'),
      findsOneWidget,
    );

    await tester.tap(find.textContaining('candidate v3'));
    await tester.pumpAndSettle();
    expect(find.text('cache shop/files/v3: HashMismatch'), findsOneWidget);
  });

  testWidgets('an app of another protocol is told apart', (tester) async {
    await tester.pumpWidget(_app(_FakeClient(protocol: 2)));
    await tester.pumpAndSettle();
    expect(find.textContaining('protocol 2'), findsOneWidget);
  });

  testWidgets('Actions: a trigger opens into its steps, nested, with the '
      'request under fetch', (tester) async {
    await tester.pumpWidget(_app(_FakeClient()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    final head = find.textContaining('tap  #checkout  (root.on.tap)');
    expect(head, findsOneWidget);
    expect(find.textContaining('1180 ms  error'), findsOneWidget);
    await tester.tap(head);
    await tester.pumpAndSettle();
    expect(
      find.text('set {path: paying, value: true}  0.0 ms  ok'),
      findsOneWidget,
    );
    expect(find.textContaining('api GET /pay'), findsOneWidget);
    expect(find.textContaining('onError set'), findsOneWidget);

    await tester.tap(find.text('services only'));
    await tester.pumpAndSettle();
    expect(find.text('api GET /pay  1170 ms  500'), findsOneWidget);
  });

  testWidgets('State: the tree, a double click writes, the log says who', (
    tester,
  ) async {
    final client = _FakeClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('State'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('choose a session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#1 shop/cart').last);
    await tester.pumpAndSettle();
    expect(find.text('paying: false'), findsOneWidget);
    expect(find.text('step root.on.tap[0]'), findsOneWidget);

    final total = find.text('total: 0');
    await tester.tap(total);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(total);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '42');
    await tester.tap(find.text('Write'));
    await tester.pumpAndSettle();
    expect(client.writes.single, {
      'session': '1',
      'path': 'total',
      'value': '42',
    });
    expect(find.text('total: 42'), findsOneWidget);
    expect(describeAuthor('tool'), 'tab');
  });

  test('a node reads as one line', () {
    expect(
      describeNode({
        'id': 'row',
        'type': 'text',
        'for': 'items',
        'instances': 3,
        'rebuilds': 2,
        'reason': 'items',
      }),
      '#row text  for items: 3 items  2 rebuilds  last: items',
    );
    expect(
      describeNode({'id': '@root/0', 'type': 'text', 'if': 'show'}),
      'text  if show = false',
    );
  });

  testWidgets('Tree: rebuilds and their cause, the host leaf, a node with '
      'its values, reset', (tester) async {
    await tester.pumpWidget(_app(_FakeClient()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tree'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('choose a session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#1 shop/cart').last);
    await tester.pumpAndSettle();
    expect(
      find.text('#total text  14 rebuilds  last: cart.items'),
      findsOneWidget,
    );
    expect(
      find.text('#promo hostSlot  host: PromoCarousel  1 error'),
      findsOneWidget,
    );
    await tester.tap(find.text('#total text  14 rebuilds  last: cart.items'));
    await tester.pumpAndSettle();
    expect(find.textContaining('"cart.total"'), findsOneWidget);
    expect(find.text('data = 120'), findsOneWidget);

    await tester.tap(find.text('Reset rebuilds'));
    await tester.pumpAndSettle();
    expect(find.text('#total text'), findsOneWidget);
  });

  test('a breakpoint reads as one line', () {
    expect(
      describeBreakpoint({
        'kind': 'action',
        'name': 'shop.pay',
        'screen': 'shop/cart',
        'hits': 2,
      }),
      'action shop.pay  in shop/cart  2 hits',
    );
    expect(
      describeBreakpoint({'kind': 'node', 'node': 'checkout'}),
      'node #checkout  0 hits',
    );
    expect(
      describeBreakpoint({
        'kind': 'expression',
        'expression': 'total > 100',
        'hitCondition': '%2',
        'wholeApp': true,
        'hits': 4,
      }),
      'when total > 100  hits %2  whole app  4 hits',
    );
    expect(
      describeBreakpoint({
        'kind': 'state',
        'path': 'cart.items',
        'logMessage': r'items ${cart.items}',
        'error': 'bad',
      }),
      r'state cart.items changes  log "items ${cart.items}"  0 hits  off: bad',
    );
  });

  testWidgets('Breakpoints: add one, pause, step and evaluate', (tester) async {
    final client = _FakeClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Breakpoints'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'root.on.tap[1]');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(client.breakpoints, hasLength(1));
    expect(find.text('step root.on.tap[1]  0 hits'), findsOneWidget);

    client.post('trama:paused', {
      'pause': 1,
      'reason': 'breakpoint',
      'location': 'root.on.tap[1]',
      'name': 'shop.pay',
      'screen': 'shop/cart',
      'runs': <Object?>[],
      'args': {'amount': 120},
      'locals': {'event': null},
      'previous': {'location': 'root.on.tap[0]', 'result': null},
    });
    await tester.pumpAndSettle();
    expect(
      find.text('Paused at root.on.tap[1] (shop.pay), breakpoint'),
      findsOneWidget,
    );
    expect(find.text('arguments {"amount":120}'), findsOneWidget);
    client.post('trama:paused', {
      'pause': 2,
      'reason': 'failure',
      'author': 'mcp',
      'location': 'root.on.tap[1]',
      'name': 'shop.pay',
      'runs': <Object?>[],
      'error': {'type': 'http'},
      'args': <String, Object?>{},
      'locals': <String, Object?>{},
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('error {"type":"http"}'), findsOneWidget);
    expect(find.textContaining('paused by mcp'), findsOneWidget);
    client.post('trama:paused', {
      'pause': 1,
      'reason': 'breakpoint',
      'location': 'root.on.tap[1]',
      'name': 'shop.pay',
      'screen': 'shop/cart',
      'runs': <Object?>[],
      'args': {'amount': 120},
      'locals': {'event': null},
    });
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'total');
    await tester.tap(find.text('Evaluate'));
    await tester.pumpAndSettle();
    expect(find.text('120'), findsOneWidget);

    await tester.tap(find.text('Step into'));
    await tester.pumpAndSettle();
    expect(client.resumes, ['in']);
    client.post('trama:resumed', {'pause': 1, 'reason': 'in'});
    await tester.pumpAndSettle();
    expect(find.textContaining('Paused at'), findsNothing);
  });

  testWidgets('Breakpoints: a whole app pause is resumed in the debugger', (
    tester,
  ) async {
    final client = _FakeClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Breakpoints'));
    await tester.pumpAndSettle();
    client.post('trama:paused', {
      'pause': 3,
      'wholeApp': true,
      'location': 'on.go[0]',
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('resume it there'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('source maps: file:line beside steps, open in editor, a '
      'breakpoint by file:line', (tester) async {
    final client = _FakeClient();
    final opener = _FakeOpener();
    await tester.pumpWidget(_app(client, opener: opener));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('tap  #checkout'));
    await tester.pumpAndSettle();
    expect(
      find.text('root.on.tap[0]  lib/screens/cart.dart:71'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Open in editor').first);
    await tester.pumpAndSettle();
    expect(opener.opened.single['line'], 71);

    await tester.tap(find.text('Breakpoints'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('file:line').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'lib/screens/cart.dart:88',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(client.breakpoints, [
      {
        'id': 'b1',
        'kind': 'action',
        'location': 'root.on.tap[1]',
        'screen': 'shop/cart',
        'enabled': true,
        'hits': 0,
      },
    ]);
  });

  testWidgets('without an editor there is no open button', (tester) async {
    await tester.pumpWidget(_app(_FakeClient()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('tap  #checkout'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Open in editor'), findsNothing);
    expect(
      find.text('root.on.tap[0]  lib/screens/cart.dart:71'),
      findsOneWidget,
    );
  });
}
