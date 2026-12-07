import 'dart:async';
import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/screen.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

/// Records every call of the debugger; pauses before the steps whose
/// location is in [pauseAt] until [resume].
final class _Debugger implements TramaDebugger {
  _Debugger({this.pauseAt = const {}});

  final Set<String> pauseAt;
  final List<String> log = [];
  final List<TramaStepFrame> frames = [];
  final Map<String, Completer<void>> _paused = {};

  @override
  FutureOr<void> beforeStep(TramaStepFrame frame) {
    frames.add(frame);
    log.add('> ${frame.location} ${frame.args}');
    if (!pauseAt.contains(frame.location)) return null;
    return (_paused[frame.location] = Completer<void>()).future;
  }

  @override
  void afterStep(TramaStepFrame frame, Object? result, Object? error) =>
      log.add('< ${frame.location} ${error ?? result}');

  final List<String> failures = [];

  @override
  FutureOr<void> failedStep(
    TramaStepFrame frame,
    Object? error, {
    required bool handled,
  }) {
    failures.add('${frame.location} handled: $handled');
  }

  bool isPaused(String location) => _paused[location]?.isCompleted == false;

  void resume(String location) => _paused[location]!.complete();
}

final _doc = <String, Object?>{
  'id': 'ns/debug',
  'state': {'n': 0, 'failure': null},
  'root': {
    'type': 'box',
    'id': 'pay',
    'on': {
      'tap': [
        {'do': 'app.echo', 'v': 1, 'as': 'r'},
        {
          'do': 'run',
          'name': 'inner',
          'args': {'x': _expr('r')},
        },
      ],
    },
  },
  'actions': {
    'inner': [
      {
        'do': 'app.fail',
        'onError': [
          {'do': 'set', 'path': 'failure', 'value': _expr('error.type')},
        ],
        'finally': [
          {'do': 'app.echo', 'v': 2},
        ],
      },
      {'do': 'set', 'path': 'n', 'value': _expr('x + 1')},
    ],
    'wait': [
      {'do': 'app.wait'},
    ],
    'secret': [
      {'do': 'app.secret', 'pin': '1234'},
    ],
  },
};

