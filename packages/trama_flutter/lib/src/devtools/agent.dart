import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:trama_core/renderer.dart';

import '../hybrid.dart';
import '../version.dart';
import 'json.dart';
import 'pauses.dart';
import 'tree.dart';

/// The app side of the trama tab of DevTools: the `ext.trama.*` service
/// extensions (protocol 1), the `trama:*` events and what they read.
///
/// It exists only in debug and profile builds: every use is guarded by the
/// constant `tramaDevToolsEnabled`, so release builds do not have it. It
/// starts on its own with the first `TramaFlutter` or `TramaController`,
/// and is the [TramaTools.observer] of the process, so it sees every
/// observation already redacted.
///
/// The protocol (commands, events and their JSON) is described in
/// `doc/devtools_protocol.md` of this package.
///
/// It records always (cheap); it validates the documents, follows every
/// step ([TramaTools.debugger]) and posts events only after a tab said
/// `hello`.
final class TramaDevToolsAgent implements TramaObserver, TramaDebugger {
  TramaDevToolsAgent._();

  /// The version of the protocol between the app and the tab.
  static const protocol = 1;

  /// The loads kept for the tab, newest last.
  static const maxLoads = 100;

  /// The entries of the log (steps, services, navigations, state changes,
  /// events and errors) kept for the tab, newest last.
  static const maxEntries = 2000;

  /// How long the log entries wait to go to the tab together.
  static const batch = Duration(milliseconds: 100);

  static TramaDevToolsAgent? _instance;

  /// The agent, when it started.
  static TramaDevToolsAgent? get instance => _instance;

  /// Starts the agent once and returns it.
  static TramaDevToolsAgent ensure() {
    final existing = _instance;
    if (existing != null) return existing;
    final agent = _instance = TramaDevToolsAgent._();
    TramaTools.observer = agent;
    TramaTools.sessionObserver = (session) => _SessionTap(agent, session);
    for (final method in _methods) {
      try {
        developer.registerExtension(
          'ext.trama.$method',
          (_, parameters) async => developer.ServiceExtensionResponse.result(
            jsonEncode(
              await _instance?.handleAsync(method, parameters) ??
                  const {'ok': false, 'error': 'no agent'},
            ),
          ),
        );
      } on ArgumentError {
        // Registered by an earlier agent of this isolate (tests).
      }
    }
    return agent;
  }

  /// Forgets the agent, for tests.
  @visibleForTesting
  static void reset() {
    pausedJson = null;
    command = null;
    _instance?._timer?.cancel();
    _instance = null;
    TramaTools.observer = null;
    TramaTools.sessionObserver = null;
    TramaTools.debugger = null;
  }

  static const _methods = [
    'hello',
    'sessions',
    'load',
    'actions',
    'state',
    'write',
    'tree',
    'node',
    'resetRebuilds',
    'setBreakpoints',
    'breakpoints',
    'paused',
    'resume',
    'pauseAll',
    'eval',
    'variables',
    'sourceMap',
    'locationsAt',
  ];

  final Map<Object, _Session> _sessions = LinkedHashMap.identity();
  final ListQueue<_Load> _loads = ListQueue();
  final Expando<int> _groups = Expando();
  final Expando<_Session> _bySession = Expando();
  final ListQueue<_Entry> _log = ListQueue();
  final Map<int, _Entry> _steps = {};
  final Set<_Entry> _pending = LinkedHashSet.identity();
  Timer? _timer;
  final Map<State, _Host> _hosts = LinkedHashMap.identity();
  late final Pauses _pauses = Pauses(
    post: _postPause,
    evaluate: _evaluate,
    shown: _shownValue,
    log: _logpoint,
    breakApp: _breakApp,
    changed: (breakpoint) => _post('trama:breakpoint', breakpoint.toJson()),
  );
  final LinkedHashMap<int, TramaStepFrame> _frames = LinkedHashMap();
  Pause? _whole;

  /// While the whole app is stopped by a `wholeApp` breakpoint: the JSON of
  /// the pause (as `trama:paused` gives it), for tools to read with the VM
  /// service `evaluate`; `null` otherwise.
  static String? pausedJson;

  /// What the whole app does when the Dart debugger resumes it: `continue`
  /// (the default), `next`, `in` or `out`. A tool sets it with `evaluate`
  /// before resuming the isolate; it is read and cleared on resume.
  static String? command;

  /// How many times the whole app stopped; for tests.
  @visibleForTesting
  static int wholeAppPauses = 0;

  /// Called instead of the Dart debugger when the whole app would stop,
  /// with the JSON of the pause; for tests, where `debugger()` would stop
  /// the test itself.
  @visibleForTesting
  static void Function(Map<String, Object?> pause)? debugBreak;

  /// The answer of `eval` (as JSON text, `{ok, data | error}`) for
  /// [expression] in the scope of the stopped step, for tools while the
  /// whole app is stopped and the service extensions wait.
  static String evalJson(String expression) => jsonEncode(
    _instance?.handle('eval', {'expression': expression}) ?? _noAgent,
  );

  /// The answer of `variables` (as JSON text) at [path], like [evalJson].
  static String variablesJson(String path) => jsonEncode(
    _instance?.handle('variables', {'path': path}) ?? _noAgent,
  );

  static const _noAgent = {'ok': false, 'error': 'no agent'};
  final LinkedHashMap<int, Map<String, Object?>> _previous = LinkedHashMap();
  final ListQueue<(int, String)> _writes = ListQueue();
  int _nextWrite = 0;
  int _nextHost = 0;
  int _nextSession = 0;
  int _nextGroup = 0;
  int _nextLoad = 0;
  int _nextEntry = 0;

  /// Whether a tab said `hello`.
  bool get connected => _connected;
  bool _connected = false;

  /// How many local clients (the in-app inspector) are attached.
  int _localClients = 0;

  /// Whether the agent follows steps, validates and counts rebuilds: a tab
  /// said `hello` or a local client is attached.
  bool get _recording => _connected || _localClients > 0;

  /// Grows on every change a client may show: a log entry, a load, a
  /// session opened or closed. The in-app inspector listens to it.
  final ValueNotifier<int> changes = ValueNotifier(0);

