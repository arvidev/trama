import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/testing.dart';
import 'package:trama_core/renderer.dart';

const _novo = ComponentSpec('x.novo', version: 2);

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
  group('remoto', () {
    test('lê manifesto e arquivo, confere o hash e grava no cache', () async {
      final blob = _Blob('loja');
      final home = blob.screen(
        'home',
        'início',
        params: {
          'id': {'type': 'string', 'required': true},
        },
      );
      final remote = blob.source();
      final cache = StorageCache(MemoryStorage());
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: cache,
      );

      final loaded = await repository.load(_id('loja/home'));

      expect(_text(loaded), 'início');
      expect(loaded.id.value, 'loja/home');
      expect(loaded.origin, ScreenOrigin.remote);
      expect(loaded.manifestOrigin, ScreenOrigin.remote);
      expect(loaded.hash, home.hash);
      expect(loaded.candidate.file, home.file);
      expect(loaded.params.keys, ['id']);
      expect(loaded.params['id']!.required, isTrue);
      expect(loaded.attempts, isEmpty);
      expect(
        [for (final read in remote.reads) read.path],
        ['loja/manifest.json', 'loja/${home.file}'],
      );
      expect(
        await cache.readManifest('loja'),
        blob.files()['loja/manifest.json'],
      );
      expect(await cache.readFile(home.hash), home.bytes);
    });

    test('tela de outro namespace usa o manifesto dele', () async {
      final loja = _Blob('loja')..screen('home', 'loja');
      final ofertas = _Blob('ofertas')..screen('destaque', 'ofertas');
      final remote = MapSource({...loja.files(), ...ofertas.files()});
      final repository = TramaRepository(registry: _registry(), remote: remote);

      expect(_text(await repository.load(_id('ofertas/destaque'))), 'ofertas');
      expect(_text(await repository.load(_id('loja/home'))), 'loja');
      expect(await repository.manifest('ofertas'), isA<Manifest>());
    });
  });

  group('manifesto em memória', () {
    test('válido: outra tela do namespace não relê o manifesto', () async {
      final blob = _Blob('loja')
        ..screen('home', 'a')
        ..screen('perfil', 'b');
      final remote = blob.source();
      final repository = TramaRepository(registry: _registry(), remote: remote);

      await repository.load(_id('loja/home'));
      final perfil = await repository.load(_id('loja/perfil'));

      expect(perfil.manifestOrigin, ScreenOrigin.memory);
      expect(
        remote.reads.where((read) => read.path == 'loja/manifest.json'),
        hasLength(1),
      );
    });

    test('expirado: relê o remoto e passa a ver a versão nova', () async {
      var now = DateTime(2026, 11, 18, 10);
      final blob = _Blob('loja')..screen('home', 'v1');
      final remote = blob.source();
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        manifestMaxAge: const Duration(minutes: 5),
        now: () => now,
      );
      expect(_text(await repository.load(_id('loja/home'))), 'v1');

      blob.screen('home', 'v2');
      blob.files().forEach(remote.put);
      now = now.add(const Duration(minutes: 4, seconds: 59));
      final cached = await repository.load(_id('loja/home'));
      expect(_text(cached), 'v1');
      expect(cached.manifestOrigin, ScreenOrigin.memory);

      now = now.add(const Duration(seconds: 1));
      final fresh = await repository.load(_id('loja/home'));
      expect(_text(fresh), 'v2');
      expect(fresh.manifestOrigin, ScreenOrigin.remote);
    });

    test('expire força a releitura', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(registry: _registry(), remote: remote);
      await repository.load(_id('loja/home'));
      repository.expire('loja');
      expect(
        (await repository.load(_id('loja/home'))).manifestOrigin,
        ScreenOrigin.remote,
      );
      repository.expire();
      expect(
        (await repository.load(_id('loja/home'))).manifestOrigin,
        ScreenOrigin.remote,
      );
      expect(
        remote.reads.where((read) => read.path == 'loja/manifest.json'),
        hasLength(3),
      );
    });

    test('expirado e remoto fora do ar, sem cache: usa o da memória', () async {
      var now = DateTime(2026);
      final blob = _Blob('loja')..screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        now: () => now,
      );
      await repository.load(_id('loja/home'));
      remote.remove('loja/manifest.json');
      now = now.add(const Duration(hours: 1));

      final loaded = await repository.load(_id('loja/home'));
      expect(loaded.manifestOrigin, ScreenOrigin.memory);
      expect(loaded.origin, ScreenOrigin.remote);
      expect(loaded.attempts.single.origin, ScreenOrigin.remote);
      expect(loaded.attempts.single.error, isA<SourceNotFound>());
    });
  });

  group('cache por hash', () {
    test('arquivo em cache não é relido do remoto', () async {
      final blob = _Blob('loja');
      final home = blob.screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: StorageCache(MemoryStorage()),
      );
      await repository.load(_id('loja/home'));
      repository.expire();

      final again = await repository.load(_id('loja/home'));
      expect(again.origin, ScreenOrigin.cache);
      expect(again.manifestOrigin, ScreenOrigin.remote);
      expect(
        remote.reads.where((read) => read.path == 'loja/${home.file}'),
        hasLength(1),
      );
    });

    test('vale para sempre: outra instância abre offline', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final cache = StorageCache(MemoryStorage());
      await TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
      ).load(_id('loja/home'));

      final offline = _Failing();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: offline,
        cache: cache,
      ).load(_id('loja/home'));

      expect(_text(loaded), 'a');
      expect(loaded.origin, ScreenOrigin.cache);
      expect(loaded.manifestOrigin, ScreenOrigin.cache);
      expect(loaded.attempts.single.origin, ScreenOrigin.remote);
      expect(offline.reads.single.path, 'loja/manifest.json');
    });

    test('arquivo do cache com hash errado é apagado e relido', () async {
      final blob = _Blob('loja');
      final home = blob.screen('home', 'a');
      final storage = MemoryStorage();
      final cache = StorageCache(storage);
      await cache.writeFile(home.hash, _bytes(_doc('loja/home', 'adulterado')));
      final repository = TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
      );

      final loaded = await repository.load(_id('loja/home'));

      expect(_text(loaded), 'a');
      expect(loaded.origin, ScreenOrigin.remote);
      expect(loaded.attempts.single.origin, ScreenOrigin.cache);
      expect(loaded.attempts.single.error, isA<HashMismatch>());
      expect(await cache.readFile(home.hash), home.bytes);
    });

    test('falha ao gravar no cache não derruba a carga', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final observer = RecordingObserver();
      final repository = TramaRepository(
        registry: _registry((r) => r.observer(observer)),
        remote: blob.source(),
        cache: _BrokenCache(),
      );

      expect(_text(await repository.load(_id('loja/home'))), 'a');
      final errors = observer.events.whereType<ErrorReported>().toList();
      expect(errors, hasLength(2));
      expect(errors.first.error.kind, ErrorKind.load);
      expect(errors.first.error.message, contains('disk full'));
    });
  });

  group('fallback', () {
    test('remoto falhou: manifesto e arquivo do cache', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final cache = StorageCache(MemoryStorage());
      final files = blob.files();
      await cache.writeManifest('loja', files['loja/manifest.json']!);
      final home = blob.manifest()['screens']! as List<Object?>;
      final hash =
          (((home.single! as Map)['candidates'] as List).single as Map)['hash']
              as String;
      await cache.writeFile(hash, files.values.last);

      final loaded = await TramaRepository(
        registry: _registry(),
        remote: _Failing(),
        cache: cache,
      ).load(_id('loja/home'));

      expect(loaded.manifestOrigin, ScreenOrigin.cache);
      expect(loaded.origin, ScreenOrigin.cache);
    });

    test('remoto falhou e cache vazio: empacotado', () async {
      final blob = _Blob('loja')..screen('home', 'embarcada');
      final remote = _Failing();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: blob.source(),
        cache: StorageCache(MemoryStorage()),
      ).load(_id('loja/home'));

      expect(_text(loaded), 'embarcada');
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(loaded.manifestOrigin, ScreenOrigin.bundled);
      expect(
        [for (final a in loaded.attempts) a.origin],
        [ScreenOrigin.remote],
      );
    });

    test('manifesto do cache, arquivo remoto falha: empacotado', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final cache = StorageCache(MemoryStorage());
      await cache.writeManifest('loja', blob.files()['loja/manifest.json']!);
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: _Failing(),
        bundled: blob.source(),
        cache: cache,
      ).load(_id('loja/home'));

      expect(loaded.manifestOrigin, ScreenOrigin.bundled);
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(
        [for (final a in loaded.attempts) a.origin],
        [ScreenOrigin.remote, ScreenOrigin.remote],
      );
      expect(loaded.attempts.last.path, startsWith('loja/files/home'));
    });

    test('tela ausente do manifesto remoto, presente no empacotado', () async {
      final remote = (_Blob('loja')..screen('home', 'a')).source();
      final bundled = (_Blob('loja')..screen('ajuda', 'embarcada')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('loja/ajuda'));

      expect(loaded.origin, ScreenOrigin.bundled);
      expect(loaded.attempts.single.error, isA<TramaFormatException>());
    });

    test('tela em lugar nenhum: erro load com as tentativas', () async {
      final remote = (_Blob('loja')..screen('home', 'a')).source();
      final future = TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: MapSource(const {}),
      ).load(_id('loja/sumiu'));

      await expectLater(
        future,
        throwsA(
          isA<TramaLoadError>()
              .having((e) => e.kind, 'kind', ErrorKind.load)
              .having((e) => e.screen.value, 'screen', 'loja/sumiu')
              .having((e) => e.documentId, 'documentId', 'loja/sumiu')
              .having((e) => e.message, 'message', contains('loja/sumiu'))
              .having(
                (e) => [for (final a in e.attempts) a.origin],
                'attempts',
                [ScreenOrigin.remote, ScreenOrigin.bundled],
              ),
        ),
      );
    });

    test('nenhuma origem: manifest() lança load', () async {
      final repository = TramaRepository(
        registry: _registry(),
        remote: _Failing(),
      );
      await expectLater(
        repository.manifest('loja'),
        throwsA(
          isA<TramaError>()
              .having((e) => e.kind, 'kind', ErrorKind.load)
              .having((e) => e.cause, 'cause', hasLength(1)),
        ),
      );
    });

    test('manifesto com outro namespace conta como falha', () async {
      final outro = _Blob('outro')..screen('home', 'a');
      final remote = MapSource({
        'loja/manifest.json': outro.files()['outro/manifest.json']!,
      });
      final bundled = (_Blob('loja')..screen('home', 'b')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('loja/home'));
      expect(_text(loaded), 'b');
      expect(
        '${loaded.attempts.single.error}',
        contains('declares the namespace "outro"'),
      );
    });

    test('arquivo com outra tela conta como falha', () async {
      final blob = _Blob('loja')
        ..screen('home', 'x', bytes: _bytes(_doc('loja/perfil', 'x')));
      await expectLater(
        TramaRepository(
          registry: _registry(),
          remote: blob.source(),
        ).load(_id('loja/home')),
        throwsA(
          isA<TramaLoadError>().having(
            (e) => '${e.attempts.single.error}',
            'error',
            contains('holds the screen "loja/perfil"'),
          ),
        ),
      );
    });
  });

  group('versão', () {
    test('candidato incompatível: abre o anterior', () async {
      final blob = _Blob('loja');
      final antigo = blob.screen('home', 'v1');
      blob.screen('home', 'v2', components: {'x.novo': 2});
      final remote = blob.source();

      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
      ).load(_id('loja/home'));

      expect(_text(loaded), 'v1');
      expect(loaded.hash, antigo.hash);
      expect(remote.reads.last.path, 'loja/${antigo.file}');
    });

    test('requires com categoria desconhecida: abre o anterior', () async {
      final blob = _Blob('loja');
      final antigo = blob.screen('home', 'v1');
      blob.screen(
        'home',
        'v2',
        requires: {
          'templates': {'loja.card': 1},
        },
      );
      final remote = blob.source();

      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
      ).load(_id('loja/home'));

      expect(_text(loaded), 'v1');
      expect(loaded.hash, antigo.hash);
      expect(remote.reads.last.path, 'loja/${antigo.file}');
    });

    test('só categoria desconhecida: empacotado, ou erro version', () async {
      final remote =
          (_Blob('loja')..screen(
                'home',
                'nova',
                requires: {
                  'templates': {'loja.card': 1},
                },
              ))
              .source();
      final bundled = (_Blob('loja')..screen('home', 'embarcada')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('loja/home'));
      expect(_text(loaded), 'embarcada');
      expect(loaded.origin, ScreenOrigin.bundled);

      await expectLater(
        TramaRepository(
          registry: _registry(),
          remote: remote,
        ).load(_id('loja/home')),
        throwsA(
          isA<TramaLoadError>()
              .having((e) => e.kind, 'kind', ErrorKind.version)
              .having((e) => e.missing, 'missing', [
                'unknown requirement templates',
              ]),
        ),
      );
    });

    test('app com o componente abre o mais novo', () async {
      final blob = _Blob('loja')
        ..screen('home', 'v1')
        ..screen('home', 'v2', components: {'x.novo': 2});
      final loaded = await TramaRepository(
        registry: _registry(
          (r) => r.component(const ComponentDefinition(_novo, null)),
        ),
        remote: blob.source(),
      ).load(_id('loja/home'));
      expect(_text(loaded), 'v2');
    });

    test('capabilities explícitas simulam um app antigo', () async {
      final blob = _Blob('loja')
        ..screen('home', 'v1')
        ..screen('home', 'v2', components: {'x.novo': 2});
      final loaded = await TramaRepository(
        registry: _registry(
          (r) => r.component(const ComponentDefinition(_novo, null)),
        ),
        remote: blob.source(),
        capabilities: Capabilities(),
      ).load(_id('loja/home'));
      expect(_text(loaded), 'v1');
    });

    test('nenhum compatível no remoto: empacotado', () async {
      final remote = (_Blob(
        'loja',
      )..screen('home', 'nova', components: {'x.novo': 2})).source();
      final bundled = (_Blob('loja')..screen('home', 'embarcada')).source();
      final loaded = await TramaRepository(
        registry: _registry(),
        remote: remote,
        bundled: bundled,
      ).load(_id('loja/home'));
      expect(_text(loaded), 'embarcada');
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(
        (loaded.attempts.single.error as TramaFormatException).kind,
        ErrorKind.version,
      );
    });

    test(
      'nenhum compatível em lugar nenhum: erro version com a lista',
      () async {
        final observer = RecordingObserver();
        final remote =
            (_Blob('loja')..screen(
                  'home',
                  'nova',
                  components: {'x.novo': 2, 'x.outro': 1},
                ))
                .source();
        final bundled = (_Blob(
          'loja',
        )..screen('home', 'velha', components: {'x.novo': 1})).source();

        await expectLater(
          TramaRepository(
            registry: _registry((r) => r.observer(observer)),
            remote: remote,
            bundled: bundled,
          ).load(_id('loja/home')),
          throwsA(
            isA<TramaLoadError>()
                .having((e) => e.kind, 'kind', ErrorKind.version)
                .having((e) => e.missing, 'missing', hasLength(2))
                .having((e) => e.missing.join(), 'missing', contains('x.novo'))
                .having((e) => e.message, 'message', contains('x.outro'))
                .having((e) => e.attempts, 'attempts', hasLength(2)),
          ),
        );
        final failed = observer.events.whereType<ScreenLoadFailed>().single;
        expect(failed.screen, 'loja/home');
        expect(failed.error.kind, ErrorKind.version);
      },
    );

    test(
      'incompatível no remoto e arquivo empacotado quebrado: load',
      () async {
        final remote = (_Blob(
          'loja',
        )..screen('home', 'nova', components: {'x.novo': 2})).source();
        final bundled = (_Blob(
          'loja',
        )..screen('home', 'b', hash: 'f' * 64)).source();
        await expectLater(
          TramaRepository(
            registry: _registry(),
            remote: remote,
            bundled: bundled,
          ).load(_id('loja/home')),
          throwsA(
            isA<TramaLoadError>().having((e) => e.kind, 'kind', ErrorKind.load),
          ),
        );
      },
    );
  });

  group('SHA-256', () {
    test(
      'hash errado no remoto: descarta, não grava e cai no empacotado',
      () async {
        final remote = (_Blob(
          'loja',
        )..screen('home', 'a', hash: '0' * 64)).source();
        final bundled = (_Blob('loja')..screen('home', 'embarcada')).source();
        final cache = StorageCache(MemoryStorage());

        final loaded = await TramaRepository(
          registry: _registry(),
          remote: remote,
          bundled: bundled,
          cache: cache,
        ).load(_id('loja/home'));

        expect(_text(loaded), 'embarcada');
        final mismatch = loaded.attempts.single.error as HashMismatch;
        expect(mismatch.expected, '0' * 64);
        expect(mismatch.path, startsWith('loja/files/home'));
        expect('$mismatch', contains('the manifest says'));
        expect(await cache.files(), isEmpty);
      },
    );

    test('hash errado sem outra origem: erro load claro', () async {
      final remote = (_Blob(
        'loja',
      )..screen('home', 'a', hash: '0' * 64)).source();
      await expectLater(
        TramaRepository(
          registry: _registry(),
          remote: remote,
        ).load(_id('loja/home')),
        throwsA(
          isA<TramaLoadError>()
              .having((e) => e.kind, 'kind', ErrorKind.load)
              .having((e) => e.message, 'message', contains('HashMismatch')),
        ),
      );
    });

    test('hash em maiúsculas também confere', () async {
      final bytes = _bytes(_doc('loja/home', 'a'));
      final blob = _Blob('loja')
        ..screen('home', 'a', bytes: bytes, hash: sha256(bytes).toUpperCase());
      expect(
        _text(
          await TramaRepository(
            registry: _registry(),
            remote: blob.source(),
          ).load(_id('loja/home')),
        ),
        'a',
      );
    });
  });

  group('deduplicação', () {
    test('cargas simultâneas da mesma tela dividem uma leitura', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final remote = blob.source();
      final repository = TramaRepository(registry: _registry(), remote: remote);

      final first = repository.load(_id('loja/home'));
      final second = repository.load(_id('loja/home'));
      expect(identical(first, second), isTrue);
      expect(identical(await first, await second), isTrue);
      expect(remote.reads, hasLength(2));
    });

    test('telas diferentes do mesmo namespace dividem o manifesto', () {
      fakeAsync((async) {
        final blob = _Blob('loja')
          ..screen('home', 'a')
          ..screen('perfil', 'b');
        final remote = blob.source();
        final repository = TramaRepository(
          registry: _registry(),
          remote: _Slow(remote, const Duration(milliseconds: 100)),
          now: () => DateTime(2026).add(async.elapsed),
        );
        final results = <String>[];
        repository.load(_id('loja/home')).then((l) => results.add(_text(l)));
        repository.load(_id('loja/perfil')).then((l) => results.add(_text(l)));

        async.elapse(const Duration(milliseconds: 150));
        expect(results, isEmpty);
        expect(
          remote.reads.where((read) => read.path == 'loja/manifest.json'),
          hasLength(1),
        );
        async.elapse(const Duration(milliseconds: 100));
        expect(results, unorderedEquals(['a', 'b']));
        expect(remote.reads, hasLength(3));
      });
    });

    test('depois de terminar, uma carga nova lê de novo', () {
      fakeAsync((async) {
        final blob = _Blob('loja')..screen('home', 'a');
        final remote = blob.source();
        final files = blob.files();
        remote.remove('loja/manifest.json');
        final repository = TramaRepository(
          registry: _registry(),
          remote: _Slow(remote, const Duration(milliseconds: 10)),
        );
        Object? failure;
        repository.load(_id('loja/home')).catchError((Object e) {
          failure = e;
          return Future<LoadedScreen>.error(e);
        }).ignore();
        async.elapse(const Duration(milliseconds: 20));
        expect(failure, isA<TramaLoadError>());

        remote.put('loja/manifest.json', files['loja/manifest.json']!);
        LoadedScreen? loaded;
        repository.load(_id('loja/home')).then((l) => loaded = l);
        async.elapse(const Duration(milliseconds: 30));
        expect(loaded?.origin, ScreenOrigin.remote);
      });
    });

    test('manifesto válido pelo relógio do fakeAsync', () {
      fakeAsync((async) {
        final blob = _Blob('loja')..screen('home', 'a');
        final remote = blob.source();
        final repository = TramaRepository(
          registry: _registry(),
          remote: remote,
          manifestMaxAge: const Duration(seconds: 30),
          now: () => DateTime(2026).add(async.elapsed),
        );
        final origins = <ScreenOrigin>[];
        void load() => repository
            .load(_id('loja/home'))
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

  group('pipelines do registro', () {
    test('SourceMiddleware vê toda leitura e o header chega à fonte', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final remote = blob.source();
      final bundled = (_Blob('loja')..screen('ajuda', 'b')).source();
      final seen = <String>[];
      final repository = TramaRepository(
        registry: _registry(
          (r) => r.sourceMiddleware(
            SourceMiddleware.of((request, next) {
              seen.add(request.path);
              return next(
                request.copyWith(
                  metadata: {...request.metadata, 'x-cdn': 'chave'},
                ),
              );
            }),
          ),
        ),
        remote: remote,
        bundled: bundled,
      );
      await repository.load(_id('loja/home'));
      await repository.load(_id('loja/ajuda'));

      expect(seen, [
        'loja/manifest.json',
        'loja/files/home.0.json',
        'loja/manifest.json',
        'loja/files/ajuda.0.json',
      ]);
      expect([
        for (final read in [...remote.reads, ...bundled.reads]) read.metadata,
      ], everyElement({'x-cdn': 'chave'}));
    });

    test('SourceMiddleware pode servir um espelho (curto-circuito)', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final mirror = blob.source();
      final repository = TramaRepository(
        registry: _registry(
          (r) => r.sourceMiddleware(
            SourceMiddleware.of((request, next) => mirror.read(request)),
          ),
        ),
        remote: _Failing(),
      );
      final loaded = await repository.load(_id('loja/home'));
      expect(loaded.origin, ScreenOrigin.remote);
      expect(mirror.reads, hasLength(2));
    });

    test(
      'DocumentMiddleware descriptografa depois da conferência do hash',
      () async {
        final plain = _bytes(_doc('loja/home', 'segredo'));
        final blob = _Blob('loja')
          ..screen('home', 'segredo', bytes: _xor(plain));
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
          cache: StorageCache(MemoryStorage()),
        );

        final loaded = await repository.load(_id('loja/home'));
        expect(_text(loaded), 'segredo');
        expect(loaded.hash, sha256(_xor(plain)));
        expect(sources, ['loja/files/home.0.json']);

        repository.expire();
        final cached = await repository.load(_id('loja/home'));
        expect(cached.origin, ScreenOrigin.cache);
        expect(_text(cached), 'segredo');
      },
    );

    test('o TramaCodec do registro decodifica manifesto e documento', () async {
      const codec = _Xor();
      final document = codec.encode(_doc('loja/home', 'codificada'));
      final candidate = _Candidate('files/home.json', document);
      final manifest = {
        'manifest': 1,
        'namespace': 'loja',
        'package': 'loja_screens',
        'screens': [
          {
            'candidates': [candidate.toJson()],
            'id': 'loja/home',
            'source': 'lib/home.dart',
          },
        ],
      };
      final repository = TramaRepository(
        registry: _registry((r) => r.codec(codec)),
        remote: MapSource({
          'loja/manifest.json': codec.encode(manifest),
          'loja/files/home.json': document,
        }),
      );
      expect(_text(await repository.load(_id('loja/home'))), 'codificada');
    });

    test('observador vê a tela carregada, de onde e o tempo', () async {
      final observer = RecordingObserver();
      final blob = _Blob('loja');
      final home = blob.screen('home', 'a');
      final repository = TramaRepository(
        registry: _registry((r) => r.observer(observer)),
        remote: _Failing(),
        bundled: blob.source(),
      );
      await repository.load(_id('loja/home'));

      final loaded = observer.events.whereType<ScreenLoaded>().single;
      expect(loaded.screen, 'loja/home');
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
    });

    test('LoggingObserver descreve a falha', () {
      final error = TramaLoadError(
        kind: ErrorKind.load,
        message: 'could not load',
        screen: _id('loja/home'),
      );
      expect(
        LoggingObserver.describe(
          ScreenLoadFailed(error, duration: const Duration(milliseconds: 3)),
        ),
        'load failed in 3 ms: could not load',
      );
    });

    test('observador que lança não derruba a carga', () async {
      final blob = _Blob('loja')..screen('home', 'a');
      final recorder = RecordingObserver();
      final repository = TramaRepository(
        registry: _registry(
          (r) => r
            ..observer(_Throwing())
            ..observer(recorder),
        ),
        remote: blob.source(),
      );
      expect(_text(await repository.load(_id('loja/home'))), 'a');
      expect(recorder.events.whereType<ScreenLoaded>(), hasLength(1));
      expect(
        recorder.events.whereType<ErrorReported>().single.error.kind,
        ErrorKind.extension,
      );
    });
  });

  group('defer pelo repositório', () {
    TramaSession session(TramaRepository repository) => TramaSession(
      document: TramaDocument.parse(_doc('loja/home', 'home')),
      defer: RepositoryDeferResolver(repository),
    );

    test('source é id de tela, inclusive de outro namespace', () async {
      final remote = MapSource({
        ...(_Blob('loja')..screen('home', 'home')).files(),
        ...(_Blob('ofertas')..screen('destaque', 'ofertas')).files(),
      });
      final repository = TramaRepository(registry: _registry(), remote: remote);
      final document = await session(repository)
          .loadDeferred(const DeferRequest('ofertas/destaque', {'id': 1}));
      expect(document.id, 'ofertas/destaque');
    });

    test('responde por posição e falha só o pedido dele', () async {
      final remote =
          (_Blob('loja')
                ..screen('a', 'A')
                ..screen('b', 'B'))
              .source();
      final repository = TramaRepository(registry: _registry(), remote: remote);
      final resolver = RepositoryDeferResolver(repository);
      final results = await resolver.resolve(const [
        DeferRequest('loja/b'),
        DeferRequest('não é id'),
        DeferRequest('loja/sumiu'),
        DeferRequest('loja/a'),
      ]);
      expect((results[0]! as TramaDocument).id, 'loja/b');
      expect(
        results[1],
        isA<TramaError>()
            .having((e) => e.kind, 'kind', ErrorKind.defer)
            .having((e) => e.source, 'source', 'não é id'),
      );
      expect(
        results[2],
        isA<TramaLoadError>().having((e) => e.kind, 'kind', ErrorKind.load),
      );
      expect((results[3]! as TramaDocument).id, 'loja/a');
      expect(
        remote.reads.where((read) => read.path == 'loja/manifest.json'),
        hasLength(1),
      );
    });

    test('dois defer da mesma tela na mesma volta: uma leitura', () async {
      final remote = (_Blob('ofertas')..screen('destaque', 'x')).source();
      final s = session(TramaRepository(registry: _registry(), remote: remote));
      final documents = await Future.wait([
        s.loadDeferred(const DeferRequest('ofertas/destaque', {'mes': 1})),
        s.loadDeferred(const DeferRequest('ofertas/destaque', {'mes': 2})),
      ]);
      expect(identical(documents[0], documents[1]), isTrue);
      expect(remote.reads, hasLength(2));
    });

    test('erro do repositório chega ao loadDeferred', () async {
      final s = session(
        TramaRepository(registry: _registry(), remote: _Failing()),
      );
      await expectLater(
        s.loadDeferred(const DeferRequest('ofertas/destaque')),
        throwsA(isA<TramaLoadError>()),
      );
    });
  });

  group('poda do cache', () {
    const junk = 'abc123';

    Future<Set<String>> stored(TramaCache cache) async =>
        (await cache.files()).toSet();

    test('mantém o candidato escolhido e os arquivos já carregados; '
        'apaga o resto', () async {
      final blob = _Blob('loja');
      final v1 = blob.screen('home', 'v1');
      final remote = blob.source();
      final cache = StorageCache(MemoryStorage());
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: cache,
        pruneCache: false,
      );
      await repository.load(_id('loja/home'));

      final v2 = blob.screen('home', 'v2');
      final v3 = blob.screen('home', 'v3', components: {'x.novo': 2});
      blob.files().forEach(remote.put);
      await cache.writeFile(v3.hash, v3.bytes);
      await cache.writeFile(junk, _bytes('lixo'));
      repository.expire();
      expect(_text(await repository.load(_id('loja/home'))), 'v2');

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

    test('poda sozinho depois de um manifesto novo, e não depois do '
        'mesmo', () async {
      final blob = _Blob('loja');
      final v1 = blob.screen('home', 'v1');
      final remote = blob.source();
      final cache = StorageCache(MemoryStorage());
      await cache.writeFile(junk, _bytes('lixo'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: remote,
        cache: cache,
      );
      expect(repository.pruneCache, isTrue);

      await repository.load(_id('loja/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash});

      await cache.writeFile(junk, _bytes('lixo'));
      repository.expire();
      await repository.load(_id('loja/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash, junk}, reason: 'mesmo manifesto');

      final v2 = blob.screen('home', 'v2');
      blob.files().forEach(remote.put);
      repository.expire();
      await repository.load(_id('loja/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash, v2.hash});
    });

    test('pruneCache: false não apaga nada; prune() apaga e repetir não '
        'apaga mais', () async {
      final blob = _Blob('loja');
      final v1 = blob.screen('home', 'v1');
      final cache = StorageCache(MemoryStorage());
      await cache.writeFile(junk, _bytes('lixo'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: blob.source(),
        cache: cache,
        pruneCache: false,
      );
      await repository.load(_id('loja/home'));
      await pumpEventQueue();
      expect(await stored(cache), {v1.hash, junk});

      expect(await repository.prune(), [junk]);
      expect(await repository.prune(), isEmpty);
      expect(await stored(cache), {v1.hash});
    });

    test('sem cache não há o que podar', () async {
      final repository = TramaRepository(
        registry: _registry(),
        remote: (_Blob('loja')..screen('home', 'v1')).source(),
      );
      expect(await repository.prune(), isEmpty);
    });

    test('chamadas durante uma poda esperam e rodam uma vez mais', () async {
      final blob = _Blob('loja')..screen('home', 'v1');
      final cache = _GatedCache(StorageCache(MemoryStorage()));
      await cache.inner.writeManifest(
        'loja',
        blob.files()['loja/manifest.json']!,
      );
      await cache.inner.writeFile(junk, _bytes('lixo'));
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

    test('não apaga o arquivo que uma carga em andamento escolheu', () async {
      final old = _Blob('loja');
      final v1 = old.screen('home', 'v1');
      final next = _Blob('loja')
        ..screen('home', 'v1')
        ..screen('home', 'v2');
      final cache = _GatedCache(StorageCache(MemoryStorage()))
        ..writeManifests = false;
      await cache.inner.writeManifest(
        'loja',
        next.files()['loja/manifest.json']!,
      );
      await cache.inner.writeFile(v1.hash, v1.bytes);
      final repository = TramaRepository(
        registry: _registry(),
        remote: old.source(),
        cache: cache,
        pruneCache: false,
      );

      final gate = cache.readGate = Completer<void>();
      final loading = repository.load(_id('loja/home'));
      await pumpEventQueue();
      expect(cache.log, ['read ${v1.hash}']);

      expect(await repository.prune(), isEmpty);
      gate.complete();
      final loaded = await loading;
      expect(loaded.origin, ScreenOrigin.cache);
      expect(await stored(cache), {v1.hash});
    });

    test('carga que escolhe um arquivo sendo apagado espera e lê o '
        'remoto', () async {
      final old = _Blob('loja');
      final v1 = old.screen('home', 'v1');
      final next = _Blob('loja')
        ..screen('home', 'v1')
        ..screen('home', 'v2');
      final cache = _GatedCache(StorageCache(MemoryStorage()))
        ..writeManifests = false;
      await cache.inner.writeManifest(
        'loja',
        next.files()['loja/manifest.json']!,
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
      final loading = repository.load(_id('loja/home'));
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

    test('falha na poda automática vira ErrorReported e a carga segue; '
        'prune() lança', () async {
      final blob = _Blob('loja')..screen('home', 'v1');
      final cache = _GatedCache(StorageCache(MemoryStorage()))
        ..manifestsError = StateError('disco');
      final observer = RecordingObserver();
      final repository = TramaRepository(
        registry: _registry((r) => r.observer(observer)),
        remote: blob.source(),
        cache: cache,
      );
      final loaded = await repository.load(_id('loja/home'));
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
        ..deleteError = StateError('somente leitura');
      await cache.inner.writeFile(junk, _bytes('lixo'));
      await expectLater(repository.prune(), throwsA(isA<TramaError>()));
      expect(await stored(cache), contains(junk));
    });

    test('nunca toca nos arquivos empacotados', () async {
      final blob = _Blob('loja');
      final v1 = blob.screen('home', 'v1');
      final bundled = blob.source();
      final cache = StorageCache(MemoryStorage());
      await cache.writeFile(junk, _bytes('lixo'));
      final repository = TramaRepository(
        registry: _registry(),
        remote: _Failing(),
        bundled: bundled,
        cache: cache,
      );
      expect(
        (await repository.load(_id('loja/home'))).origin,
        ScreenOrigin.bundled,
      );
      expect(await repository.prune(), [junk]);
      expect(await stored(cache), isEmpty);
      expect(
        (await bundled.read(SourceRequest('loja/${v1.file}'))).bytes,
        v1.bytes,
      );
    });
  });
}

final class _Throwing implements TramaObserver {
  @override
  void observe(TramaObservation event) => throw StateError('observer');
}
