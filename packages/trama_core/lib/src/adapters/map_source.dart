import 'dart:convert';

import '../application/ports/codec.dart';
import '../application/ports/source.dart';

/// [TramaSource] over a map of paths to bytes, for tests and screens built
/// in memory. Every read is recorded in [reads]; a missing path throws
/// `SourceNotFound`.
///
/// Paths are those of the export output, starting with the namespace:
///
/// ```dart
/// final cdn = MapSource.json({
///   'shop/manifest.json': manifest.toJson(),
///   'shop/files/home.456b61d88d35.json': homeJson,
/// });
/// final repository = TramaRepository(registry: snapshot, remote: cdn);
/// ```
///
/// Note that a file must hash to the manifest's `hash`, so build it from an
/// `ExportPlan` (`plan.files`) rather than by hand.
final class MapSource implements TramaSource {
  /// Creates the source with raw [files].
  MapSource(Map<String, List<int>> files) : _files = Map.of(files);

  /// Creates the source with UTF-8 text files.
  factory MapSource.text(Map<String, String> files) => MapSource({
    for (final MapEntry(:key, :value) in files.entries) key: utf8.encode(value),
  });

  /// Creates the source with JSON values encoded by [codec].
  factory MapSource.json(
    Map<String, Object?> files, {
    TramaCodec codec = const JsonTramaCodec(),
  }) => MapSource({
    for (final MapEntry(:key, :value) in files.entries)
      key: codec.encode(value),
  });

  final Map<String, List<int>> _files;

  /// The requests received, in order.
  final List<SourceRequest> reads = [];

  /// Adds or replaces the file at [path].
  void put(String path, List<int> bytes) => _files[path] = bytes;

  /// Removes the file at [path].
  void remove(String path) => _files.remove(path);

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    reads.add(request);
    final bytes = _files[request.path];
    if (bytes == null) throw SourceNotFound(request.path);
    return SourceResponse(bytes);
  }
}