  /// Attaches a client inside the app, such as the inspector overlay: the
  /// agent records as for a tab, without posting events. Call the returned
  /// function to detach.
  VoidCallback attachLocal() {
    _localClients++;
    _startRecording();
    var attached = true;
    return () {
      if (attached) _localClients--;
      attached = false;
    };
  }

  void _startRecording() {
    TramaTools.debugger = this;
    for (final load in _loads) {
      final loaded = load.loaded;
      if (loaded != null) unawaited(_sourceMapOf(loaded));
    }
    for (final session in _sessions.values) {
      _validate(session);
    }
  }

  /// While trama is paused, a future (of the root zone) that completes when
  /// the pause ends; `null` when nothing is paused. Test helpers on a fake
  /// clock wait for it in real time, so a tool can step through a widget
  /// test.
  Future<void>? get whilePaused =>
      _pauses.current == null ? null : _pauses.resumed();

  /// The id of the session of [controller], or `null`.
  int? sessionIdOf(Object controller) => _sessions[controller]?.id;

  /// The newest log entries of the session of [controller] (newest
  /// first, at most [max]), as `ext.trama.actions` gives them.
  List<Map<String, Object?>> entriesOf(Object controller, {int max = 200}) {
    final session = _sessions[controller]?.session;
    if (session == null) return const [];
    final entries = <Map<String, Object?>>[];
    for (final entry in _log.toList().reversed) {
      final json = entry.toJson(this);
      if (json['session'] != _sessionId(session)) continue;
      entries.add(json);
      if (entries.length == max) break;
    }
    return entries;
  }

  /// The last load of the screen of [controller], as `ext.trama.load`
  /// gives it, or `null`.
  Map<String, Object?>? loadOf(Object controller) {
    final record = _sessions[controller];
    if (record == null) return null;
    final load = record.load;
    if (load != null) return load.toJson();
    for (final load in _loads.toList().reversed) {
      if (load.screen == record.screen) return load.toJson();
    }
    return null;
  }

  /// Answers the command [method] of the tab, as [handle], also for the
  /// commands that wait (`sourceMap`).
  Future<Map<String, Object?>> handleAsync(
    String method,
    Map<String, String> parameters,
  ) async {
    if (method != 'sourceMap') return handle(method, parameters);
    try {
      final screen = parameters['screen'] ?? '';
      final map = await _sourceMap(screen);
      return {'ok': true, 'data': map?.toJson()};
    } on Object catch (error) {
      return {'ok': false, 'error': '$error'};
    }
  }

  /// Answers the command [method] of the tab: `{ok: true, data}` or
  /// `{ok: false, error}`.
  Map<String, Object?> handle(String method, Map<String, String> parameters) {
    try {
      final data = switch (method) {
        'hello' => _hello(),
        'sessions' => _sessionsJson(),
        'load' => _loadJson(parameters['screen']),
        'actions' => [for (final entry in _log) entry.toJson(this)],
        'state' => _stateJson(_session(parameters)),
        'write' => _write(_session(parameters), parameters),
        'tree' => _treeJson(_session(parameters)),
        'node' => _nodeJson(_session(parameters), parameters['node'] ?? ''),
        'resetRebuilds' => _resetRebuilds(_session(parameters)),
        'setBreakpoints' => _setBreakpoints(
          parameters['breakpoints'],
          parameters['author'],
        ),
        'breakpoints' => [
          for (final breakpoint in _pauses.breakpoints)
            {
              ...breakpoint.toJson(),
              'source': ?_breakpointSource(breakpoint),
            },
        ],
        'paused' => switch (_pauses.current) {
          final pause? => _pauseJson(pause),
          null => null,
        },
        'resume' => _resume(parameters),
        'pauseAll' => _pauseAll(parameters['author']),
        'eval' => _eval(parameters),
        'variables' => _variables(parameters),
        'sourceMap' => _maps[parameters['screen']]?.toJson(),
        'locationsAt' => _locationsAt(parameters),
        _ => throw ArgumentError.value(method, 'method', 'unknown command'),
      };
      return {'ok': true, 'data': data};
    } on Object catch (error) {
      return {'ok': false, 'error': '$error'};
    }
  }

  Map<String, Object?> _hello() {
    if (!_connected) {
      _connected = true;
      _startRecording();
    }
    return {
      'protocol': protocol,
      'trama': packageVersion,
      'capabilities': [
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
      ],
    };
  }

  // Sessions.

  /// The `TramaController` [controller] of [screen] was created: a `defer`
  /// part of [parent], or a screen with the [shared] state. Its session
  /// took [session] to open; [validate] checks its document.
  void opened(
    Object controller, {
    required TramaSession session,
    required TramaRedactor redactor,
    required Duration sessionTime,
    required List<TramaIssue> Function() validate,
    Object? parent,
  }) {
    final shared = session.shared;
    final screen = session.documentId;
    final record = _sessions[controller] = _Session(
      id: ++_nextSession,
      session: session,
      redactor: redactor,
      screen: screen,
      parent: parent == null ? null : _sessions[parent]?.id,
      group: shared == null ? null : _groups[shared] ??= ++_nextGroup,
      sessionTime: sessionTime,
      check: validate,
    );
    _bySession[session] = record;
    final load = _pendingLoad(screen);
    if (load != null) {
      load.session = record;
      record.load = load;
    }
    if (_recording) _validate(record);
    changes.value++;
    _sessionsChanged();
  }

