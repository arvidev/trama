import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/testing.dart';
import 'package:trama_core/renderer.dart';

/// The key of every encrypted cache of these tests.
final _cacheKey = EncryptedStorage.newKey();

const _fresh = ComponentSpec('x.fresh', version: 2);

Map<String, Object?> _doc(
  String id,
  String text, {
  Map<String, Object?>? params,
}) => {
  'sdui': 1,
  'id': id,
  'params': ?params,
  'state': <String, Object?>{},
  'root': {'type': 'text', 'text': text},
};

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

final class _Candidate {
  _Candidate(
    this.file,
    this.bytes, {
    this.components = const {},
    this.extra = const {},
    String? hash,
  }) : hash = hash ?? sha256(bytes);

  final String file;
  final List<int> bytes;
  final Map<String, int> components;
  final Map<String, Object?> extra;
  final String hash;

  Map<String, Object?> toJson() => {
    'bytes': bytes.length,
    'file': file,
    'hash': hash,
    'requires': {
      'actions': <String, Object?>{},
      'components': components,
      'expr': 1,
      'functions': <String, Object?>{},
      'sdui': 1,
      'services': <String, Object?>{},
      ...extra,
    },
  };
}

final class _Blob {
  _Blob(this.namespace);

  final String namespace;
  final Map<String, List<_Candidate>> _screens = {};
  final Map<String, Map<String, Object?>> _params = {};

  _Candidate screen(
    String name,
    String text, {
    Map<String, int> components = const {},
    Map<String, Object?> requires = const {},
    String? hash,
    List<int>? bytes,
    Map<String, Object?>? params,
  }) {
    final id = '$namespace/$name';
    final file = 'files/$name.${(_screens[id]?.length ?? 0)}.json';
    final content = bytes ?? _bytes(_doc(id, text));
    final candidate = _Candidate(
      file,
      content,
      components: components,
      extra: requires,
      hash: hash,
    );
    (_screens[id] ??= []).add(candidate);
    if (params != null) _params[id] = params;
    return candidate;
  }

  Map<String, Object?> manifest() => {
    'manifest': 1,
    'namespace': namespace,
    'package': '${namespace}_screens',
    'screens': [
      for (final MapEntry(:key, :value) in _screens.entries)
        {
          'candidates': [
            for (final candidate in value.reversed) candidate.toJson(),
          ],
          'id': key,
          'params': ?_params[key],
          'source': 'lib/$key.dart',
        },
    ],
  };

  Map<String, List<int>> files() => {
    '$namespace/manifest.json': _bytes(manifest()),
    for (final candidates in _screens.values)
      for (final candidate in candidates)
        '$namespace/${candidate.file}': candidate.bytes,
  };

  MapSource source() => MapSource(files());
}

final class _Failing implements TramaSource {
  final List<SourceRequest> reads = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    reads.add(request);
    throw StateError('offline');
  }
}

final class _Slow implements TramaSource {
  _Slow(this.inner, this.delay);

  final TramaSource inner;
  final Duration delay;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    await Future<void>.delayed(delay);
    return inner.read(request);
  }
}

final class _BrokenCache implements TramaCache {
  @override
  Future<List<int>?> readManifest(String namespace) async => null;

  @override
  Future<void> writeManifest(String namespace, List<int> bytes) async =>
      throw StateError('disk full');

  @override
  Future<List<int>?> readFile(String hash) async => null;

  @override
  Future<void> writeFile(String hash, List<int> bytes) async =>
      throw StateError('disk full');

  @override
  Future<void> deleteFile(String hash) async {}

  @override
  Future<List<String>> files() async => const [];

  @override
  Future<List<String>> manifests() async => const [];
}

/// [StorageCache] whose reads, deletions and manifest writes can be held or
/// made to fail, recording what reached the storage.
final class _GatedCache implements TramaCache {
  _GatedCache(this.inner);

  final StorageCache inner;
  final List<String> log = [];
  Completer<void>? readGate;
  Completer<void>? deleteGate;
  bool writeManifests = true;
  Object? manifestsError;
  Object? deleteError;

  @override
  Future<List<int>?> readManifest(String namespace) =>
      inner.readManifest(namespace);

  @override
  Future<void> writeManifest(String namespace, List<int> bytes) async {
    if (writeManifests) await inner.writeManifest(namespace, bytes);
  }

  @override
  Future<List<int>?> readFile(String hash) async {
    log.add('read $hash');
    await readGate?.future;
    return inner.readFile(hash);
  }

  @override
  Future<void> writeFile(String hash, List<int> bytes) {
    log.add('write $hash');
    return inner.writeFile(hash, bytes);
  }

  @override
  Future<void> deleteFile(String hash) async {
    log.add('delete $hash');
    await deleteGate?.future;
    if (deleteError case final error?) throw error;
    await inner.deleteFile(hash);
    log.add('deleted $hash');
  }

  @override
  Future<List<String>> files() => inner.files();

  @override
  Future<List<String>> manifests() async {
    if (manifestsError case final error?) throw error;
    return inner.manifests();
  }
}

final class _Xor implements TramaCodec {
  const _Xor();

  @override
  List<int> encode(Object? value) => [
    for (final byte in utf8.encode(jsonEncode(value))) byte ^ 0x5a,
  ];

  @override
  Object? decode(List<int> bytes) =>
      jsonDecode(utf8.decode([for (final byte in bytes) byte ^ 0x5a]));
}

