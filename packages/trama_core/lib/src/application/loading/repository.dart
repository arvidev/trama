import 'dart:async';

import '../../domain/contract/sdk_action_specs.dart';
import '../../domain/contract/specs.dart';
import '../../domain/errors.dart';
import '../../domain/manifest/capabilities.dart';
import '../../domain/manifest/manifest.dart';
import '../../domain/protocol/document.dart';
import '../../domain/protocol/screen_id.dart';
import '../../domain/support/sha256.dart';
import '../ports/cache.dart';
import '../ports/middleware.dart';
import '../ports/middlewares.dart';
import '../ports/observer.dart';
import '../ports/source.dart';
import '../ports/tools.dart';
import '../registry/registry.dart';
import '../session/observers.dart';

/// A screen returned by [TramaRepository.load]: the decoded [document] and
/// where it came from.
///
/// Open it with a `TramaSession` (or `TramaController` in Flutter); the
/// other fields are for logs and diagnostics, such as telling the user the
/// app is offline when [origin] is [ScreenOrigin.bundled].
final class LoadedScreen {
  /// Creates the result.
  const LoadedScreen({
    required this.id,
    required this.document,
    required this.origin,
    required this.manifestOrigin,
    required this.candidate,
    this.params = const {},
    this.attempts = const [],
    this.duration = Duration.zero,
    this.stages = LoadStages.unknown,
    this.notModified = false,
    this.etag,
    this.manifestAge,
    this.entry,
    this.capabilities,
  });

  /// The screen that was asked for.
  final ScreenId id;

  /// The document, after the `DocumentMiddleware`s.
  final TramaDocument document;

  /// Where the file came from: [ScreenOrigin.remote], [ScreenOrigin.cache]
  /// or [ScreenOrigin.bundled].
  final ScreenOrigin origin;

  /// Where the manifest that chose the file came from.
  final ScreenOrigin manifestOrigin;

  /// The manifest candidate that was opened.
  final ManifestCandidate candidate;

  /// The SHA-256 of the file, checked against the bytes.
  String get hash => candidate.hash;

  /// The screen parameters declared in the manifest entry.
  final Map<String, Prop> params;

  /// The origins that failed before this one answered.
  final List<LoadAttempt> attempts;

  /// Time from `load` to the decoded document.
  final Duration duration;

  /// How [duration] splits into the stages of the load.
  final LoadStages stages;

  /// Whether the file came from the remote source with no body (an HTTP
  /// `304`; see [SourceResponse.notModified]).
  final bool notModified;

  /// The `etag` the source gave for the file, when it gave one.
  final String? etag;

  /// How old the manifest was when it came from [ScreenOrigin.memory];
  /// `null` for the other origins.
  final Duration? manifestAge;

  /// The entry of the manifest that chose the file, with every candidate.
  final ManifestEntry? entry;

  /// The capabilities the [candidate] was selected against.
  final Capabilities? capabilities;
}

/// Thrown when the bytes of a file do not match the hash of the manifest.
///
/// It never reaches the app directly: the repository records it in a
/// [LoadAttempt], drops the cached file and tries the next origin.
final class HashMismatch implements Exception {
  /// Creates the error for [path].
  const HashMismatch(this.path, {required this.expected, required this.actual});

  /// The file that was read.
  final String path;

  /// The hash in the manifest.
  final String expected;

  /// The SHA-256 of the bytes that arrived.
  final String actual;

  @override
  String toString() =>
      'HashMismatch: $path has SHA-256 $actual, the manifest says $expected';
}

/// What [TramaRepository.load] throws: kind [ErrorKind.version] when no
/// manifest has a candidate this app can open (see [missing]), and
/// [ErrorKind.load] for anything else (see [attempts]).
///
/// ```dart
/// try {
///   final loaded = await repository.load(ScreenId.parse('shop/home'));
///   show(loaded.document);
/// } on TramaLoadError catch (error) {
///   if (error.kind == ErrorKind.version) {
///     askToUpdate(error.missing);
///   } else {
///     showOffline(error.attempts);
///   }
/// }
/// ```
final class TramaLoadError extends TramaError {
  /// Creates the error for [screen].
  TramaLoadError({
    required super.kind,
    required super.message,
    required this.screen,
    this.missing = const [],
    this.attempts = const [],
  }) : super(
         documentId: screen.value,
         cause: attempts.isEmpty ? null : attempts,
       );

