import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama/testing.dart' show FakeService;
import 'package:trama_core/renderer.dart' show TramaTools;
import 'package:trama_flutter/src/devtools/agent.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

/// The `shop` namespace with the screens [docs]: `cart` has a newer
/// candidate that needs a component this app lacks.
Map<String, List<int>> _publish(Map<String, Map<String, Object?>> docs) {
  final files = <String, List<int>>{};
  final screens = <Object?>[];
  Map<String, Object?> requires(Map<String, int> components) => {
    'actions': <String, Object?>{},
    'components': components,
    'expr': 1,
    'functions': <String, Object?>{},
    'sdui': 1,
  };
  for (final MapEntry(:key, :value) in docs.entries) {
    final bytes = _bytes({'sdui': 1, 'id': 'shop/$key', ...value});
    files['shop/files/$key.json'] = bytes;
    screens.add({
      'candidates': [
        {
          'bytes': 1,
          'file': 'files/$key.v2.json',
          'hash': sha256([1]),
          'requires': requires({'shop.carousel': 2}),
        },
        {
          'bytes': bytes.length,
          'file': 'files/$key.json',
          'hash': sha256(bytes),
          'requires': requires(const {}),
        },
      ],
      'id': 'shop/$key',
      'source': 'lib/$key.dart',
    });
  }
  files['shop/manifest.json'] = _bytes({
    'manifest': 1,
    'namespace': 'shop',
    'package': 'shop_screens',
    'screens': screens,
  });
  return files;
}

final _files = _publish({
  'cart': {
    'root': {'type': 'text', 'data': 'cart'},
  },
  'pay': {
    'state': {'paying': false, 'total': 0},
    'root': {'type': 'text', 'data': 'pay'},
    'on': {
      'go': [
        {
          'do': 'set',
          'path': 'paying',
          'value': true,
        },
        {
          'do': 'fetch',
          'service': 'api',
          'path': '/pay',
          'as': 'res',
          'onError': [
            {'do': 'set', 'path': 'total', 'value': -1},
          ],
        },
        {
          'do': 'run',
          'name': 'finish',
        },
      ],
    },
    'actions': {
      'finish': [
        {
          'do': 'set',
          'path': 'paying',
          'value': false,
        },
      ],
    },
  },
  'tree': {
    'state': {
      'count': 0,
      'show': false,
      'items': [
        {'id': 'a'},
        {'id': 'b'},
      ],
    },
    'root': {
      'type': 'column',
      'children': [
        {
          'id': 'total',
          'type': 'text',
          'data': {r'$': r"'n ${count}'"},
        },
        {
          'id': 'hidden',
          'type': 'text',
          'if': 'show',
          'data': 'hidden',
        },
        {
          'id': 'row',
          'type': 'text',
          'for': {
            'each': 'items',
            'as': 'item',
            'key': 'item.id',
          },
          'data': {r'$': 'item.id'},
        },
        {'id': 'promo', 'type': 'hostSlot', 'name': 'promo'},
        {'id': 'broken', 'type': 'x.nope'},
      ],
    },
  },
  'buy': {
    'state': {'n': 0},
    'root': {
      'id': 'buy',
      'type': 'filledButton',
      'children': [
        {'type': 'text', 'data': 'buy'},
      ],
      'on': {
        'pressed': [
          {'do': 'set', 'path': 'n', 'value': 1},
        ],
      },
    },
  },
  'badge': {
    'shared': ['count'],
    'state': {'count': 0},
    'root': {'type': 'text', 'data': 'badge'},
  },
});

/// The source map of `shop/pay`, as `trama export` writes it next to the
/// file; `shop/cart` has none (exported with `--no-source-map`).
final Map<String, List<int>> _maps = {
  'shop/files/pay.map.json': _bytes(
    TramaSourceMap(
      screen: 'shop/pay',
      hash: sha256(_files['shop/files/pay.json']!),
      package: 'shop_screens',
      locations: {
        'on.go[0]': [const TramaSourceLocation('lib/screens/pay.dart', 12, 5)],
        'actions.finish[0]': [
          const TramaSourceLocation('lib/screens/pay.dart', 30, 7),
          const TramaSourceLocation('lib/screens/helpers.dart', 4, 3),
        ],
      },
    ).toJson(),
  ),
};

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