List<int> _xor(List<int> bytes) => [for (final byte in bytes) byte ^ 0x2b];

RegistrySnapshot<Object?> _registry([
  void Function(TramaRegistry<Object?> registry)? setup,
]) {
  final registry = TramaRegistry<Object?>();
  setup?.call(registry);
  return registry.freeze();
}

String _text(LoadedScreen loaded) {
  final value = loaded.document.root.props['text'];
  return value is TramaConstant ? '${value.value}' : '$value';
}

ScreenId _id(String value) => ScreenId.parse(value);

void main() {
  group('remote', () {
    test(
      'reads manifest and file, checks the hash and writes to the cache',
      () async {
        final blob = _Blob('shop');
        final home = blob.screen(
          'home',
          'start',
          params: {
            'id': {'type': 'string', 'required': true},
          },
        );
        final remote = blob.source();
        final cache = StorageCache(MemoryStorage(), key: _cacheKey);
        final repository = TramaRepository(
          registry: _registry(),
          remote: remote,
          cache: cache,
        );

        final loaded = await repository.load(_id('shop/home'));

        expect(_text(loaded), 'start');
        expect(loaded.id.value, 'shop/home');
        expect(loaded.origin, ScreenOrigin.remote);
        expect(loaded.manifestOrigin, ScreenOrigin.remote);
        expect(loaded.hash, home.hash);
        expect(loaded.candidate.file, home.file);
        expect(loaded.params.keys, ['id']);
        expect(loaded.params['id']!.required, isTrue);
        expect(loaded.attempts, isEmpty);
        expect(
          [for (final read in remote.reads) read.path],
          ['shop/manifest.json', 'shop/${home.file}'],
        );
        expect(
          await cache.readManifest('shop'),
          blob.files()['shop/manifest.json'],
        );
        expect(await cache.readFile(home.hash), home.bytes);
      },
    );

    test('a screen of another namespace uses its own manifest', () async {
      final shop = _Blob('shop')..screen('home', 'shop');
      final offers = _Blob('offers')..screen('featured', 'offers');
      final remote = MapSource({...shop.files(), ...offers.files()});
      final repository = TramaRepository(registry: _registry(), remote: remote);

      expect(_text(await repository.load(_id('offers/featured'))), 'offers');
      expect(_text(await repository.load(_id('shop/home'))), 'shop');
      expect(await repository.manifest('offers'), isA<Manifest>());
    });
  });

  group('manifest in memory', () {
    test(
      'valid: another screen of the namespace does not reread the manifest',
      () async {
        final blob = _Blob('shop')
          ..screen('home', 'a')
          ..screen('profile', 'b');
        final remote = blob.source();
        final repository = TramaRepository(
          registry: _registry(),
          remote: remote,
        );

        await repository.load(_id('shop/home'));
        final profile = await repository.load(_id('shop/profile'));

        expect(profile.manifestOrigin, ScreenOrigin.memory);
        expect(
          remote.reads.where((read) => read.path == 'shop/manifest.json'),
          hasLength(1),
        );
      },
    );

    test('expired: rereads the remote and sees the new version', () async {
      var now = DateTime(2026, 11, 18, 10);
      final blob = _Blob('shop')..screen('home', 'v1');
      final remote = blob.source();
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        manifestMaxAge: const Duration(minutes: 5),
        now: () => now,
      );
      expect(_text(await repository.load(_id('shop/home'))), 'v1');

      blob.screen('home', 'v2');
      blob.files().forEach(remote.put);
      now = now.add(const Duration(minutes: 4, seconds: 59));
      final cached = await repository.load(_id('shop/home'));
      expect(_text(cached), 'v1');
      expect(cached.manifestOrigin, ScreenOrigin.memory);

      now = now.add(const Duration(seconds: 1));
      final fresh = await repository.load(_id('shop/home'));
      expect(_text(fresh), 'v2');
      expect(fresh.manifestOrigin, ScreenOrigin.remote);
    });

    test('expire forces a reread', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(registry: _registry(), remote: remote);
      await repository.load(_id('shop/home'));
      repository.expire('shop');
      expect(
        (await repository.load(_id('shop/home'))).manifestOrigin,
        ScreenOrigin.remote,
      );
      repository.expire();
      expect(
        (await repository.load(_id('shop/home'))).manifestOrigin,
        ScreenOrigin.remote,
      );
      expect(
        remote.reads.where((read) => read.path == 'shop/manifest.json'),
        hasLength(3),
      );
    });

    test('expired and remote down, no cache: uses the one in memory', () async {
      var now = DateTime(2026);
      final blob = _Blob('shop')..screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        now: () => now,
      );
      await repository.load(_id('shop/home'));
      remote.remove('shop/manifest.json');
      now = now.add(const Duration(hours: 1));

      final loaded = await repository.load(_id('shop/home'));
      expect(loaded.manifestOrigin, ScreenOrigin.memory);
      expect(loaded.origin, ScreenOrigin.remote);
      expect(loaded.attempts.single.origin, ScreenOrigin.remote);
      expect(loaded.attempts.single.error, isA<SourceNotFound>());
    });
  });

  group('cache by hash', () {
    test('a cached file is not reread from the remote', () async {
      final blob = _Blob('shop');
      final home = blob.screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: StorageCache(MemoryStorage(), key: _cacheKey),
      );
      await repository.load(_id('shop/home'));
      repository.expire();

      final again = await repository.load(_id('shop/home'));
      expect(again.origin, ScreenOrigin.cache);
      expect(again.manifestOrigin, ScreenOrigin.remote);
      expect(
        remote.reads.where((read) => read.path == 'shop/${home.file}'),
        hasLength(1),
      );
    });

    test('valid forever: another instance opens offline', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      await TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
      ).load(_id('shop/home'));

      final offline = _Failing();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: offline,
        cache: cache,
      ).load(_id('shop/home'));

      expect(_text(loaded), 'a');
      expect(loaded.origin, ScreenOrigin.cache);
      expect(loaded.manifestOrigin, ScreenOrigin.cache);
      expect(loaded.attempts.single.origin, ScreenOrigin.remote);
      expect(offline.reads.single.path, 'shop/manifest.json');
    });

    test('a cached file with the wrong hash is deleted and reread', () async {
      final blob = _Blob('shop');
      final home = blob.screen('home', 'a');
      final storage = MemoryStorage();
      final cache = StorageCache(storage, key: _cacheKey);
      await cache.writeFile(home.hash, _bytes(_doc('shop/home', 'tampered')));
      final repository = TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
      );

      final loaded = await repository.load(_id('shop/home'));

      expect(_text(loaded), 'a');
      expect(loaded.origin, ScreenOrigin.remote);
      expect(loaded.attempts.single.origin, ScreenOrigin.cache);
      expect(loaded.attempts.single.error, isA<HashMismatch>());
      expect(await cache.readFile(home.hash), home.bytes);
    });

    test('a failure writing to the cache does not break the load', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final observer = RecordingObserver();
      final repository = TramaRepository(
        registry: _registry((r) => r.observer(observer)),
        remote: blob.source(),
        cache: _BrokenCache(),
      );

      expect(_text(await repository.load(_id('shop/home'))), 'a');
      final errors = observer.events.whereType<ErrorReported>().toList();
      expect(errors, hasLength(2));
      expect(errors.first.error.kind, ErrorKind.load);
      expect(errors.first.error.message, contains('disk full'));
    });
  });

  group('fallback', () {
    test('remote failed: manifest and file from the cache', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      final files = blob.files();
      await cache.writeManifest('shop', files['shop/manifest.json']!);
      final home = blob.manifest()['screens']! as List<Object?>;
      final hash =
          (((home.single! as Map)['candidates'] as List).single as Map)['hash']
              as String;
      await cache.writeFile(hash, files.values.last);

      final loaded = await TramaRepository(
        registry: _registry(),
        remote: _Failing(),
        cache: cache,
      ).load(_id('shop/home'));

      expect(loaded.manifestOrigin, ScreenOrigin.cache);
      expect(loaded.origin, ScreenOrigin.cache);
    });

    test('remote failed and cache empty: bundled', () async {
      final blob = _Blob('shop')..screen('home', 'bundled');
      final remote = _Failing();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: blob.source(),
        cache: StorageCache(MemoryStorage(), key: _cacheKey),
      ).load(_id('shop/home'));

      expect(_text(loaded), 'bundled');
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(loaded.manifestOrigin, ScreenOrigin.bundled);
      expect(
        [for (final a in loaded.attempts) a.origin],
        [ScreenOrigin.remote],
      );
    });

    test('manifest from the cache, remote file fails: bundled', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      await cache.writeManifest('shop', blob.files()['shop/manifest.json']!);
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: _Failing(),
        bundled: blob.source(),
        cache: cache,
      ).load(_id('shop/home'));

      expect(loaded.manifestOrigin, ScreenOrigin.bundled);
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(
        [for (final a in loaded.attempts) a.origin],
        [ScreenOrigin.remote, ScreenOrigin.remote],
      );
      expect(loaded.attempts.last.path, startsWith('shop/files/home'));
    });

    test(
      'screen absent from the remote manifest, present in the bundled one',
      () async {
        final remote = (_Blob('shop')..screen('home', 'a')).source();
        final bundled = (_Blob('shop')..screen('help', 'bundled')).source();
        final loaded = await TramaRepository(
          registry: _registry(),
          remote: remote,
          bundled: bundled,
        ).load(_id('shop/help'));

        expect(loaded.origin, ScreenOrigin.bundled);
        expect(loaded.attempts.single.error, isA<TramaFormatException>());
      },
    );

    test('screen nowhere: load error with the attempts', () async {
      final remote = (_Blob('shop')..screen('home', 'a')).source();
      final future = TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: MapSource(const {}),
      ).load(_id('shop/gone'));

      await expectLater(
        future,
        throwsA(
          isA<TramaLoadError>()
              .having((e) => e.kind, 'kind', ErrorKind.load)
              .having((e) => e.screen.value, 'screen', 'shop/gone')
              .having((e) => e.documentId, 'documentId', 'shop/gone')
              .having((e) => e.message, 'message', contains('shop/gone'))
              .having(
                (e) => [for (final a in e.attempts) a.origin],
                'attempts',
                [ScreenOrigin.remote, ScreenOrigin.bundled],
              ),
        ),
      );
    });

    test('no origin: manifest() throws load', () async {
      final repository = TramaRepository(
        registry: _registry(),
        remote: _Failing(),
      );
      await expectLater(
        repository.manifest('shop'),
        throwsA(
          isA<TramaError>()
              .having((e) => e.kind, 'kind', ErrorKind.load)
              .having((e) => e.cause, 'cause', hasLength(1)),
        ),
      );
    });

    test('a manifest with another namespace counts as a failure', () async {
      final other = _Blob('other')..screen('home', 'a');
      final remote = MapSource({
        'shop/manifest.json': other.files()['other/manifest.json']!,
      });
      final bundled = (_Blob('shop')..screen('home', 'b')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('shop/home'));
      expect(_text(loaded), 'b');
      expect(
        '${loaded.attempts.single.error}',
        contains('declares the namespace "other"'),
      );
    });

    test('a file with another screen counts as a failure', () async {
      final blob = _Blob('shop')
        ..screen('home', 'x', bytes: _bytes(_doc('shop/profile', 'x')));
      await expectLater(
        TramaRepository(
          registry: _registry(),
          remote: blob.source(),
        ).load(_id('shop/home')),
        throwsA(
          isA<TramaLoadError>().having(
            (e) => '${e.attempts.single.error}',
            'error',
            contains('holds the screen "shop/profile"'),
          ),
        ),
      );
    });
  });

  group('version', () {
    test('incompatible candidate: opens the previous one', () async {
      final blob = _Blob('shop');
      final old = blob.screen('home', 'v1');
      blob.screen('home', 'v2', components: {'x.fresh': 2});
      final remote = blob.source();

      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
      ).load(_id('shop/home'));

      expect(_text(loaded), 'v1');
      expect(loaded.hash, old.hash);
      expect(remote.reads.last.path, 'shop/${old.file}');
    });

    test('requires with an unknown category: opens the previous one', () async {
      final blob = _Blob('shop');
      final old = blob.screen('home', 'v1');
      blob.screen(
        'home',
        'v2',
        requires: {
          'templates': {'shop.card': 1},
        },
      );
      final remote = blob.source();

      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
      ).load(_id('shop/home'));

      expect(_text(loaded), 'v1');
      expect(loaded.hash, old.hash);
      expect(remote.reads.last.path, 'shop/${old.file}');
    });

    test('only an unknown category: bundled, or a version error', () async {
      final remote =
          (_Blob('shop')..screen(
                'home',
                'nova',
                requires: {
                  'templates': {'shop.card': 1},
                },
              ))
              .source();
      final bundled = (_Blob('shop')..screen('home', 'bundled')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('shop/home'));
      expect(_text(loaded), 'bundled');
      expect(loaded.origin, ScreenOrigin.bundled);

      await expectLater(
        TramaRepository(
          registry: _registry(),
          remote: remote,
        ).load(_id('shop/home')),
        throwsA(
          isA<TramaLoadError>()
              .having((e) => e.kind, 'kind', ErrorKind.version)
              .having((e) => e.missing, 'missing', [
                'unknown requirement templates',
              ]),
        ),
      );
    });

    test('an app with the component opens the newest', () async {
      final blob = _Blob('shop')
        ..screen('home', 'v1')
        ..screen('home', 'v2', components: {'x.fresh': 2});
      final loaded = await TramaRepository(
        registry: _registry(
          (r) => r.component(const ComponentDefinition(_fresh, null)),
        ),
        remote: blob.source(),
      ).load(_id('shop/home'));
      expect(_text(loaded), 'v2');
    });

    test('explicit capabilities simulate an old app', () async {
      final blob = _Blob('shop')
        ..screen('home', 'v1')
        ..screen('home', 'v2', components: {'x.fresh': 2});
      final loaded = await TramaRepository(
        registry: _registry(
          (r) => r.component(const ComponentDefinition(_fresh, null)),
        ),
        remote: blob.source(),
        capabilities: Capabilities(),
      ).load(_id('shop/home'));
      expect(_text(loaded), 'v1');
    });

    test('none compatible on the remote: bundled', () async {
      final remote = (_Blob(
        'shop',
      )..screen('home', 'nova', components: {'x.fresh': 2})).source();
      final bundled = (_Blob('shop')..screen('home', 'bundled')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('shop/home'));
      expect(_text(loaded), 'bundled');
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(
        (loaded.attempts.single.error as TramaFormatException).kind,
        ErrorKind.version,
      );
    });

    test(
      'none compatible anywhere: version error with the list',
      () async {
        final observer = RecordingObserver();
        final remote =
            (_Blob('shop')..screen(
                  'home',
                  'nova',
                  components: {'x.fresh': 2, 'x.other': 1},
                ))
                .source();
        final bundled = (_Blob(
          'shop',
        )..screen('home', 'stale', components: {'x.fresh': 1})).source();

        await expectLater(
          TramaRepository(
            registry: _registry((r) => r.observer(observer)),
            remote: remote,
            bundled: bundled,
          ).load(_id('shop/home')),
          throwsA(
            isA<TramaLoadError>()
                .having((e) => e.kind, 'kind', ErrorKind.version)
                .having((e) => e.missing, 'missing', hasLength(2))
                .having((e) => e.missing.join(), 'missing', contains('x.fresh'))
                .having((e) => e.message, 'message', contains('x.other'))
                .having((e) => e.attempts, 'attempts', hasLength(2)),
          ),
        );
        final failed = observer.events.whereType<ScreenLoadFailed>().single;
        expect(failed.screen, 'shop/home');
        expect(failed.error.kind, ErrorKind.version);
      },
    );

    test(
      'incompatible on the remote and the bundled file broken: load',
      () async {
        final remote = (_Blob(
          'shop',
        )..screen('home', 'nova', components: {'x.fresh': 2})).source();
        final bundled = (_Blob(
          'shop',
        )..screen('home', 'b', hash: 'f' * 64)).source();
        await expectLater(
          TramaRepository(
            registry: _registry(),
            remote: remote,
            bundled: bundled,
          ).load(_id('shop/home')),
          throwsA(
            isA<TramaLoadError>().having((e) => e.kind, 'kind', ErrorKind.load),
          ),
        );
      },
    );
  });

  group('SHA-256', () {
    test(
      'wrong hash on the remote: discards, does not write and falls back to the bundled one',
      () async {
        final remote = (_Blob(
          'shop',
        )..screen('home', 'a', hash: '0' * 64)).source();
        final bundled = (_Blob('shop')..screen('home', 'bundled')).source();
        final cache = StorageCache(MemoryStorage(), key: _cacheKey);

        final loaded = await TramaRepository(
          registry: _registry(),
          remote: remote,
          bundled: bundled,
          cache: cache,
        ).load(_id('shop/home'));

        expect(_text(loaded), 'bundled');
        final mismatch = loaded.attempts.single.error as HashMismatch;
        expect(mismatch.expected, '0' * 64);
        expect(mismatch.path, startsWith('shop/files/home'));
        expect('$mismatch', contains('the manifest says'));
        expect(await cache.files(), isEmpty);
      },
    );

    test('wrong hash with no other origin: a clear load error', () async {
      final remote = (_Blob(
        'shop',
      )..screen('home', 'a', hash: '0' * 64)).source();
      await expectLater(
        TramaRepository(
          registry: _registry(),
          remote: remote,
        ).load(_id('shop/home')),
        throwsA(
          isA<TramaLoadError>()
              .having((e) => e.kind, 'kind', ErrorKind.load)
              .having((e) => e.message, 'message', contains('HashMismatch')),
        ),
      );
    });

    test('an uppercase hash also matches', () async {
      final bytes = _bytes(_doc('shop/home', 'a'));
      final blob = _Blob('shop')
        ..screen('home', 'a', bytes: bytes, hash: sha256(bytes).toUpperCase());
      expect(
        _text(
          await TramaRepository(
            registry: _registry(),
            remote: blob.source(),
          ).load(_id('shop/home')),
        ),
        'a',
      );
    });
  });

  group('deduplication', () {
    test('simultaneous loads of the same screen share one read', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(registry: _registry(), remote: remote);

      final first = repository.load(_id('shop/home'));
      final second = repository.load(_id('shop/home'));
      expect(identical(first, second), isTrue);
      expect(identical(await first, await second), isTrue);
      expect(remote.reads, hasLength(2));
    });

    test('different screens of the same namespace share the manifest', () {
      fakeAsync((async) {
        final blob = _Blob('shop')
          ..screen('home', 'a')
          ..screen('profile', 'b');
        final remote = blob.source();
        final repository = TramaRepository(
          registry: _registry(),
          remote: _Slow(remote, const Duration(milliseconds: 100)),
          now: () => DateTime(2026).add(async.elapsed),
        );
        final results = <String>[];
        repository.load(_id('shop/home')).then((l) => results.add(_text(l)));
        repository.load(_id('shop/profile')).then((l) => results.add(_text(l)));

        async.elapse(const Duration(milliseconds: 150));
        expect(results, isEmpty);
        expect(
          remote.reads.where((read) => read.path == 'shop/manifest.json'),
          hasLength(1),
        );
        async.elapse(const Duration(milliseconds: 100));
        expect(results, unorderedEquals(['a', 'b']));
        expect(remote.reads, hasLength(3));
      });
    });

    test('after finishing, a new load reads again', () {
      fakeAsync((async) {
        final blob = _Blob('shop')..screen('home', 'a');
        final remote = blob.source();
        final files = blob.files();
        remote.remove('shop/manifest.json');
        final repository = TramaRepository(
          registry: _registry(),
          remote: _Slow(remote, const Duration(milliseconds: 10)),
        );
        Object? failure;
        repository.load(_id('shop/home')).catchError((Object e) {
          failure = e;
          return Future<LoadedScreen>.error(e);
        }).ignore();
        async.elapse(const Duration(milliseconds: 20));
        expect(failure, isA<TramaLoadError>());

        remote.put('shop/manifest.json', files['shop/manifest.json']!);
        LoadedScreen? loaded;
        repository.load(_id('shop/home')).then((l) => loaded = l);
        async.elapse(const Duration(milliseconds: 30));
        expect(loaded?.origin, ScreenOrigin.remote);
      });
    });

    test('manifest valid by the fakeAsync clock', () {
      fakeAsync((async) {
        final blob = _Blob('shop')..screen('home', 'a');
        final remote = blob.source();
        final repository = TramaRepository(
          registry: _registry(),
          remote: remote,
          manifestMaxAge: const Duration(seconds: 30),
          now: () => DateTime(2026).add(async.elapsed),
        );
        final origins = <ScreenOrigin>[];
        void load() => repository
            .load(_id('shop/home'))
            .then((l) => origins.add(l.manifestOrigin));
        load();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 29));
        load();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 2));
        load();
        async.flushMicrotasks();
        expect(origins, [
          ScreenOrigin.remote,
          ScreenOrigin.memory,
          ScreenOrigin.remote,
        ]);
      });
    });
  });

  group('registry pipelines', () {
    test(
      'SourceMiddleware sees every read and the header reaches the source',
      () async {
        final blob = _Blob('shop')..screen('home', 'a');
        final remote = blob.source();
        final bundled = (_Blob('shop')..screen('help', 'b')).source();
        final seen = <String>[];
        final repository = TramaRepository(
          registry: _registry(
            (r) => r.sourceMiddleware(
              SourceMiddleware.of((request, next) {
                seen.add(request.path);
                return next(
                  request.copyWith(
                    metadata: {...request.metadata, 'x-cdn': 'key'},
                  ),
                );
              }),
            ),
          ),
          remote: remote,
          bundled: bundled,
        );
        await repository.load(_id('shop/home'));
        await repository.load(_id('shop/help'));

        expect(seen, [
          'shop/manifest.json',
          'shop/files/home.0.json',
          'shop/manifest.json',
          'shop/files/help.0.json',
        ]);
        expect([
          for (final read in [...remote.reads, ...bundled.reads]) read.metadata,
        ], everyElement({'x-cdn': 'key'}));
      },
    );

    test('SourceMiddleware can serve a mirror (short circuit)', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final mirror = blob.source();
      final repository = TramaRepository(
        registry: _registry(
          (r) => r.sourceMiddleware(
            SourceMiddleware.of((request, next) => mirror.read(request)),
          ),
        ),
        remote: _Failing(),
      );
      final loaded = await repository.load(_id('shop/home'));
      expect(loaded.origin, ScreenOrigin.remote);
      expect(mirror.reads, hasLength(2));
    });

    test(
      'DocumentMiddleware decrypts after the hash check',
      () async {
        final plain = _bytes(_doc('shop/home', 'secret'));
        final blob = _Blob('shop')
          ..screen('home', 'secret', bytes: _xor(plain));
        final sources = <String>[];
        final repository = TramaRepository(
          registry: _registry(
            (r) => r.documentMiddleware(
              DocumentMiddleware.of((request, next) {
                sources.add(request.source);
                return next(request.withBytes(_xor(request.bytes)));
              }),
            ),
          ),
          remote: blob.source(),
          cache: StorageCache(MemoryStorage(), key: _cacheKey),
        );

        final loaded = await repository.load(_id('shop/home'));
        expect(_text(loaded), 'secret');
        expect(loaded.hash, sha256(_xor(plain)));
        expect(sources, ['shop/files/home.0.json']);

        repository.expire();
        final cached = await repository.load(_id('shop/home'));
        expect(cached.origin, ScreenOrigin.cache);
        expect(_text(cached), 'secret');
      },
    );

    test(
      'the TramaCodec of the registry decodes manifest and document',
      () async {
        const codec = _Xor();
        final document = codec.encode(_doc('shop/home', 'encoded'));
        final candidate = _Candidate('files/home.json', document);
        final manifest = {
          'manifest': 1,
          'namespace': 'shop',
          'package': 'shop_screens',
          'screens': [
            {
              'candidates': [candidate.toJson()],
              'id': 'shop/home',
              'source': 'lib/home.dart',
            },
          ],
        };
        final repository = TramaRepository(
          registry: _registry((r) => r.codec(codec)),
          remote: MapSource({
            'shop/manifest.json': codec.encode(manifest),
            'shop/files/home.json': document,
          }),
        );
        expect(_text(await repository.load(_id('shop/home'))), 'encoded');
      },
    );

    test(
      'the observer sees the loaded screen, from where and the time',
      () async {
        final observer = RecordingObserver();
        final blob = _Blob('shop');
        final home = blob.screen('home', 'a');
        final repository = TramaRepository(
          registry: _registry((r) => r.observer(observer)),
          remote: _Failing(),
          bundled: blob.source(),
        );
        await repository.load(_id('shop/home'));

        final loaded = observer.events.whereType<ScreenLoaded>().single;
        expect(loaded.screen, 'shop/home');
        expect(loaded.origin, ScreenOrigin.bundled);
        expect(loaded.manifestOrigin, ScreenOrigin.bundled);
        expect(loaded.hash, home.hash);
        expect(loaded.duration, greaterThanOrEqualTo(Duration.zero));
        expect(loaded.attempts.single.origin, ScreenOrigin.remote);
        expect(
          LoggingObserver.describe(loaded),
          matches(
            RegExp(
              r'^loaded from bundled \(manifest bundled\) in \d+ ms '
              r'after 1 failure\(s\)$',
            ),
          ),
        );
      },
    );

    test('LoggingObserver describes the failure', () {
      final error = TramaLoadError(
        kind: ErrorKind.load,
        message: 'could not load',
        screen: _id('shop/home'),
      );
      expect(
        LoggingObserver.describe(
          ScreenLoadFailed(error, duration: const Duration(milliseconds: 3)),
        ),
        'load failed in 3 ms: could not load',
      );
    });

    test('an observer that throws does not break the load', () async {
      final blob = _Blob('shop')..screen('home', 'a');
      final recorder = RecordingObserver();
      final repository = TramaRepository(
        registry: _registry(
          (r) => r
            ..observer(_Throwing())
            ..observer(recorder),
        ),
        remote: blob.source(),
      );
      expect(_text(await repository.load(_id('shop/home'))), 'a');
      expect(recorder.events.whereType<ScreenLoaded>(), hasLength(1));
      expect(
        recorder.events.whereType<ErrorReported>().single.error.kind,
        ErrorKind.extension,
      );
    });
  });

  group('defer through the repository', () {
    TramaSession session(TramaRepository repository) => TramaSession(
      document: TramaDocument.parse(_doc('shop/home', 'home')),
      defer: RepositoryDeferResolver(repository),
    );

    test('source is a screen id, including from another namespace', () async {
      final remote = MapSource({
        ...(_Blob('shop')..screen('home', 'home')).files(),
        ...(_Blob('offers')..screen('featured', 'offers')).files(),
      });
      final repository = TramaRepository(registry: _registry(), remote: remote);
      final document = await session(repository)
          .loadDeferred(const DeferRequest('offers/featured', {'id': 1}));
      expect(document.id, 'offers/featured');
    });

    test('answers by position and fails only its own request', () async {
      final remote =
          (_Blob('shop')
                ..screen('a', 'A')
                ..screen('b', 'B'))
              .source();
      final repository = TramaRepository(registry: _registry(), remote: remote);
      final resolver = RepositoryDeferResolver(repository);
      final results = await resolver.resolve(const [
        DeferRequest('shop/b'),
        DeferRequest('not an id'),
        DeferRequest('shop/gone'),
        DeferRequest('shop/a'),
      ]);
      expect((results[0]! as TramaDocument).id, 'shop/b');
      expect(
        results[1],
        isA<TramaError>()
            .having((e) => e.kind, 'kind', ErrorKind.defer)
            .having((e) => e.source, 'source', 'not an id'),
      );
      expect(
        results[2],
        isA<TramaLoadError>().having((e) => e.kind, 'kind', ErrorKind.load),
      );
      expect((results[3]! as TramaDocument).id, 'shop/a');
      expect(
        remote.reads.where((read) => read.path == 'shop/manifest.json'),
        hasLength(1),
      );
    });

    test('two defers of the same screen in the same round: one read', () async {
      final remote = (_Blob('offers')..screen('featured', 'x')).source();
      final s = session(TramaRepository(registry: _registry(), remote: remote));
      final documents = await Future.wait([
        s.loadDeferred(const DeferRequest('offers/featured', {'month': 1})),
        s.loadDeferred(const DeferRequest('offers/featured', {'month': 2})),
      ]);
      expect(identical(documents[0], documents[1]), isTrue);
      expect(remote.reads, hasLength(2));
    });

    test('a repository error reaches loadDeferred', () async {
      final s = session(
        TramaRepository(registry: _registry(), remote: _Failing()),
      );
      await expectLater(
        s.loadDeferred(const DeferRequest('offers/featured')),
        throwsA(isA<TramaLoadError>()),
      );
    });
  });

  group('cache pruning', () {
    const junk = 'abc123';

    Future<Set<String>> stored(TramaCache cache) async =>
        (await cache.files()).toSet();

    test('keeps the chosen candidate and the files already loaded; '
        'deletes the rest', () async {
      final blob = _Blob('shop');
      final v1 = blob.screen('home', 'v1');
      final remote = blob.source();
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: cache,
        pruneCache: false,
      );
      await repository.load(_id('shop/home'));

      final v2 = blob.screen('home', 'v2');
      final v3 = blob.screen('home', 'v3', components: {'x.fresh': 2});
      blob.files().forEach(remote.put);
      await cache.writeFile(v3.hash, v3.bytes);
      await cache.writeFile(junk, _bytes('junk'));
      repository.expire();
      expect(_text(await repository.load(_id('shop/home'))), 'v2');

      final deleted = await repository.prune();
      expect(deleted.toSet(), {v3.hash, junk});
      expect(await stored(cache), {v1.hash, v2.hash});

      final fresh = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: cache,
        pruneCache: false,
      );
      expect(await fresh.prune(), [v1.hash]);
      expect(await stored(cache), {v2.hash});
    });

    test('prunes by itself after a new manifest, and not after the '
        'same one', () async {
      final blob = _Blob('shop');
      final v1 = blob.screen('home', 'v1');
      final remote = blob.source();
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      await cache.writeFile(junk, _bytes('junk'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: cache,
      );
      expect(repository.pruneCache, isTrue);

      await repository.load(_id('shop/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash});

      await cache.writeFile(junk, _bytes('junk'));
      repository.expire();
      await repository.load(_id('shop/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash, junk}, reason: 'same manifest');

      final v2 = blob.screen('home', 'v2');
      blob.files().forEach(remote.put);
      repository.expire();
      await repository.load(_id('shop/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash, v2.hash});
    });

    test('pruneCache: false deletes nothing; prune() deletes and repeating '
        'deletes no more', () async {
      final blob = _Blob('shop');
      final v1 = blob.screen('home', 'v1');
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      await cache.writeFile(junk, _bytes('junk'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
        pruneCache: false,
      );
      await repository.load(_id('shop/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash, junk});

      expect(await repository.prune(), [junk]);
      expect(await repository.prune(), isEmpty);
      expect(await stored(cache), {v1.hash});
    });

    test('without a cache there is nothing to prune', () async {
      final repository = TramaRepository(
        registry: _registry(),
        remote: (_Blob('shop')..screen('home', 'v1')).source(),
      );
      expect(await repository.prune(), isEmpty);
    });

    test('calls during a prune wait and run once more', () async {
      final blob = _Blob('shop')..screen('home', 'v1');
      final cache = _GatedCache(StorageCache(MemoryStorage(), key: _cacheKey));
      await cache.inner.writeManifest(
        'shop',
        blob.files()['shop/manifest.json']!,
      );
      await cache.inner.writeFile(junk, _bytes('junk'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
        pruneCache: false,
      );
      final gate = cache.deleteGate = Completer<void>();
      final first = repository.prune();
      final second = repository.prune();
      final third = repository.prune();
      expect(identical(second, third), isTrue);
      await pumpEventQueue();
      gate.complete();
      expect(await first, [junk]);
      expect(await second, isEmpty);
    });

    test('does not delete the file an in-flight load chose', () async {
      final old = _Blob('shop');
      final v1 = old.screen('home', 'v1');
      final next = _Blob('shop')
        ..screen('home', 'v1')
        ..screen('home', 'v2');
      final cache = _GatedCache(StorageCache(MemoryStorage(), key: _cacheKey))
        ..writeManifests = false;
      await cache.inner.writeManifest(
        'shop',
        next.files()['shop/manifest.json']!,
      );
      await cache.inner.writeFile(v1.hash, v1.bytes);
      final repository = TramaRepository(
        registry: _registry(),
        remote: old.source(),
        cache: cache,
        pruneCache: false,
      );

      final gate = cache.readGate = Completer<void>();
      final loading = repository.load(_id('shop/home'));
      await pumpEventQueue();
      expect(cache.log, ['read ${v1.hash}']);

      expect(await repository.prune(), isEmpty);
      gate.complete();
      final loaded = await loading;
      expect(loaded.origin, ScreenOrigin.cache);
      expect(await stored(cache), {v1.hash});
    });

    test('a load that chooses a file being deleted waits and reads the '
        'remote', () async {
      final old = _Blob('shop');
      final v1 = old.screen('home', 'v1');
      final next = _Blob('shop')
        ..screen('home', 'v1')
        ..screen('home', 'v2');
      final cache = _GatedCache(StorageCache(MemoryStorage(), key: _cacheKey))
        ..writeManifests = false;
      await cache.inner.writeManifest(
        'shop',
        next.files()['shop/manifest.json']!,
      );
      await cache.inner.writeFile(v1.hash, v1.bytes);
      final repository = TramaRepository(
        registry: _registry(),
        remote: old.source(),
        cache: cache,
        pruneCache: false,
      );

      final gate = cache.deleteGate = Completer<void>();
      final pruning = repository.prune();
      await pumpEventQueue();
      final loading = repository.load(_id('shop/home'));
      await pumpEventQueue();
      expect(cache.log, ['delete ${v1.hash}']);

      gate.complete();
      expect(await pruning, [v1.hash]);
      final loaded = await loading;
      expect(loaded.origin, ScreenOrigin.remote);
      expect(cache.log, [
        'delete ${v1.hash}',
        'deleted ${v1.hash}',
        'read ${v1.hash}',
        'write ${v1.hash}',
      ]);
      expect(await stored(cache), {v1.hash});
    });

    test('a failure in the automatic prune becomes ErrorReported and the load goes on; '
        'prune() throws', () async {
      final blob = _Blob('shop')..screen('home', 'v1');
      final cache = _GatedCache(StorageCache(MemoryStorage(), key: _cacheKey))
        ..manifestsError = StateError('disk');
      final observer = RecordingObserver();
      final repository = TramaRepository(
        registry: _registry((r) => r.observer(observer)),
        remote: blob.source(),
        cache: cache,
      );
      final loaded = await repository.load(_id('shop/home'));
      expect(loaded.origin, ScreenOrigin.remote);
      await pumpEventQueue();
      final error = observer.of<ErrorReported>().single.error;
      expect(error.kind, ErrorKind.load);
      expect(error.message, contains('pruning the cache failed'));

      await expectLater(
        repository.prune(),
        throwsA(
          isA<TramaError>().having((e) => e.kind, 'kind', ErrorKind.load),
        ),
      );

      cache
        ..manifestsError = null
        ..deleteError = StateError('read only');
      await cache.inner.writeFile(junk, _bytes('junk'));
      await expectLater(repository.prune(), throwsA(isA<TramaError>()));
      expect(await stored(cache), contains(junk));
    });

    test('never touches the bundled files', () async {
      final blob = _Blob('shop');
      final v1 = blob.screen('home', 'v1');
      final bundled = blob.source();
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      await cache.writeFile(junk, _bytes('junk'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: _Failing(),
        bundled: bundled,
        cache: cache,
      );
      expect(
        (await repository.load(_id('shop/home'))).origin,
        ScreenOrigin.bundled,
      );
      expect(await repository.prune(), [junk]);
      expect(await stored(cache), isEmpty);
      expect(
        (await bundled.read(SourceRequest('shop/${v1.file}'))).bytes,
        v1.bytes,
      );
    });
  });
}

final class _Throwing implements TramaObserver {
  @override
  void observe(TramaObservation event) => throw StateError('observer');
}
