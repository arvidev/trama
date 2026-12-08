import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

/// The key of every encrypted cache of these tests.
final _cacheKey = EncryptedStorage.newKey();

Map<String, Object?> _doc(
  String id,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?>? params,
}) => {'sdui': 1, 'id': id, 'params': ?params, 'state': state, 'root': root};

Map<String, Object?> _text(Object? text) => {'type': 'text', 'data': text};

Map<String, Object?> _expr(String source) => {r'$': source};

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

Map<String, List<int>> _publish(String namespace, Map<String, Object?> docs) {
  final files = <String, List<int>>{};
  final screens = <Object?>[];
  for (final MapEntry(:key, :value) in docs.entries) {
    final bytes = _bytes(value);
    final file = 'files/$key.json';
    files['$namespace/$file'] = bytes;
    screens.add({
      'candidates': [
        {
          'bytes': bytes.length,
          'file': file,
          'hash': sha256(bytes),
          'requires': {
            'actions': <String, Object?>{},
            'components': <String, Object?>{},
            'expr': 1,
            'functions': <String, Object?>{},
            'sdui': 1,
          },
        },
      ],
      'id': '$namespace/$key',
      'source': 'lib/$key.dart',
    });
  }
  files['$namespace/manifest.json'] = _bytes({
    'manifest': 1,
    'namespace': namespace,
    'package': '${namespace}_screens',
    'screens': screens,
  });
  return files;
}

final class _Gate implements TramaSource {
  _Gate(this.inner);

  final TramaSource inner;
  Completer<void>? gate = Completer<void>();

  void open() {
    gate?.complete();
    gate = null;
  }

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    await gate?.future;
    return inner.read(request);
  }
}

