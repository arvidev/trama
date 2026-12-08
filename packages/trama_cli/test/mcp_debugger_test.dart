import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_mcp/client.dart';
import 'package:path/path.dart' as p;
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/mcp/debugger.dart';
import 'package:trama_cli/src/mcp/server.dart';
import 'package:trama_cli/src/mcp/workspace.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/trama.dart'
    show
        Manifest,
        ManifestCandidate,
        ManifestEntry,
        Requirements,
        TramaSourceLocation,
        TramaSourceMap;

import 'support.dart';

/// The agent of an app in memory: two sessions, a state, breakpoints and
/// pauses, answering as `ext.trama.*` does.
final class _FakeApp implements TramaApp {
  _FakeApp({this.protocol = 1, this.sessions = 1});

  final int protocol;
  final int sessions;
  final calls = <(String, Map<String, String>)>[];
  final _events = StreamController<AppEvent>.broadcast();
  final _done = Completer<void>();
  var state = <String, Object?>{
    'cart': {
      'count': 2,
      'items': ['a', 'b'],
    },
    'password': '[REDACTED]',
  };
  var breakpoints = <Object?>[];
  Map<String, Object?>? paused;
  bool closed = false;

  Map<String, Object?> get pause => {
    'pause': 1,
    'reason': 'pause',
    'session': 1,
    'screen': 'shop/home',
    'location': 'root.on.pressed[0]',
    'stack': ['root.on.pressed[0]', 'actions.load[0]'],
    'previous': {'location': 'actions.load[0]', 'name': 'set'},
    'frame': 7,
  };

  void stop() => _done.complete();

  @override
  Future<Object?> call(
    String command, [
    Map<String, String> args = const {},
  ]) async {
    calls.add((command, args));
    return switch (command) {
      'hello' => {
        'protocol': protocol,
        'trama': '0.1.0',
        'capabilities': <Object?>[],
      },
      'sessions' => {
        'sessions': [
          for (var i = 1; i <= sessions; i++)
            {'id': i, 'screen': i == 1 ? 'shop/home' : 'shop/cart'},
        ],
        'groups': <Object?>[],
      },
      'load' => [
        {'id': 1, 'screen': args['screen'] ?? 'shop/home', 'origin': 'bundled'},
      ],
      'actions' => [
        {
          'seq': 1,
          'kind': 'step',
          'session': 1,
          'name': 'set',
          'location': 'root.on.pressed[0]',
          'trigger': {'id': 1, 'event': 'pressed', 'node': 'greet'},
        },
        {
          'seq': 2,
          'kind': 'service',
          'session': 1,
          'service': 'shop.api',
          'path': '/products',
          'status': 503,
          'error': 'http 503',
        },
        {'seq': 3, 'kind': 'step', 'session': 2, 'name': 'push'},
      ],
      'state' => {
        'session': int.parse(args['session']!),
        'state': state,
        'env': {
          'user': {'name': 'Ada'},
        },
        'params': <String, Object?>{},
      },
      'write' when args['path']!.startsWith('env') => throw const McpToolError(
        'env cannot be written',
      ),
      'write' => () {
        state = {
          ...state,
          args['path']!: jsonDecode(args['value']!),
        };
        return {'session': 1, 'state': state};
      }(),
      'tree' => {
        'session': 1,
        'root': {'id': '@root', 'type': 'column'},
      },
      'node' => {'session': 1, 'id': args['node'], 'json': <String, Object?>{}},
      'breakpoints' => breakpoints,
      'setBreakpoints' => breakpoints = [
        for (final breakpoint in jsonDecode(args['breakpoints']!) as List)
          {...breakpoint as Map, 'hits': 0, 'verified': true},
      ],
      'paused' => paused,
      'pauseAll' => () {
        Timer(const Duration(milliseconds: 50), () {
          paused = pause;
          _events.add((kind: 'trama:paused', data: pause));
        });
        return true;
      }(),
      'resume' => () {
        paused = null;
        return true;
      }(),
      'eval' => {'value': args['expression'] == 'cart.count' ? 2 : null},
      'variables' => {
        'path': args['path'],
        'total': 1,
        'variables': [
          {
            'name': 'state',
            'path': 'state',
            'value': 'Map(2)',
            'expandable': true,
          },
        ],
      },
      _ => throw McpToolError('unknown command $command'),
    };
  }

