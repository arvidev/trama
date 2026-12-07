@Timeout(Duration(minutes: 4))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_mcp/client.dart';
import 'package:path/path.dart' as p;
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:trama_cli/src/ai/skills.g.dart';
import 'package:trama_cli/src/commands/mcp.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/mcp/authoring.dart';
import 'package:trama_cli/src/mcp/docs.dart';
import 'package:trama_cli/src/mcp/server.dart';
import 'package:trama_cli/src/mcp/workspace.dart';

import 'support.dart';

/// A server over [toolsets] and a client connected to it in memory,
/// initialized. Shut down after the test.
Future<ServerConnection> _connect(List<McpToolset> toolsets) async {
  final toServer = StreamController<String>();
  final toClient = StreamController<String>();
  final server = TramaMcpServer(
    StreamChannel.withCloseGuarantee(toServer.stream, toClient.sink),
    toolsets: toolsets,
  );
  final client = MCPClient(Implementation(name: 'test', version: '0.0.0'));
  final connection = client.connectServer(
    StreamChannel.withCloseGuarantee(toClient.stream, toServer.sink),
  );
  addTearDown(() async {
    await client.shutdown();
    await server.shutdown();
  });
  final result = await connection.initialize(
    InitializeRequest(
      protocolVersion: ProtocolVersion.latestSupported,
      capabilities: client.capabilities,
      clientInfo: client.implementation,
    ),
  );
  expect(result.instructions, contains('trama_check'));
  connection.notifyInitialized(InitializedNotification());
  await server.initialized;
  return connection;
}

CliContext _context(String directory) {
  final system = CliContext.system();
  return CliContext(
    workingDirectory: directory,
    environment: Platform.environment,
    out: StringBuffer(),
    err: StringBuffer(),
    runProcess: system.runProcess,
    dart: system.dart,
    flutter: system.flutter,
  );
}

extension on ServerConnection {
  Future<CallToolResult> call(
    String name, [
    Map<String, Object?> arguments = const {},
  ]) => callTool(CallToolRequest(name: name, arguments: arguments));

  /// The structured content of a successful call of [name].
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

/// A tool added by [attach], as the debugger will once an app runs.
final class _LateToolset extends McpToolset {
  final attached = Completer<void>();

  @override
  List<McpTool> get tools => const [];

  @override
  Future<void> attach(McpToolHost host) async {
    host.add(
      McpTool(
        Tool(name: 'trama_state', inputSchema: Schema.object()),
        (_) => {'state': 'ok'},
      ),
    );
    attached.complete();
  }
}

void main() {
  group('server', () {
    test('lists the authoring tools, none of them reserved for the '
        'debugger', () async {
      final connection = await _connect([
        AuthoringToolset(McpWorkspace(_context(cliRoot))),
      ]);
      final tools = (await connection.listTools()).tools;
      expect(tools.map((tool) => tool.name), [
        'trama_screens',
        'trama_catalog',
        'trama_check',
        'trama_export',
        'trama_validate',
        'trama_explain',
        'trama_docs',
      ]);
      for (final tool in tools) {
        expect(debuggerToolNames, isNot(contains(tool.name)));
        expect(tool.description, isNotEmpty);
      }
    });

    test('a toolset adds tools once the client is initialized', () async {
      final late = _LateToolset();
      final connection = await _connect([late]);
      await late.attached.future;
      expect(
        (await connection.listTools()).tools.map((tool) => tool.name),
        contains('trama_state'),
      );
      expect(await connection.json('trama_state'), {'state': 'ok'});
    });

    test('arguments are checked against the input schema', () async {
      final connection = await _connect([
        AuthoringToolset(McpWorkspace(_context(cliRoot))),
      ]);
      final result = await connection.call('trama_explain');
      expect(result.isError, isTrue);
    });

    test('runMcp serves over byte streams and stops when the input '
        'ends', () async {
      final input = StreamController<List<int>>();
      final output = StreamController<List<int>>();
      final lines = output.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .asBroadcastStream();
      final done = runMcp(
        _context(cliRoot),
        input: input.stream,
        output: output.sink,
      );
      final first = lines.first;
      input.add(
        utf8.encode(
          '${jsonEncode({
            'jsonrpc': '2.0',
            'id': 1,
            'method': 'initialize',
            'params': {
              'protocolVersion': '2025-06-18',
              'capabilities': <String, Object?>{},
              'clientInfo': {'name': 'test', 'version': '0'},
            },
          })}\n',
        ),
      );
      final response = jsonDecode(await first) as Map<String, Object?>;
      expect(response['id'], 1);
      expect((response['result']! as Map)['serverInfo'], {
        'name': 'trama',
        'version': isNotEmpty,
      });
      await input.close();
      expect(await done, 0);
    });

