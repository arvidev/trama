// Creates a project with `trama create`, over the trama packages of this
// repository, runs it with the real `trama dev` on the headless Flutter test
// device, and drives its trama DevTools agent through the debugger tools of
// `trama mcp`, over the real VM service: sessions, state, writes, the tree,
// a breakpoint hit by a tap, eval, variables and resume. A probe in its
// main.dart taps "Say hello" when the test asks. Slow: run with
// `dart test -P dev`.
@Tags(['dev'])
@Timeout(Duration(minutes: 20))
library;

import 'dart:async';
import 'dart:io';

import 'package:dart_mcp/client.dart';
import 'package:path/path.dart' as p;
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/mcp/debugger.dart';
import 'package:trama_cli/src/mcp/server.dart';
import 'package:trama_cli/src/mcp/workspace.dart';

import 'support.dart';

/// Taps the first button of the screen whenever the file [tap] appears.
String _probe(String tap) =>
    '''
void main() {
  runApp(App(trama: buildTrama()));
  Timer.periodic(const Duration(milliseconds: 200), (_) {
    final file = File(${_quote(tap)});
    if (!file.existsSync()) return;
    file.deleteSync();
    void visit(Element element) {
      final widget = element.widget;
      if (widget is ButtonStyleButton) {
        widget.onPressed?.call();
        return;
      }
      element.visitChildElements(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildElements(visit);
  });
}''';

String _quote(String text) => "'${text.replaceAll(r'\', r'\\')}'";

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

String _text(CallToolResult result) => [
  for (final content in result.content)
    if (content is TextContent) content.text,
].join('\n');

