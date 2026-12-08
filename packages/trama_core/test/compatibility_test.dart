import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/widgets.dart';
import 'package:trama_core/trama.dart'
    show
        Capabilities,
        CapabilitiesHeader,
        ErrorKind,
        LoadedScreen,
        Manifest,
        MapSource,
        RegistrySnapshot,
        ScreenId,
        SourceRequest,
        SourceResponse,
        TramaConstant,
        TramaLoadError,
        TramaRegistry,
        TramaRepository,
        TramaSource;

import 'package:trama_core/testing.dart' show TestModule;

import 'support/inline_screen.dart';

const _rating = ComponentSpec(
  'shop.rating',
  props: {'score': Prop(PropType.number, required: true)},
);

final _newCatalog = TramaCatalog(components: const [_rating]);

/// The app released before the rating existed.
final _oldApp = Capabilities.of(basicCatalog);

/// The app released with the rating.
final _newApp = Capabilities.of(
  TramaCatalog.merge([basicCatalog, _newCatalog]),
);

final class _Rating extends TramaWidget {
  const _Rating(this.score);

  final num score;

  @override
  String get type => _rating.name;

  @override
  int get version => _rating.version;

  @override
  void encode(NodeWriter w) => w.config('score', score);
}

Screen _textOnly() =>
    InlineScreen(id: 'shop/product', build: () => const Text('Rating 4 of 5'));

Screen _withRating() =>
    InlineScreen(id: 'shop/product', build: () => const _Rating(4));

Screen _withFallback() => InlineScreen(
  id: 'shop/product',
  build: () =>
      const Fallback(child: _Rating(4), fallback: Text('Rating 4 of 5')),
);

ExportPlan _plan(
  Screen Function() screen, {
  Manifest? previous,
  List<Capabilities> keepFor = const [],
}) {
  final plan = ExportPlanner(
    TestModule('shop', [screen()], catalog: _newCatalog),
    base: basicCatalog,
    package: 'shop_screens',
  ).plan(previous: previous, keepFor: keepFor);
  expect(plan.errors, isEmpty);
  return plan;
}

/// Every file of [plans], under the namespace folder, with the manifest of
/// the last one.
Map<String, List<int>> _blob(List<ExportPlan> plans) => {
  for (final plan in plans)
    for (final MapEntry(:key, :value) in plan.files.entries) 'shop/$key': value,
};

RegistrySnapshot<Object?> _registry() => TramaRegistry<Object?>().freeze();

TramaRepository _repository(TramaSource remote, Capabilities app) =>
    TramaRepository(registry: _registry(), remote: remote, capabilities: app);

String? _rootType(LoadedScreen loaded) => loaded.document.root.type;

/// A back end that picks the screens: it knows the capabilities of each
/// released version by hash and answers each one with its own manifest.
final class _Server implements TramaSource {
  _Server(this.files, List<Capabilities> released)
    : _byHash = {for (final app in released) app.hash: app};

  final Map<String, List<int>> files;
  final Map<String, Capabilities> _byHash;
  final List<String?> received = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final bytes = files[request.path]!;
    if (!request.path.endsWith('manifest.json')) return SourceResponse(bytes);
    final hash = request.metadata[CapabilitiesHeader.defaultHeader];
    received.add(hash);
    final app = _byHash[hash];
    if (app == null) return SourceResponse(bytes);
    final manifest = Manifest.parse(utf8.decode(bytes));
    return SourceResponse(
      utf8.encode(jsonEncode(manifest.select(app).toJson())),
    );
  }
}

