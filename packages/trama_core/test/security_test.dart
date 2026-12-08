// Regressions of the security review of 0.0.3: an untrusted document (a
// compromised CDN, a man in the middle) must not freeze the app, exhaust
// its memory, reach outside its cache keys or smuggle request headers.
import 'dart:async';
import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

RegistrySnapshot<void> _registry([void Function(TramaRegistry<void>)? setup]) {
  final registry = TramaRegistry<void>()
    ..use(coreFunctions)
    ..use(sdkActions);
  setup?.call(registry);
  return registry.freeze();
}

TramaSession _open(
  Map<String, Object?> json, {
  RegistrySnapshot<void>? registry,
  List<TramaError>? errors,
}) {
  final snapshot = registry ?? _registry();
  return TramaSession(
    document: TramaDocument.parse({
      'sdui': 1,
      'root': {'type': 'x'},
      ...json,
    }),
    functions: snapshot.functions,
    actions: snapshot.actions,
    extensions: snapshot.extensions,
    onError: errors?.add,
  );
}

Object? _eval(TramaSession session, String source) =>
    session.evaluate(TramaExpr.parse(source), TramaSession.rootScope);

Matcher _expressionError(String fragment) => throwsA(
  isA<ExpressionException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Map<String, Object?> _expr(String source) => {r'$': source};

/// A [TramaCache] that records every key it is asked for.
final class _RecordingCache implements TramaCache {
  final List<String> keys = [];

  @override
  Future<List<int>?> readManifest(String namespace) async => null;

  @override
  Future<void> writeManifest(String namespace, List<int> bytes) async {}

  @override
  Future<List<int>?> readFile(String hash) async {
    keys.add('read $hash');
    return null;
  }

  @override
  Future<void> writeFile(String hash, List<int> bytes) async =>
      keys.add('write $hash');

  @override
  Future<void> deleteFile(String hash) async => keys.add('delete $hash');

  @override
  Future<List<String>> files() async => const [];

  @override
  Future<List<String>> manifests() async => const [];
}

/// A [TramaSource] over [files] that records the paths it reads.
final class _RecordingSource implements TramaSource {
  _RecordingSource(Map<String, List<int>> files) : _inner = MapSource(files);

  final MapSource _inner;
  final List<String> paths = [];

  @override
  Future<SourceResponse> read(SourceRequest request) {
    paths.add(request.path);
    return _inner.read(request);
  }
}

List<int> _json(Object? value) => utf8.encode(jsonEncode(value));

Map<String, List<int>> _shop({required String file, required String hash}) {
  final screen = _json({
    'sdui': 1,
    'id': 'shop/home',
    'root': {'type': 'text', 'text': 'hi'},
  });
  return {
    'shop/manifest.json': _json({
      'manifest': 1,
      'namespace': 'shop',
      'package': 'shop_screens',
      'screens': [
        {
          'id': 'shop/home',
          'source': 'lib/home.dart',
          'candidates': [
            {
              'bytes': screen.length,
              'file': file,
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
    'shop/files/home.json': screen,
    'other/secret.json': screen,
  };
}

void main() {
  group('S1 action steps of a firing', () {
    Map<String, Object?> fanOut(String kind) => {
      'state': {'n': 0},
      'actions': {
        'f': [
          {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
          if (kind == 'parallel')
            {
              'do': 'parallel',
              'branches': [
                [
                  {'do': 'run', 'name': 'f'},
                ],
                [
                  {'do': 'run', 'name': 'f'},
                ],
              ],
            }
          else ...[
            {
              'do': 'unawaited',
              'steps': [
                {'do': 'run', 'name': 'f'},
              ],
            },
            {
              'do': 'unawaited',
              'steps': [
                {'do': 'run', 'name': 'f'},
              ],
            },
          ],
        ],
      },
      'on': {
        'go': [
          {'do': 'run', 'name': 'f'},
        ],
      },
    };

    test(
      'a parallel that runs itself twice ends with an error and lets the '
      'event loop run meanwhile',
      () async {
        final errors = <TramaError>[];
        final session = _open(
          fanOut('parallel'),
          registry: _registry(
            (r) => r.evaluationLimits(
              const EvaluationLimits(maxActionSteps: 5000),
            ),
          ),
          errors: errors,
        );
        var ticks = 0;
        final timer = Timer.periodic(Duration.zero, (_) => ticks++);
        await session.dispatch('go').timeout(const Duration(seconds: 20));
        timer.cancel();
        expect(ticks, greaterThan(0));
        expect(session.read('n') as int, lessThan(5000));
        expect(errors, hasLength(1));
        expect(errors.single.message, contains('more than 5000 action steps'));
        session.dispose();
      },
    );

    test('unawaited work counts in the firing that started it', () async {
      final errors = <TramaError>[];
      final session = _open(
        fanOut('unawaited'),
        registry: _registry(
          (r) => r.evaluationLimits(
            const EvaluationLimits(maxActionSteps: 2000),
          ),
        ),
        errors: errors,
      );
      await session.dispatch('go');
      for (var i = 0; i < 200 && errors.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final n = session.read('n') as int;
      expect(n, lessThan(2000));
      expect(errors, isNotEmpty);
      expect(errors.first.message, contains('more than 2000 action steps'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(session.read('n'), n);
      session.dispose();
    });

    test('a firing within the limit runs every step', () async {
      final errors = <TramaError>[];
      final session = _open(
        {
          'state': {'n': 0},
          'on': {
            'go': [
              for (var i = 0; i < 300; i++)
                {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
            ],
          },
        },
        registry: _registry(
          (r) =>
              r.evaluationLimits(const EvaluationLimits(maxActionSteps: 300)),
        ),
        errors: errors,
      );
      await session.dispatch('go');
      expect(session.read('n'), 300);
      expect(errors, isEmpty);
    });
  });

  group(r'S2 ${...} texts', () {
    test('a text that doubles itself fails within the budget', () {
      final session = _open({
        'functions': {'d': r"(s) => '${s}${s}'"},
      });
      final watch = Stopwatch()..start();
      expect(
        () => _eval(session, "len(${'d(' * 40}'ab'${')' * 40})"),
        _expressionError('budget'),
      );
      expect(watch.elapsedMilliseconds, lessThan(5000));
      expect(_eval(session, "len(d(d('ab')))"), 8);
    });
  });

  group('S3 size of the values', () {
    test('a list that holds itself twice, again and again, fails before the '
        'state stores it', () async {
      for (final value in [
        _expr('[a, a]'),
        [_expr('a'), _expr('a')],
      ]) {
        final errors = <TramaError>[];
        final session = _open({
          'state': {'a': 1, 'n': 0},
          'on': {
            'go': [
              for (var i = 0; i < 40; i++)
                {'do': 'set', 'path': 'a', 'value': value},
              {'do': 'set', 'path': 'n', 'value': _expr('len(str(a))')},
            ],
          },
        }, errors: errors);
        final watch = Stopwatch()..start();
        await session.dispatch('go');
        expect(watch.elapsedMilliseconds, lessThan(5000));
        expect(errors, hasLength(1));
        expect(errors.single.message, contains('over the limit of 8388608'));
        expect(session.read('n'), 0);
      }
    });

    test('a function that doubles a list fails in one expression', () {
      final session = _open({
        'functions': {'d': '(x) => [x, x]'},
      });
      expect(
        () => _eval(session, "str(${'d(' * 40}'ab'${')' * 40})"),
        _expressionError('over the limit'),
      );
      expect(_eval(session, 'len(d(d(1)))'), 2);
    });

    test('the limit is configurable in the registry', () {
      final session = _open(
        {},
        registry: _registry(
          (r) => r.evaluationLimits(const EvaluationLimits(maxValueSize: 10)),
        ),
      );
      expect(_eval(session, '[1, 2, 3]'), [1, 2, 3]);
      expect(
        () => _eval(session, "['abcdef', 'ghijkl']"),
        _expressionError('over the limit of 10'),
      );
    });
  });

  group('S4 replace and join', () {
    test('a result much larger than the arguments fails before it is '
        'built', () {
      final session = _open({});
      final watch = Stopwatch()..start();
      expect(
        () => _eval(
          session,
          "replace(join(range(4000), ''), '', join(range(4000), ''))",
        ),
        _expressionError('replace: the result would have size'),
      );
      expect(
        () => _eval(session, "join(range(10000), '${'x' * 1000}')"),
        _expressionError('join: the result would have size'),
      );
      expect(watch.elapsedMilliseconds, lessThan(2000));
      expect(_eval(session, "replace('a-b-c', '-', '+')"), 'a+b+c');
      expect(_eval(session, "replace('ab', '', '.')"), '.a.b.');
      expect(_eval(session, "join(['a', 'b'], ', ')"), 'a, b');
    });
  });

  group('S5 candidates of the manifest', () {
    test('a hash that is not SHA-256 hex never reaches the cache', () async {
      final cache = _RecordingCache();
      final source = _RecordingSource(
        _shop(file: 'files/home.json', hash: '../manifest/shop'),
      );
      final repository = TramaRepository(
        registry: TramaRegistry<void>().freeze(),
        remote: source,
        cache: cache,
      );
      await expectLater(
        repository.load(ScreenId.parse('shop/home')),
        throwsA(
          isA<TramaLoadError>().having(
            (e) => e.message,
            'message',
            contains('not 64 hex digits'),
          ),
        ),
      );
      expect(cache.keys, isEmpty);
      expect(source.paths, ['shop/manifest.json']);
    });

    test('a file outside the folder of the manifest is never read', () async {
      final files = _shop(file: '../other/secret.json', hash: '0' * 64);
      final source = _RecordingSource(files);
      final repository = TramaRepository(
        registry: TramaRegistry<void>().freeze(),
        remote: source,
      );
      await expectLater(
        repository.load(ScreenId.parse('shop/home')),
        throwsA(isA<TramaLoadError>()),
      );
      expect(source.paths, ['shop/manifest.json']);
    });

    test('a valid candidate loads', () async {
      final files = _shop(file: 'files/home.json', hash: '0' * 64);
      final hash = sha256(files['shop/files/home.json']!);
      final repository = TramaRepository(
        registry: TramaRegistry<void>().freeze(),
        remote: MapSource(_shop(file: 'files/home.json', hash: hash)),
      );
      final loaded = await repository.load(ScreenId.parse('shop/home'));
      expect(loaded.hash, hash);
    });
  });

  group('S6 headers of fetch', () {
    Future<(TramaSession, FakeService, List<TramaError>)> fetch(
      Map<String, Object?> headers,
    ) async {
      final service = FakeService()..replyJson('GET', '/x', 200, 'ok');
      final errors = <TramaError>[];
      final session = _open(
        {
          'state': {'failure': null},
          'on': {
            'go': [
              {
                'do': 'fetch',
                'service': 'api',
                'path': '/x',
                'headers': headers,
                'onError': [
                  {'do': 'set', 'path': 'failure', 'value': _expr('error')},
                ],
              },
            ],
          },
        },
        registry: _registry(
          (r) => r.service(const ServiceSpec('api'), service),
        ),
        errors: errors,
      );
      await session.dispatch('go');
      return (session, service, errors);
    }

    for (final (name, value) in [
      ('Host', 'evil.example'),
      ('content-length', '0'),
      ('Transfer-Encoding', 'chunked'),
      ('x-a', 'b\r\nx-injected: 1'),
      ('x-a', 'b\nx'),
      ('x a', 'b'),
      ('x-a:', 'b'),
    ]) {
      test('"$name" is refused before the service', () async {
        final (session, service, errors) = await fetch({name: value});
        expect(service.requests, isEmpty);
        expect(session.read('failure.type'), 'action');
        expect(session.read('failure.message'), contains('header'));
        expect(errors, isEmpty);
      });
    }

    test('ordinary headers reach the service', () async {
      final (session, service, _) = await fetch({
        'x-trace': 'a1',
        'Accept-Language': 'pt-BR',
        'authorization': 'Bearer t',
      });
      expect(session.read('failure'), isNull);
      expect(service.requests.single.headers, {
        'x-trace': 'a1',
        'Accept-Language': 'pt-BR',
        'authorization': 'Bearer t',
      });
    });
  });

  group('S7 patterns of the input formatters', () {
    test('patterns that can backtrack without end are refused', () {
      for (final pattern in [
        r'^(a+)+$',
        r'(a*)*',
        r'(a|ab)*c',
        r'^(\d+\.?)+$',
        r'((ab)*)+',
        r'(a{1,5}){2,}',
        r'(?:x+y?)+',
        r'(a+)+?',
        r'(a)\1',
        'a' * 300,
        '(',
      ]) {
        expect(
          PropType.formatterPatternProblem(pattern),
          isNotNull,
          reason: pattern,
        );
        expect(
          PropType.textInputFormatters.accepts([
            {'type': 'allow', 'pattern': pattern},
          ]),
          isFalse,
          reason: pattern,
        );
      }
    });

    test('the usual patterns pass', () {
      for (final pattern in [
        '[0-9.]',
        r'\s',
        r'^\d*\.?\d{0,2}',
        r'[a-zA-Z ]',
        r'(\d+)?',
        r'(ab){1}',
        r'(\d{3})-(\d{4})',
        r'[(+)*]+',
        r'\(\d+\)+',
      ]) {
        expect(
          PropType.formatterPatternProblem(pattern),
          isNull,
          reason: pattern,
        );
      }
    });
  });
}