  @override
  Stream<AppEvent> get events => _events.stream;

  @override
  Future<void> get done => _done.future;

  @override
  Future<void> close() async => closed = true;
}

Future<ServerConnection> _connect(McpToolset toolset) async {
  final toServer = StreamController<String>();
  final toClient = StreamController<String>();
  final server = TramaMcpServer(
    StreamChannel.withCloseGuarantee(toServer.stream, toClient.sink),
    toolsets: [toolset],
  );
  final client = MCPClient(Implementation(name: 'test', version: '0.0.0'));
  final connection = client.connectServer(
    StreamChannel.withCloseGuarantee(toClient.stream, toServer.sink),
  );
  addTearDown(() async {
    await client.shutdown();
    await server.shutdown();
  });
  await connection.initialize(
    InitializeRequest(
      protocolVersion: ProtocolVersion.latestSupported,
      capabilities: client.capabilities,
      clientInfo: client.implementation,
    ),
  );
  connection.notifyInitialized(InitializedNotification());
  await server.initialized;
  return connection;
}

extension on ServerConnection {
  Future<CallToolResult> call(
    String name, [
    Map<String, Object?> arguments = const {},
  ]) => callTool(CallToolRequest(name: name, arguments: arguments));

  Future<Map<String, Object?>> json(
    String name, [
    Map<String, Object?> arguments = const {},
  ]) async {
    final result = await call(name, arguments);
    expect(result.isError, isNot(true), reason: _text(result));
    return result.structuredContent!;
  }
}

String _text(CallToolResult result) => [
  for (final content in result.content)
    if (content is TextContent) content.text,
].join('\n');

/// Expects the last command [app] got to be [call].
void expectCall(_FakeApp app, (String, Map<String, String>) call) {
  expect(app.calls.last.$1, call.$1);
  expect(app.calls.last.$2, call.$2);
}