  /// The screen that was asked for.
  final ScreenId screen;

  /// What this app lacks to open the newest candidate, as
  /// `Requirements.missingFrom` writes it. Empty unless the kind is
  /// [ErrorKind.version].
  final List<String> missing;

  /// Every origin that was tried, in order.
  final List<LoadAttempt> attempts;
}

/// Loads screens by id: manifest, compatible candidate, file by hash.
///
/// For `ns/x`, [load]:
///
/// 1. Takes the manifest of `ns`: from memory while younger than
///    [manifestMaxAge]; otherwise `ns/manifest.json` from the remote source
///    (cached on success); if that fails, the cached manifest; if there is
///    none, the last one in memory.
/// 2. Selects the newest candidate the [capabilities] can open.
/// 3. Reads the file by its hash, which is immutable: the cache first, then
///    `ns/<file>` from the remote source. The SHA-256 of the bytes must
///    match; a file that does not match is dropped and the next origin is
///    tried. A file read from the remote source is cached.
/// 4. When the manifest lacks the screen, has no compatible candidate or
///    its file could not be read, steps 2 and 3 run again over the bundled
///    manifest and files.
///
/// Files are addressed by hash, so a new export leaves the old ones behind
/// in the [TramaCache]. With [pruneCache] (the default), every time a new
/// manifest is written to the cache the repository deletes the cached files
/// this app no longer needs ([prune]): it keeps, for each screen of each
/// cached manifest, the candidate this app selects with its [capabilities],
/// plus the files of the screens loaded in this process. The bundled files
/// are never touched.
///
/// Every read goes through the `SourceMiddleware`s of the registry and
/// every file through its `TramaCodec` and `DocumentMiddleware`s; the
/// observers see [ScreenLoaded] or [ScreenLoadFailed]. Concurrent loads of
/// the same screen, and of the same manifest, share one read.
///
/// ```dart
/// final screens = TramaRepository(
///   registry: snapshot,
///   remote: CdnSource(client, Uri.parse('https://cdn.shop.test/trama/')),
///   bundled: bundledSource,
///   cache: StorageCache(storage),
/// );
/// final loaded = await screens.load(ScreenId.parse('shop/order_details'));
/// final session = TramaSession(
///   document: loaded.document,
///   params: {'orderId': 'A-1001'},
///   functions: snapshot.functions,
///   actions: snapshot.actions,
///   extensions: snapshot.extensions,
///   defer: RepositoryDeferResolver(screens),
/// );
/// ```
final class TramaRepository {
  /// Creates the repository over [remote], with an optional [bundled]
  /// fallback and [cache].
  ///
  /// [capabilities] default to the ones of [registry]; pass others to
  /// simulate an older app. [now] is the clock of [manifestMaxAge]. Pass
  /// [pruneCache] `false` to keep every cached file and call [prune]
  /// yourself.
  TramaRepository({
    required RegistrySnapshot<Object?> registry,
    required TramaSource remote,
    TramaSource? bundled,
    TramaCache? cache,
    Capabilities? capabilities,
    this.manifestMaxAge = const Duration(minutes: 5),
    this.pruneCache = true,
    DateTime Function() now = DateTime.now,
  }) : capabilities = capabilities ?? registry.capabilities,
       _registry = registry,
       _remote = registry.source(remote),
       _bundled = bundled == null ? null : registry.source(bundled),
       _cache = cache,
       _now = now;

  /// What this app can open; candidates are selected against it.
  final Capabilities capabilities;

  /// How long a remote manifest is used from memory before it is read
  /// again.
  final Duration manifestMaxAge;

  /// Whether the cache is pruned on its own, right after a new manifest is
  /// written to it. A failure is reported to the observers as an
  /// [ErrorReported] of kind [ErrorKind.load] and never fails a load. With
  /// `false`, nothing is ever deleted unless [prune] is called.
  final bool pruneCache;