    test('trama mcp with a missing --project exits with 64', () async {
      final run = await runInProcess(cliRoot, [
        'mcp',
        '--project',
        p.join(cliRoot, 'missing'),
      ]);
      expect(run.exitCode, 64);
      expect(run.err, contains('does not exist'));
    });
  });

  group('explain and docs', () {
    late ServerConnection connection;
    setUp(() async {
      connection = await _connect([
        AuthoringToolset(McpWorkspace(_context(cliRoot))),
      ]);
    });

    test('trama_explain explains a code and lists them for an unknown '
        'one', () async {
      final explained = await connection.json('trama_explain', {
        'code': 'unknown-identifier',
      });
      expect(explained['severity'], 'error');
      expect(explained['fix'], contains('state('));
      final unknown = await connection.call('trama_explain', {
        'code': 'my-rule',
      });
      expect(unknown.isError, isTrue);
      expect(_text(unknown), contains('unknown-component'));
    });

    test('trama_docs searches the site and the skills and reads a '
        'page', () async {
      final found = await connection.json('trama_docs', {
        'query': 'feed cursor loadMore',
        'limit': 3,
      });
      final results = found['results']! as List<Object?>;
      expect(results, hasLength(3));
      final pages = [for (final result in results) (result! as Map)['page']];
      expect(
        pages.any(
          (page) =>
              page == 'skills/trama-lists/SKILL.md' ||
              page == 'docs/guides/forms-and-lists.md',
        ),
        isTrue,
        reason: '$pages',
      );

      final page = await connection.json('trama_docs', {
        'page': 'skills/trama-forms/SKILL.md',
      });
      expect(page['text'], contains('name: trama-forms'));
      final missing = await connection.call('trama_docs', {'page': 'x.md'});
      expect(missing.isError, isTrue);
      final all = await connection.json('trama_docs');
      expect(all['pages'], contains('skills/trama-mcp/SKILL.md'));
    });
  });

  group('the docs index', () {
    test('splits pages at headings outside code blocks', () {
      final index = DocsIndex({
        'a.md':
            '---\ntitle: Forms\n---\n\nIntro.\n\n## Validators\n\n'
            '```dart\n## not a heading\n```\n\n### Server errors\n\ntext',
        'b.md': '# Lists\n\nfeeds and feeds',
      });
      expect(
        [for (final section in index.sections) section.heading],
        ['Forms', 'Validators', 'Server errors', 'Lists'],
      );
      expect(index.search('validators').first.heading, 'Validators');
      expect(index.search('feeds').single.page, 'b.md');
      expect(index.search('?'), isEmpty);
    });
  });

  group('on a screens package', () {
    late String root;
    late ServerConnection connection;

    setUpAll(() async {
      root = await prepareScreens(
        'screens_ok',
        p.join(Directory.systemTemp.createTempSync('trama_mcp').path, 'ok'),
      );
    });
    tearDownAll(() => Directory(root).parent.deleteSync(recursive: true));
    setUp(() async {
      connection = await _connect([
        AuthoringToolset(McpWorkspace(_context(root))),
      ]);
    });

    test('trama_screens lists the screens and their ids', () async {
      final json = await connection.json('trama_screens');
      final package = (json['packages']! as List).single as Map;
      expect(package['name'], 'screens_ok');
      expect(package['out'], 'build/trama');
      expect(package['screensFolder'], 'lib/screens');
      expect(package['screens'], [
        {
          'file': 'lib/screens/conta/perfil.dart',
          'id': 'ok/conta/perfil',
          'declaresScreen': true,
          'exported': false,
        },
        {
          'file': 'lib/screens/inicio.dart',
          'id': 'ok/inicio',
          'declaresScreen': true,
          'exported': false,
        },
      ]);
      final unknown = await connection.call('trama_check', {
        'package': 'other',
      });
      expect(unknown.isError, isTrue);
      expect(_text(unknown), contains('screens_ok'));
    });

    test('trama_catalog lists the contracts and describes one', () async {
      final all = await connection.json('trama_catalog');
      expect(all['components'], contains('filledButton'));
      expect(all['actions'], contains('app.toast'));
      final filtered = await connection.json('trama_catalog', {
        'query': 'formfield',
      });
      expect(filtered['components'], contains('textFormField'));
      expect(filtered['components'], isNot(contains('text')));

      final toast = await connection.json('trama_catalog', {
        'name': 'app.toast',
      });
      expect(toast, {
        'kind': 'action',
        'name': 'app.toast',
        'version': 1,
        'args': {
          'message': {'required': true, 'type': 'string'},
        },
      });
      final button = await connection.json('trama_catalog', {
        'name': 'filledButton',
      });
      expect(button['kind'], 'component');
      expect(button['events'], contains('pressed'));
      final missing = await connection.call('trama_catalog', {
        'name': 'filledbutton',
      });
      expect(missing.isError, isTrue);
      expect(_text(missing), contains('similar: filledButton'));
    });

    test('trama_check, trama_export dry run and real, then a clean '
        'check', () async {
      final stale = await connection.json('trama_check');
      expect(stale['exitCode'], 1);
      expect(
        [
          for (final problem in stale['problems']! as List)
            (problem as Map)['code'],
        ],
        everyElement('out-of-date'),
      );

      final dry = await connection.json('trama_export');
      expect(dry['exitCode'], 0);
      expect(dry['output'], contains('dry run, nothing written'));
      expect(Directory(p.join(root, 'build')).existsSync(), isFalse);

      final written = await connection.json('trama_export', {
        'dryRun': false,
        'formSchemas': 'build/forms',
      });
      expect(written['exitCode'], 0, reason: '$written');
      expect(written['output'], contains('screens exported'));
      expect(written['output'], contains('form schemas'));
      expect(
        File(p.join(root, 'build', 'trama', 'ok', 'manifest.json'))
            .existsSync(),
        isTrue,
      );

      final clean = await connection.json('trama_check');
      expect(clean, {'version': 1, 'exitCode': 0, 'problems': <Object?>[]});
      final screens = await connection.json('trama_screens');
      final listed =
          ((screens['packages']! as List).single as Map)['screens'] as List;
      expect(listed.last, containsPair('exported', true));
    });

    test('trama_validate checks a document against the catalog', () async {
      final valid = await connection.json('trama_validate', {
        'document': {
          'sdui': 1,
          'id': 'ok/x',
          'root': {
            'type': 'filledButton',
            'on': {
              'pressed': [
                {'do': 'app.toast', 'message': 'hi'},
              ],
            },
            'children': [
              {'type': 'text', 'data': 'Go'},
            ],
          },
        },
      });
      expect(valid, {'valid': true, 'exitCode': 0, 'problems': <Object?>[]});

      final invalid = await connection.json('trama_validate', {
        'document': {
          'sdui': 1,
          'id': 'ok/x',
          'root': {'type': 'map'},
        },
      });
      expect(invalid['valid'], isFalse);
      final problem = (invalid['problems']! as List).single as Map;
      expect(problem['code'], 'unknown-component');
      expect(problem['source'], 'document');
      expect(problem['path'], 'root');
    });
  });

  test('the embedded skills are the files of skills/', () {
    final folder = Directory(p.join(cliRoot, 'skills'));
    final files = {
      for (final entity in folder.listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.md'))
          p.split(p.relative(entity.path, from: folder.path)).join('/'): entity
              .readAsStringSync(),
    };
    expect(
      tramaSkills,
      files,
      reason: 'run: dart run tool/embed.dart in packages/trama_cli',
    );
  });

  test('every skill has a name, a description and a short body', () {
    final skills = {
      for (final MapEntry(:key, :value) in tramaSkills.entries)
        if (key.endsWith('/SKILL.md')) key.split('/').first: value,
    };
    expect(skills.keys, hasLength(7));
    for (final MapEntry(key: folder, value: text) in skills.entries) {
      final front = RegExp(
        r'^---\n(.*?)\n---\n',
        dotAll: true,
      ).firstMatch(text);
      expect(front, isNotNull, reason: folder);
      expect(front!.group(1), contains('name: $folder\n'));
      final description = RegExp(
        r'^description: (.+)$',
        multiLine: true,
      ).firstMatch(front.group(1)!)?.group(1);
      expect(description, isNotNull, reason: folder);
      expect(description!.length, lessThan(1024), reason: folder);
      expect(text.split('\n').length, lessThan(120), reason: folder);
      expect(text, isNot(contains('\u2014')), reason: folder);
    }
  });
}
