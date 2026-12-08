/// A read of a [TramaSource]: the [path] of a manifest or screen file and
/// free-form [metadata] (headers, mirror hints) that middlewares may add.
final class SourceRequest {
  /// Creates a request for [path].
  const SourceRequest(this.path, {this.metadata = const {}});

  /// Relative to the source, as `shop/manifest.json`.
  final String path;

  /// Extra information for the source, such as request headers.
  final Map<String, String> metadata;

  /// The same request with the given fields replaced.
  SourceRequest copyWith({String? path, Map<String, String>? metadata}) =>
      SourceRequest(path ?? this.path, metadata: metadata ?? this.metadata);
}

/// What a [TramaSource] returned: the raw [bytes] and [metadata] such as
/// `etag` or `content-type`.
final class SourceResponse {
  /// Creates a response with [bytes].
  const SourceResponse(this.bytes, {this.metadata = const {}});

  /// The file as read, before decoding.
  final List<int> bytes;

  /// Extra information from the source.
  final Map<String, String> metadata;

  /// Whether the source answered without a body and gave back the bytes it
  /// kept, as `HttpTramaSource` does on an HTTP `304 Not Modified`: the
  /// [metadata] has `cached` set to `true`.
  bool get notModified => metadata['cached'] == 'true';

  /// The same response with the given fields replaced.
  SourceResponse copyWith({List<int>? bytes, Map<String, String>? metadata}) =>
      SourceResponse(bytes ?? this.bytes, metadata: metadata ?? this.metadata);
}

/// Thrown by a [TramaSource] when [path] does not exist.
final class SourceNotFound implements Exception {
  /// Creates the error for [path].
  const SourceNotFound(this.path);

  /// The path that was asked for.
  final String path;

  @override
  String toString() => 'SourceNotFound: $path';
}

/// Thrown by a [TramaSource] when the server refused to read [path]
/// without valid credentials (HTTP `401 Unauthorized`).
///
/// `HttpTramaSource` throws it for a `401`; a source the app writes should
/// too, so `BearerAuthSource` knows when to refresh the token and try
/// again. It never carries the request headers, so a token never reaches
/// the observers or `LoadAttempt.error` through it.
final class SourceUnauthorized implements Exception {
  /// Creates the error for [path].
  const SourceUnauthorized(this.path);

  /// The path that was asked for.
  final String path;

  @override
  String toString() => 'SourceUnauthorized: HTTP 401 reading $path';
}

/// Where manifests and screen files come from: bundled assets, a CDN, a map
/// in tests. HTTP sources are written by the app; `MapSource` and
/// `AssetSource` (in `trama_flutter`) ship with the SDK.
///
/// Paths are relative to the export root: `shop/manifest.json` and
/// `shop/files/home.1a2b3c4d5e6f.json`.
///
/// ```dart
/// final class CdnSource implements TramaSource {
///   CdnSource(this.client, this.base);
///
///   final http.Client client;
///   final Uri base;
///
///   @override
///   Future<SourceResponse> read(SourceRequest request) async {
///     final response = await client.get(
///       base.resolve(request.path),
///       headers: request.metadata,
///     );
///     if (response.statusCode == 404) throw SourceNotFound(request.path);
///     if (response.statusCode == 401) throw SourceUnauthorized(request.path);
///     if (response.statusCode != 200) {
///       throw HttpException('${response.statusCode}');
///     }
///     return SourceResponse(response.bodyBytes);
///   }
/// }
/// ```
abstract interface class TramaSource {
  /// Reads `request.path`; throws [SourceNotFound] when it does not exist
  /// and [SourceUnauthorized] when the server asks for credentials.
  ///
  /// It takes the whole [SourceRequest], not only the path, so that what a
  /// `SourceMiddleware` adds to [SourceRequest.metadata] reaches the source.
  Future<SourceResponse> read(SourceRequest request);
}

/// Where a manifest or a screen file came from.
enum ScreenOrigin {
  /// The remote source, such as a CDN.
  remote,

  /// The `TramaCache`: the last manifest of a namespace, or a file by its
  /// content hash.
  cache,

  /// The source shipped with the app, such as its assets.
  bundled,

  /// The repository memory. Only manifests come from it: the last remote
  /// manifest while it is fresh, or after every other origin failed.
  memory,
}

/// An origin that was tried and failed while loading a screen: [path] read
/// from [origin] failed with [error].
final class LoadAttempt {
  /// Creates the record of a failed read.
  const LoadAttempt(this.origin, this.path, this.error);

  /// Where the read was tried.
  final ScreenOrigin origin;

  /// The manifest or file path, as `shop/manifest.json`.
  final String path;

  /// Why it failed: a [SourceNotFound], a `HashMismatch`, a format error...
  final Object error;

  @override
  String toString() => '${origin.name} $path: $error';
}