  /// The view of [controller] was shown for the first time: the first
  /// frame with it ends the first draw.
  void attached(Object controller) {
    final session = _sessions[controller];
    if (session == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      session.firstDraw ??= session.clock.elapsed;
      _changed(session);
    });
  }

  /// The view of [controller] is inside the route named [route]; [page]
  /// when it is the whole page (a `TramaPage`), not a fragment of a
  /// Flutter page.
  void routed(Object controller, String? route, {required bool page}) {
    final session = _sessions[controller];
    if (session == null) return;
    session
      ..route = route
      ..page = page;
    _sessionsChanged();
  }

  /// [controller] was disposed.
  void closed(Object controller) {
    final record = _sessions.remove(controller);
    if (record == null) return;
    _pauses.closed(record.session);
    changes.value++;
    _sessionsChanged();
  }

  /// The app was hot reloaded: every pause is released.
  void reassembled() => _pauses.releaseAll('reload');

  void _validate(_Session session) {
    if (session.issues != null) return;
    final watch = Stopwatch()..start();
    try {
      session.issues = session.check();
    } on Object catch (error) {
      session.issues = [TramaIssue('validate', '', '$error')];
    }
    session.validate = watch.elapsed;
  }

  void _changed(_Session session) {
    if (!_connected) return;
    final load = session.load;
    if (load != null) _post('trama:load', load.toJson());
    _sessionsChanged();
  }

  void _sessionsChanged() {
    if (_connected) _post('trama:sessions', _sessionsJson());
  }

  Map<String, Object?> _sessionsJson() {
    final groups = <int, List<int>>{};
    for (final session in _sessions.values) {
      final group = session.group;
      if (group != null) (groups[group] ??= []).add(session.id);
    }
    return {
      'sessions': [for (final session in _sessions.values) session.toJson()],
      'groups': [
        for (final MapEntry(:key, :value) in groups.entries)
          {'id': key, 'sessions': value},
      ],
    };
  }

  // Loads, and the observations without a session.

  @override
  void observe(TramaObservation event) => _observe(null, event);

  void _observe(TramaSession? session, TramaObservation event) {
    switch (event) {
      case ScreenLoaded():
        _addLoad(_Load.loaded(++_nextLoad, event));
      case ScreenLoadFailed():
        _addLoad(_Load.failed(++_nextLoad, event));
      case ActionStarted(:final invocation?):
        final entry = _step(invocation, session);
        entry.data.addAll({
          'name': event.name,
          'location': event.location,
          'parent': event.parent,
          'trigger': _trigger(event.trigger),
          'args': event.sensitive ? null : toolJson(event.args),
          'sensitive': event.sensitive,
          'status': 'running',
        });
        _touch(entry);
      case ActionCompleted(:final invocation?):
        _ended(_step(invocation, session), 'ok', event.duration, {
          if (!event.sensitive) 'result': toolJson(event.result),
        });
      case ActionFailed(:final invocation?):
        _ended(_step(invocation, session), 'error', event.duration, {
          'error': event.sensitive
              ? event.errorType
              : '${event.errorType}: ${event.error}',
        });
      case ActionCancelled(:final invocation?):
        _ended(_step(invocation, session), 'cancelled', event.duration, {});
      case ServiceResponded(:final request):
        _add('service', session, event.invocation, {
          'service': event.service,
          'method': request.method,
          'path': request.path,
          'status': event.response?.status,
          'error': event.failed && !event.sensitive ? '${event.error}' : null,
          'duration': event.duration.inMicroseconds,
        });
      case Navigated(:final request):
        _add('navigation', session, event.invocation, {
          'action': request.action,
          'request': '$request',
          'result': toolJson(event.result),
          'error': event.error == null ? null : '${event.error}',
          'duration': event.duration.inMicroseconds,
        });
      case StateChanged():
        _wrote(event.path);
        if (_connected) {
          final frame = event.invocation == null
              ? null
              : _frames[event.invocation];
          _pauses.wrote(event.screen, frame?.trigger?.id, frame, {
            'path': event.path,
            'old': toolJson(event.old),
            'value': toolJson(event.value),
            'author': event.author.name,
          });
        }
        _add('state', session, event.invocation, {
          'path': event.path,
          'old': toolJson(event.old),
          'value': toolJson(event.value),
          'author': event.author.name,
        });
      case EventEmitted():
        _add('emit', session, null, {
          'name': event.name,
          'data': toolJson(event.data),
        });
      case ErrorReported(:final error):
        _add('error', session, null, {
          'errorKind': error.kind.name,
          'message': error.message,
          'source': error.source,
          'node': error.nodeId,
        });
      default:
        break;
    }
  }

  // Steps.

  @override
  FutureOr<void> beforeStep(TramaStepFrame frame) {
    final entry = _step(frame.invocation, frame.session);
    entry.clock = Stopwatch()..start();
    entry.data.addAll({
      'name': frame.name,
      'location': frame.location,
      'parent': frame.parent,
      'trigger': _trigger(frame.trigger),
      'depth': frame.depth,
      'args': frame.sensitive ? null : _shown(frame, frame.args),
      'sensitive': frame.sensitive,
      'status': 'running',
    });
    _touch(entry);
    _frames[frame.invocation] = frame;
    if (_frames.length > 1000) _frames.remove(_frames.keys.first);
    final pause = _pauses.before(frame);
    if (pause is! Future<void>) return null;
    // The time of the step starts when the pause ends.
    return pause.then((_) => entry.clock = Stopwatch()..start());
  }

  @override
  FutureOr<void> failedStep(
    TramaStepFrame frame,
    Object? error, {
    required bool handled,
  }) => _pauses.failed(frame, error, handled);

  @override
  void afterStep(TramaStepFrame frame, Object? result, Object? error) {
    final entry = _step(frame.invocation, frame.session);
    final hidden = frame.sensitive;
    if (frame.trigger case final trigger?) {
      _previous[trigger.id] = {
        'location': frame.location,
        'name': frame.name,
        if (error == null && !hidden) 'result': _shown(frame, result),
        if (error != null) 'error': hidden ? 'failed' : _shown(frame, error),
      };
      if (_previous.length > 200) _previous.remove(_previous.keys.first);
    }
    _ended(
      entry,
      error == null ? 'ok' : 'error',
      entry.clock?.elapsed ?? Duration.zero,
      {
        if (error == null && !hidden) 'result': _shown(frame, result),
        if (error != null) 'error': hidden ? 'failed' : _shown(frame, error),
      },
    );
  }

  /// [value] of a step of [frame], redacted by the registry of its session;
  /// the value of a `set` to a path the document marks sensitive is hidden.
  Object? _shown(TramaStepFrame frame, Object? value) {
    final session = frame.session;
    final record = session == null ? null : _bySession[session];
    final redactor = record?.redactor ?? TramaRedactor.standard;
    if (frame.step is SetStep && value is Map && session != null) {
      final path = '${value['path']}';
      if (redactor.hidesPath(path, session.document.sensitive.toSet())) {
        return {'path': path, 'value': TramaRedactor.marker};
      }
    }
    return toolJson(redactor.value(value));
  }

  _Entry _step(int invocation, TramaSession? session) {
    final known = _steps[invocation];
    if (known != null) {
      known.session ??= session;
      return known;
    }
    final entry = _entry('step', session)..data['invocation'] = invocation;
    _steps[invocation] = entry;
    return entry;
  }

  void _ended(
    _Entry entry,
    String status,
    Duration duration,
    Map<String, Object?> data,
  ) {
    entry.data
      ..addAll(data)
      ..['status'] = status
      ..['duration'] = duration.inMicroseconds;
    _touch(entry);
  }

  static Map<String, Object?>? _trigger(ActionTrigger? trigger) =>
      trigger == null
      ? null
      : {
          'id': trigger.id,
          'event': trigger.event,
          'node': trigger.node,
          'location': trigger.location,
        };

  // The log.

  void _add(
    String kind,
    TramaSession? session,
    int? invocation,
    Map<String, Object?> data,
  ) {
    final entry = _entry(kind, session)
      ..data['invocation'] = invocation
      ..data.addAll(data);
    _touch(entry);
  }

  _Entry _entry(String kind, TramaSession? session) {
    while (_log.length >= maxEntries) {
      final old = _log.removeFirst();
      _pending.remove(old);
      if (old.kind == 'step') _steps.remove(old.data['invocation']);
    }
    final entry = _Entry(++_nextEntry, kind, session);
    _log.addLast(entry);
    return entry;
  }

  void _touch(_Entry entry) {
    changes.value++;
    if (!_connected) return;
    _pending.add(entry);
    _timer ??= Timer(batch, _flush);
  }

  void _flush() {
    _timer = null;
    if (_pending.isEmpty) return;
    final entries = [for (final entry in _pending) entry.toJson(this)];
    _pending.clear();
    _post('trama:log', {'entries': entries});
  }

  /// The id the tab knows [session] by, or `null`.
  int? _sessionId(TramaSession? session) =>
      session == null ? null : _bySession[session]?.id;

  /// The session of the step [invocation], for the entries it made.
  TramaSession? _sessionOf(int? invocation) =>
      invocation == null ? null : _steps[invocation]?.session;

  // Tree.

  /// A widget that shows nodes was built: [node] (with its scope) is the
  /// node of a `TramaNodeView`, `null` for the view of a whole screen;
  /// [reads] are the paths the build read. Counted only once a tab said
  /// `hello`.
  void built(
    State host,
    TramaSession session,
    (TramaNode, Scope)? node,
    List<TramaPath> reads,
  ) {
    if (!_recording) return;
    final record = _hosts[host] ??= _Host(++_nextHost, host, session);
    if (node != null) {
      record
        ..node = node.$1
        ..scope = node.$2;
    }
    if (record.builds > 0) {
      record
        ..rebuilds += 1
        ..rebuiltAt = ++_nextWrite
        ..reason = _reason(record);
    }
    record
      ..builds += 1
      ..seenWrite = _nextWrite
      ..reads = [for (final path in reads) readPath(path)];
    if (_hosts.length > 4 * maxEntries) {
      _hosts.removeWhere((state, _) => !state.mounted);
    }
  }

  void _wrote(String path) {
    while (_writes.length >= 64) {
      _writes.removeFirst();
    }
    _writes.addLast((++_nextWrite, path));
  }

  /// The newest state write since the last build of [host] that changed
  /// what it read, or `parent` (the widget above rebuilt it).
  String _reason(_Host host) {
    for (final (seq, path) in _writes.toList().reversed) {
      if (seq <= host.seenWrite) break;
      if (host.reads.any((read) => overlaps(path, read))) return path;
    }
    return 'parent';
  }

  List<_Host> _live(TramaSession session) {
    _hosts.removeWhere((state, _) => !state.mounted);
    return [
      for (final host in _hosts.values)
        if (identical(host.session, session) && host.node != null) host,
    ];
  }

  Map<String, Object?> _treeJson(_Session record) {
    final session = record.session;
    final live = <String, List<_Host>>{};
    for (final host in _live(session)) {
      (live[host.node!.id] ??= []).add(host);
    }
    final errors = <Object?, int>{};
    for (final entry in _log) {
      if (entry.kind == 'error' && identical(entry.session, session)) {
        final node = entry.data['node'];
        if (node != null) errors[node] = (errors[node] ?? 0) + 1;
      }
    }
    Map<String, Object?> branch(TramaNode node, String? slot) {
      final hosts = live[node.id] ?? const <_Host>[];
      var rebuilds = 0;
      _Host? latest;
      for (final host in hosts) {
        rebuilds += host.rebuilds;
        if (host.reason != null &&
            (latest == null || host.rebuiltAt > latest.rebuiltAt)) {
          latest = host;
        }
      }
      return {
        'id': node.id,
        'location': node.location,
        'type': ?node.type,
        'use': ?node.template,
        'slot': ?slot,
        if (node.condition case final condition?) 'if': condition.source,
        if (node.repeat case final repeat?) 'for': repeat.each.source,
        'shown': hosts.isNotEmpty,
        'instances': hosts.length,
        'rebuilds': rebuilds,
        'reason': latest?.reason,
        'errors': errors[node.id] ?? 0,
        'source': ?_nodeSource(session, node.id),
        if (node.type == hostSlotSpec.name)
          'host': hosts.isEmpty ? null : _hostWidget(hosts.first),
        'children': [
          for (final (child, slot) in childNodes(node)) branch(child, slot),
        ],
      };
    }

    final document = session.document;
    return {
      'session': record.id,
      'root': branch(document.root, null),
      'templates': [
        for (final MapEntry(:key, :value) in document.templates.entries)
          branch(value, key),
      ],
    };
  }

  /// The type of the Flutter widget the page gives to a `hostSlot` node,
  /// or `fallback` when it gives none.
  static String _hostWidget(_Host host) {
    final node = host.node!;
    final name = switch (node.props['name']) {
      TramaConstant(:final value) => '$value',
      _ => '',
    };
    final slots = host.host.context
        .getInheritedWidgetOfExactType<HostSlotScope>()
        ?.slots;
    return '${slots?[name]?.runtimeType ?? 'fallback'}';
  }

  Map<String, Object?> _nodeJson(_Session record, String id) {
    final session = record.session;
    final node = findNode(session.document, id);
    if (node == null) throw ArgumentError.value(id, 'node', 'not found');
    final hidden = session.document.sensitive;
    return {
      'session': record.id,
      'id': id,
      'json': toolJson(nodeSource(node)),
      'instances': [
        for (final host in _live(session))
          if (host.node!.id == id)
            {
              'key': toolJson(_key(session, host)),
              'rebuilds': host.rebuilds,
              'reason': host.reason,
              'props': {
                for (final MapEntry(:key, :value) in node.props.entries)
                  key: _resolved(record, value, host.scope!, hidden),
              },
            },
      ],
      'errors': [
        for (final entry in _log)
          if (entry.kind == 'error' &&
              identical(entry.session, session) &&
              entry.data['node'] == id)
            entry.data['message'],
      ],
    };
  }

  /// The key of the item of `for` a host shows, or its index.
  static Object? _key(TramaSession session, _Host host) {
    final repeat = host.node!.repeat;
    final scope = host.scope!;
    if (repeat == null) return null;
    final key = repeat.key;
    if (key == null) return scope.lookup(repeat.index);
    try {
      return session.resolve(TramaExprValue(key), scope, strict: true);
    } on Object catch (error) {
      return 'error: $error';
    }
  }

  /// The value [value] has now in [scope], redacted; an expression that
  /// names a state key the document marks sensitive is hidden.
  static Object? _resolved(
    _Session record,
    TramaValue value,
    Scope scope,
    List<String> sensitive,
  ) {
    if (_mentions('${valueSource(value)}', sensitive)) {
      return TramaRedactor.marker;
    }
    try {
      return toolJson(
        record.redactor.value(
          record.session.resolve(value, scope, strict: true),
        ),
      );
    } on Object catch (error) {
      return 'error: $error';
    }
  }

  Map<String, Object?> _resetRebuilds(_Session record) {
    for (final host in _hosts.values) {
      if (identical(host.session, record.session)) {
        host
          ..rebuilds = 0
          ..reason = null;
      }
    }
    return _treeJson(record);
  }

  // Breakpoints.

  bool _resume(Map<String, String> parameters) {
    final pause = _pauses.current;
    final session = parameters['session'];
    if (pause != null &&
        session != null &&
        '${_sessionId(pause.frame.session)}' != session) {
      throw StateError('session $session is not paused');
    }
    _pauses.resume(
      parameters['mode'] ?? 'continue',
      author: parameters['author'],
    );
    return true;
  }

  /// Sends [data] as the event [kind] on the `Extension` stream (DevTools)
  /// and on `ToolEvent` (editors, through the Dart debug adapter).
  void _post(String kind, Map<String, Object?> data) {
    developer.postEvent(kind, data);
    developer.postEvent(kind, data, stream: 'ToolEvent');
  }

  bool _pauseAll(String? author) {
    _pauses.pauseAll(author: author);
    return true;
  }

  List<Object?> _setBreakpoints(String? json, String? author) {
    final list = jsonDecode(json ?? '[]');
    if (list is! List) throw ArgumentError.value(json, 'breakpoints');
    _pauses.breakpoints = [
      for (final item in list)
        if (item is Map) Breakpoint.fromJson({'author': ?author, ...item}),
    ];
    return [
      for (final breakpoint in _pauses.breakpoints)
        {
          ...breakpoint.toJson(),
          ..._verify(breakpoint),
          'source': ?_breakpointSource(breakpoint),
        },
    ];
  }

  /// Whether a screen open now has the step or node of [breakpoint]; one
  /// that none has still applies to screens opened later.
  Map<String, Object?> _verify(Breakpoint breakpoint) {
    if (!const {'action', 'node'}.contains(breakpoint.kind) ||
        breakpoint.kind == 'action' && breakpoint.location == null) {
      return {'verified': true};
    }
    for (final record in _sessions.values) {
      final document = record.session.document;
      if (breakpoint.screen != null &&
          record.session.documentId != breakpoint.screen) {
        continue;
      }
      var found = false;
      if (breakpoint.kind == 'node') {
        document.visitNodes((node) => found |= node.id == breakpoint.node);
      } else {
        document.visitActions(
          (step) => found |= step.location == breakpoint.location,
        );
      }
      if (found) return {'verified': true};
    }
    return {
      'verified': false,
      'message': 'no open screen has it; it applies when one opens',
    };
  }

  void _postPause(String kind, Map<String, Object?> data, Pause pause) {
    final event = {...data, ..._pauseJson(pause)};
    _post(kind, event);
  }

  Map<String, Object?> _pauseJson(Pause pause) {
    final frame = pause.frame;
    final session = frame.session;
    final record = session == null ? null : _bySession[session];
    final redactor = record?.redactor ?? TramaRedactor.standard;
    final trigger = frame.trigger;
    final locals = _locals(frame.scope);
    return {
      'pause': pause.id,
      'reason': pause.reason,
      'breakpoint': pause.breakpoint,
      'author': pause.author,
      'session': _sessionId(session),
      'screen': frame.screen,
      'location': frame.location,
      'name': frame.name,
      'invocation': frame.invocation,
      'parent': frame.parent,
      'level': pause.level,
      'depth': frame.depth,
      'runs': frame.runs,
      'stack': _stack(frame),
      'source': ?_source(session, frame.location),
      'sources': [
        for (final location in _stack(frame)) _source(session, location),
      ],
      'frame': pause.id,
      'trigger': _trigger(trigger),
      'sensitive': frame.sensitive,
      'args': frame.sensitive ? null : _shown(frame, frame.args),
      'locals': toolJson(redactor.value(locals)),
      'previous': trigger == null ? null : _previous[trigger.id],
      if (pause.reason == 'failure')
        'error': frame.sensitive
            ? 'failed'
            : toolJson(redactor.value(pause.extra['error'])),
      if (pause.reason == 'state') 'change': pause.extra,
    };
  }

  /// [expression] in the scope of [frame], with `args` (the arguments of
  /// the step), for conditions, expression breakpoints and logpoints.
  Object? _evaluate(TramaStepFrame frame, String expression) =>
      frame.session!.resolve(
        TramaExprValue(TramaExpr.parse(expression)),
        frame.scope.child({'args': frame.args}),
        strict: true,
      );

  /// [value] of [expression] as a logpoint shows it: redacted, hidden when
  /// it names a state key the document marks sensitive.
  Object? _shownValue(TramaStepFrame frame, String expression, Object? value) {
    final session = frame.session;
    if (session != null && _mentions(expression, session.document.sensitive)) {
      return TramaRedactor.marker;
    }
    final record = session == null ? null : _bySession[session];
    return (record?.redactor ?? TramaRedactor.standard).value(value);
  }

  void _logpoint(TramaStepFrame? frame, Breakpoint breakpoint, String text) =>
      _add('log', frame?.session, frame?.invocation, {
        'message': text,
        'breakpoint': breakpoint.id,
        'location': frame?.location,
      });

  /// Stops the whole app in the Dart debugger at [pause] (or, for a write
  /// outside steps, at the [change]) and returns the [command] a tool left.
  String? _breakApp(Pause? pause, Map<String, Object?> change) {
    final json = pause == null
        ? {'reason': 'state', 'change': change, 'wholeApp': true}
        : {..._pauseJson(pause), 'wholeApp': true};
    _whole = pause;
    command = null;
    pausedJson = jsonEncode(json);
    wholeAppPauses++;
    _post('trama:paused', json);
    final String? next;
    try {
      final instead = debugBreak;
      if (instead != null) {
        instead(json);
      } else {
        _tramaBreak(
          '${json['location'] ?? 'state ${change['path']}'}',
          json['args'],
          json['locals'],
          json,
        );
      }
    } finally {
      next = command;
      command = null;
      pausedJson = null;
      _whole = null;
    }
    _post('trama:resumed', {
      'pause': pause?.id,
      'reason': next ?? 'continue',
      'wholeApp': true,
    });
    return next;
  }

  /// Evaluates `expression` in the scope of the paused step or, with
  /// `session`, in the screen scope of that session.
  Map<String, Object?> _eval(Map<String, String> parameters) {
    final expression = parameters['expression'];
    if (expression == null || expression.isEmpty) {
      throw ArgumentError.value(expression, 'expression', 'required');
    }
    final (session, scope, _) = _target(parameters);
    final record = _bySession[session];
    if (_mentions(expression, session.document.sensitive)) {
      return {'value': TramaRedactor.marker};
    }
    final value = session.resolve(
      TramaExprValue(TramaExpr.parse(expression)),
      scope,
      strict: true,
    );
    return {
      'value': toolJson(
        (record?.redactor ?? TramaRedactor.standard).value(value),
      ),
    };
  }

  /// The locations of the paused step and of the steps it is nested in,
  /// innermost first.
  List<String> _stack(TramaStepFrame frame) {
    final stack = [frame.location];
    for (var parent = frame.parent; parent != null;) {
      final entry = _steps[parent];
      if (entry == null) break;
      stack.add('${entry.data['location']}');
      parent = entry.data['parent'] as int?;
    }
    return stack;
  }

  /// The session and scope a command reads: the paused step (`frame`, or
  /// the current pause without `session`) or the screen of `session`; the
  /// paused frame too, when there is one.
  (TramaSession, Scope, Pause?) _target(Map<String, String> parameters) {
    final pause = _pauses.current ?? _whole;
    final frame = parameters['frame'];
    if (frame != null) {
      if (pause == null || '${pause.id}' != frame) {
        throw StateError('frame $frame is no longer paused');
      }
      return (pause.frame.session!, _scope(pause), pause);
    }
    if (parameters['session'] == null && pause?.frame.session != null) {
      return (pause!.frame.session!, _scope(pause), pause);
    }
    return (_session(parameters).session, TramaSession.rootScope, null);
  }

  // Source maps.

  final List<TramaSource> _sources = [];
  final Map<String, TramaSourceMap?> _maps = {};
  final Map<String, Future<TramaSourceMap?>> _mapReads = {};

  /// Where the source maps of the screens are read from: the sources of
  /// the repository of the app (the remote one first).
  void addSources(Iterable<TramaSource> sources) {
    for (final source in sources) {
      if (!_sources.contains(source)) _sources.add(source);
    }
  }

  /// The source map of [screen] for its last load, read once; `null` when
  /// the screen was exported without one or none of the sources has it.
  Future<TramaSourceMap?> _sourceMap(String screen) async {
    if (_maps.containsKey(screen)) return _maps[screen];
    for (final load in _loads.toList().reversed) {
      final loaded = load.loaded;
      if (loaded != null && loaded.screen == screen) {
        return _sourceMapOf(loaded);
      }
    }
    return null;
  }

  Future<TramaSourceMap?> _sourceMapOf(ScreenLoaded loaded) {
    final screen = loaded.screen;
    final entry = loaded.entry;
    if (screen == null || entry == null) return Future.value();
    return _mapReads['$screen ${loaded.hash}'] ??= () async {
      final hash = loaded.hash.toLowerCase();
      final candidate = entry.candidates
          .where((candidate) => candidate.hash.toLowerCase() == hash)
          .firstOrNull;
      TramaSourceMap? found;
      if (candidate != null) {
        final path =
            '${screen.split('/').first}/'
            '${TramaSourceMap.pathFor(candidate.file)}';
        for (final source in _sources) {
          try {
            final response = await source.read(SourceRequest(path));
            final map = TramaSourceMap.parse(utf8.decode(response.bytes));
            if (map.hash.toLowerCase() == hash) found = map;
            break;
          } on Object {
            // Not in this source (exported with --no-source-map, or not
            // published there); try the next one.
          }
        }
      }
      _maps[screen] = found;
      if (found != null) {
        changes.value++;
        if (_connected) _post('trama:sourceMap', {'screen': screen});
      }
      return found;
    }();
  }

  TramaSourceMap? _mapOf(TramaSession? session) =>
      session == null ? null : _maps[session.documentId];

  /// Where the step at [location] of [session] was written, from the
  /// source map of its screen: `{package, file, line, column}`.
  Map<String, Object?>? _source(TramaSession? session, Object? location) {
    final map = _mapOf(session);
    if (map == null || location is! String) return null;
    return _place(map, map.stepAt(location));
  }

  Map<String, Object?>? _nodeSource(TramaSession session, String id) {
    final map = _mapOf(session);
    if (map == null) return null;
    return _place(map, map.node(id).firstOrNull);
  }

  static Map<String, Object?>? _place(
    TramaSourceMap map,
    TramaSourceLocation? place,
  ) => place == null
      ? null
      : {
          'package': map.package,
          'file': place.file,
          'line': place.line,
          'column': place.column,
        };

  /// Where the step or node of [breakpoint] was written, from the source
  /// map of its screen (or of the first screen that has it).
  Map<String, Object?>? _breakpointSource(Breakpoint breakpoint) {
    final location = breakpoint.location;
    final node = breakpoint.node;
    if (location == null && node == null) return null;
    final screen = breakpoint.screen;
    final maps = screen == null ? _maps.values : [_maps[screen]];
    for (final map in maps.nonNulls) {
      final place = location != null
          ? map.stepAt(location)
          : map.node(node!).firstOrNull;
      if (place != null) return _place(map, place);
    }
    return null;
  }

  /// The steps written at `line` of `file` (or, when that line has none,
  /// at the next line below that has), in every screen with a source map:
  /// `[{screen, location}]`.
  List<Object?> _locationsAt(Map<String, String> parameters) {
    final file = parameters['file'] ?? '';
    final line = int.tryParse(parameters['line'] ?? '') ?? 0;
    return [
      for (final MapEntry(:key, :value) in _maps.entries)
        if (value != null)
          for (final location in value.locationsAt(file, line, nearest: true))
            {'screen': key, 'location': location},
    ];
  }

  /// The scope of the step of [pause], with `args` (the arguments of the
  /// step) and, after a failure, `error`.
  static Scope _scope(Pause pause) => pause.frame.scope.child({
    'args': pause.frame.sensitive ? null : pause.frame.args,
    if (pause.reason == 'failure') 'error': pause.extra['error'],
  });

  /// The children of the value at `path` (segments split by `.`: `locals`,
  /// `state`, `env` or `params`, then keys and list indexes; empty for the
  /// roots), `count` of them from `offset` (100 from 0 by default). Each
  /// child has its `path` for the next call.
  Map<String, Object?> _variables(Map<String, String> parameters) {
    final (session, scope, pause) = _target(parameters);
    final record = _bySession[session];
    final redactor = record?.redactor ?? TramaRedactor.standard;
    final path = parameters['path'] ?? '';
    final offset = int.tryParse(parameters['offset'] ?? '') ?? 0;
    final count = int.tryParse(parameters['count'] ?? '') ?? maxItems;
    Object? value = {
      if (pause != null) 'locals': redactor.value(_locals(_scope(pause))),
      'state': session.redactedState,
      'env': session.redactedEnv,
      'params': session.redactedParams,
    };
    final segments = path.isEmpty ? const <String>[] : path.split('.');
    for (final segment in segments) {
      final index = int.tryParse(segment);
      value = switch (value) {
        Map() when value.containsKey(segment) => value[segment],
        List() when index != null && index >= 0 && index < value.length =>
          value[index],
        _ => throw ArgumentError.value(path, 'path', 'not found'),
      };
    }
    final entries = switch (value) {
      Map() => [
        for (final MapEntry(:key, :value) in value.entries) ('$key', value),
      ],
      List() => [for (var i = 0; i < value.length; i++) ('$i', value[i])],
      _ => const <(String, Object?)>[],
    };
    return {
      'path': path,
      'total': entries.length,
      'variables': [
        for (final (name, child) in entries.skip(offset).take(count))
          {
            'name': name,
            'path': path.isEmpty ? name : '$path.$name',
            'value': switch (child) {
              Map() => 'Map(${child.length})',
              List() => 'List(${child.length})',
              _ => toolJson(child),
            },
            'expandable': child is Map || child is List,
          },
      ],
    };
  }

  static Map<String, Object?> _locals(Scope scope) {
    final locals = <String, Object?>{};
    for (Scope? level = scope; level != null; level = level.parent) {
      for (final MapEntry(:key, :value) in level.values.entries) {
        locals.putIfAbsent(key, () => value);
      }
    }
    return locals;
  }

  /// Whether [source] names one of the state keys [sensitive].
  static bool _mentions(String source, List<String> sensitive) => sensitive.any(
    (key) => RegExp('\\b${RegExp.escape(key)}\\b').hasMatch(source),
  );

  // State.

  _Session _session(Map<String, String> parameters) {
    final id = int.tryParse(parameters['session'] ?? '');
    for (final session in _sessions.values) {
      if (session.id == id) return session;
    }
    throw ArgumentError.value(parameters['session'], 'session', 'not open');
  }

  Map<String, Object?> _stateJson(_Session record) {
    final session = record.session;
    return {
      'session': record.id,
      'state': toolJson(session.redactedState),
      'env': toolJson(session.redactedEnv),
      'params': toolJson(session.redactedParams),
    };
  }

  /// Writes the JSON `value` at `path` of the session, as the tab edits a
  /// value: through the state middlewares, logged with the author `tool`.
  Map<String, Object?> _write(_Session record, Map<String, String> parameters) {
    final path = parameters['path'];
    if (path == null || path.isEmpty) {
      throw ArgumentError.value(path, 'path', 'required');
    }
    record.session.write(
      path,
      jsonDecode(parameters['value'] ?? 'null'),
      author: StateAuthor.tool,
    );
    return _stateJson(record);
  }

  void _addLoad(_Load load) {
    changes.value++;
    final loaded = load.loaded;
    if (loaded != null && _recording) unawaited(_sourceMapOf(loaded));
    while (_loads.length >= maxLoads) {
      _loads.removeFirst();
    }
    _loads.addLast(load);
    if (_connected) _post('trama:load', load.toJson());
  }

  _Load? _pendingLoad(String? screen) {
    if (screen == null) return null;
    for (final load in _loads.toList().reversed) {
      if (load.screen == screen && load.error == null) {
        return load.session == null ? load : null;
      }
    }
    return null;
  }

  List<Object?> _loadJson(String? screen) => [
    for (final load in _loads)
      if (screen == null || load.screen == screen) load.toJson(),
  ];
}

