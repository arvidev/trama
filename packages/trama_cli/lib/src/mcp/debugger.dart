import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:vm_service/vm_service.dart' as vm;
import 'package:vm_service/vm_service_io.dart' as vm_io;

import '../dev/project.dart';
import 'server.dart';
import 'sources.dart';
import 'workspace.dart';

/// Where `trama dev` writes the VM service URI of the app it runs,
/// relative to the folder of the app, for `trama mcp` to find it.
const vmServiceUriFile = '.dart_tool/trama/vm_service_uri';

/// An event of the agent of a running app: its `kind` (`trama:paused`,
/// `trama:resumed`, `trama:log`...) and data.
typedef AppEvent = ({String kind, Map<String, Object?> data});

/// The trama agent of a running app, as `trama mcp` reaches it: its
/// `ext.trama.*` commands and its events. [VmServiceApp] is the real one;
/// tests give their own.
abstract interface class TramaApp {
  /// Runs `ext.trama.<command>` with [args] (texts, as the VM service
  /// sends them) and returns its `data`; an answer with `ok: false` is an
  /// [McpToolError] with its error.
  Future<Object?> call(String command, [Map<String, String> args]);

  /// The events the agent posts.
  Stream<AppEvent> get events;

  /// Completes when the connection ends (the app stopped).
  Future<void> get done;

  /// Closes the connection.
  Future<void> close();
}

/// [TramaApp] over the VM service of a debug or profile build.
final class VmServiceApp implements TramaApp {
  VmServiceApp._(this._service, this._isolate);

  /// Connects to the VM service at [uri] (the `http://.../<code>=/` that
  /// `flutter run` prints, or its `ws://.../ws` form) and finds the
  /// isolate with the trama agent, waiting up to [wait] for it to start
  /// (it starts with the first trama screen).
  static Future<VmServiceApp> connect(
    Uri uri, {
    Duration wait = const Duration(seconds: 10),
  }) async {
    final vm.VmService service;
    try {
      service = await vm_io.vmServiceConnectUri('${webSocketUri(uri)}');
    } on Object catch (error) {
      throw McpToolError(
        'could not connect to the VM service at $uri ($error); is the app '
        'still running?',
      );
    }
    try {
      final added = Completer<String>();
      final subscription = service.onIsolateEvent.listen((event) {
        if (event.kind == vm.EventKind.kServiceExtensionAdded &&
            event.extensionRPC == 'ext.trama.hello' &&
            !added.isCompleted) {
          added.complete(event.isolate!.id!);
        }
      });
      await service.streamListen(vm.EventStreams.kIsolate);
      String? isolate;
      for (final ref in (await service.getVM()).isolates ?? <vm.IsolateRef>[]) {
        final found = await service.getIsolate(ref.id!);
        if (found.extensionRPCs?.contains('ext.trama.hello') ?? false) {
          isolate = ref.id;
          break;
        }
      }
      isolate ??= await added.future.timeout(
        wait,
        onTimeout: () => throw const McpToolError(
          'the app has no trama agent: it starts with the first trama '
          'screen, only in debug and profile builds',
        ),
      );
      await subscription.cancel();
      final app = VmServiceApp._(service, isolate);
      await service.streamListen(vm.EventStreams.kExtension);
      return app;
    } on Object {
      await service.dispose();
      rethrow;
    }
  }

  final vm.VmService _service;
  final String _isolate;

  /// The library of the statics a tool reads while the whole app is
  /// stopped in the Dart debugger.
  static const agentLibrary = 'package:trama_flutter/src/devtools/agent.dart';

  String? _library;

  @override
  Future<Object?> call(
    String command, [
    Map<String, String> args = const {},
  ]) async {
    if (await _stoppedByTrama()) return _whileStopped(command, args);
    final vm.Response response;
    try {
      response = await _service.callServiceExtension(
        'ext.trama.$command',
        isolateId: _isolate,
        args: args,
      );
    } on vm.RPCError catch (error) {
      throw McpToolError('ext.trama.$command failed: ${error.message}');
    }
    final json = response.json ?? const <String, Object?>{};
    if (json['ok'] == true) return json['data'];
    throw McpToolError('${json['error'] ?? 'ext.trama.$command failed'}');
  }