void main() {
  test('the debugger tools drive a running app', () async {
    final parent = Directory.systemTemp.createTempSync('trama_mcp_e2e');
    addTearDown(() => parent.deleteSync(recursive: true));
    final create = await runInProcess(parent.path, [
      'create',
      'shop',
      '--layout=three',
      '--ci=none',
      '--platforms=web',
      '--local-packages',
      packagesRoot,
    ]);
    expect(create.exitCode, 0, reason: '${create.out}\n${create.err}');
    final root = p.join(parent.path, 'shop');
    final tap = p.join(parent.path, 'tap');
    final main = File(p.join(root, 'app', 'lib', 'main.dart'));
    main.writeAsStringSync(
      "import 'dart:async';\nimport 'dart:io';\n\n${main.readAsStringSync().replaceFirst('void main() => runApp(App(trama: buildTrama()));', _probe(tap))}",
    );

    final dev = await Process.start(Platform.resolvedExecutable, [
      'run',
      '--packages=${p.join(repositoryRoot, '.dart_tool', 'package_config.json')}',
      p.join(cliRoot, 'bin', 'trama.dart'),
      'dev',
      '--port',
      '0',
      '--',
      '-d',
      'flutter-tester',
    ], workingDirectory: root);
    final output = StringBuffer();
    dev.stdout.listen((data) => output.write(String.fromCharCodes(data)));
    dev.stderr.listen((data) => output.write(String.fromCharCodes(data)));
    addTearDown(dev.kill);

    final system = CliContext.system();
    final connection = await _connect(
      DebuggerToolset(
        projectRoot: root,
        workspace: McpWorkspace(
          CliContext(
            workingDirectory: root,
            environment: Platform.environment,
            out: StringBuffer(),
            err: StringBuffer(),
            runProcess: system.runProcess,
            dart: system.dart,
            flutter: system.flutter,
          ),
        ),
      ),
    );
    Future<Map<String, Object?>> json(
      String name, [
      Map<String, Object?> arguments = const {},
    ]) async {
      final result = await connection.callTool(
        CallToolRequest(name: name, arguments: arguments),
      );
      expect(result.isError, isNot(true), reason: '${_text(result)}\n$output');
      return result.structuredContent!;
    }

    // The app starts, then its agent with the first screen.
    final uriFile = File(p.join(root, 'app', vmServiceUriFile));
    final started = DateTime.now();
    Map<String, Object?>? sessions;
    while (sessions == null) {
      if (DateTime.now().difference(started) > const Duration(minutes: 8)) {
        fail('the app did not start:\n$output');
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!uriFile.existsSync()) continue;
      final result = await connection.callTool(
        CallToolRequest(name: 'trama_sessions'),
      );
      if (result.isError ?? false) continue;
      final data = result.structuredContent!['sessions']! as Map;
      if ((data['sessions']! as List).isNotEmpty) {
        sessions = result.structuredContent;
      }
    }
    final session =
        ((sessions['sessions']! as Map)['sessions']! as List).single as Map;
    expect(session['screen'], 'shop/home');

    final state = await json('trama_state', {'path': 'name'});
    expect(state['value'], '');
    await json('trama_write', {'path': 'name', 'value': 'Ada'});
    expect((await json('trama_state', {'path': 'name'}))['value'], 'Ada');

    final node = await json('trama_tree', {'node': 'greet'});
    expect((node['node']! as Map)['id'], 'greet');

    final breakpoints = await json('trama_breakpoints', {
      'add': [
        {'id': 'greet', 'kind': 'node', 'node': 'greet'},
      ],
    });
    expect(
      (breakpoints['breakpoints']! as List).single,
      containsPair('verified', true),
    );

    File(tap).writeAsStringSync('');
    final paused = await json('trama_wait_pause', {'timeout': 60});
    final pause = paused['paused']! as Map;
    expect(pause['reason'], 'breakpoint');
    expect(pause['breakpoint'], 'greet');
    // The place of the DSL, from the source map trama dev exported.
    expect(pause['source'], startsWith('screens/lib/screens/home.dart:'));

    final value = await json('trama_eval', {
      'expression': 'name',
      'frame': pause['frame'],
    });
    expect(value['result'], {'value': 'Ada'});
    final roots = await json('trama_variables', {'frame': pause['frame']});
    expect(
      [
        for (final variable in roots['variables']! as List)
          (variable as Map)['name'],
      ],
      contains('state'),
    );

    expect(await json('trama_resume'), {'resumed': true});
    final actions = await json('trama_actions', {'name': 'shop.toast'});
    expect(actions['total'], greaterThan(0), reason: '$actions');

    // A breakpoint that stops the whole app in the Dart debugger: the
    // commands of the agent wait, so the tools read it through evaluate.
    await json('trama_breakpoints', {
      'set': [
        {'id': 'whole', 'kind': 'node', 'node': 'greet', 'wholeApp': true},
      ],
    });
    File(tap).writeAsStringSync('');
    final stopped =
        (await json('trama_wait_pause', {'timeout': 60}))['paused']! as Map;
    expect(stopped['wholeApp'], isTrue);
    expect(stopped['breakpoint'], 'whole');
    expect(await json('trama_eval', {'expression': 'name'}), {
      'result': {'value': 'Ada'},
    });
    final waiting = await connection.callTool(
      CallToolRequest(name: 'trama_state'),
    );
    expect(waiting.isError, isTrue);
    expect(_text(waiting), contains('whole app is stopped'));
    expect(await json('trama_resume'), {'resumed': true});
    await json('trama_breakpoints', {'set': <Object?>[]});
    expect((await json('trama_state', {'path': 'name'}))['value'], 'Ada');

    // A breakpoint on the line of the DSL that writes the toast.
    final lines = File(
      p.join(root, 'screens', 'lib', 'screens', 'home.dart'),
    ).readAsLinesSync();
    final line = lines.indexWhere((text) => text.contains('toast(')) + 1;
    final byLine = await json('trama_breakpoints', {
      'set': [
        {
          'id': 'line',
          'kind': 'action',
          'location': 'screens/lib/screens/home.dart:$line',
        },
      ],
    });
    expect(
      (byLine['breakpoints']! as List).first,
      containsPair(
        'source',
        startsWith('screens/lib/screens/home.dart:$line:'),
      ),
    );
    File(tap).writeAsStringSync('');
    final atLine =
        (await json('trama_wait_pause', {'timeout': 60}))['paused']! as Map;
    expect(atLine['breakpoint'], 'line');
    expect(
      atLine['source'],
      startsWith('screens/lib/screens/home.dart:$line:'),
    );
    expect(await json('trama_resume'), {'resumed': true});

    dev.stdin.writeln('q');
    await dev.stdin.flush();
    await dev.exitCode.timeout(const Duration(minutes: 1));
  });
}