  final RegistrySnapshot<Object?> _registry;
  final Pipeline<SourceRequest, SourceResponse> _remote;
  final Pipeline<SourceRequest, SourceResponse>? _bundled;
  final TramaCache? _cache;
  final DateTime Function() _now;

  final Map<String, ({Manifest manifest, DateTime at})> _memory = {};
  final Map<String, Manifest> _bundledManifests = {};
  final Map<String, Future<_Found>> _manifestReads = {};
  final Map<String, Future<_Found>> _bundledReads = {};
  final Map<ScreenId, Future<LoadedScreen>> _loads = {};

  /// The hashes (lowercase) of every screen loaded in this process; pruning
  /// keeps them, since those screens may still be open.
  final Set<String> _served = {};

  /// The hashes (lowercase) a load selected and has not finished with, and
  /// how many loads hold each one.
  final Map<String, int> _using = {};

  /// The hashes (lowercase) a prune is deleting right now.
  final Map<String, Future<void>> _deleting = {};

  /// The SHA-256 of the last manifest bytes written to the cache, by
  /// namespace: only a different one starts a prune.
  final Map<String, String> _writtenManifests = {};

  Future<void>? _runningPrune;
  Future<List<String>>? _queuedPrune;

  /// Loads the screen [id]; throws a [TramaLoadError].
  Future<LoadedScreen> load(ScreenId id) =>
      _loads[id] ??= _load(id).whenComplete(() {
        _loads.remove(id);
      });

  /// The manifest of [namespace], by the same chain as [load] (memory,
  /// remote, cache, bundled); throws a [TramaError] of kind
  /// [ErrorKind.load], with the failed [LoadAttempt]s as `cause`, when none
  /// answers.
  Future<Manifest> manifest(String namespace) async {
    final primary = await _primary(namespace);
    if (primary.manifest case final manifest?) return manifest;
    final bundled = await _bundledManifest(namespace);
    if (bundled.manifest case final manifest?) return manifest;
    final attempts = [...primary.attempts, ...bundled.attempts];
    throw TramaError(
      kind: ErrorKind.load,
      message:
          'could not read the manifest of "$namespace": ${attempts.join('; ')}',
      source: _manifestPath(namespace),
      cause: attempts,
    );
  }

  /// Forgets the remote manifest kept in memory for [namespace], or for
  /// every namespace, so the next [load] reads it again.
  void expire([String? namespace]) {
    if (namespace == null) {
      _memory.clear();
    } else {
      _memory.remove(namespace);
    }
  }

  /// Deletes the cached files this app no longer needs and returns their
  /// hashes. Without a cache, deletes nothing.
  ///
  /// It keeps, for each screen of each manifest in the cache, the candidate
  /// this app selects with its [capabilities]; the files of the screens
  /// loaded in this process (they may still be open); and the files that a
  /// load running now has selected. Every other cached file is deleted. The
  /// bundled files are never touched, and there is no size limit.
  ///
  /// It is safe to call at any time: a load never reads a file while it is
  /// being deleted (it finds it missing and reads the remote source), and
  /// calling it again deletes nothing new. Calls made while one runs wait
  /// for it and run once more. When a cached manifest cannot be read, or
  /// the cache cannot list or delete files, it deletes nothing more and
  /// throws a [TramaError] of kind [ErrorKind.load].
  ///
  /// With [pruneCache], the repository calls it on its own after writing a
  /// new manifest to the cache; call it yourself when [pruneCache] is
  /// `false`, at a quiet moment such as app start.
  ///
  /// ```dart
  /// final deleted = await repository.prune();
  /// log('freed ${deleted.length} screen files');
  /// ```
  Future<List<String>> prune() {
    final queued = _queuedPrune;
    if (queued != null) return queued;
    final running = _runningPrune;
    if (running == null) return _startPrune();
    return _queuedPrune = running.then((_) => _startPrune());
  }

  Future<List<String>> _startPrune() {
    _queuedPrune = null;
    final run = _prune();
    final settled = run.then<void>((_) {}, onError: (Object _) {});
    _runningPrune = settled;
    unawaited(
      settled.whenComplete(() {
        if (identical(_runningPrune, settled)) _runningPrune = null;
      }),
    );
    return run;
  }