void main() {
  late Completer<Object?> gate;

  TramaSession open({
    TramaDebugger? debugger,
    List<TramaObserver> observers = const [],
    Map<String, Object?> json = const {},
  }) {
    gate = Completer<Object?>();
    final registry = TramaRegistry<void>()
      ..action(action('app.echo', (call) => call['v']))
      ..action(
        action('app.fail', (_) => throw ActionException('no', type: 'http')),
      )
      ..action(action('app.wait', (_) => gate.future))
      ..action(action('app.secret', (_) => 'ok', sensitive: true));
    for (final observer in observers) {
      registry.observer(observer);
    }
    final snapshot = registry.freeze();
    return TramaSession(
      document: TramaDocument.parse({'sdui': 1, ..._doc, ...json}),
      actions: snapshot.actions,
      extensions: snapshot.extensions.withDebugger(debugger),
    );
  }

  Future<void> tap(TramaSession session) => session.handle(
    session.document.root.on['tap']!,
    TramaSession.rootScope.child({'event': null}),
  );

  group('observations of actions', () {
    test('tell the step, its parent and the trigger of the tap', () async {
      final recorder = RecordingObserver();
      final session = open(observers: [recorder]);
      await tap(session);

      final started = recorder.events.whereType<ActionStarted>().toList();
      final ended = recorder.events
          .whereType<ActionObservation>()
          .where((event) => event is! ActionStarted)
          .toList();
      expect(
        [for (final event in started) event.location],
        [
          'root.on.tap[0]',
          'actions.inner[0]',
          'actions.inner[0].finally[0]',
        ],
      );
      expect(
        [for (final event in ended) event.invocation],
        [for (final event in started) event.invocation],
      );
      expect(ended[1], isA<ActionFailed>());

      final trigger = started.first.trigger!;
      expect(trigger.event, 'tap');
      expect(trigger.node, 'pay');
      expect(trigger.location, 'root.on.tap');
      expect(started.every((event) => identical(event.trigger, trigger)), true);

      final first = started[0].invocation!;
      final inner = started[1];
      final cleanup = started[2];
      expect(started[0].parent, isNull);
      // The `run` step is root.on.tap[1], the step after the first one.
      expect(inner.parent, first + 1);
      expect(cleanup.parent, inner.invocation);
    });

    test('two runs of one action have different invocations', () async {
      final recorder = RecordingObserver();
      final session = open(observers: [recorder]);
      final one = session.run('wait');
      final two = session.run('wait');
      gate.complete('done');
      await Future.wait([one, two]);
      final started = recorder.events.whereType<ActionStarted>().toList();
      expect(started, hasLength(2));
      expect(started[0].invocation, isNot(started[1].invocation));
      expect(started[0].trigger!.id, isNot(started[1].trigger!.id));
      expect(started[0].trigger!.event, 'run');
      expect(started[0].trigger!.location, 'actions.wait');
    });

    test('a request of fetch carries the invocation of its step', () async {
      final recorder = RecordingObserver();
      final service = FakeService()..replyJson('GET', '/x', 200, {'a': 1});
      final registry = TramaRegistry<void>()
        ..use(sdkActions)
        ..service(const ServiceSpec('api'), service)
        ..observer(recorder);
      final snapshot = registry.freeze();
      final session = TramaSession(
        document: TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'box'},
          'actions': {
            'load': [
              {'do': 'fetch', 'service': 'api', 'path': '/x'},
            ],
          },
        }),
        actions: snapshot.actions,
        extensions: snapshot.extensions,
      );
      await session.run('load');
      final started = recorder.events.whereType<ActionStarted>().single;
      final requested = recorder.events.whereType<ServiceRequested>().single;
      final responded = recorder.events.whereType<ServiceResponded>().single;
      expect(requested.invocation, started.invocation);
      expect(responded.invocation, started.invocation);
    });

    test('the redacted copy keeps the step fields', () async {
      final recorder = RecordingObserver();
      final session = open(
        observers: [recorder],
        json: {
          'actions': {
            ...?_doc['actions'] as Map<String, Object?>?,
            'token': [
              {'do': 'app.echo', 'v': 'Bearer abc.def.ghi'},
            ],
          },
        },
      );
      await session.run('token');
      final completed = recorder.events.whereType<ActionCompleted>().single;
      expect('${completed.result}', isNot(contains('abc.def.ghi')));
      expect(completed.invocation, isNotNull);
      expect(completed.location, 'actions.token[0]');
      expect(completed.trigger?.location, 'actions.token');
    });
  });

  group('TramaDebugger', () {
    test('sees every step with its evaluated arguments, in order', () async {
      final debugger = _Debugger();
      final session = open(debugger: debugger);
      await tap(session);
      expect(debugger.log, [
        '> root.on.tap[0] {v: 1}',
        '< root.on.tap[0] 1',
        '> root.on.tap[1] {action: inner, args: {x: 1}}',
        '> actions.inner[0] {}',
        '< actions.inner[0] {type: http, message: no, data: null}',
        '> actions.inner[0].onError[0] {path: failure, value: http}',
        '< actions.inner[0].onError[0] null',
        '> actions.inner[0].finally[0] {v: 2}',
        '< actions.inner[0].finally[0] 2',
        '> actions.inner[1] {path: n, value: 2}',
        '< actions.inner[1] null',
        '< root.on.tap[1] null',
      ]);
      expect(debugger.failures, ['actions.inner[0] handled: true']);
      final inner = debugger.frames.firstWhere(
        (frame) => frame.location == 'actions.inner[1]',
      );
      expect(inner.depth, 1);
      expect(inner.runs, ['inner']);
      expect(inner.scope.lookup('x'), 1);
      expect(inner.trigger?.node, 'pay');
      expect(inner.screen, 'ns/debug');
      final run = debugger.frames[1];
      expect(inner.parent, run.invocation);
    });

    test('a pause holds the step until the debugger resumes', () async {
      final debugger = _Debugger(pauseAt: {'actions.inner[1]'});
      final session = open(debugger: debugger);
      final done = tap(session);
      await pumpEventQueue();
      expect(debugger.isPaused('actions.inner[1]'), isTrue);
      expect(session.read('n'), 0);
      expect(session.read('failure'), 'http');

      debugger.resume('actions.inner[1]');
      await done;
      expect(session.read('n'), 2);
    });

    test('a sequence cancelled while paused stops there', () async {
      final debugger = _Debugger(pauseAt: {'actions.inner[1]'});
      final session = open(debugger: debugger);
      final done = tap(session);
      await pumpEventQueue();
      expect(debugger.isPaused('actions.inner[1]'), isTrue);

      session.dispose();
      await done;
      expect(session.read('n'), 0);
      expect(debugger.log.last, startsWith('> actions.inner[1]'));
    });

    test('a sensitive step is marked', () async {
      final debugger = _Debugger();
      final session = open(debugger: debugger);
      await session.run('secret');
      expect(debugger.frames.single.sensitive, isTrue);
    });

    test('a child session (defer) uses the debugger of its parent', () async {
      final debugger = _Debugger();
      final session = open(debugger: debugger);
      final child = session.child(
        TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'box'},
          'actions': {
            'go': [
              {'do': 'set', 'path': 'k', 'value': 1},
            ],
          },
        }),
        source: 'ns/part',
      );
      await child.run('go');
      expect(debugger.frames.single.screen, 'ns/part');
    });
  });

  group('ScreenLoaded', () {
    final document = utf8.encode(
      jsonEncode({
        'sdui': 1,
        'id': 'shop/cart',
        'root': {'type': 'box'},
      }),
    );
    final hash = sha256(document);
    final manifest = utf8.encode(
      jsonEncode({
        'manifest': 1,
        'namespace': 'shop',
        'package': 'shop_screens',
        'screens': [
          {
            'id': 'shop/cart',
            'source': 'lib/cart.dart',
            'candidates': [
              {
                'bytes': document.length,
                'file': 'files/cart.json',
                'hash': hash,
                'requires': {
                  'actions': <String, Object?>{},
                  'components': <String, Object?>{},
                  'expr': 1,
                  'functions': <String, Object?>{},
                  'sdui': 1,
                  'services': <String, Object?>{},
                },
              },
            ],
          },
        ],
      }),
    );

    test('tells the stages, the 304, the etag and the manifest age', () async {
      final recorder = RecordingObserver();
      var now = DateTime(2026);
      final repository = TramaRepository(
        registry: (TramaRegistry<Object?>()..observer(recorder)).freeze(),
        remote: _NotModified({
          'shop/manifest.json': manifest,
          'shop/files/cart.json': document,
        }),
        now: () => now,
      );
      await repository.load(ScreenId.parse('shop/cart'));
      now = now.add(const Duration(seconds: 40));
      final loaded = await repository.load(ScreenId.parse('shop/cart'));

      final events = recorder.events.whereType<ScreenLoaded>().toList();
      expect(events, hasLength(2));
      final first = events.first;
      expect(first.notModified, isTrue);
      expect(first.etag, '"v1"');
      expect(first.manifestAge, isNull);
      expect(first.stages.validate, isNull);
      final stages = first.stages;
      expect(
        stages.manifest + stages.fetch + stages.sha + stages.parse,
        lessThanOrEqualTo(first.duration),
      );
      expect(events.last.manifestOrigin, ScreenOrigin.memory);
      expect(events.last.manifestAge, const Duration(seconds: 40));
      expect(loaded.manifestAge, const Duration(seconds: 40));
    });

    test('SourceResponse.notModified reads the cached flag', () {
      expect(const SourceResponse([]).notModified, isFalse);
      expect(
        const SourceResponse([], metadata: {'cached': 'true'}).notModified,
        isTrue,
      );
    });
  });

  group('TramaTools', () {
    tearDown(() => TramaTools.observer = null);

    test('the tool observer sees sessions and loads, redacted, without '
        'observers in the registry', () async {
      final tool = RecordingObserver();
      TramaTools.observer = tool;
      final session = open(
        json: {
          'actions': {
            ...?_doc['actions'] as Map<String, Object?>?,
            'token': [
              {'do': 'app.echo', 'v': 'Bearer abc.def.ghi'},
            ],
          },
        },
      );
      await session.run('token');
      final completed = tool.events.whereType<ActionCompleted>().single;
      expect('${completed.result}', isNot(contains('abc.def.ghi')));
      expect(tool.events.first, isA<ScreenOpened>());

      final repository = TramaRepository(
        registry: TramaRegistry<Object?>().freeze(),
        remote: MapSource(const {}),
      );
      await expectLater(
        repository.load(ScreenId.parse('shop/none')),
        throwsA(isA<TramaLoadError>()),
      );
      expect(tool.events.last, isA<ScreenLoadFailed>());
    });

    test('a session opened before the tool does not report to it', () async {
      final session = open();
      final tool = RecordingObserver();
      TramaTools.observer = tool;
      await session
          .run('wait')
          .timeout(
            const Duration(milliseconds: 10),
            onTimeout: () => null,
          );
      expect(tool.events, isEmpty);
    });
  });

  group('TramaTools for B2', () {
    tearDown(() {
      TramaTools.observer = null;
      TramaTools.sessionObserver = null;
      TramaTools.debugger = null;
    });

    test('each session gets its own tool observer', () async {
      final made = <Object, RecordingObserver>{};
      TramaTools.sessionObserver = (session) =>
          made[session] = RecordingObserver();
      final one = open();
      final two = open();
      await one
          .run('wait')
          .timeout(
            const Duration(milliseconds: 5),
            onTimeout: () => null,
          );
      expect(made.keys, [one, two]);
      expect(made[one]!.events.whereType<ActionStarted>(), hasLength(1));
      expect(made[two]!.events.whereType<ActionStarted>(), isEmpty);
    });

    test('the tool debugger sees the steps of sessions without one', () async {
      final debugger = _Debugger();
      TramaTools.debugger = debugger;
      final session = open();
      await tap(session);
      expect(debugger.frames, isNotEmpty);
      expect(debugger.frames.first.session, same(session));
    });

    test('services are observed by the tool without observers in the '
        'registry', () async {
      final tool = RecordingObserver();
      TramaTools.observer = tool;
      final service = FakeService()..replyJson('GET', '/x', 200, {'a': 1});
      final snapshot =
          (TramaRegistry<void>()
                ..use(sdkActions)
                ..service(const ServiceSpec('api'), service))
              .freeze();
      final session = TramaSession(
        document: TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'box'},
          'actions': {
            'load': [
              {'do': 'fetch', 'service': 'api', 'path': '/x'},
            ],
          },
        }),
        actions: snapshot.actions,
        extensions: snapshot.extensions,
      );
      await session.run('load');
      final started = tool.events.whereType<ActionStarted>().single;
      final responded = tool.events.whereType<ServiceResponded>().single;
      expect(responded.invocation, started.invocation);
    });

    test('StateChanged tells who wrote', () async {
      final tool = RecordingObserver();
      TramaTools.observer = tool;
      final session = open();
      await tap(session);
      session
        ..write('n', 5)
        ..write('n', 6, author: StateAuthor.tool)
        ..assign(TramaExpr.parse('n'), TramaSession.rootScope, 7);
      final changes = tool.events.whereType<StateChanged>().toList();
      expect(
        [for (final change in changes) change.author],
        [
          StateAuthor.step,
          StateAuthor.step,
          StateAuthor.app,
          StateAuthor.tool,
          StateAuthor.bind,
        ],
      );
      expect(changes.first.invocation, isNotNull);
      expect(changes[2].invocation, isNull);
    });
  });

  group('toString of observations', () {
    test('short lines, like LoggingObserver writes them', () {
      expect(
        '${const ActionStarted(screen: 'shop/cart', name: 'shop.pay', args: {'amount': 1})}',
        'ActionStarted(shop/cart) shop.pay {amount: 1}',
      );
      expect(
        '${const ActionStarted(name: 'shop.pin', sensitive: true)}',
        'ActionStarted shop.pin (sensitive)',
      );
      expect(
        '${const StateChanged(path: 'n', value: 2, author: StateAuthor.step)}',
        'StateChanged n = 2 (step)',
      );
      expect(
        '${const ServiceResponded(
          service: 'api',
          request: TramaRequest(method: 'GET', path: '/x'),
          duration: Duration(milliseconds: 12),
          response: TramaResponse(200),
        )}',
        'ServiceResponded api GET /x 200 in 12 ms',
      );
      expect(
        '${const ScreenClosed(screen: 'a/b')}',
        'ScreenClosed(a/b) closed',
      );
      final long = '${StateChanged(path: 'text', value: 'x' * 500)}';
      expect(long.length, lessThan(240));
      expect(long, endsWith('...'));
    });

    test('what observers get is redacted, the line too', () async {
      final recorder = RecordingObserver();
      final session = open(
        observers: [recorder],
        json: {
          'actions': {
            ...?_doc['actions'] as Map<String, Object?>?,
            'token': [
              {'do': 'app.echo', 'v': 'Bearer abc.def.ghi'},
            ],
          },
        },
      );
      await session.run('token');
      final line = '${recorder.events.whereType<ActionCompleted>().single}';
      expect(line, startsWith('ActionCompleted(ns/debug) app.echo done in'));
      expect(line, isNot(contains('abc.def.ghi')));
    });
  });

  group('explainSelection', () {
    ManifestCandidate candidate(String file, Map<String, int> components) =>
        ManifestCandidate(
          file: file,
          hash: 'h$file',
          bytes: 1,
          requires: Requirements(sdui: 1, expr: 1, components: components),
        );

    test('marks the newest candidate the app opens and why the others '
        'were not', () {
      final entry = ManifestEntry(
        id: 'shop/cart',
        source: 'lib/cart.dart',
        candidates: [
          candidate('v4', {'shop.carousel': 2}),
          candidate('v3', {'shop.carousel': 1}),
          candidate('v2', const {}),
        ],
      );
      final app = Capabilities(components: {'shop.carousel': 1});
      final choices = entry.explainSelection(app);
      expect(
        [
          for (final choice in choices)
            '${choice.candidate.file} ${choice.selected} ${choice.missing}',
        ],
        [
          'v4 false [component shop.carousel v2]',
          'v3 true []',
          'v2 false []',
        ],
      );
      expect(choices.last.compatible, isTrue);
      expect(
        choices.singleWhere((choice) => choice.selected).candidate,
        entry.select(app),
      );
    });

    test('selects nothing when no candidate fits', () {
      final entry = ManifestEntry(
        id: 'shop/cart',
        source: 'lib/cart.dart',
        candidates: [
          candidate('v1', {'shop.carousel': 2}),
        ],
      );
      final choices = entry.explainSelection(Capabilities());
      expect(choices.single.selected, isFalse);
      expect(choices.single.missing, ['component shop.carousel v2']);
    });
  });
}

/// A remote source that answers every read as an HTTP `304` would:
/// with the bytes kept and `cached: true`.
final class _NotModified implements TramaSource {
  _NotModified(this.files);

  final Map<String, List<int>> files;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final bytes = files[request.path];
    if (bytes == null) throw SourceNotFound(request.path);
    return SourceResponse(
      bytes,
      metadata: const {'cached': 'true', 'etag': '"v1"'},
    );
  }
}
