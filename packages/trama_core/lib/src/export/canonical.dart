import 'dart:convert';

const _encoder = JsonEncoder.withIndent('  ');

/// Canonical JSON: keys sorted recursively, 2-space indentation and a
/// trailing `\n`. Accepts only `null`, `bool`, finite `num`, `String`, `List`
/// and `Map` with `String` keys; anything else throws [ArgumentError].
///
/// The export writes every file this way, so the same screen always gives
/// the same bytes and the same SHA-256 (the hash in the file name).
///
/// ```dart
/// canonicalJson({'b': 1, 'a': [true]});
/// ```
///
/// gives `{\n  "a": [\n    true\n  ],\n  "b": 1\n}\n`.
String canonicalJson(Object? value) =>
    '${_encoder.convert(_canonical(value, r'$'))}\n';

Object? _canonical(Object? value, String path) => switch (value) {
  null || bool() || String() => value,
  num() when value.isFinite => value,
  num() => throw ArgumentError.value(
    value,
    path,
    'number $value does not fit in JSON',
  ),
  List() => [
    for (var i = 0; i < value.length; i++) _canonical(value[i], '$path[$i]'),
  ],
  Map() => _object(value, path),
  _ => throw ArgumentError.value(
    value,
    path,
    'value of type ${value.runtimeType} does not fit in JSON',
  ),
};

Map<String, Object?> _object(Map<Object?, Object?> map, String path) {
  for (final key in map.keys) {
    if (key is! String) {
      throw ArgumentError.value(key, path, 'JSON object key must be a string');
    }
  }
  final keys = map.keys.cast<String>().toList()..sort();
  return {for (final key in keys) key: _canonical(map[key], '$path.$key')};
}