Map<String, Object?> _call(String method, [Map<String, String>? params]) {
  final answer = TramaDevToolsAgent.instance!.handle(method, params ?? {});
  expect(answer['ok'], isTrue, reason: '${answer['error']}');
  // What goes to the tab is JSON.
  return {'data': jsonDecode(jsonEncode(answer['data']))};
}

void main() {
  late TramaFlutter trama;

  setUp(() {
    TramaDevToolsAgent.reset();
    trama = TramaFlutter(
      registry:
          (TramaWidgets()
                ..use(plainWidgets)
                ..service(
                  const ServiceSpec('api'),
                  FakeService()..replyJson('GET', '/pay', 500, {'no': 1}),
                ))
              .freeze(),
      remote: MapSource({..._files, ..._maps}),
    );
  });

  tearDown(TramaDevToolsAgent.reset);

  test('TramaFlutter starts the agent and makes it the tool observer', () {
    expect(TramaDevToolsAgent.instance, isNotNull);
    expect(TramaTools.observer, same(TramaDevToolsAgent.instance));
  });

  test('hello answers protocol 1, the version and the commands', () {
    final hello = _call('hello')['data']! as Map<String, Object?>;
    expect(hello['protocol'], 1);
    expect(hello['trama'], isA<String>());
    expect(hello['capabilities'], [
      'sessions',
      'load',
      'actions',
      'state',
      'write',
      'tree',
      'node',
      'breakpoints',
      'eval',
      'variables',
      'conditions',
      'wholeApp',
      'sourceMap',
    ]);
    expect(TramaDevToolsAgent.instance!.connected, isTrue);
    final unknown = TramaDevToolsAgent.instance!.handle('nope', const {});
    expect(unknown['ok'], isFalse);
  });

  testWidgets('a page: load with stages, origin, candidates and session', (
    tester,
  ) async {
    _call('hello');
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(
          onGenerateRoute: (settings) =>
              TramaPage.route('shop/cart', settings: settings, trama: trama),
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('cart'), findsOneWidget);

    final loads = _call('load', {'screen': 'shop/cart'})['data']! as List;
    final load = loads.single as Map<String, Object?>;
    expect(load['origin'], 'remote');
    expect(load['manifestOrigin'], 'remote');
    expect(load['notModified'], isFalse);
    expect(load['attempts'], isEmpty);
    final stages = load['stages']! as Map<String, Object?>;
    for (final stage in ['manifest', 'fetch', 'sha', 'parse', 'session']) {
      expect(stages[stage], isA<int>(), reason: stage);
    }
    expect(stages['validate'], isA<int>());
    expect(stages['firstDraw'], isA<int>());
    final candidates = load['candidates']! as List;
    expect(
      [
        for (final candidate in candidates.cast<Map<String, Object?>>())
          '${candidate['file']} ${candidate['selected']} ${candidate['missing']}',
      ],
      [
        'files/cart.v2.json false [component shop.carousel v2]',
        'files/cart.json true []',
      ],
    );

    final sessions = _call('sessions')['data']! as Map<String, Object?>;
    final session =
        (sessions['sessions']! as List).single as Map<String, Object?>;
    expect(session['screen'], 'shop/cart');
    expect(session['fragment'], isFalse);
    expect(session['route'], '/');
    expect(session['load'], load['id']);
    expect(session['issues'], isEmpty);
    expect(session['validate'], isA<int>());
  });

  testWidgets('fragments in a Flutter page, grouped by shared state', (
    tester,
  ) async {
    final shared = TramaSharedState({'count': 1});
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(
          home: TramaSharedScope(
            state: shared,
            child: const Column(
              children: [
                TramaScreen('shop/badge'),
                TramaScreen('shop/badge'),
              ],
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('badge'), findsNWidgets(2));

    final data = _call('sessions')['data']! as Map<String, Object?>;
    final sessions = (data['sessions']! as List).cast<Map<String, Object?>>();
    expect(sessions, hasLength(2));
    expect(sessions.every((session) => session['fragment'] == true), isTrue);
    final groups = (data['groups']! as List).cast<Map<String, Object?>>();
    expect(groups.single['sessions'], [
      for (final session in sessions) session['id'],
    ]);
    // Not validated before a tab said hello; validated right after.
    expect(sessions.first['validate'], isNull);
    _call('hello');
    final after = _call('sessions')['data']! as Map<String, Object?>;
    expect(
      ((after['sessions']! as List).first as Map<String, Object?>)['validate'],
      isA<int>(),
    );

    await tester.pumpWidget(const SizedBox());
    final closed = _call('sessions')['data']! as Map<String, Object?>;
    expect(closed['sessions'], isEmpty);
  });

  testWidgets('a failed load tells the error and the attempts', (
    tester,
  ) async {
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(home: const TramaScreen('shop/missing')),
      ),
    );
    await _settle(tester);
    final load =
        (_call('load')['data']! as List).single as Map<String, Object?>;
    expect(load['screen'], 'shop/missing');
    expect(load['error'], contains('shop/missing'));
    expect(load['attempts'], isNotEmpty);
  });

  testWidgets('Actions: a trigger with its steps, the request of fetch and '
      'the state it wrote; State: edit by the tab, logged', (tester) async {
    _call('hello');
    TramaController? controller;
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(
          home: TramaScreen('shop/pay', onController: (c) => controller = c),
        ),
      ),
    );
    await _settle(tester);
    await tester.runAsync(() => controller!.dispatch('go'));
    await tester.pump(TramaDevToolsAgent.batch);

    final entries = (_call('actions')['data']! as List)
        .cast<Map<String, Object?>>();
    final steps = [
      for (final entry in entries)
        if (entry['kind'] == 'step') entry,
    ];
    expect(
      [for (final step in steps) step['location']],
      [
        'on.go[0]',
        'on.go[1]',
        'on.go[1].onError[0]',
        'on.go[2]',
        'actions.finish[0]',
      ],
    );
    final trigger = steps.first['trigger']! as Map<String, Object?>;
    expect(trigger['event'], 'go');
    expect(
      steps.every(
        (step) => (step['trigger']! as Map)['id'] == trigger['id'],
      ),
      isTrue,
    );
    final fetch = steps[1];
    expect(fetch['name'], 'fetch');
    expect(fetch['status'], 'error');
    expect(steps[2]['parent'], fetch['invocation']);
    expect(steps[4]['parent'], steps[3]['invocation']);
    expect(steps.first['args'], {'path': 'paying', 'value': true});

    final service = entries.singleWhere((entry) => entry['kind'] == 'service');
    expect(service['invocation'], fetch['invocation']);
    expect(service['status'], 500);
    expect(service['session'], steps.first['session']);

    final writes = [
      for (final entry in entries)
        if (entry['kind'] == 'state') entry,
    ];
    expect(
      [for (final write in writes) write['author']],
      [
        'step',
        'step',
        'step',
      ],
    );
    expect(writes.first['invocation'], steps.first['invocation']);

    final session = '${steps.first['session']}';
    final state =
        _call('state', {'session': session})['data']! as Map<String, Object?>;
    expect(state['state'], {'paying': false, 'total': -1});
    final written =
        _call('write', {
              'session': session,
              'path': 'total',
              'value': '42',
            })['data']!
            as Map<String, Object?>;
    expect((written['state']! as Map)['total'], 42);
    expect(controller!.read('total'), 42);
    await tester.pump(TramaDevToolsAgent.batch);
    final last = (_call('actions')['data']! as List).last as Map;
    expect(last['kind'], 'state');
    expect(last['author'], 'tool');
    expect(
      TramaDevToolsAgent.instance!.handle('write', {
        'session': session,
        'path': 'params.x',
        'value': '1',
      })['ok'],
      isFalse,
    );
  });

  testWidgets('Tree: nodes with what shows, rebuilds and why, errors and '
      'the host leaf; a node with its JSON and values', (tester) async {
    _call('hello');
    TramaController? controller;
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(
          home: TramaScreen(
            'shop/tree',
            hostSlots: const {'promo': Text('native')},
            onController: (c) => controller = c,
          ),
        ),
      ),
    );
    await _settle(tester);
    controller!.write('count', 1);
    await tester.pump();
    controller!.write('count', 2);
    await tester.pump();
    await tester.pump(TramaDevToolsAgent.batch);

    final session =
        '${(((_call('sessions')['data']! as Map)['sessions']! as List).single as Map)['id']}';
    final tree = _call('tree', {'session': session})['data']! as Map;
    final children = [
      for (final child in (tree['root']! as Map)['children'] as List)
        child as Map<String, Object?>,
    ];
    Map<String, Object?> node(String id) =>
        children.singleWhere((child) => child['id'] == id);
    expect(node('total')['rebuilds'], 2);
    expect(node('total')['reason'], 'count');
    expect(node('hidden')['shown'], isFalse);
    expect(node('hidden')['if'], 'show');
    expect(node('row')['instances'], 2);
    expect(node('promo')['host'], 'Text');
    expect(node('broken')['errors'], 1);

    final total =
        _call('node', {'session': session, 'node': 'total'})['data']!
            as Map<String, Object?>;
    expect((total['json']! as Map)['data'], {r'$': r"'n ${count}'"});
    final instance = (total['instances']! as List).single as Map;
    expect(instance['props'], {'data': 'n 2'});
    final rows =
        _call('node', {'session': session, 'node': 'row'})['data']!
            as Map<String, Object?>;
    expect(
      [for (final row in rows['instances']! as List) (row as Map)['key']],
      [
        'a',
        'b',
      ],
    );
    final broken =
        _call('node', {'session': session, 'node': 'broken'})['data']!
            as Map<String, Object?>;
    expect(broken['errors'], ['unknown component "x.nope"']);

    final reset = _call('resetRebuilds', {'session': session})['data']! as Map;
    final after = ((reset['root']! as Map)['children'] as List)
        .cast<Map<String, Object?>>()
        .singleWhere((child) => child['id'] == 'total');
    expect(after['rebuilds'], 0);
  });

  group('breakpoints', () {
    Future<TramaController> open(WidgetTester tester, String screen) async {
      TramaController? controller;
      await tester.pumpWidget(
        TramaScope(
          trama: trama,
          child: plainApp(
            home: TramaScreen(screen, onController: (c) => controller = c),
          ),
        ),
      );
      await _settle(tester);
      return controller!;
    }

    Map<String, Object?>? paused() =>
        _call('paused')['data'] as Map<String, Object?>?;

    Future<Map<String, Object?>> pausedSoon() async {
      for (var i = 0; i < 100; i++) {
        final pause = paused();
        if (pause != null) return pause;
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      throw StateError('it did not pause');
    }

    Object? eval(String expression) =>
        (_call('eval', {'expression': expression})['data']! as Map)['value'];

    testWidgets('an action breakpoint pauses only trama; eval, step into, '
        'step out', (tester) async {
      _call('hello');
      final controller = await open(tester, 'shop/pay');
      final set =
          _call('setBreakpoints', {
                'breakpoints': jsonEncode([
                  {'id': 'b1', 'kind': 'action', 'location': 'on.go[2]'},
                  {'id': 'b2', 'kind': 'action', 'location': 'on.go[9]'},
                ]),
              })['data']!
              as List;
      expect(
        [for (final item in set) (item as Map)['verified']],
        [
          true,
          false,
        ],
      );
      await tester.runAsync(() async {
        final done = controller.dispatch('go');
        final pause = await pausedSoon();
        expect(pause['location'], 'on.go[2]');
        expect(pause['reason'], 'breakpoint');
        expect(pause['breakpoint'], 'b1');
        expect((pause['previous']! as Map)['location'], 'on.go[1].onError[0]');
        expect(eval('paying'), isTrue);
        expect(eval('total'), -1);
        expect(controller.read('paying'), isTrue);

        _call('resume', {'mode': 'in'});
        await Future<void>.delayed(Duration.zero);
        final inside = await pausedSoon();
        expect(inside['location'], 'actions.finish[0]');
        expect(inside['reason'], 'step');
        expect(inside['runs'], ['finish']);
        expect(inside['stack'], ['actions.finish[0]', 'on.go[2]']);
        final frame = '${inside['frame']}';
        expect(
          (_call('eval', {'expression': 'paying', 'frame': frame})['data']!
              as Map)['value'],
          isTrue,
        );
        final roots =
            _call('variables', {'frame': frame})['data']!
                as Map<String, Object?>;
        expect(
          [
            for (final item in roots['variables']! as List)
              (item as Map)['name'],
          ],
          ['locals', 'state', 'env', 'params'],
        );
        final state =
            _call('variables', {'frame': frame, 'path': 'state'})['data']!
                as Map<String, Object?>;
        expect(
          (state['variables']! as List).cast<Map<String, Object?>>().map(
            (item) => '${item['path']}=${item['value']}',
          ),
          ['state.paying=true', 'state.total=-1'],
        );

        _call('resume', {'mode': 'out'});
        await done;
      });
      expect(paused(), isNull);
      expect(controller.read('paying'), isFalse);
      final breakpoints = _call('breakpoints')['data']! as List;
      expect([for (final item in breakpoints) (item as Map)['hits']], [1, 0]);
      await tester.pump(TramaDevToolsAgent.batch);
    });

    testWidgets('pause all, the gate holds the other sequences, a reload '
        'releases everything', (tester) async {
      _call('hello');
      final controller = await open(tester, 'shop/pay');
      await tester.runAsync(() async {
        _call('pauseAll', {'author': 'mcp'});
        final first = controller.dispatch('go');
        final pause = await pausedSoon();
        expect(pause['location'], 'on.go[0]');
        expect(pause['reason'], 'pause');
        expect(pause['author'], 'mcp');

        controller.write('paying', true);
        final second = controller.run('finish');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(controller.read('paying'), isTrue);

        TramaDevToolsAgent.instance!.reassembled();
        await Future.wait([first, second]);
      });
      expect(paused(), isNull);
      await tester.pump(TramaDevToolsAgent.batch);
    });

    testWidgets('a node breakpoint stops the handler of the node; closing '
        'the screen releases it', (tester) async {
      _call('hello');
      final controller = await open(tester, 'shop/buy');
      _call('setBreakpoints', {
        'breakpoints': jsonEncode([
          {'id': 'n1', 'kind': 'node', 'node': 'buy'},
        ]),
      });
      await tester.tap(find.text('buy'));
      await tester.pump();
      final pause = paused()!;
      expect(pause['location'], 'root.on.pressed[0]');
      expect((pause['trigger']! as Map)['node'], 'buy');
      expect(controller.read('n'), 0);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(paused(), isNull);
      await tester.pump(TramaDevToolsAgent.batch);
    });
  });

  group('conditional breakpoints', () {
    /// Runs `go` of shop/pay with [breakpoints], continuing every pause,
    /// and returns the pauses.
    Future<List<Map<String, Object?>>> run(
      WidgetTester tester,
      List<Map<String, Object?>> breakpoints, {
      void Function(Map<String, Object?> pause)? onPause,
    }) async {
      _call('hello');
      TramaController? controller;
      await tester.pumpWidget(
        TramaScope(
          trama: trama,
          child: plainApp(
            home: TramaScreen('shop/pay', onController: (c) => controller = c),
          ),
        ),
      );
      await _settle(tester);
      _call('setBreakpoints', {'breakpoints': jsonEncode(breakpoints)});
      final pauses = <Map<String, Object?>>[];
      await tester.runAsync(() async {
        var finished = false;
        final done = controller!
            .dispatch('go')
            .whenComplete(
              () => finished = true,
            );
        while (!finished) {
          await Future<void>.delayed(const Duration(milliseconds: 2));
          final pause = _call('paused')['data'] as Map<String, Object?>?;
          if (pause == null) continue;
          pauses.add(pause);
          onPause?.call(pause);
          _call('resume', {'mode': 'continue'});
        }
        await done;
      });
      await tester.pump(TramaDevToolsAgent.batch);
      return pauses;
    }

    List<Map<String, Object?>> breakpoints() => [
      for (final item in _call('breakpoints')['data']! as List)
        item as Map<String, Object?>,
    ];

    testWidgets('condition and hit count', (tester) async {
      final pauses = await run(tester, [
        {
          'id': 'no',
          'kind': 'action',
          'location': 'on.go[0]',
          'condition': 'total > 5 || args.value == false',
        },
        {'id': 'second', 'kind': 'action', 'name': 'set', 'hitCondition': '2'},
      ]);
      expect(
        [for (final pause in pauses) pause['location']],
        [
          'on.go[1].onError[0]',
        ],
      );
      // The name breakpoint is reached by the three `set` steps.
      expect([for (final item in breakpoints()) item['hits']], [0, 3]);
      // The condition read `args` without failing.
      expect(breakpoints().first['enabled'], isTrue);
    });

    testWidgets('a logpoint writes to the log and never stops', (
      tester,
    ) async {
      final pauses = await run(tester, [
        {
          'id': 'log',
          'kind': 'action',
          'location': 'on.go[0]',
          'logMessage': r'paying was ${paying}, total ${total}',
        },
      ]);
      expect(pauses, isEmpty);
      final logs = [
        for (final entry in _call('actions')['data']! as List)
          if ((entry as Map)['kind'] == 'log') entry,
      ];
      expect(logs.single['message'], 'paying was false, total 0');
    });

    testWidgets('an expression stops when it turns true', (tester) async {
      final pauses = await run(tester, [
        {'id': 'e', 'kind': 'expression', 'expression': 'paying'},
      ]);
      expect([for (final pause in pauses) pause['location']], ['on.go[1]']);
    });

    testWidgets('a state change stops after the step that wrote', (
      tester,
    ) async {
      final pauses = await run(tester, [
        {'id': 's', 'kind': 'state', 'path': 'total'},
      ]);
      expect(pauses.single['location'], 'on.go[2]');
      expect(pauses.single['reason'], 'state');
      expect((pauses.single['change']! as Map)['path'], 'total');
      expect((pauses.single['change']! as Map)['author'], 'step');
    });

    testWidgets('a failure stops before onError, with the error in scope', (
      tester,
    ) async {
      Object? type;
      final pauses = await run(
        tester,
        [
          {'id': 'f', 'kind': 'failure'},
          {'id': 'u', 'kind': 'failure', 'unhandledOnly': true},
        ],
        onPause: (pause) => type =
            (_call('eval', {'expression': 'error.type'})['data']!
                as Map)['value'],
      );
      expect(pauses.single['location'], 'on.go[1]');
      expect(pauses.single['reason'], 'failure');
      expect(pauses.single['breakpoint'], 'f');
      expect(type, 'http');
    });

    testWidgets('an expression that fails turns its breakpoint off', (
      tester,
    ) async {
      final pauses = await run(tester, [
        {'id': 'bad', 'kind': 'expression', 'expression': 'nope(1)'},
      ]);
      expect(pauses, isEmpty);
      final bad = breakpoints().single;
      expect(bad['enabled'], isFalse);
      expect(bad['error'], isNotNull);
    });

    testWidgets('wholeApp stops in the Dart debugger, not in trama', (
      tester,
    ) async {
      TramaDevToolsAgent.wholeAppPauses = 0;
      final seen = <String?>[];
      TramaDevToolsAgent.debugBreak = (pause) {
        seen.add(pause['location'] as String?);
        expect(TramaDevToolsAgent.pausedJson, contains('"wholeApp":true'));
        expect(
          jsonDecode(TramaDevToolsAgent.evalJson('paying')),
          containsPair('data', {'value': seen.length > 1}),
        );
        // A tool leaves its command before resuming the isolate.
        if (seen.length == 1) TramaDevToolsAgent.command = 'next';
      };
      addTearDown(() => TramaDevToolsAgent.debugBreak = null);
      final pauses = await run(tester, [
        {'id': 'w', 'kind': 'action', 'location': 'on.go[0]', 'wholeApp': true},
      ]);
      expect(pauses, isEmpty);
      expect(seen, ['on.go[0]', 'on.go[1]']);
      expect(TramaDevToolsAgent.wholeAppPauses, 2);
      expect(TramaDevToolsAgent.pausedJson, isNull);
      expect(breakpoints().single['hits'], 1);
      expect(
        jsonDecode(TramaDevToolsAgent.evalJson('paying')),
        containsPair('ok', false),
      );
    });
  });

  testWidgets('source maps put file:line next to steps; none without a map', (
    tester,
  ) async {
    _call('hello');
    TramaController? controller;
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(
          home: TramaScreen('shop/pay', onController: (c) => controller = c),
        ),
      ),
    );
    await _settle(tester);
    final agent = TramaDevToolsAgent.instance!;
    await tester.runAsync(() async {
      final map = await agent.handleAsync('sourceMap', {'screen': 'shop/pay'});
      expect((map['data']! as Map)['package'], 'shop_screens');
      final none = await agent.handleAsync('sourceMap', {
        'screen': 'shop/missing',
      });
      expect(none['data'], isNull);
      await controller!.dispatch('go');
    });
    await tester.pump(TramaDevToolsAgent.batch);

    final steps = [
      for (final entry in _call('actions')['data']! as List)
        if ((entry as Map)['kind'] == 'step') entry,
    ];
    final first = steps.firstWhere((step) => step['location'] == 'on.go[0]');
    expect(first['source'], {
      'package': 'shop_screens',
      'file': 'lib/screens/pay.dart',
      'line': 12,
      'column': 5,
    });
    final fetch = steps.firstWhere((step) => step['location'] == 'on.go[1]');
    expect(fetch.containsKey('source'), isFalse);

    expect(
      _call('locationsAt', {
        'file': 'lib/screens/pay.dart',
        'line': '30',
      })['data'],
      [
        {'screen': 'shop/pay', 'location': 'actions.finish[0]'},
      ],
    );
  });
}