  Future<List<String>> _prune() async {
    final cache = _cache;
    if (cache == null) return const [];
    final keep = <String>{};
    final List<String> stored;
    try {
      for (final namespace in await cache.manifests()) {
        final bytes = await cache.readManifest(namespace);
        if (bytes == null) continue;
        final manifest = _parseManifest(namespace, bytes);
        for (final entry in manifest.screens) {
          final candidate = entry.select(capabilities);
          if (candidate != null) keep.add(candidate.hash.toLowerCase());
        }
      }
      stored = await cache.files();
    } catch (error, stackTrace) {
      throw _pruneFailed(error, stackTrace);
    }
    final deleted = <String>[];
    for (final hash in stored) {
      final key = hash.toLowerCase();
      // Checked and marked in one synchronous step, so a load either holds
      // the hash (and it stays) or waits for the deletion to finish.
      if (keep.contains(key) ||
          _served.contains(key) ||
          _using.containsKey(key) ||
          _deleting.containsKey(key)) {
        continue;
      }
      final deleting = _deleting[key] = Future.sync(
        () => cache.deleteFile(hash),
      );
      try {
        await deleting;
      } catch (error, stackTrace) {
        throw _pruneFailed(error, stackTrace);
      } finally {
        // Already awaited above; only the entry goes away.
        if (identical(_deleting[key], deleting)) {
          unawaited(_deleting.remove(key));
        }
      }
      deleted.add(hash);
    }
    return deleted;
  }

  static TramaError _pruneFailed(Object error, StackTrace stackTrace) =>
      TramaError(
        kind: ErrorKind.load,
        message: 'pruning the cache failed: $error',
        cause: error,
        stackTrace: stackTrace,
      );