  /// Whether a breakpoint with `wholeApp` stopped the isolate in the Dart
  /// debugger: then the `ext.trama.*` commands wait until it resumes, and
  /// the statics of the agent answer instead.
  Future<bool> _stoppedByTrama() async {
    final isolate = await _service.getIsolate(_isolate);
    final kind = isolate.pauseEvent?.kind;
    if (kind == null ||
        kind == vm.EventKind.kResume ||
        kind == vm.EventKind.kNone) {
      return false;
    }
    if (_library == null) {
      for (final library in isolate.libraries ?? <vm.LibraryRef>[]) {
        if (library.uri == agentLibrary) _library = library.id;
      }
    }
    if (_library == null) return false;
    return await _evaluate('TramaDevToolsAgent.pausedJson') != null;
  }

  /// Answers [command] while the whole app is stopped, through `evaluate`
  /// on the statics of the agent (the protocol: Pausing the whole app).
  Future<Object?> _whileStopped(
    String command,
    Map<String, String> args,
  ) async {
    Object? answer(String? json) {
      final decoded = json == null ? null : jsonDecode(json);
      if (decoded is Map && decoded['ok'] == true) return decoded['data'];
      throw McpToolError(
        '${decoded is Map ? decoded['error'] : 'no answer from the app'}',
      );
    }

    switch (command) {
      case 'hello':
        return {'protocol': 1, 'wholeApp': true};
      case 'paused':
        final json = await _evaluate('TramaDevToolsAgent.pausedJson');
        return json == null ? null : jsonDecode(json);
      case 'eval':
        final expression = _dart(args['expression'] ?? '');
        return answer(
          await _evaluate('TramaDevToolsAgent.evalJson($expression)'),
        );
      case 'variables':
        final path = _dart(args['path'] ?? '');
        return answer(
          await _evaluate('TramaDevToolsAgent.variablesJson($path)'),
        );
      case 'resume':
        final mode = _dart(args['mode'] ?? 'continue');
        await _evaluate('TramaDevToolsAgent.command = $mode');
        await _service.resume(_isolate);
        return true;
      default:
        throw const McpToolError(
          'the whole app is stopped in the Dart debugger (a breakpoint with '
          'wholeApp): until trama_resume, only trama_wait_pause, trama_eval '
          'and trama_variables answer',
        );
    }
  }

  /// [text] as a Dart string literal.
  static String _dart(String text) => jsonEncode(text).replaceAll(r'$', r'\$');

  /// Evaluates [expression] in [agentLibrary] and gives the string it
  /// returns, or `null`.
  Future<String?> _evaluate(String expression) async {
    final result = await _service.evaluate(_isolate, _library!, expression);
    if (result is vm.ErrorRef) {
      throw McpToolError('could not read the stopped app: ${result.message}');
    }
    if (result is! vm.InstanceRef || result.kind == vm.InstanceKind.kNull) {
      return null;
    }
    if (result.valueAsStringIsTruncated ?? false) {
      final full = await _service.getObject(
        _isolate,
        result.id!,
        count: result.length,
      );
      if (full is vm.Instance) return full.valueAsString;
    }
    return result.valueAsString;
  }

  @override
  Stream<AppEvent> get events => _service.onExtensionEvent
      .where((event) => event.extensionKind?.startsWith('trama:') ?? false)
      .map(
        (event) => (
          kind: event.extensionKind!,
          data: event.extensionData?.data ?? const <String, Object?>{},
        ),
      );

  @override
  Future<void> get done => _service.onDone;

  @override
  Future<void> close() => _service.dispose();
}

/// The WebSocket URI of the VM service at [uri]: `http://host:port/code=/`
/// becomes `ws://host:port/code=/ws`.
Uri webSocketUri(Uri uri) {
  if (uri.scheme == 'ws' || uri.scheme == 'wss') return uri;
  final path = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
  return uri.replace(
    scheme: uri.scheme == 'https' ? 'wss' : 'ws',
    path: '${path}ws',
  );
}

