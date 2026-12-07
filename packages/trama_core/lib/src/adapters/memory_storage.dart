import '../application/ports/storage.dart';

/// [TramaStorage] in memory, for tests and for apps that do not keep
/// anything between runs. Values are copied in and out.
///
/// ```dart
/// final storage = MemoryStorage();
/// final cache = StorageCache(storage);
/// registry.stateMiddleware(PersistedState(storage, keys: ['cart']));
/// ```
///
/// In an app, implement [TramaStorage] over SharedPreferences, Hive or
/// files to keep the cache and the persisted state across launches.
final class MemoryStorage implements TramaStorage {
  /// Creates the storage, optionally with [initial] entries.
  MemoryStorage([Map<String, List<int>> initial = const {}])
    : _entries = {
        for (final MapEntry(:key, :value) in initial.entries)
          key: List<int>.unmodifiable(value),
      };

  final Map<String, List<int>> _entries;

  /// A copy of everything stored, for assertions.
  Map<String, List<int>> get entries => Map.unmodifiable(_entries);

  @override
  Future<List<int>?> read(String key) async => _entries[key];

  @override
  Future<void> write(String key, List<int> value) async =>
      _entries[key] = List<int>.unmodifiable(value);

  @override
  Future<void> delete(String key) async => _entries.remove(key);

  @override
  Future<List<String>> keys({String prefix = ''}) async => [
    for (final key in _entries.keys)
      if (key.startsWith(prefix)) key,
  ];
}