/// The observer the agent gives each session, so it knows where an
/// observation comes from.
final class _SessionTap implements TramaObserver {
  _SessionTap(this.agent, Object session)
    : session = session is TramaSession ? session : null;

  final TramaDevToolsAgent agent;
  final TramaSession? session;

  @override
  void observe(TramaObservation event) => agent._observe(session, event);
}

/// A line of the log: a step (a registered action or a step of the
/// grammar), a request to a service, a navigation, a state change, an
/// `emit` or an error.
final class _Entry {
  _Entry(this.seq, this.kind, this.session);

  final int seq;
  final String kind;
  TramaSession? session;
  final DateTime at = DateTime.now();
  final Map<String, Object?> data = {};
  Stopwatch? clock;

  Map<String, Object?> toJson(TramaDevToolsAgent agent) {
    final invocation = data['invocation'];
    final session =
        this.session ??
        (invocation is int && kind != 'step'
            ? agent._sessionOf(invocation)
            : null);
    final source = kind == 'step' || kind == 'log'
        ? agent._source(session, data['location'])
        : null;
    return {
      'seq': seq,
      'kind': kind,
      'session': agent._sessionId(session),
      'at': at.millisecondsSinceEpoch,
      ...data,
      'source': ?source,
    };
  }
}

/// A widget that shows nodes ([host], the state of a `TramaNodeView` or of
/// a whole screen), with its builds since a tab said `hello`.
final class _Host {
  _Host(this.id, this.host, this.session);

