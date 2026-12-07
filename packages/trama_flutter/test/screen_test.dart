import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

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
    Map<String, Object?> env = const {'usuario': '-'},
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
    ..._publish('loja', {
      'home': _doc('loja/home', _text('início')),
      'perfil': _doc(
        'loja/perfil',
        _text(_expr(r'"perfil ${params.id} de ${env.usuario}"')),
        params: {
          'id': {'type': 'integer', 'required': true},
        },
      ),
      'vitrine': _doc('loja/vitrine', {
        'type': 'column',
        'children': [
          _text('vitrine'),
          {
            'type': 'defer',
            'source': 'ofertas/destaque',
            'params': {'mes': 3},
            'placeholder': _text('carregando ofertas'),
            'error': _text('sem ofertas'),
          },
        ],
      }),
    }),
    ..._publish('ofertas', {
      'destaque': _doc(
        'ofertas/destaque',
        _text(_expr(r'"ofertas de ${params.mes}"')),
        params: {
          'mes': {'type': 'integer'},
        },
      ),
    }),
  };

  group('TramaScreen', () {
    testWidgets('placeholder enquanto carrega, depois a tela', (tester) async {
      final gate = _Gate(MapSource(files));
      final h = _Harness(gate);
      await tester.pumpWidget(
        h.wrap(const TramaScreen('loja/home', placeholder: Text('aguarde'))),
      );
      expect(find.text('aguarde'), findsOneWidget);
      expect(find.text('início'), findsNothing);

      gate.open();
      await tester.pump();
      await tester.pump();
      expect(find.text('aguarde'), findsNothing);
      expect(find.text('início'), findsOneWidget);
      expect(h.opened, ['loja/home']);
      expect(h.observer.of<ScreenLoaded>().single.origin, ScreenOrigin.remote);
      expect(h.errors, isEmpty);
    });

    testWidgets('params e env chegam à tela', (tester) async {
      final h = _Harness(MapSource(files), env: {'usuario': 'Ari'});
      await tester.pumpWidget(
        h.wrap(const TramaScreen('loja/perfil', params: {'id': 7})),
      );
      await tester.pump();
      expect(find.text('perfil 7 de Ari'), findsOneWidget);

      await tester.pumpWidget(
        h.wrap(
          const TramaScreen(
            'loja/perfil',
            params: {'id': 7},
            env: {'usuario': 'Bia'},
          ),
        ),
      );
      await tester.pump();
      expect(find.text('perfil 7 de Bia'), findsOneWidget);
      expect(h.opened, ['loja/perfil']);

      await tester.pumpWidget(
        h.wrap(const TramaScreen('loja/perfil', params: {'id': 7})),
      );
      await tester.pump();
      expect(find.text('perfil 7 de Ari'), findsOneWidget);
      expect(h.opened, ['loja/perfil']);
    });

    testWidgets('erro: errorBuilder e onError', (tester) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(
        h.wrap(
          TramaScreen(
            'loja/sumiu',
            placeholder: const Text('aguarde'),
            errorBuilder: (context, error) =>
                Text('falhou: ${(error as TramaError).kind.name}'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('falhou: load'), findsOneWidget);
      expect(h.errors.single, isA<TramaLoadError>());
      expect(h.errors.single.documentId, 'loja/sumiu');
      expect(h.observer.of<ScreenLoadFailed>(), hasLength(1));
    });

    testWidgets('erro padrão mostra a mensagem em debug', (tester) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('Inválido')));
      await tester.pump();
      expect(find.textContaining('not a screen id'), findsOneWidget);
      expect(h.errors.single.kind, ErrorKind.load);
    });

    testWidgets('parâmetro obrigatório ausente vira erro', (tester) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/perfil')));
      await tester.pump();
      await tester.pump();
      expect(h.errors.single.kind, ErrorKind.load);
      expect(h.errors.single.cause, isA<ArgumentError>());
      expect(h.opened, isEmpty);
    });

    testWidgets('troca de id descarta a tela anterior e carrega a nova', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/home')));
      await tester.pump();
      expect(find.text('início'), findsOneWidget);

      await tester.pumpWidget(
        h.wrap(const TramaScreen('loja/perfil', params: {'id': 1})),
      );
      expect(h.closed, ['loja/home']);
      await tester.pump();
      expect(find.text('perfil 1 de -'), findsOneWidget);

      await tester.pumpWidget(
        h.wrap(const TramaScreen('loja/perfil', params: {'id': 2})),
      );
      await tester.pump();
      expect(find.text('perfil 2 de -'), findsOneWidget);
      expect(h.opened, ['loja/home', 'loja/perfil', 'loja/perfil']);
      expect(h.closed, ['loja/home', 'loja/perfil']);
    });

    testWidgets('carga antiga que chega depois da troca é ignorada', (
      tester,
    ) async {
      final gate = _Gate(MapSource(files));
      final h = _Harness(gate);
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/home')));
      await tester.pumpWidget(
        h.wrap(const TramaScreen('loja/perfil', params: {'id': 5})),
      );
      gate.open();
      await tester.pump();
      await tester.pump();
      expect(find.text('início'), findsNothing);
      expect(find.text('perfil 5 de -'), findsOneWidget);
      expect(h.opened, ['loja/perfil']);
    });

    testWidgets('dispose descarta o controlador; carga pendente é ignorada', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/home')));
      await tester.pump();
      await tester.pumpWidget(h.wrap(const SizedBox()));
      expect(h.closed, ['loja/home']);

      final gate = _Gate(MapSource(files));
      final g = _Harness(gate);
      await tester.pumpWidget(g.wrap(const TramaScreen('loja/home')));
      await tester.pumpWidget(g.wrap(const SizedBox()));
      gate.open();
      await tester.pump();
      expect(g.opened, isEmpty);
      expect(g.errors, isEmpty);
    });

    testWidgets('defer vem do repositório, com os params do nó', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/vitrine')));
      await tester.pump();
      expect(find.text('vitrine'), findsOneWidget);
      await settle(tester);
      expect(find.text('ofertas de 3'), findsOneWidget);
      expect(h.observer.of<ScreenLoaded>().map((e) => e.screen), [
        'loja/vitrine',
        'ofertas/destaque',
      ]);
      expect(h.errors, isEmpty);
    });

    testWidgets('resolver próprio substitui o do repositório', (tester) async {
      final h = _Harness(
        MapSource(files),
        defer: TramaDeferLoader(
          (request) async => _doc('x/y', _text('próprio ${request.source}')),
        ),
      );
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/vitrine')));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('próprio ofertas/destaque'), findsOneWidget);
    });

    testWidgets('TramaScreen.document monta sem repositório', (tester) async {
      final trama = TramaFlutter(
        registry: (TramaWidgets()..use(plainWidgets)).freeze(),
        env: const {'nome': 'Ari'},
      );
      expect(trama.repository, isNull);
      expect(trama.defer, isNull);
      await tester.pumpWidget(
        TramaScope(
          trama: trama,
          child: plainApp(
            home: TramaScreen.document(
              TramaDocument.parse(
                _doc('dev/tela', _text(_expr(r'"olá ${env.nome}"'))),
              ),
            ),
          ),
        ),
      );
      expect(find.text('olá Ari'), findsOneWidget);
    });

    testWidgets('sem repositório, TramaScreen(id) dá erro claro', (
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
          child: plainApp(home: const TramaScreen('loja/home')),
        ),
      );
      await tester.pump();
      expect(errors.single.message, contains('needs a repository'));
    });

    testWidgets('sem TramaScope lança FlutterError', (tester) async {
      await tester.pumpWidget(plainApp(home: const TramaScreen('loja/home')));
      expect(tester.takeException(), isA<FlutterError>());
    });

    testWidgets('TramaView continua para quem já tem o controlador', (
      tester,
    ) async {
      final h = _Harness(MapSource(files));
      final loaded = await h.trama.repository!.load(
        ScreenId.parse('loja/home'),
      );
      final controller = h.trama.controller(loaded.document);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        h.wrap(
          Column(
            children: [
              const Text('nativo'),
              TramaView(controller: controller),
            ],
          ),
        ),
      );
      expect(find.text('nativo'), findsOneWidget);
      expect(find.text('início'), findsOneWidget);
    });
  });

  group('TramaFlutter', () {
    final registry = (TramaWidgets()..use(plainWidgets)).freeze();

    test('repository e remote juntos são rejeitados', () {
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

    test('pruneCache chega ao repositório e não combina com repository', () {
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
    });

    test('monta o repositório com bundled e cache', () async {
      final trama = TramaFlutter(
        registry: registry,
        remote: MapSource(const {}),
        bundled: MapSource(files),
        cache: StorageCache(MemoryStorage()),
      );
      final loaded = await trama.repository!.load(ScreenId.parse('loja/home'));
      expect(loaded.origin, ScreenOrigin.bundled);
    });

    test('env do controlador soma o da raiz', () {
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
    test('lê de <root>/<path> no bundle', () async {
      final bundle = _Bundle({
        'assets/trama/loja/manifest.json': [1, 2, 3],
      });
      final source = AssetSource('assets/trama', bundle: bundle);
      final response = await source.read(
        const SourceRequest('loja/manifest.json'),
      );
      expect(response.bytes, [1, 2, 3]);
      expect(response.metadata['asset'], 'assets/trama/loja/manifest.json');
      expect(bundle.keys, ['assets/trama/loja/manifest.json']);
    });

    test('root vazio usa o caminho direto', () async {
      final bundle = _Bundle({
        'loja/manifest.json': [9],
      });
      final response = await AssetSource(
        '',
        bundle: bundle,
      ).read(const SourceRequest('loja/manifest.json'));
      expect(response.bytes, [9]);
    });

    test('asset ausente lança SourceNotFound', () async {
      await expectLater(
        AssetSource(
          'assets',
          bundle: _Bundle(const {}),
        ).read(const SourceRequest('loja/x.json')),
        throwsA(
          isA<SourceNotFound>().having((e) => e.path, 'path', 'loja/x.json'),
        ),
      );
    });

    testWidgets('repositório sobre AssetSource carrega a tela', (tester) async {
      final bundle = _Bundle({
        for (final MapEntry(:key, :value) in files.entries)
          'assets/trama/$key': value,
      });
      final h = _Harness(AssetSource('assets/trama', bundle: bundle));
      await tester.pumpWidget(h.wrap(const TramaScreen('loja/home')));
      await tester.pump();
      await tester.pump();
      expect(find.text('início'), findsOneWidget);
      expect(bundle.keys, [
        'assets/trama/loja/manifest.json',
        'assets/trama/loja/files/home.json',
      ]);
    });
  });
}
