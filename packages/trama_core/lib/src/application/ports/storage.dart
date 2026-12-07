/// Asynchronous key-value storage, used by the screen cache and by state
/// persistence. The app plugs in SharedPreferences, Hive, files and so on;
/// `MemoryStorage` is the in-memory implementation.
///
/// ```dart
/// final class FileStorage implements TramaStorage {
///   FileStorage(this.root);
///
///   final Directory root;
///
///   File _file(String key) => File('${root.path}/${Uri.encodeComponent(key)}');
///
///   @override
///   Future<List<int>?> read(String key) async {
///     final file = _file(key);
///     return await file.exists() ? file.readAsBytes() : null;
///   }
///
///   @override
///   Future<void> write(String key, List<int> value) =>
///       _file(key).writeAsBytes(value);
///
///   @override
///   Future<void> delete(String key) async {
///     final file = _file(key);
///     if (await file.exists()) await file.delete();
///   }
///
///   @override
///   Future<List<String>> keys({String prefix = ''}) async => [
///     for (final entity in root.listSync())
///       Uri.decodeComponent(entity.uri.pathSegments.last),
///   ].where((key) => key.startsWith(prefix)).toList();
/// }
/// ```
abstract interface class TramaStorage {
  /// The bytes under [key], or `null` when there are none.
  Future<List<int>?> read(String key);

  /// Stores [value] under [key], replacing what was there.
  Future<void> write(String key, List<int> value);

  /// Removes [key]; removing a missing key is not an error.
  Future<void> delete(String key);

  /// The stored keys that start with [prefix].
  Future<List<String>> keys({String prefix = ''});
}