/// The tools of chapter 4 of the DevTools spec: read, pause and edit a
/// running app through its trama agent. Values come redacted by the app.
///
/// The app is the one of [vmService], else the one `trama dev` runs for
/// the project at [projectRoot] (it writes [vmServiceUriFile]), else the
/// one `trama_connect` names. [connect] opens the connection
/// ([VmServiceApp.connect] by default).
final class DebuggerToolset extends McpToolset {
  /// The debugger of the app of [vmService] or of the project at
  /// [projectRoot].
  DebuggerToolset({
    required this.projectRoot,
    this.vmService,
    McpWorkspace? workspace,
    Future<TramaApp> Function(Uri uri)? connect,
  }) : _connect = connect ?? VmServiceApp.connect,
       _sources = SourceMaps(workspace, projectRoot);

  /// The source maps of the export of the project: the places of the DSL
  /// of the steps the app reports.
  final SourceMaps _sources;

  /// The folder `trama mcp` runs for.
  final String projectRoot;

  /// The VM service given with `--vm-service`.
  final Uri? vmService;

  final Future<TramaApp> Function(Uri uri) _connect;

  /// The connections to the apps, by the URI of their VM service: a cache,
  /// never a session. Every call says which app it is about (its "app"
  /// argument, else the app of --vm-service or of trama dev), so no call
  /// depends on what an earlier one left here.
  final _apps = <String, TramaApp>{};

  /// The "app" argument of the call that runs in this zone.
  static const _appKey = #trama.mcp.app;

  /// The file `trama dev` writes with the URI of the app, when the project
  /// has one.
  String? get uriFile {
    String app;
    try {
      app = DevProject.find(projectRoot).app;
    } on FormatException {
      app = projectRoot;
    }
    final file = p.join(app, vmServiceUriFile);
    return File(file).existsSync() ? file : null;
  }

  /// The app a call is about: [uri] (trama_connect), the "app" argument
  /// of the call, the app of --vm-service or the one trama dev runs.
  Uri? _target([Uri? uri]) {
    if (uri != null) return uri;
    final given = Zone.current[_appKey];
    if (given is String && given.isNotEmpty) {
      final parsed = Uri.tryParse(given);
      if (parsed == null || !parsed.hasScheme) {
        throw McpToolError(
          '"app" is not a VM service URI: $given (trama_connect returns it)',
        );
      }
      return parsed;
    }
    return vmService ?? _fromFile();
  }

  /// The connection to the app of [_target]: the one already open, or a
  /// new one (always new when [uri] is given, to reconnect).
  Future<(Uri, TramaApp)> _ensure([Uri? uri]) async {
    final target = _target(uri);
    if (target == null) {
      throw const McpToolError(
        'no running app: start it with trama dev (it tells trama mcp where '
        'the app is), or pass "uri" to trama_connect: the VM service URI '
        'flutter run prints ("A Dart VM Service ... is available at: '
        'http://127.0.0.1:<port>/<code>=/")',
      );
    }
    final key = '$target';
    final current = _apps[key];
    if (current != null && uri == null) return (target, current);
    await _apps.remove(key)?.close();
    final app = await _connect(target);
    final hello = await app.call('hello');
    if (hello is! Map || hello['protocol'] != 1) {
      await app.close();
      throw McpToolError(
        'the app speaks the trama DevTools protocol ${hello is Map ? hello['protocol'] : '?'}, '
        'this trama mcp speaks 1: use the trama_cli of the version of the app',
      );
    }
    _apps[key] = app;
    unawaited(
      app.done.then((_) {
        if (identical(_apps[key], app)) {
          _apps.remove(key);
          unawaited(app.close());
        }
      }),
    );
    return (target, app);
  }

  Uri? _fromFile() {
    final file = uriFile;
    if (file == null) return null;
    final text = File(file).readAsStringSync().trim();
    return text.isEmpty ? null : Uri.tryParse(text);
  }

  @override
  Future<void> close() async {
    final apps = [..._apps.values];
    _apps.clear();
    for (final app in apps) {
      await app.close();
    }
  }

  Future<Object?> _call(
    String command, [
    Map<String, String> args = const {},
  ]) async => (await _ensure()).$2.call(command, args);