  /// Starts a prune after [bytes] were written as the manifest of
  /// [namespace], unless they are the ones written last time.
  void _pruneAfterWrite(String namespace, List<int> bytes) {
    final digest = sha256(bytes);
    if (_writtenManifests[namespace] == digest) return;
    _writtenManifests[namespace] = digest;
    if (!pruneCache) return;
    unawaited(
      prune().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) => _notify(
          ErrorReported(
            error is TramaError ? error : _pruneFailed(error, stackTrace),
          ),
        ),
      ),
    );
  }

  Future<LoadedScreen> _load(ScreenId id) async {
    final watch = Stopwatch()..start();
    final attempt = _Attempt(id);
    try {
      final primary = await _primary(id.namespace);
      attempt.attempts.addAll(primary.attempts);
      attempt.manifestTime = watch.elapsed;
      if (primary.manifest case final manifest?) {
        final loaded = await _open(
          attempt,
          manifest,
          primary.origin!,
          primary.age,
          _remote,
          ScreenOrigin.remote,
          watch,
        );
        if (loaded != null) return _loaded(loaded);
      }
      final asked = watch.elapsed;
      final bundled = await _bundledManifest(id.namespace);
      attempt.attempts.addAll(bundled.attempts);
      attempt.manifestTime += watch.elapsed - asked;
      if (bundled.manifest case final manifest?) {
        final loaded = await _open(
          attempt,
          manifest,
          ScreenOrigin.bundled,
          null,
          _bundled!,
          ScreenOrigin.bundled,
          watch,
        );
        if (loaded != null) return _loaded(loaded);
      }
      throw attempt.failure();
    } on TramaLoadError catch (error) {
      _notify(
        ScreenLoadFailed(error, screen: id.value, duration: watch.elapsed),
      );
      rethrow;
    }
  }

  LoadedScreen _loaded(LoadedScreen loaded) {
    _notify(
      ScreenLoaded(
        screen: loaded.id.value,
        origin: loaded.origin,
        manifestOrigin: loaded.manifestOrigin,
        hash: loaded.hash,
        duration: loaded.duration,
        attempts: loaded.attempts,
        stages: loaded.stages,
        notModified: loaded.notModified,
        etag: loaded.etag,
        manifestAge: loaded.manifestAge,
        entry: loaded.entry,
        capabilities: loaded.capabilities,
      ),
    );
    return loaded;
  }

  Future<LoadedScreen?> _open(
    _Attempt attempt,
    Manifest manifest,
    ScreenOrigin manifestOrigin,
    Duration? manifestAge,
    Pipeline<SourceRequest, SourceResponse> files,
    ScreenOrigin filesOrigin,
    Stopwatch watch,
  ) async {
    final id = attempt.id;
    final entry = manifest.entry(id.value);
    if (entry == null) {
      attempt.add(
        manifestOrigin,
        _manifestPath(id.namespace),
        TramaFormatException('"${id.value}" is not in the manifest'),
      );
      return null;
    }
    final candidate = entry.select(capabilities);
    if (candidate == null) {
      final missing = entry.candidates.first.requires.missingFrom(capabilities);
      if (attempt.missing.isEmpty) attempt.missing.addAll(missing);
      attempt.add(
        manifestOrigin,
        _manifestPath(id.namespace),
        TramaFormatException(
          'no candidate of "${id.value}" this app can open; '
          'missing: ${missing.join(', ')}',
          kind: ErrorKind.version,
        ),
      );
      return null;
    }
    attempt.compatible = true;
    // The manifest names the file and the cache key: a hash that is not
    // SHA-256 hex or a file outside the folder of the manifest never
    // reaches the cache or the source.
    final problem = _candidateProblem(candidate);
    if (problem != null) {
      attempt.add(
        manifestOrigin,
        _manifestPath(id.namespace),
        TramaFormatException('the candidate of "${id.value}" $problem'),
      );
      return null;
    }
    // Held from the selection, before any await, until the file was read
    // and cached: a prune running meanwhile leaves this hash alone.
    final hash = candidate.hash.toLowerCase();
    _using[hash] = (_using[hash] ?? 0) + 1;
    try {
      return await _openFile(
        attempt,
        entry,
        candidate,
        hash,
        manifestOrigin,
        manifestAge,
        files,
        filesOrigin,
        watch,
      );
    } finally {
      final left = _using[hash]! - 1;
      if (left == 0) {
        _using.remove(hash);
      } else {
        _using[hash] = left;
      }
    }
  }

  Future<LoadedScreen?> _openFile(
    _Attempt attempt,
    ManifestEntry entry,
    ManifestCandidate candidate,
    String hash,
    ScreenOrigin manifestOrigin,
    Duration? manifestAge,
    Pipeline<SourceRequest, SourceResponse> files,
    ScreenOrigin filesOrigin,
    Stopwatch watch,
  ) async {
    final id = attempt.id;
    final path = '${id.namespace}/${candidate.file}';
    final clock = Stopwatch();

    // Reads, checks and decodes the bytes [read] gives, timing each stage;
    // with [store], the bytes are then written to the cache.
    Future<LoadedScreen?> open(
      ScreenOrigin origin,
      Future<SourceResponse?> Function() read, {
      bool store = false,
    }) async {
      clock
        ..reset()
        ..start();
      final response = await read();
      if (response == null) return null;
      final fetch = clock.elapsed;
      _check(path, response.bytes, candidate.hash);
      final sha = clock.elapsed - fetch;
      final document = await _decode(id, path, response.bytes);
      final parse = clock.elapsed - fetch - sha;
      if (store) {
        if (_cache case final cache?) {
          await _quietly(
            () => cache.writeFile(candidate.hash, response.bytes),
            id,
          );
        }
      }
      _served.add(hash);
      return LoadedScreen(
        id: id,
        document: document,
        origin: origin,
        manifestOrigin: manifestOrigin,
        candidate: candidate,
        params: entry.params,
        attempts: List.unmodifiable(attempt.attempts),
        duration: watch.elapsed,
        stages: LoadStages(
          manifest: attempt.manifestTime,
          fetch: fetch,
          sha: sha,
          parse: parse,
        ),
        notModified: response.notModified,
        etag: response.metadata['etag'],
        manifestAge: manifestAge,
        entry: entry,
        capabilities: capabilities,
      );
    }

    if (_cache case final cache?) {
      if (_deleting[hash] case final deleting?) {
        // A prune that started first is deleting this file: wait for it and
        // read the remote source instead of a half deleted file.
        try {
          await deleting;
        } catch (_) {
          // The prune reports its own failure.
        }
      }
      try {
        final loaded = await open(ScreenOrigin.cache, () async {
          final bytes = await cache.readFile(candidate.hash);
          return bytes == null ? null : SourceResponse(bytes);
        });
        if (loaded != null) return loaded;
      } catch (error) {
        attempt.add(ScreenOrigin.cache, path, error);
        if (error is HashMismatch) {
          await _quietly(() => cache.deleteFile(candidate.hash), id);
        }
      }
    }
    try {
      return await open(
        filesOrigin,
        () => files(SourceRequest(path)),
        store: filesOrigin == ScreenOrigin.remote,
      );
    } catch (error) {
      attempt.add(filesOrigin, path, error);
      return null;
    }
  }

  Future<_Found> _primary(String namespace) {
    final known = _memory[namespace];
    if (known != null && _now().difference(known.at) < manifestMaxAge) {
      return Future.value(
        _Found(
          known.manifest,
          ScreenOrigin.memory,
          const [],
          _now().difference(known.at),
        ),
      );
    }
    return _manifestReads[namespace] ??= _readPrimary(namespace)
        .whenComplete(() {
          _manifestReads.remove(namespace);
        });
  }

  Future<_Found> _readPrimary(String namespace) async {
    final path = _manifestPath(namespace);
    final attempts = <LoadAttempt>[];
    try {
      // With the ETag of the cached manifest, the read is conditional: a
      // new run of the app gets a `304` instead of the whole manifest.
      final validator = await _cachedManifest(namespace);
      final response = await _remote(
        SourceRequest(
          path,
          metadata: {
            if (validator != null) 'if-none-match': validator.etag,
          },
        ),
      );
      final unchanged =
          validator != null && response.notModified && response.bytes.isEmpty;
      final bytes = unchanged ? validator.bytes : response.bytes;
      final manifest = _parseManifest(namespace, bytes);
      _memory[namespace] = (manifest: manifest, at: _now());
      if (_cache case final cache? when !unchanged) {
        final written = await _quietly(
          () => cache.writeManifest(namespace, bytes),
          null,
        );
        if (cache is ManifestEtagCache) {
          final etag = response.metadata['etag'];
          await _quietly(() => cache.writeManifestEtag(namespace, etag), null);
        }
        if (written) _pruneAfterWrite(namespace, bytes);
      }
      return _Found(manifest, ScreenOrigin.remote);
    } catch (error) {
      attempts.add(LoadAttempt(ScreenOrigin.remote, path, error));
    }
    if (_cache case final cache?) {
      try {
        final bytes = await cache.readManifest(namespace);
        if (bytes != null) {
          return _Found(
            _parseManifest(namespace, bytes),
            ScreenOrigin.cache,
            attempts,
          );
        }
      } catch (error) {
        attempts.add(LoadAttempt(ScreenOrigin.cache, path, error));
      }
    }
    if (_memory[namespace] case final stale?) {
      return _Found(
        stale.manifest,
        ScreenOrigin.memory,
        attempts,
        _now().difference(stale.at),
      );
    }
    return _Found(null, null, attempts);
  }

  /// The cached manifest of [namespace] with its `ETag`, when the cache
  /// keeps both; `null` otherwise (and when reading them fails).
  Future<({String etag, List<int> bytes})?> _cachedManifest(
    String namespace,
  ) async {
    final cache = _cache;
    if (cache is! ManifestEtagCache) return null;
    try {
      final etag = await cache.readManifestEtag(namespace);
      if (etag == null || etag.isEmpty) return null;
      final bytes = await cache.readManifest(namespace);
      return bytes == null ? null : (etag: etag, bytes: bytes);
    } catch (_) {
      return null;
    }
  }

  Future<_Found> _bundledManifest(String namespace) {
    final bundled = _bundled;
    if (bundled == null) return Future.value(const _Found(null, null));
    final known = _bundledManifests[namespace];
    if (known != null) {
      return Future.value(_Found(known, ScreenOrigin.bundled));
    }
    return _bundledReads[namespace] ??=
        () async {
          final path = _manifestPath(namespace);
          try {
            final bytes = (await bundled(SourceRequest(path))).bytes;
            final manifest = _parseManifest(namespace, bytes);
            _bundledManifests[namespace] = manifest;
            return _Found(manifest, ScreenOrigin.bundled);
          } catch (error) {
            return _Found(null, null, [
              LoadAttempt(ScreenOrigin.bundled, path, error),
            ]);
          }
        }().whenComplete(() {
          _bundledReads.remove(namespace);
        });
  }

  Manifest _parseManifest(String namespace, List<int> bytes) {
    final json = _registry.codec.decode(bytes);
    if (json == null) {
      throw TramaFormatException('the manifest of "$namespace" is empty');
    }
    final manifest = Manifest.parse(json);
    if (manifest.namespace != namespace) {
      throw TramaFormatException(
        'the manifest of "$namespace" declares the namespace '
        '"${manifest.namespace}"',
      );
    }
    return manifest;
  }

  Future<TramaDocument> _decode(
    ScreenId id,
    String path,
    List<int> bytes,
  ) async {
    final document = await _registry.documents(
      DocumentRequest(path, bytes: bytes),
    );
    final found = document.id;
    if (found != null && found != id.value) {
      throw TramaFormatException(
        '$path holds the screen "$found", not "${id.value}"',
      );
    }
    return document;
  }

  static final _sha256Hex = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Why [candidate] cannot be read, or `null`: its `hash` must be the hex
  /// of a SHA-256 (it is the cache key) and its `file` a path inside the
  /// folder of the manifest (no `..`, no host, no query).
  static String? _candidateProblem(ManifestCandidate candidate) {
    if (!_sha256Hex.hasMatch(candidate.hash)) {
      return 'has the hash "${candidate.hash}", not 64 hex digits of a '
          'SHA-256';
    }
    final problem = SdkActionSpecs.fetchPathProblem('/${candidate.file}');
    if (problem != null) {
      return 'has the file "${candidate.file}", which $problem';
    }
    return null;
  }

  static void _check(String path, List<int> bytes, String expected) {
    final actual = sha256(bytes);
    if (actual != expected.toLowerCase()) {
      throw HashMismatch(path, expected: expected, actual: actual);
    }
  }

  /// Runs [write] on the cache; a failure is reported and gives `false`.
  Future<bool> _quietly(Future<void> Function() write, ScreenId? id) async {
    try {
      await write();
      return true;
    } catch (error, stackTrace) {
      _notify(
        ErrorReported(
          TramaError(
            kind: ErrorKind.load,
            message: 'the cache failed: $error',
            documentId: id?.value,
            cause: error,
            stackTrace: stackTrace,
          ),
          screen: id?.value,
        ),
      );
      return false;
    }
  }

  void _notify(TramaObservation event) {
    final observers = TramaTools.observersWith(_registry.observers);
    if (observers == null) return;
    final redactor = _registry.redactor;
    notifyObservers(
      observers,
      event,
      observerFallback(observers, redactor),
      redactor: redactor,
    );
  }

  static String _manifestPath(String namespace) => '$namespace/manifest.json';
}

