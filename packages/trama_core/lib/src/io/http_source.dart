import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../application/ports/source.dart';

final class _EtagEntry {
  const _EtagEntry(this.etag, this.bytes);

  final String etag;
  final Uint8List bytes;
}

/// HTTP/CDN [TramaSource] built on `dart:io`'s [HttpClient].
///
/// Resolves each `request.path` (such as `shop/manifest.json` or
/// `shop/files/home.<hash>.json`) against [base]. Returns HTTP `404` as
/// [SourceNotFound] and any other non-200 status as an [HttpException].
///
/// When [enableEtagCache] is `true` (the default), responses carrying an
/// `ETag` header are kept in a bounded in-memory map and subsequent reads of
/// the same path send `If-None-Match`; a `304 Not Modified` answer returns
/// the cached bytes without downloading the body again.
///
/// A request whose `metadata` already has `if-none-match` (the repository
/// sends the ETag of the manifest kept in its `StorageCache`, so the first
/// read of a new run is conditional too) gets, on a `304` for another ETag
/// than the one in memory, empty bytes with `cached` set to `true`
/// (`SourceResponse.notModified`): the caller keeps its own copy.
///
/// ```dart
/// import 'package:trama_core/io.dart';
///
/// final cdn = HttpTramaSource(
///   Uri.parse('https://cdn.example.com/trama'),
///   timeout: const Duration(seconds: 10),
/// );
/// ```
///
/// Call [close] when the source is no longer needed if you did not pass an
/// external [HttpClient].
final class HttpTramaSource implements TramaSource {
  /// Creates a source rooted at [base].
  ///
  /// [headers] are sent with every request; keys in `SourceRequest.metadata`
  /// override them. [timeout] applies to opening the request and reading the
  /// response. [maxEtagEntries] bounds the in-memory ETag cache (default 256).
  HttpTramaSource(
    Uri base, {
    HttpClient? client,
    Map<String, String> headers = const {},
    this.timeout,
    this.enableEtagCache = true,
    this.maxEtagEntries = 256,
  }) : base = _ensureTrailingSlash(base),
       _client = client ?? HttpClient(),
       _ownsClient = client == null,
       headers = Map.unmodifiable(headers);

  /// Base URL of the exported trama folder (always normalized with a trailing
  /// `/`).
  final Uri base;

  /// Default headers attached to every request.
  final Map<String, String> headers;

  /// Optional per-request timeout.
  final Duration? timeout;

  /// Whether to send `If-None-Match` and serve cached bytes on HTTP `304`.
  final bool enableEtagCache;

  /// Maximum number of paths retained in the in-memory ETag cache.
  final int maxEtagEntries;

  final HttpClient _client;
  final bool _ownsClient;
  final Map<String, _EtagEntry> _etags = {};

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final normalizedPath = request.path.startsWith('/')
        ? request.path.substring(1)
        : request.path;
    final uri = base.resolve(normalizedPath);
    final cached = enableEtagCache ? _etags[request.path] : null;

    Future<SourceResponse> perform() async {
      final httpRequest = await _client.getUrl(uri);
      headers.forEach(httpRequest.headers.set);
      request.metadata.forEach(httpRequest.headers.set);
      if (cached != null && !_hasHeader(request.metadata, 'if-none-match')) {
        httpRequest.headers.set(HttpHeaders.ifNoneMatchHeader, cached.etag);
      }

      final sent = httpRequest.headers.value(HttpHeaders.ifNoneMatchHeader);
      final response = await httpRequest.close();
      final responseHeaders = _flattenHeaders(response.headers);

      if (response.statusCode == HttpStatus.notModified && sent != null) {
        await response.drain<void>();
        // A validator the caller sent itself (the ETag of a manifest it
        // keeps on disk) may not be the one in memory: then the caller
        // keeps its bytes and the answer has none.
        final known = cached != null && cached.etag == sent;
        return SourceResponse(
          known ? cached.bytes : const <int>[],
          metadata: {...responseHeaders, 'etag': sent, 'cached': 'true'},
        );
      }

      if (response.statusCode == HttpStatus.notFound) {
        await response.drain<void>();
        throw SourceNotFound(request.path);
      }

      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'HTTP ${response.statusCode} reading ${request.path}',
          uri: uri,
        );
      }

      final bytes = await _readBytes(response);
      final etag = responseHeaders['etag'];
      if (enableEtagCache && etag != null && etag.isNotEmpty) {
        _remember(request.path, _EtagEntry(etag, bytes));
      }
      return SourceResponse(bytes, metadata: responseHeaders);
    }

    final limit = timeout;
    return limit == null ? perform() : perform().timeout(limit);
  }

  /// Releases the underlying [HttpClient] if this source created it.
  void close({bool force = false}) {
    if (_ownsClient) _client.close(force: force);
  }

  void _remember(String path, _EtagEntry entry) {
    _etags.remove(path);
    if (maxEtagEntries <= 0) return;
    while (_etags.length >= maxEtagEntries) {
      _etags.remove(_etags.keys.first);
    }
    _etags[path] = entry;
  }

  static Uri _ensureTrailingSlash(Uri uri) =>
      uri.path.endsWith('/') ? uri : uri.replace(path: '${uri.path}/');

  static bool _hasHeader(Map<String, String> map, String lowerName) {
    for (final key in map.keys) {
      if (key.toLowerCase() == lowerName) return true;
    }
    return false;
  }

  static Map<String, String> _flattenHeaders(HttpHeaders headers) {
    final result = <String, String>{};
    headers.forEach((name, values) {
      result[name.toLowerCase()] = values.join(', ');
    });
    return result;
  }

  static Future<Uint8List> _readBytes(HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}