void main() {
  group('two apps, different capabilities', () {
    test('with Fallback, both open the same candidate', () async {
      final plan = _plan(_withFallback);
      final candidate = plan.manifest!.screens.single.candidates.single;
      expect(
        candidate.requires.components.keys,
        isNot(contains('shop.rating')),
      );
      final remote = MapSource(_blob([plan]));

      final old = await _repository(remote, _oldApp).load(
        ScreenId.parse('shop/product'),
      );
      final current = await _repository(remote, _newApp).load(
        ScreenId.parse('shop/product'),
      );
      expect(old.hash, candidate.hash);
      expect(current.hash, candidate.hash);
      final root = current.document.root;
      expect(root.type, 'shop.rating');
      expect(root.fallback!.type, 'text');
      expect(
        (root.fallback!.props['data']! as TramaConstant).value,
        'Rating 4 of 5',
      );
    });

    test(
      'without Fallback, each app opens the candidate it supports',
      () async {
        final first = _plan(_textOnly);
        final second = _plan(_withRating, previous: first.manifest);
        final candidates = second.manifest!.screens.single.candidates;
        expect(candidates, hasLength(2));
        final remote = MapSource(_blob([first, second]));

        final old = await _repository(remote, _oldApp).load(
          ScreenId.parse('shop/product'),
        );
        final current = await _repository(remote, _newApp).load(
          ScreenId.parse('shop/product'),
        );
        expect(_rootType(old), 'text');
        expect(old.hash, candidates.last.hash);
        expect(_rootType(current), 'shop.rating');
        expect(current.hash, candidates.first.hash);
      },
    );

    test(
      'with no candidate that opens, the error is a version error listing what is missing',
      () async {
        final remote = MapSource(_blob([_plan(_withRating)]));
        await expectLater(
          _repository(remote, _oldApp).load(ScreenId.parse('shop/product')),
          throwsA(
            isA<TramaLoadError>()
                .having((e) => e.kind, 'kind', ErrorKind.version)
                .having((e) => e.missing, 'missing', [
                  'component shop.rating v1',
                ]),
          ),
        );
      },
    );

    test('keepFor keeps only the candidate of each supported version', () {
      final first = _plan(_textOnly);
      final second = _plan(_withRating, previous: first.manifest);
      final third = _plan(
        _withFallback,
        previous: second.manifest,
        keepFor: [_oldApp, _newApp],
      );
      // The fallback candidate opens in both apps: nothing older stays.
      expect(third.manifest!.screens.single.candidates, hasLength(1));

      final dropped = _plan(
        _withRating,
        previous: second.manifest,
        keepFor: [_newApp],
      );
      expect(
        dropped.manifest!.screens.single.candidates.map((c) => c.hash),
        [second.manifest!.screens.single.candidates.first.hash],
      );
    });
  });

  group('negotiation on the server', () {
    test(
      'CapabilitiesHeader sends the hash only when reading the manifest',
      () async {
        final requests = <SourceRequest>[];
        final plan = _plan(_textOnly);
        final source = CapabilitiesHeader(
          _Recording(MapSource(_blob([plan])), requests),
          _oldApp,
        );
        await _repository(source, _oldApp).load(ScreenId.parse('shop/product'));
        expect(requests, hasLength(2));
        expect(requests.first.path, 'shop/manifest.json');
        expect(requests.first.metadata, {'x-trama-capabilities': _oldApp.hash});
        expect(requests.last.metadata, isEmpty);
      },
    );

    test('the server answers each app with only its own candidate', () async {
      final first = _plan(_textOnly);
      final second = _plan(_withRating, previous: first.manifest);
      final server = _Server(_blob([first, second]), [_oldApp, _newApp]);

      for (final (app, type) in [
        (_oldApp, 'text'),
        (_newApp, 'shop.rating'),
      ]) {
        final repository = _repository(CapabilitiesHeader(server, app), app);
        final loaded = await repository.load(ScreenId.parse('shop/product'));
        expect(_rootType(loaded), type);
        final manifest = await repository.manifest('shop');
        expect(manifest.screens.single.candidates, hasLength(1));
      }
      expect(server.received, [_oldApp.hash, _newApp.hash]);
    });

    test('an unknown hash gets the whole manifest', () async {
      final first = _plan(_textOnly);
      final second = _plan(_withRating, previous: first.manifest);
      final server = _Server(_blob([first, second]), [_newApp]);
      final repository = _repository(
        CapabilitiesHeader(server, _oldApp),
        _oldApp,
      );
      final loaded = await repository.load(ScreenId.parse('shop/product'));
      expect(_rootType(loaded), 'text');
      expect(
        (await repository.manifest('shop')).screens.single.candidates,
        hasLength(2),
      );
    });

    test('Manifest.select keeps the newest when nothing opens', () {
      final manifest = _plan(_withRating).manifest!;
      final selected = manifest.select(_oldApp);
      expect(
        selected.screens.single.candidates.single.hash,
        manifest.screens.single.candidates.single.hash,
      );
    });
  });

  group('Capabilities.hash', () {
    test(
      'is the SHA-256 of the compact JSON and changes with the capabilities',
      () {
        expect(_oldApp.hash, sha256(utf8.encode(jsonEncode(_oldApp.toJson()))));
        expect(_oldApp.hash, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(_oldApp.hash, isNot(_newApp.hash));
        expect(Capabilities.fromJson(_newApp.toJson()).hash, _newApp.hash);
      },
    );
  });
}

final class _Recording implements TramaSource {
  _Recording(this.source, this.requests);

  final TramaSource source;
  final List<SourceRequest> requests;

  @override
  Future<SourceResponse> read(SourceRequest request) {
    requests.add(request);
    return source.read(request);
  }
}