final class _Found {
  const _Found(
    this.manifest,
    this.origin, [
    this.attempts = const [],
    this.age,
  ]);

  final Manifest? manifest;
  final ScreenOrigin? origin;
  final List<LoadAttempt> attempts;

  /// How old a manifest from memory is.
  final Duration? age;
}

final class _Attempt {
  _Attempt(this.id);

  final ScreenId id;
  final List<LoadAttempt> attempts = [];
  final List<String> missing = [];
  bool compatible = false;

  /// Time spent getting the manifests used so far.
  Duration manifestTime = Duration.zero;

  void add(ScreenOrigin origin, String path, Object error) =>
      attempts.add(LoadAttempt(origin, path, error));

  TramaLoadError failure() {
    final all = List<LoadAttempt>.unmodifiable(attempts);
    if (!compatible && missing.isNotEmpty) {
      return TramaLoadError(
        kind: ErrorKind.version,
        message:
            'this app cannot open "${id.value}"; missing: ${missing.join(', ')}',
        screen: id,
        missing: List.unmodifiable(missing),
        attempts: all,
      );
    }
    return TramaLoadError(
      kind: ErrorKind.load,
      message: all.isEmpty
          ? 'could not load "${id.value}": no source has it'
          : 'could not load "${id.value}": ${all.join('; ')}',
      screen: id,
      attempts: all,
    );
  }
}