  final int id;
  final State host;
  final TramaSession session;
  TramaNode? node;
  Scope? scope;
  int builds = 0;
  int rebuilds = 0;
  String? reason;
  int rebuiltAt = 0;
  int seenWrite = 0;
  List<String> reads = const [];
}

final class _Session {
  _Session({
    required this.id,
    required this.session,
    required this.redactor,
    required this.screen,

    required this.parent,
    required this.group,
    required this.sessionTime,
    required this.check,
  });

  final int id;
  final TramaSession session;
  final TramaRedactor redactor;
  final String? screen;
  final List<TramaIssue> Function() check;
  final int? parent;
  final int? group;
  final Duration sessionTime;
  final Stopwatch clock = Stopwatch()..start();
  final DateTime opened = DateTime.now();
  bool page = false;
  String? route;
  Duration? firstDraw;
  Duration? validate;
  List<TramaIssue>? issues;
  _Load? load;

  Map<String, Object?> toJson() => {
    'id': id,
    'screen': screen,
    'parent': parent,
    'group': group,
    'route': route,
    'fragment': parent == null && !page,
    'opened': opened.millisecondsSinceEpoch,
    'session': sessionTime.inMicroseconds,
    'firstDraw': firstDraw?.inMicroseconds,
    'validate': validate?.inMicroseconds,
    'issues': [
      for (final issue in issues ?? const <TramaIssue>[])
        {
          'code': issue.code,
          'severity': issue.severity.name,
          'path': issue.path,
          'message': issue.message,
        },
    ],
    'load': load?.id,
  };
}