void main() {
  test('webSocketUri turns the URI flutter run prints into the WebSocket '
      'one', () {
    expect(
      '${webSocketUri(Uri.parse('http://127.0.0.1:5000/abc=/'))}',
      'ws://127.0.0.1:5000/abc=/ws',
    );
    expect(
      '${webSocketUri(Uri.parse('http://127.0.0.1:5000/abc='))}',
      'ws://127.0.0.1:5000/abc=/ws',
    );
    expect(
      '${webSocketUri(Uri.parse('ws://127.0.0.1:5000/abc=/ws'))}',
      'ws://127.0.0.1:5000/abc=/ws',
    );
  });

  group('finding the app', () {
    test('without an app, the tools say how to start one', () async {
      final connection = await _connect(
        DebuggerToolset(projectRoot: temporary('trama_debugger').path),
      );
      final result = await connection.call('trama_sessions');
      expect(result.isError, isTrue);
      expect(_text(result), contains('start it with trama dev'));
    });

    test('the file trama dev writes, --vm-service and trama_connect', () async {
      final root = temporary('trama_debugger').path;
      File(p.join(root, vmServiceUriFile))
        ..createSync(recursive: true)
        ..writeAsStringSync('http://127.0.0.1:1111/a=/\n');
      final uris = <Uri>[];
      final apps = <_FakeApp>[];
      Future<TramaApp> connect(Uri uri) async {
        uris.add(uri);
        final app = _FakeApp();
        apps.add(app);
        return app;
      }

      final fromFile = await _connect(
        DebuggerToolset(projectRoot: root, connect: connect),
      );
      expect(await fromFile.json('trama_sessions'), {
        'sessions': {
          'sessions': [
            {'id': 1, 'screen': 'shop/home'},
          ],
          'groups': <Object?>[],
        },
      });
      expect(uris, [Uri.parse('http://127.0.0.1:1111/a=/')]);

      // The app stops: the next call connects again.
      apps.last.stop();
      await Future<void>.delayed(Duration.zero);
      expect(apps.last.closed, isTrue);
      await fromFile.json('trama_sessions');
      expect(uris, hasLength(2));

      final given = await _connect(
        DebuggerToolset(
          projectRoot: root,
          vmService: Uri.parse('http://127.0.0.1:2222/b=/'),
          connect: connect,
        ),
      );
      await given.json('trama_load');
      expect(uris.last, Uri.parse('http://127.0.0.1:2222/b=/'));

      final connected = await given.json('trama_connect', {
        'uri': 'http://127.0.0.1:3333/c=/',
      });
      expect(connected['uri'], 'http://127.0.0.1:3333/c=/');
      expect(connected['hello'], containsPair('protocol', 1));
      expect(apps[apps.length - 2].closed, isTrue);
    });

    test('an app of another protocol version is refused', () async {
      final connection = await _connect(
        DebuggerToolset(
          projectRoot: cliRoot,
          vmService: Uri.parse('http://127.0.0.1:1/a=/'),
          connect: (_) async => _FakeApp(protocol: 2),
        ),
      );
      final result = await connection.call('trama_sessions');
      expect(result.isError, isTrue);
      expect(_text(result), contains('protocol 2'));
    });
  });

  group('with an app', () {
    late _FakeApp app;
    late ServerConnection connection;

    setUp(() async {
      app = _FakeApp();
      connection = await _connect(
        DebuggerToolset(
          projectRoot: cliRoot,
          vmService: Uri.parse('http://127.0.0.1:1/a=/'),
          connect: (_) async => app,
        ),
      );
    });

    test('lists the tools of chapter 4', () async {
      final names = (await connection.listTools()).tools.map((t) => t.name);
      expect(names.toSet(), debuggerToolNames);
    });

    test('state, a path of it, and writes', () async {
      final state = await connection.json('trama_state');
      expect(
        (state['state']! as Map)['state'],
        containsPair('password', '[REDACTED]'),
      );
      expectCall(app, ('state', {'session': '1'}));
      expect(await connection.json('trama_state', {'path': 'cart.items.1'}), {
        'session': 1,
        'path': 'cart.items.1',
        'value': 'b',
      });
      expect(
        (await connection.json('trama_state', {
          'path': 'env.user.name',
        }))['value'],
        'Ada',
      );

      final written = await connection.json('trama_write', {
        'path': 'coupon',
        'value': {'code': 'WELCOME'},
      });
      expectCall(app, (
        'write',
        {'session': '1', 'path': 'coupon', 'value': '{"code":"WELCOME"}'},
      ));
      expect(
        ((written['state']! as Map)['state'] as Map)['coupon'],
        {'code': 'WELCOME'},
      );
      await connection.json('trama_write', {'path': 'n', 'value': 3});
      expect(app.calls.last.$2['value'], '3');
      final refused = await connection.call('trama_write', {
        'path': 'env.user',
        'value': 'x',
      });
      expect(refused.isError, isTrue);
      expect(_text(refused), 'env cannot be written');
    });

    test('with more than one screen open, the session is asked', () async {
      final many = await _connect(
        DebuggerToolset(
          projectRoot: cliRoot,
          vmService: Uri.parse('http://127.0.0.1:1/a=/'),
          connect: (_) async => _FakeApp(sessions: 2),
        ),
      );
      final result = await many.call('trama_tree');
      expect(result.isError, isTrue);
      expect(_text(result), contains('1 (shop/home), 2 (shop/cart)'));
      expect(
        await many.json('trama_tree', {'session': 2, 'node': 'pay'}),
        containsPair('node', containsPair('id', 'pay')),
      );
    });

    test('actions are filtered and paged', () async {
      final all = await connection.json('trama_actions');
      expect(all['total'], 3);
      expect(all['lastSeq'], 3);
      final errors = await connection.json('trama_actions', {'errors': true});
      expect(
        [for (final entry in errors['entries']! as List) (entry as Map)['seq']],
        [2],
      );
      final named = await connection.json('trama_actions', {
        'name': 'products',
      });
      expect(named['total'], 1);
      final recent = await connection.json('trama_actions', {
        'since': 1,
        'session': 2,
      });
      expect(recent['total'], 1);
      final last = await connection.json('trama_actions', {'limit': 1});
      expect((last['entries']! as List).single, containsPair('seq', 3));
    });

    test('breakpoints are set, added and removed by id', () async {
      expect(await connection.json('trama_breakpoints'), {
        'breakpoints': <Object?>[],
      });
      await connection.json('trama_breakpoints', {
        'set': [
          {'id': 'a', 'kind': 'node', 'node': 'pay'},
        ],
      });
      final added = await connection.json('trama_breakpoints', {
        'add': [
          {'id': 'b', 'kind': 'action', 'name': 'fetch', 'when': 'count > 1'},
        ],
      });
      expect(added['breakpoints'], [
        {'id': 'a', 'kind': 'node', 'node': 'pay', 'hits': 0, 'verified': true},
        {
          'id': 'b',
          'kind': 'action',
          'name': 'fetch',
          'when': 'count > 1',
          'hits': 0,
          'verified': true,
        },
      ]);
      // What the app answered (hits, verified) is not sent back.
      expect(app.calls.last.$2['breakpoints'], contains('"when"'));
      expect(app.calls.last.$2['breakpoints'], isNot(contains('hits')));
      expect(app.calls.last.$2['author'], 'mcp');
      final removed = await connection.json('trama_breakpoints', {
        'remove': ['a'],
      });
      expect((removed['breakpoints']! as List).single, containsPair('id', 'b'));
    });

    test('pause, wait for it, eval, variables and resume', () async {
      final timedOut = await connection.json('trama_wait_pause', {
        'timeout': 1,
      });
      expect(timedOut, {'paused': null, 'timedOut': true});

      final requested = await connection.json('trama_pause');
      expect(requested['requested'], isTrue);
      expect(
        app.calls.firstWhere((call) => call.$1 == 'pauseAll').$2,
        {'author': 'mcp'},
      );
      final paused = await connection.json('trama_wait_pause');
      expect(paused['paused'], containsPair('frame', 7));
      // Already paused: answers at once.
      expect(
        (await connection.json('trama_wait_pause'))['paused'],
        containsPair('pause', 1),
      );

      expect(
        await connection.json('trama_eval', {
          'expression': 'cart.count',
          'frame': 7,
        }),
        {
          'result': {'value': 2},
        },
      );
      expectCall(app, (
        'eval',
        {'expression': 'cart.count', 'frame': '7'},
      ));
      final variables = await connection.json('trama_variables', {
        'session': 1,
        'count': 10,
      });
      expect(variables['total'], 1);
      expectCall(app, (
        'variables',
        {'path': '', 'session': '1', 'count': '10'},
      ));

      final wrong = await connection.call('trama_resume', {'mode': 'over'});
      expect(wrong.isError, isTrue);
      expect(await connection.json('trama_resume', {'mode': 'next'}), {
        'resumed': true,
      });
      expectCall(app, ('resume', {'mode': 'next', 'author': 'mcp'}));
      expect(app.paused, isNull);
    });
  });

  group('places of the DSL', () {
    late String root;
    late File home;
    late _FakeApp app;
    late ServerConnection connection;

    TramaSourceLocation at(int line, int column) =>
        TramaSourceLocation('lib/home/home_screen.dart', line, column);

    setUp(() async {
      root = temporary('trama_debugger_maps').path;
      File(p.join(root, 'pubspec.yaml'))
          .writeAsStringSync('name: shop_screens\n');
      File(p.join(root, 'lib', 'shop_module.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'final class ShopModule extends TramaModule {}\n',
        );
      home = File(p.join(root, 'lib', 'home', 'home_screen.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('// home\n' * 30);
      final out = p.join(root, 'build', 'trama', 'shop');
      const file = 'files/home.0123456789ab.json';
      File(p.join(out, file))
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
      File(p.join(out, 'manifest.json')).writeAsStringSync(
        jsonEncode(
          Manifest(
            namespace: 'shop',
            package: 'shop_screens',
            screens: [
              ManifestEntry(
                id: 'shop/home',
                source: 'lib/home/home_screen.dart',
                candidates: [
                  ManifestCandidate(
                    file: file,
                    hash: '0123456789ab${'0' * 52}',
                    bytes: 2,
                    requires: Requirements(sdui: 1, expr: 1),
                  ),
                ],
              ),
            ],
          ).toJson(),
        ),
      );
      File(p.join(out, TramaSourceMap.pathFor(file))).writeAsStringSync(
        jsonEncode(
          TramaSourceMap(
            screen: 'shop/home',
            hash: '0123456789ab${'0' * 52}',
            package: 'shop_screens',
            sourceHash: {
              'lib/home/home_screen.dart': sha256(home.readAsBytesSync()),
            },
            locations: {
              'root.on.pressed[0]': [at(12, 9), at(25, 3)],
              'actions.load[0]': [at(20, 5)],
              '@node:greet': [at(12, 9)],
            },
          ).toJson(),
        ),
      );
      app = _FakeApp();
      final system = CliContext.system();
      connection = await _connect(
        DebuggerToolset(
          projectRoot: root,
          vmService: Uri.parse('http://127.0.0.1:1/a=/'),
          workspace: McpWorkspace(
            CliContext(
              workingDirectory: root,
              environment: const {},
              out: StringBuffer(),
              err: StringBuffer(),
              runProcess: system.runProcess,
              dart: system.dart,
              flutter: system.flutter,
            ),
          ),
          connect: (_) async => app,
        ),
      );
    });

    test('pauses carry the place of their step, stack and previous', () async {
      await connection.json('trama_pause');
      final pause =
          (await connection.json('trama_wait_pause'))['paused']! as Map;
      expect(pause['location'], 'root.on.pressed[0]');
      expect(pause['source'], 'lib/home/home_screen.dart:12:9');
      expect(pause['stackSource'], [
        'lib/home/home_screen.dart:12:9',
        'lib/home/home_screen.dart:20:5',
      ]);
      expect(
        (pause['previous']! as Map)['source'],
        'lib/home/home_screen.dart:20:5',
      );
    });

    test('the actions log carries the place of each step', () async {
      final entries =
          (await connection.json('trama_actions'))['entries']! as List;
      final step = entries.first as Map;
      expect(step['source'], 'lib/home/home_screen.dart:12:9');
      expect(
        (step['trigger']! as Map)['source'],
        'lib/home/home_screen.dart:12:9',
      );
      expect((entries[1] as Map).containsKey('source'), isFalse);
    });

    test('a breakpoint on a line of the DSL and on a node', () async {
      final added = await connection.json('trama_breakpoints', {
        'add': [
          {
            'id': 'h',
            'kind': 'action',
            'location': 'lib/home/home_screen.dart:11',
          },
          {'id': 'n', 'kind': 'node', 'node': 'greet'},
        ],
      });
      // Line 11 has no step: the next line below with one, 12, has it.
      expect(added['breakpoints'], [
        containsPair('source', 'lib/home/home_screen.dart:12:9'),
        containsPair('source', 'lib/home/home_screen.dart:12:9'),
      ]);
      final sent = jsonDecode(app.calls.last.$2['breakpoints']!) as List;
      expect(sent.first, {
        'id': 'h',
        'kind': 'action',
        'location': 'root.on.pressed[0]',
        'screen': 'shop/home',
      });
      expect(added.containsKey('warnings'), isFalse);

      final none = await connection.call('trama_breakpoints', {
        'add': [
          {
            'id': 'x',
            'kind': 'action',
            'location': 'lib/home/home_screen.dart:99',
          },
        ],
      });
      expect(none.isError, isTrue);
      expect(_text(none), contains('no step at lib/home/home_screen.dart:99'));
    });

    test('a DSL file changed since the export is a warning', () async {
      home.writeAsStringSync('// changed\n${home.readAsStringSync()}');
      final listed = await connection.json('trama_breakpoints', {
        'set': [
          {
            'id': 'h',
            'kind': 'action',
            'location': 'lib/home/home_screen.dart:12',
          },
        ],
      });
      expect(listed['warnings'], [
        contains('lib/home/home_screen.dart changed since the export'),
      ]);
      final pause = await connection.json('trama_pause');
      expect(pause.containsKey('warnings'), isFalse);
    });
  });
}
