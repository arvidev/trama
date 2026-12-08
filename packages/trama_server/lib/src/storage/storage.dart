/// Where the published screens live, by key: `shop/manifest.json`,
/// `shop/files/home.5713e4190c7c.json`, `shop/manifests/<id>.json` and
/// `shop/manifests/index.txt`.
///
/// Keys are relative paths of segments made of letters, digits, `.`, `_`
/// and `-`, never `.` or `..` nor starting with `.`; [checkKey] refuses the
/// others. [DiskStorage] keeps them in a folder and [S3Storage] in a bucket
/// of an S3-compatible service; [put] must replace an object in one step
/// (as a rename or a `PutObject` does).
abstract interface class ScreenStorage {
  /// The bytes of [key], or `null` when there are none.
  Future<List<int>?> read(String key);

  /// Whether [key] exists.
  Future<bool> exists(String key);

  /// Writes [bytes] to [key] at once: a reader sees the old bytes or the
  /// new ones, never a part.
  Future<void> put(String key, List<int> bytes);

  /// Deletes [key]; nothing happens when it does not exist.
  Future<void> delete(String key);
}

final _segment = RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9._-]{0,127}$');

/// Throws an [ArgumentError] when [key] is not a safe storage key.
void checkKey(String key) {
  final segments = key.split('/');
  if (key.length > 1024 ||
      segments.any((s) => s == '.' || s == '..' || !_segment.hasMatch(s))) {
    throw ArgumentError.value(key, 'key', 'not a storage key');
  }
}