final class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, List<int>> files;
  final List<String> keys = [];

  @override
  Future<ByteData> load(String key) async {
    keys.add(key);
    final bytes = files[key];
    if (bytes == null) throw FlutterError('Unable to load asset: "$key".');
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

class _Harness {
  _Harness(
    TramaSource remote, {
    Map<String, Object?> env = const {'user': '-'},
    DeferResolver? defer,
  }) {
    trama = TramaFlutter(
      registry:
          (TramaWidgets()
                ..use(plainWidgets)
                ..observer(observer))
              .freeze(),
      remote: remote,
      env: env,
      defer: defer,
      onError: errors.add,
      onEvent: events.add,
    );
  }

  final observer = RecordingObserver();
  final errors = <TramaError>[];
  final events = <TramaEvent>[];
  late final TramaFlutter trama;

  Widget wrap(Widget child) => TramaScope(
    trama: trama,
    child: plainApp(home: child),
  );

  List<String?> get opened => [
    for (final event in observer.of<ScreenOpened>()) event.screen,
  ];

  List<String?> get closed => [
    for (final event in observer.of<ScreenClosed>()) event.screen,
  ];
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

void main() {
  final files = {
    ..._publish('shop', {
      'home': _doc('shop/home', _text('start')),
      'profile': _doc(
        'shop/profile',
        _text(_expr(r'"profile ${params.id} of ${env.user}"')),
        params: {
          'id': {'type': 'integer', 'required': true},
        },
      ),
      'showcase': _doc('shop/showcase', {
        'type': 'column',
        'children': [
          _text('showcase'),
          {
            'type': 'defer',
            'source': 'offers/featured',
            'params': {'month': 3},
            'placeholder': _text('loading offers'),
            'error': _text('no offers'),
          },
        ],
      }),
    }),
    ..._publish('offers', {
      'featured': _doc(
        'offers/featured',
        _text(_expr(r'"offers of ${params.month}"')),
        params: {
          'month': {'type': 'integer'},
        },
      ),
    }),
  };

  group('TramaScreen', () {
    testWidgets('placeholder while loading, then the screen', (tester) async {
      final gate = _Gate(MapSource(files));
      final h = _Harness(gate);
      await tester.pumpWidget(
        h.wrap(const TramaScreen('shop/home', placeholder: Text('wait'))),
      );
      expect(find.text('wait'), findsOneWidget);
      expect(find.text('start'), findsNothing);

      gate.open();
      await tester.pump();
      await tester.pump();
      expect(find.text('wait'), findsNothing);
      expect(find.text('start'), findsOneWidget);
      expect(h.opened, ['shop/home']);
      expect(h.observer.of<ScreenLoaded>().single.origin, ScreenOrigin.remote);
      expect(h.errors, isEmpty);
    });

    testWidgets('params and env reach the screen', (tester) async {
      final h = _Harness(MapSource(files), env: {'user': 'Ari'});
      await tester.pumpWidget(
        h.wrap(const TramaScreen('shop/profile', params: {'id': 7})),
      );
      await tester.pump();
      expect(find.text('profile 7 of Ari'), findsOneWidget);

      await tester.pumpWidget(
        h.wrap(
          const TramaScreen(
            'shop/profile',
            params: {'id': 7},
            env: {'user': 'Bea'},
          ),
        ),
      );
      await tester.pump();
      expect(find.text('profile 7 of Bea'), findsOneWidget);
      expect(h.opened, ['shop/profile']);

      await tester.pumpWidget(
        h.wrap(const TramaScreen('shop/profile', params: {'id': 7})),
      );
      await tester.pump();
      expect(find.text('profile 7 of Ari'), findsOneWidget);
      expect(h.opened, ['shop/profile']);
    });

    testWidgets('error: errorBuilder and onError', (tester) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(
        h.wrap(
          TramaScreen(
            'shop/gone',
            placeholder: const Text('wait'),
            errorBuilder: (context, error) =>
                Text('failed: ${(error as TramaError).kind.name}'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('failed: load'), findsOneWidget);
      expect(h.errors.single, isA<TramaLoadError>());
      expect(h.errors.single.documentId, 'shop/gone');
      expect(h.observer.of<ScreenLoadFailed>(), hasLength(1));
    });

    testWidgets('default error shows the message in debug', (tester) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('Invalid')));
      await tester.pump();
      expect(find.textContaining('not a screen id'), findsOneWidget);
      expect(h.errors.single.kind, ErrorKind.load);
    });

    testWidgets('missing required parameter becomes an error', (tester) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('shop/profile')));
      await tester.pump();
      await tester.pump();
      expect(h.errors.single.kind, ErrorKind.load);
      expect(h.errors.single.cause, isA<ArgumentError>());
      expect(h.opened, isEmpty);
    });

    testWidgets(
      'changing the id discards the previous screen and loads the new one',
      (
        tester,
      ) async {
        final h = _Harness(MapSource(files));
        await tester.pumpWidget(h.wrap(const TramaScreen('shop/home')));
        await tester.pump();
        expect(find.text('start'), findsOneWidget);

        await tester.pumpWidget(
          h.wrap(const TramaScreen('shop/profile', params: {'id': 1})),
        );
        expect(h.closed, ['shop/home']);
        await tester.pump();
        expect(find.text('profile 1 of -'), findsOneWidget);

        await tester.pumpWidget(
          h.wrap(const TramaScreen('shop/profile', params: {'id': 2})),
        );
        await tester.pump();
        expect(find.text('profile 2 of -'), findsOneWidget);
        expect(h.opened, ['shop/home', 'shop/profile', 'shop/profile']);
        expect(h.closed, ['shop/home', 'shop/profile']);
      },
    );

    testWidgets('a stale load that arrives after the switch is ignored', (
      tester,
    ) async {
      final gate = _Gate(MapSource(files));
      final h = _Harness(gate);
      await tester.pumpWidget(h.wrap(const TramaScreen('shop/home')));
      await tester.pumpWidget(
        h.wrap(const TramaScreen('shop/profile', params: {'id': 5})),
      );
      gate.open();
      await tester.pump();
      await tester.pump();
      expect(find.text('start'), findsNothing);
      expect(find.text('profile 5 of -'), findsOneWidget);
      expect(h.opened, ['shop/profile']);
    });

    testWidgets('dispose discards the controller; a pending load is ignored', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('shop/home')));
      await tester.pump();
      await tester.pumpWidget(h.wrap(const SizedBox()));
      expect(h.closed, ['shop/home']);

      final gate = _Gate(MapSource(files));
      final g = _Harness(gate);
      await tester.pumpWidget(g.wrap(const TramaScreen('shop/home')));
      await tester.pumpWidget(g.wrap(const SizedBox()));
      gate.open();
      await tester.pump();
      expect(g.opened, isEmpty);
      expect(g.errors, isEmpty);
    });

    testWidgets('defer comes from the repository, with the node params', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('shop/showcase')));
      await tester.pump();
      expect(find.text('showcase'), findsOneWidget);
      await settle(tester);
      expect(find.text('offers of 3'), findsOneWidget);
      expect(h.observer.of<ScreenLoaded>().map((e) => e.screen), [
        'shop/showcase',
        'offers/featured',
      ]);
      expect(h.errors, isEmpty);
    });

    testWidgets('own resolver replaces the repository one', (tester) async {
      final h = _Harness(
        MapSource(files),
        defer: TramaDeferLoader(
          (request) async => _doc('x/y', _text('own ${request.source}')),
        ),
      );
      await tester.pumpWidget(h.wrap(const TramaScreen('shop/showcase')));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('own offers/featured'), findsOneWidget);
    });

    testWidgets('TramaScreen.document builds without a repository', (
      tester,
    ) async {
      final trama = TramaFlutter(
        registry: (TramaWidgets()..use(plainWidgets)).freeze(),
        env: const {'name': 'Ari'},
      );
      expect(trama.repository, isNull);
      expect(trama.defer, isNull);
      await tester.pumpWidget(
        TramaScope(
          trama: trama,
          child: plainApp(
            home: TramaScreen.document(
              TramaDocument.parse(
                _doc('dev/screen', _text(_expr(r'"hello ${env.name}"'))),
              ),
            ),
          ),
        ),
      );
      expect(find.text('hello Ari'), findsOneWidget);
    });

    testWidgets('without a repository, TramaScreen(id) gives a clear error', (
      tester,
    ) async {
      final errors = <TramaError>[];
      final trama = TramaFlutter(
        registry: (TramaWidgets()..use(plainWidgets)).freeze(),
        onError: errors.add,
      );
      await tester.pumpWidget(
        TramaScope(
          trama: trama,
          child: plainApp(home: const TramaScreen('shop/home')),
        ),
      );
      await tester.pump();
      expect(errors.single.message, contains('needs a repository'));
    });

    testWidgets('without a TramaScope it throws FlutterError', (tester) async {
      await tester.pumpWidget(plainApp(home: const TramaScreen('shop/home')));
      expect(tester.takeException(), isA<FlutterError>());
    });

    testWidgets('TramaView stays for those who already have the controller', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      final loaded = await h.trama.repository!.load(
        ScreenId.parse('shop/home'),
      );
      final controller = h.trama.controller(loaded.document);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        h.wrap(
          Column(
            children: [
              const Text('native'),
              TramaView(controller: controller),
            ],
          ),
        ),
      );
      expect(find.text('native'), findsOneWidget);
      expect(find.text('start'), findsOneWidget);
    });
  });

  group('TramaFlutter', () {
    final registry = (TramaWidgets()..use(plainWidgets)).freeze();

    test('repository and remote together are rejected', () {
      final repository = TramaRepository(
        registry: registry,
        remote: MapSource(const {}),
      );
      expect(
        () => TramaFlutter(
          registry: registry,
          repository: repository,
          remote: MapSource(const {}),
        ),
        throwsArgumentError,
      );
      expect(
        () => TramaFlutter(registry: registry, bundled: MapSource(const {})),
        throwsArgumentError,
      );
      final trama = TramaFlutter(registry: registry, repository: repository);
      expect(identical(trama.repository, repository), isTrue);
      expect(trama.defer, isA<RepositoryDeferResolver>());
    });

    test(
      'pruneCache reaches the repository and does not combine with repository',
      () {
        expect(
          TramaFlutter(
            registry: registry,
            remote: MapSource(const {}),
          ).repository!.pruneCache,
          isTrue,
        );
        expect(
          TramaFlutter(
            registry: registry,
            remote: MapSource(const {}),
            pruneCache: false,
          ).repository!.pruneCache,
          isFalse,
        );
        expect(
          () => TramaFlutter(
            registry: registry,
            repository: TramaRepository(
              registry: registry,
              remote: MapSource(const {}),
            ),
            pruneCache: false,
          ),
          throwsArgumentError,
        );
      },
    );

    test('builds the repository with bundled and cache', () async {
      final trama = TramaFlutter(
        registry: registry,
        remote: MapSource(const {}),
        bundled: MapSource(files),
        cache: StorageCache(MemoryStorage(), key: _cacheKey),
      );
      final loaded = await trama.repository!.load(ScreenId.parse('shop/home'));
      expect(loaded.origin, ScreenOrigin.bundled);
    });

    test('the controller env adds to the root one', () {
      final trama = TramaFlutter(
        registry: registry,
        env: const {'a': 1, 'b': 2},
      );
      final controller = trama.controller(
        TramaDocument.parse(_doc('x/y', _text('t'))),
        env: const {'b': 3},
      );
      addTearDown(controller.dispose);
      expect(controller.read('env.a'), 1);
      expect(controller.read('env.b'), 3);
    });
  });

  group('AssetSource', () {
    test('reads from <root>/<path> in the bundle', () async {
      final bundle = _Bundle({
        'assets/trama/shop/manifest.json': [1, 2, 3],
      });
      final source = AssetSource('assets/trama', bundle: bundle);
      final response = await source.read(
        const SourceRequest('shop/manifest.json'),
      );
      expect(response.bytes, [1, 2, 3]);
      expect(response.metadata['asset'], 'assets/trama/shop/manifest.json');
      expect(bundle.keys, ['assets/trama/shop/manifest.json']);
    });

    test('empty root uses the direct path', () async {
      final bundle = _Bundle({
        'shop/manifest.json': [9],
      });
      final response = await AssetSource(
        '',
        bundle: bundle,
      ).read(const SourceRequest('shop/manifest.json'));
      expect(response.bytes, [9]);
    });

    test('missing asset throws SourceNotFound', () async {
      await expectLater(
        AssetSource(
          'assets',
          bundle: _Bundle(const {}),
        ).read(const SourceRequest('shop/x.json')),
        throwsA(
          isA<SourceNotFound>().having((e) => e.path, 'path', 'shop/x.json'),
        ),
      );
    });

    testWidgets('repository over AssetSource loads the screen', (tester) async {
      final bundle = _Bundle({
        for (final MapEntry(:key, :value) in files.entries)
          'assets/trama/$key': value,
      });
      final h = _Harness(AssetSource('assets/trama', bundle: bundle));
      await tester.pumpWidget(h.wrap(const TramaScreen('shop/home')));
      await tester.pump();
      await tester.pump();
      expect(find.text('start'), findsOneWidget);
      expect(bundle.keys, [
        'assets/trama/shop/manifest.json',
        'assets/trama/shop/files/home.json',
      ]);
    });
  });
}