final class _Load {
  _Load.loaded(this.id, ScreenLoaded this.loaded)
    : screen = loaded.screen,
      failed = null,
      at = DateTime.now();

  _Load.failed(this.id, ScreenLoadFailed this.failed)
    : screen = failed.screen,
      loaded = null,
      at = DateTime.now();

  final int id;
  final String? screen;
  final ScreenLoaded? loaded;
  final ScreenLoadFailed? failed;
  final DateTime at;
  _Session? session;

  String? get error => failed?.error.message;

  Map<String, Object?> toJson() {
    final loaded = this.loaded;
    final session = this.session;
    final json = <String, Object?>{
      'id': id,
      'screen': screen,
      'at': at.millisecondsSinceEpoch,
      'session': session?.id,
    };
    if (loaded == null) {
      final failed = this.failed!;
      return {
        ...json,
        'duration': failed.duration.inMicroseconds,
        'error': failed.error.message,
        'attempts': _attempts(
          failed.error is TramaLoadError
              ? (failed.error as TramaLoadError).attempts
              : const [],
        ),
      };
    }
    final stages = loaded.stages;
    final entry = loaded.entry;
    final capabilities = loaded.capabilities;
    return {
      ...json,
      'duration': loaded.duration.inMicroseconds,
      'origin': loaded.origin.name,
      'manifestOrigin': loaded.manifestOrigin.name,
      'manifestAge': loaded.manifestAge?.inMicroseconds,
      'notModified': loaded.notModified,
      'etag': loaded.etag,
      'hash': loaded.hash,
      'stages': {
        'manifest': stages.manifest.inMicroseconds,
        'fetch': stages.fetch.inMicroseconds,
        'sha': stages.sha.inMicroseconds,
        'parse': stages.parse.inMicroseconds,
        'validate': (stages.validate ?? session?.validate)?.inMicroseconds,
        'session': session?.sessionTime.inMicroseconds,
        'firstDraw': session?.firstDraw?.inMicroseconds,
      },
      'candidates': [
        if (entry != null && capabilities != null)
          for (final choice in entry.explainSelection(capabilities))
            {
              'file': choice.candidate.file,
              'hash': choice.candidate.hash,
              'requires': choice.candidate.requires.toJson(),
              'selected': choice.selected,
              'missing': choice.missing,
            },
      ],
      'attempts': _attempts(loaded.attempts),
    };
  }

  static List<Object?> _attempts(List<LoadAttempt> attempts) => [
    for (final attempt in attempts)
      {
        'origin': attempt.origin.name,
        'path': attempt.path,
        'error': '${attempt.error}',
      },
  ];
}

/// Where the whole app stops for a `wholeApp` breakpoint. The Dart
/// debugger shows this frame with the step ([location]), its [args], its
/// [locals] and the whole [pause] (as `trama:paused` gives it) as readable
/// locals, all redacted. A tool resumes the isolate after setting
/// `TramaDevToolsAgent.command`.
@pragma('vm:never-inline')
void _tramaBreak(
  String location,
  Object? args,
  Object? locals,
  Map<String, Object?> pause,
) {
  developer.debugger(message: 'trama: before $location');
}
