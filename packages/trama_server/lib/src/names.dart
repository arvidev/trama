/// The names the server accepts in URLs and storage keys. Everything else
/// is refused before it gets near the storage, so a path can never leave
/// the folder of its namespace.
abstract final class Names {
  static final _namespace = RegExp(r'^[a-z][a-z0-9_]{0,63}$');

  // `files/<screen path>.<first 12 hex of the SHA-256>.json`, where the
  // screen path is the id without its namespace (`cards/bill`), as
  // `trama export` names them.
  static final _file = RegExp(
    r'^files/(?:[a-z0-9_-]{1,100}/){0,8}[a-z0-9_-]{1,100}\.([0-9a-f]{12})\.json$',
  );

  static final _sourceMap = RegExp(
    r'^files/(?:[a-z0-9_-]{1,100}/){0,8}[a-z0-9_-]{1,100}\.[0-9a-f]{12}\.map\.json$',
  );

  static final _manifestId = RegExp(r'^\d{8}T\d{6}Z-[0-9a-f]{12}$');

  static final _screenId = RegExp(r'^[a-z][a-z0-9_]*(/[a-z0-9_-]+)+$');

  static final _capabilitiesHash = RegExp(r'^[0-9a-f]{64}$');

  /// Whether [name] is a namespace: lowercase letters, digits and `_`,
  /// starting with a letter, at most 64 characters.
  static bool isNamespace(String name) => _namespace.hasMatch(name);

  /// The 12 hex digits of the hash in the name of a screen [file]
  /// (`files/home.5713e4190c7c.json`), or `null` when [file] is not the
  /// name of a screen file.
  static String? fileHash(String file) => _file.firstMatch(file)?.group(1);

  /// Whether [file] is the source map of a screen file
  /// (`files/home.5713e4190c7c.map.json`), which this server never stores
  /// nor serves.
  static bool isSourceMap(String file) => _sourceMap.hasMatch(file);

  /// Whether [id] is the id of a kept manifest: its UTC time and the start
  /// of its SHA-256 (`20261207T120000Z-0eb663c40a3c`).
  static bool isManifestId(String id) => _manifestId.hasMatch(id);

  /// Whether [id] is a screen id (`shop/home`, `shop/cards/bill`).
  static bool isScreenId(String id) => _screenId.hasMatch(id);

  /// Whether [hash] looks like the value of `x-trama-capabilities`.
  static bool isCapabilitiesHash(String hash) =>
      _capabilitiesHash.hasMatch(hash);

  /// The id of a manifest published at [time] whose SHA-256 is [sha256].
  static String manifestId(DateTime time, String sha256) {
    final utc = time.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    final stamp =
        '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}'
        '${two(utc.day)}T${two(utc.hour)}${two(utc.minute)}'
        '${two(utc.second)}Z';
    return '$stamp-${sha256.substring(0, 12)}';
  }
}
