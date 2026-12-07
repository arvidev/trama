/// Cache of manifests (by namespace) and screen files (by content hash).
///
/// The cache keeps bytes as given; checking the SHA-256 of a file is the
/// loader's job. It never deletes on its own: `TramaRepository.prune` reads
/// [manifests] and [files] to find the files no cached manifest selects
/// any more, and deletes them with [deleteFile]. `StorageCache` implements it over any `TramaStorage`;
/// implement it directly only for a special store (an SQLite table, a
/// cache with eviction).
///
/// ```dart
/// final repository = TramaRepository(
///   registry: snapshot,
///   remote: cdn,
///   cache: StorageCache(storage),
/// );
/// ```
abstract interface class TramaCache {
  /// The cached manifest of [namespace], or `null`.
  Future<List<int>?> readManifest(String namespace);

  /// Caches the manifest of [namespace].
  Future<void> writeManifest(String namespace, List<int> bytes);

  /// The cached file with content hash [hash], or `null`.
  Future<List<int>?> readFile(String hash);

  /// Caches the file with content hash [hash].
  Future<void> writeFile(String hash, List<int> bytes);

  /// Drops the file with content hash [hash].
  Future<void> deleteFile(String hash);

  /// The hashes of every cached file, for pruning.
  Future<List<String>> files();

  /// The namespaces of every cached manifest, for pruning.
  Future<List<String>> manifests();
}

/// A [TramaCache] that also keeps the `ETag` of each cached manifest, so
/// the first read of a manifest in a new run of the app is conditional
/// (`If-None-Match`) and a `304` keeps the cached copy without downloading
/// it again. `StorageCache` implements it; a cache that does not is read
/// without validators, as before.
abstract interface class ManifestEtagCache implements TramaCache {
  /// The `ETag` the source gave with the cached manifest of [namespace].
  Future<String?> readManifestEtag(String namespace);

  /// Keeps [etag] for the manifest of [namespace]; `null` forgets it.
  Future<void> writeManifestEtag(String namespace, String? etag);
}
