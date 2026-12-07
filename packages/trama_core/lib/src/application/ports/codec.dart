import 'dart:convert';

/// Turns documents, manifests, cached files and persisted state into bytes
/// and back. Register another one with `registry.codec(...)` when the CDN
/// serves another format (compressed JSON, CBOR, MessagePack).
///
/// ```dart
/// final class GzipJsonCodec implements TramaCodec {
///   const GzipJsonCodec();
///
///   @override
///   List<int> encode(Object? value) =>
///       gzip.encode(utf8.encode(jsonEncode(value)));
///
///   @override
///   Object? decode(List<int> bytes) =>
///       jsonDecode(utf8.decode(gzip.decode(bytes)));
/// }
/// ```
abstract interface class TramaCodec {
  /// Encodes a JSON-like value (maps, lists, strings, numbers, booleans and
  /// `null`).
  List<int> encode(Object? value);

  /// Decodes bytes written by [encode] or served by a source.
  Object? decode(List<int> bytes);
}

/// The default [TramaCodec]: UTF-8 JSON.
///
/// It is the port's built-in implementation, so the registry can default to
/// it without depending on an adapter.
final class JsonTramaCodec implements TramaCodec {
  /// Creates the UTF-8 JSON codec.
  const JsonTramaCodec();

  @override
  List<int> encode(Object? value) => utf8.encode(jsonEncode(value));

  @override
  Object? decode(List<int> bytes) => jsonDecode(utf8.decode(bytes));
}