  /// The session of [arguments], or the only session open.
  Future<String> _session(Map<String, Object?> arguments) async {
    final given = arguments['session'];
    if (given != null) return '$given';
    final data = await _call('sessions');
    final sessions = data is Map ? data['sessions'] : null;
    final list = sessions is List ? sessions : const <Object?>[];
    if (list.length == 1 && list.single is Map) {
      return '${(list.single as Map)['id']}';
    }
    throw McpToolError(
      list.isEmpty
          ? 'the app has no trama screen open'
          : 'the app has ${list.length} sessions; pass "session": '
                '${[for (final s in list)
                  if (s is Map) '${s['id']} (${s['screen']})'].join(', ')}',
    );
  }

  static Map<String, Object?> _wrap(String key, Object? value) => {key: value};

  static final _sessionSchema = Schema.int(
    description:
        'The id of a session (trama_sessions); needed only when more than '
        'one screen is open.',
  );

  static final _frameSchema = Schema.int(
    description: 'The frame of a pause (trama_wait_pause), to read its step.',
  );

  static const _redacted =
      ' Values come redacted by the app (sensitive state, secrets).';

  static final _appSchema = Schema.string(
    description:
        'The app, as trama_connect returns it (the URI of its VM service); '
        'without it, the app of --vm-service or the one trama dev runs.',
  );

  @override
  List<McpTool> get tools => [
    for (final tool in _tools)
      if (tool.name == 'trama_connect')
        tool
      else
        McpTool(
          Tool(
            name: tool.name,
            description: tool.definition.description,
            inputSchema: Schema.withProperty(
              tool.definition.inputSchema,
              'app',
              _appSchema,
            ),
            annotations: tool.definition.annotations,
          ),
          (arguments) => runZoned(
            () => tool.handler(arguments),
            zoneValues: {_appKey: arguments['app']},
          ),
        ),
  ];

  List<McpTool> get _tools => [
    McpTool(
      Tool(
        name: 'trama_connect',
        description:
            'Connects to a running app (debug or profile) through its VM '
            'service and lists its screens. Without "uri", the app trama '
            'dev runs for this project. The other debugger tools connect '
            'by themselves; use this one for another app or to reconnect.',
        inputSchema: Schema.object(
          properties: {
            'uri': Schema.string(
              description:
                  'The VM service URI flutter run prints, as '
                  'http://127.0.0.1:<port>/<code>=/',
            ),
          },
        ),
      ),
      (arguments) async {
        final uri = arguments['uri'] as String?;
        final (target, app) = await _ensure(
          uri == null ? null : Uri.parse(uri),
        );
        return {
          'app': '$target',
          'hello': await app.call('hello'),
          'sessions': await app.call('sessions'),
        };
      },
    ),
    McpTool(
      Tool(
        name: 'trama_sessions',
        description:
            'The trama screens open in the app (sessions, fragments, '
            'shared state groups), with load times and validation issues.',
        inputSchema: Schema.object(),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      (_) async => _wrap('sessions', await _call('sessions')),
    ),
    McpTool(
      Tool(
        name: 'trama_load',
        description:
            'How each screen loaded: time per stage, origin (memory, cache, '
            'bundled, network), 304, hash, the candidates and why one was '
            'chosen, failures.',
        inputSchema: Schema.object(
          properties: {'screen': Schema.string(description: 'A screen id.')},
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) async => _wrap(
        'loads',
        await _call('load', {
          if (arguments['screen'] case final String screen) 'screen': screen,
        }),
      ),
    ),
    McpTool(
      Tool(
        name: 'trama_actions',
        description:
            'The last action steps, requests, navigations, state changes, '
            'emits and errors of the app, newest last; steps carry '
            '"source", the place of the DSL (file:line:column).$_redacted',
        inputSchema: Schema.object(
          properties: {
            'session': _sessionSchema,
            'name': Schema.string(
              description:
                  'Only entries whose action, service, path or state path '
                  'contains this text.',
            ),
            'errors': Schema.bool(description: 'Only failures.'),
            'since': Schema.int(
              description: 'Only entries with a larger seq (from lastSeq).',
            ),
            'limit': Schema.int(
              description: 'At most this many (default 50).',
              minimum: 1,
              maximum: 2000,
            ),
          },
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      _actions,
    ),
    McpTool(
      Tool(
        name: 'trama_state',
        description:
            'The state, env and params of a screen, or the value at '
            '"path" (as cart.items.0, or env.user).$_redacted',
        inputSchema: Schema.object(
          properties: {'session': _sessionSchema, 'path': Schema.string()},
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      _state,
    ),
    McpTool(
      Tool(
        name: 'trama_write',
        description:
            'Writes a state path of a screen, through the state middlewares '
            'of the app (a veto changes nothing); logged with the author '
            'tool. env and params cannot be written.',
        inputSchema: Schema.object(
          properties: {
            'session': _sessionSchema,
            'path': Schema.string(description: 'As cart.count.'),
            'value': Schema.any(description: 'Any JSON value.'),
          },
          required: ['path', 'value'],
        ),
      ),
      (arguments) async {
        final session = await _session(arguments);
        return _wrap(
          'state',
          await _call('write', {
            'session': session,
            'path': arguments['path']! as String,
            'value': jsonEncode(arguments['value']),
          }),
        );
      },
    ),
    McpTool(
      Tool(
        name: 'trama_tree',
        description:
            'The node tree of a screen: types, if and for, how many '
            'instances, rebuild counts and their reason, errors. With '
            '"node", that node with its JSON and the values of its props '
            'now.$_redacted',
        inputSchema: Schema.object(
          properties: {
            'session': _sessionSchema,
            'node': Schema.string(description: 'A node id.'),
          },
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) async {
        final session = await _session(arguments);
        final node = arguments['node'] as String?;
        return _wrap(
          node == null ? 'tree' : 'node',
          await _call(node == null ? 'tree' : 'node', {
            'session': session,
            'node': ?node,
          }),
        );
      },
    ),
    McpTool(
      Tool(
        name: 'trama_breakpoints',
        description:
            'Lists, sets, adds and removes breakpoints. A breakpoint is '
            '{"id", "kind"} plus: "action" with "location" (exact) or "name" '
            '(the do of the step); "node" with "node" (before the first step '
            'of any handler of the node); "expression" with "expression" '
            '(stops where it turns true; "mode": "always" while it is true); '
            '"state" with "path" (after a write under it); "failure" '
            '(when a step fails; "unhandledOnly"). Any kind takes "screen", '
            '"condition" (an expression), "hitCondition" ("3", "%3", ">=3"), '
            '"logMessage" (a logpoint: logs "...\${expr}..." and does not '
            'stop), "wholeApp" (stops the whole app in the Dart debugger) '
            'and "enabled". Answers each with hits, verified and error (a '
            'failing expression turns it off). An action breakpoint also '
            'takes "location": "lib/home/home_screen.dart:42" (a line of the '
            'DSL, from the project or the screens package): it becomes one '
            'breakpoint per step written there (ids <id>, <id>@2...), found '
            'in the source maps of the export. Answers carry "source", the '
            'place of the DSL.',
        inputSchema: Schema.object(
          properties: {
            'set': Schema.list(
              description: 'Replaces every breakpoint.',
              items: Schema.object(additionalProperties: true),
            ),
            'add': Schema.list(
              description: 'Adds (or replaces, by id) these.',
              items: Schema.object(additionalProperties: true),
            ),
            'remove': Schema.list(
              description: 'Removes these ids.',
              items: Schema.string(),
            ),
          },
        ),
      ),
      _breakpoints,
    ),
    McpTool(
      Tool(
        name: 'trama_pause',
        description:
            'Pauses trama at the next step of any sequence (the UI and '
            'timers go on). Then trama_wait_pause gives the frame.',
        inputSchema: Schema.object(),
      ),
      (_) async => {
        'requested': await _call('pauseAll', _author),
        'paused': _pause(await _call('paused')),
      },
    ),
    McpTool(
      Tool(
        name: 'trama_resume',
        description:
            'Ends the pause: continue, or next (the next step of the same '
            'list or a shallower one), in (also inside run, if, onError, '
            'finally) or out (the next step of a shallower list).',
        inputSchema: Schema.object(
          properties: {
            'mode': Schema.string(
              description: 'continue (default), next, in or out.',
            ),
            'session': _sessionSchema,
          },
        ),
      ),
      (arguments) async {
        final mode = (arguments['mode'] as String?) ?? 'continue';
        if (!const {'continue', 'next', 'in', 'out'}.contains(mode)) {
          throw McpToolError(
            '"mode" is continue, next, in or out, not "$mode"',
          );
        }
        return {
          'resumed': await _call('resume', {
            'mode': mode,
            ..._author,
            if (arguments['session'] != null)
              'session': '${arguments['session']}',
          }),
        };
      },
    ),
    McpTool(
      Tool(
        name: 'trama_wait_pause',
        description:
            'Waits for the next pause (a breakpoint, a step of next/in/out, '
            'trama_pause), up to "timeout" seconds, and returns it (with '
            'wholeApp: true when the whole app is stopped; then only this '
            'tool, trama_eval, trama_variables and trama_resume answer): where '
            'it stopped, the stack, the arguments and locals of the step, '
            'the result of the step before and the frame for trama_eval '
            'and trama_variables, with "source" and "stackSource", the '
            'places of the DSL (file:line:column). Answers at once when '
            'already paused.'
            '$_redacted',
        inputSchema: Schema.object(
          properties: {
            'timeout': Schema.int(
              description: 'Seconds (default 30).',
              minimum: 1,
              maximum: 600,
            ),
          },
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      _waitPause,
    ),
    McpTool(
      Tool(
        name: 'trama_eval',
        description:
            'Evaluates an expression of the trama language in the scope of '
            'the paused step (or "frame"), or of a screen ("session").'
            '$_redacted',
        inputSchema: Schema.object(
          properties: {
            'expression': Schema.string(description: 'As cart.total * 2.'),
            'frame': _frameSchema,
            'session': _sessionSchema,
          },
          required: ['expression'],
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) async => _wrap(
        'result',
        await _call('eval', {
          'expression': arguments['expression']! as String,
          ..._scope(arguments),
        }),
      ),
    ),
    McpTool(
      Tool(
        name: 'trama_variables',
        description:
            'The variables of the paused step (or "frame") or of a screen '
            '("session"), page by page: an empty "path" gives the roots '
            '(locals, state, env, params); each child has the path of its '
            'own children.$_redacted',
        inputSchema: Schema.object(
          properties: {
            'path': Schema.string(description: 'As state.cart.items.0.'),
            'frame': _frameSchema,
            'session': _sessionSchema,
            'offset': Schema.int(minimum: 0),
            'count': Schema.int(minimum: 1, maximum: 1000),
          },
        ),
        annotations: const ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) async {
        final data = await _call('variables', {
          'path': (arguments['path'] as String?) ?? '',
          ..._scope(arguments),
          if (arguments['offset'] != null) 'offset': '${arguments['offset']}',
          if (arguments['count'] != null) 'count': '${arguments['count']}',
        });
        return data is Map<String, Object?> ? data : _wrap('variables', data);
      },
    ),
  ];

  /// Tells the app that `trama mcp` paused, resumed or set the
  /// breakpoints, so the DevTools tab shows it.
  static const _author = {'author': 'mcp'};

  static Map<String, String> _scope(Map<String, Object?> arguments) => {
    if (arguments['frame'] != null) 'frame': '${arguments['frame']}',
    if (arguments['session'] != null) 'session': '${arguments['session']}',
  };

  Future<Map<String, Object?>> _actions(Map<String, Object?> arguments) async {
    final data = await _call('actions');
    final all = [
      if (data is List)
        for (final entry in data)
          if (entry is Map<String, Object?>) entry,
    ];
    final session = arguments['session'];
    final name = (arguments['name'] as String?)?.toLowerCase();
    final since = arguments['since'] as int?;
    final errors = arguments['errors'] == true;
    final limit = (arguments['limit'] as int?) ?? 50;
    final picked = [
      for (final entry in all)
        if ((session == null || '${entry['session']}' == '$session') &&
            (since == null || ((entry['seq'] as num?) ?? 0) > since) &&
            (!errors ||
                entry['kind'] == 'error' ||
                entry['status'] == 'error' ||
                entry['error'] != null) &&
            (name == null ||
                [
                  entry['name'],
                  entry['service'],
                  entry['path'],
                  entry['action'],
                ].any(
                  (value) => '${value ?? ''}'.toLowerCase().contains(name),
                )))
          entry,
    ];
    final shown = picked.length > limit
        ? picked.sublist(picked.length - limit)
        : picked;
    final screens = await _screens();
    return _withWarnings({
      'total': picked.length,
      'entries': [
        for (final entry in shown)
          _entry(entry, screens['${entry['session']}']),
      ],
      'lastSeq': all.isEmpty ? null : all.last['seq'],
    });
  }

  /// The screen of each session, by id.
  Future<Map<String, String>> _screens() async {
    final data = await _call('sessions');
    final sessions = data is Map ? data['sessions'] : null;
    return {
      if (sessions is List)
        for (final session in sessions)
          if (session is Map && session['screen'] is String)
            '${session['id']}': session['screen'] as String,
    };
  }

  /// [entry] of the actions log with `source`, the place of the DSL of
  /// its step, and of its trigger.
  Map<String, Object?> _entry(Map<String, Object?> entry, String? screen) {
    final source = _sources.step(screen, entry['location']);
    final trigger = entry['trigger'];
    final triggerSource = trigger is Map
        ? (_sources.step(screen, trigger['location']) ??
              _sources.node(screen, trigger['node']))
        : null;
    return {
      ...entry,
      'source': ?source,
      if (triggerSource != null && trigger is Map)
        'trigger': {...trigger, 'source': triggerSource},
    };
  }

  /// [pause] with `source` (where its step was written), `stackSource`
  /// (one place per item of `stack`, `null` when unknown) and the
  /// `source` of `previous`.
  Object? _pause(Object? pause) {
    if (pause is! Map) return pause;
    final screen = pause['screen'] as String?;
    final stack = pause['stack'];
    final previous = pause['previous'];
    final source = _sources.step(screen, pause['location']);
    return {
      ...pause,
      'source': ?source,
      if (stack is List)
        'stackSource': [
          for (final location in stack) _sources.step(screen, location),
        ],
      if (previous is Map)
        'previous': {
          ...previous,
          'source': ?_sources.step(screen, previous['location']),
        },
    };
  }

  /// [result] with the warnings of stale source maps, if any.
  Map<String, Object?> _withWarnings(Map<String, Object?> result) {
    final warnings = _sources.takeWarnings();
    return {...result, if (warnings.isNotEmpty) 'warnings': warnings};
  }

  /// [breakpoint] with `source`: the place of its step or node, when the
  /// screen is known or only one screen has it.
  Map<String, Object?> _breakpoint(Object? breakpoint) {
    if (breakpoint is! Map) return {'breakpoint': breakpoint};
    final map = {
      for (final MapEntry(:key, :value) in breakpoint.entries) '$key': value,
    };
    String? screenOf(String location) {
      final screen = map['screen'];
      if (screen is String) return screen;
      final screens = _sources.screensWith(location);
      return screens.length == 1 ? screens.single : null;
    }

    final String? source = switch (map['kind']) {
      'action' when map['location'] is String => _sources.step(
        screenOf(map['location']! as String),
        map['location'],
      ),
      'node' when map['node'] is String => _sources.node(
        screenOf('@node:${map['node']}'),
        map['node'],
      ),
      _ => null,
    };
    return {...map, 'source': ?source};
  }

  static final _fileLine = RegExp(r'^(.+\.dart):(\d+)(?::\d+)?$');

  /// [breakpoints] with every action breakpoint whose `location` is
  /// `file:line` turned into one breakpoint per step written there (ids
  /// `<id>`, `<id>@2`...), each for its screen.
  List<Map<String, Object?>> _resolve(List<Map<String, Object?>> breakpoints) {
    final resolved = <Map<String, Object?>>[];
    for (final breakpoint in breakpoints) {
      final location = breakpoint['location'];
      final match = location is String && breakpoint['kind'] == 'action'
          ? _fileLine.firstMatch(location)
          : null;
      if (match == null) {
        resolved.add(breakpoint);
        continue;
      }
      final steps = _sources.stepsAt(
        match[1]!,
        int.parse(match[2]!),
        screen: breakpoint['screen'] as String?,
      );
      if (steps.isEmpty) {
        throw McpToolError(
          'no step at $location in the source maps of the export; export '
          'the screens (trama dev does it on save) or pick another line',
        );
      }
      for (var i = 0; i < steps.length; i++) {
        resolved.add({
          ...breakpoint,
          'id': i == 0 ? breakpoint['id'] : '${breakpoint['id']}@${i + 1}',
          'location': steps[i].location,
          'screen': steps[i].screen,
        });
      }
    }
    return resolved;
  }

  Future<Map<String, Object?>> _state(Map<String, Object?> arguments) async {
    final session = await _session(arguments);
    final data = await _call('state', {'session': session});
    final path = (arguments['path'] as String?)?.trim() ?? '';
    if (path.isEmpty) return _wrap('state', data);
    final segments = path.split('.');
    if (!const {'state', 'env', 'params'}.contains(segments.first)) {
      segments.insert(0, 'state');
    }
    Object? value = data;
    for (final segment in segments) {
      value = switch (value) {
        final Map<Object?, Object?> map => map[segment],
        final List<Object?> list => _at(list, segment),
        _ => null,
      };
    }
    return {
      'session': int.tryParse(session) ?? session,
      'path': path,
      'value': value,
    };
  }

  static Object? _at(List<Object?> list, String segment) {
    final index = int.tryParse(segment);
    return index != null && index >= 0 && index < list.length
        ? list[index]
        : null;
  }

  Future<Map<String, Object?>> _breakpoints(
    Map<String, Object?> arguments,
  ) async {
    final set = arguments['set'] as List<Object?>?;
    final add = arguments['add'] as List<Object?>?;
    final remove = arguments['remove'] as List<Object?>?;
    if (set == null && add == null && remove == null) {
      return _breakpointsResult(await _call('breakpoints'));
    }
    List<Map<String, Object?>> plain(Object? list) => [
      if (list is List)
        for (final item in list)
          if (item is Map)
            {
              for (final MapEntry(:key, :value) in item.entries)
                if (!const {
                  'hits',
                  'verified',
                  'message',
                  'error',
                }.contains(key))
                  '$key': value,
            },
    ];
    var next = set == null
        ? plain(await _call('breakpoints'))
        : _resolve(plain(set));
    if (add != null) {
      final added = _resolve(plain(add));
      final ids = {for (final breakpoint in added) breakpoint['id']};
      next = [
        for (final breakpoint in next)
          if (!ids.contains(breakpoint['id'])) breakpoint,
        ...added,
      ];
    }
    if (remove != null) {
      final ids = {for (final id in remove) '$id'};
      bool removed(Object? id) =>
          ids.contains('$id') ||
          ids.any((removed) => '$id'.startsWith('$removed@'));
      next = [
        for (final breakpoint in next)
          if (!removed(breakpoint['id'])) breakpoint,
      ];
    }
    return _breakpointsResult(
      await _call('setBreakpoints', {
        'breakpoints': jsonEncode(next),
        ..._author,
      }),
    );
  }

  Map<String, Object?> _breakpointsResult(Object? breakpoints) =>
      _withWarnings({
        'breakpoints': breakpoints is List
            ? [for (final breakpoint in breakpoints) _breakpoint(breakpoint)]
            : breakpoints,
      });

  Future<Map<String, Object?>> _waitPause(
    Map<String, Object?> arguments,
  ) async {
    final (_, app) = await _ensure();
    final timeout = Duration(seconds: (arguments['timeout'] as int?) ?? 30);
    // Listen first, so a pause between the check and the wait is not lost.
    final next = app.events
        .firstWhere((event) => event.kind == 'trama:paused')
        .timeout(timeout);
    final now = await app.call('paused');
    if (now != null) {
      unawaited(next.then((_) {}, onError: (_) {}));
      return _withWarnings({'paused': _pause(now)});
    }
    try {
      return _withWarnings({'paused': _pause((await next).data)});
    } on TimeoutException {
      return {'paused': null, 'timedOut': true};
    } on StateError {
      throw const McpToolError('the app stopped while waiting for a pause');
    }
  }
}
