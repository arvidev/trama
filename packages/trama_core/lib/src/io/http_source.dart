import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../application/ports/source.dart';
import '../domain/contract/sdk_action_specs.dart';
import 'limited_read.dart';

final class _EtagEntry {
  const _EtagEntry(this.etag, this.bytes);

  final String etag;
  final Uint8List bytes;
}

/// HTTP/CDN [TramaSource] built on `dart:io`'s [HttpClient].
///
/// Resolves each `request.path` (such as `shop/manifest.json` or
/// `shop/files/home.<hash>.json`) against [base]. Returns HTTP `404` as
/// [SourceNotFound], HTTP `401` as [SourceUnauthorized] (wrap the source in
/// a `BearerAuthSource` to send a token and refresh it) and any other
/// non-200 status as an [HttpException].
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
/// Defences against a server or a manifest that is not trusted:
///
/// - a `request.path` must stay inside [base]: a path with a `.` or `..`
///   segment (even percent-encoded), `\`, `?`, `#` or a host is refused
///   with an [HttpException] before any request;
/// - a body larger than [maxResponseBytes] (4 MiB by default) fails with
///   an [HttpException], from its `Content-Length` or while it is read;
/// - redirects are followed by the source itself, at most [maxRedirects]
///   (3 by default), and only inside the origin (scheme, host and port) of
///   [base]: a redirect to another origin fails with an [HttpException]
///   unless [allowCrossOriginRedirects] is `true`, and even then that hop
///   goes without `authorization` and `cookie`.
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
/// external [HttpClient]. Call [clearEtags] on logout, so the bytes read for
/// one user never answer a `304` of the next one.
final class HttpTramaSource implements TramaSource {
  /// Creates a source rooted at [base].
  ///
  /// [headers] are sent with every request; keys in `SourceRequest.metadata`
  /// override them. [timeout] applies to opening the request and reading the
  /// response. [maxEtagEntries] bounds the in-memory ETag cache (default 256).
  /// [maxResponseBytes] (4 MiB; `null` for no limit), [maxRedirects] (3) and
  /// [allowCrossOriginRedirects] (`false`) are described on the class.
  HttpTramaSource(
    Uri base, {
    HttpClient? client,
    Map<String, String> headers = const {},
    this.timeout,
    this.enableEtagCache = true,
    this.maxEtagEntries = 256,
    this.maxResponseBytes = defaultMaxResponseBytes,
    this.maxRedirects = 3,
    this.allowCrossOriginRedirects = false,
  }) : base = _ensureTrailingSlash(base),
       _client = client ?? HttpClient(),
       _ownsClient = client == null,
       headers = Map.unmodifiable(headers);

  /// The default of [maxResponseBytes]: 4 MiB, far above a manifest or a
  /// screen file.
  static const defaultMaxResponseBytes = 4 * 1024 * 1024;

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

  /// The largest body read, in bytes; `null` reads without limit. A larger
  /// one fails with an [HttpException], and the rest of it is not
  /// downloaded.
  final int? maxResponseBytes;

  /// How many redirects one read follows; `0` follows none (a redirect then
  /// fails with an [HttpException]).
  final int maxRedirects;

  /// Whether a redirect may leave the origin (scheme, host and port) of
  /// [base]. `false` by default.
  final bool allowCrossOriginRedirects;

  final HttpClient _client;
  final bool _ownsClient;
  final Map<String, _EtagEntry> _etags = {};

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final uri = _resolve(request.path);
    final cached = enableEtagCache ? _etags[request.path] : null;

    Future<SourceResponse> perform() async {
      String? sent;
      void prepare(HttpClientRequest httpRequest, {required bool sameOrigin}) {
        void set(String name, String value) {
          if (sameOrigin || !_credentialHeaders.contains(name.toLowerCase())) {
            httpRequest.headers.set(name, value);
          }
        }

        headers.forEach(set);
        request.metadata.forEach(set);
        if (cached != null && !_hasHeader(request.metadata, 'if-none-match')) {
          httpRequest.headers.set(HttpHeaders.ifNoneMatchHeader, cached.etag);
        }
        sent = httpRequest.headers.value(HttpHeaders.ifNoneMatchHeader);
      }

      final response = await _get(uri, request.path, prepare);
      final responseHeaders = _flattenHeaders(response.headers);
      final validator = sent;

      if (response.statusCode == HttpStatus.notModified && validator != null) {
        await response.drain<void>();
        // A validator the caller sent itself (the ETag of a manifest it
        // keeps on disk) may not be the one in memory: then the caller
        // keeps its bytes and the answer has none.
        final known = cached != null && cached.etag == validator;
        return SourceResponse(
          known ? cached.bytes : const <int>[],
          metadata: {...responseHeaders, 'etag': validator, 'cached': 'true'},
        );
      }

      if (response.statusCode == HttpStatus.notFound) {
        await response.drain<void>();
        throw SourceNotFound(request.path);
      }

      if (response.statusCode == HttpStatus.unauthorized) {
        await response.drain<void>();
        throw SourceUnauthorized(request.path);
      }

      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'HTTP ${response.statusCode} reading ${request.path}',
          uri: uri,
        );
      }

      final bytes = await readLimited(
        response,
        maxBytes: maxResponseBytes,
        uri: uri,
      );
      final etag = responseHeaders['etag'];
      if (enableEtagCache && etag != null && etag.isNotEmpty) {
        _remember(request.path, _EtagEntry(etag, bytes));
      }
      return SourceResponse(bytes, metadata: responseHeaders);
    }

    final limit = timeout;
    return limit == null ? perform() : perform().timeout(limit);
  }

  /// Forgets every ETag and the bytes kept with it, so the next read of
  /// each path downloads it again. Call it on logout, with
  /// `StorageCache.clear()` and `repository.expire()`.
  void clearEtags() => _etags.clear();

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

  /// [path] resolved against [base]; refuses one that would leave it.
  Uri _resolve(String path) {
    final relative = path.startsWith('/') ? path.substring(1) : path;
    final problem = SdkActionSpecs.fetchPathProblem('/$relative');
    final uri = problem == null ? base.resolve(relative) : null;
    if (uri == null ||
        !_sameOrigin(uri, base) ||
        !uri.path.startsWith(base.path)) {
      throw HttpException(
        'refused to read "$path": it ${problem ?? 'leaves the base'}',
        uri: base,
      );
    }
    return uri;
  }

  /// Opens a GET of [uri] and follows the redirects that [maxRedirects]
  /// and [allowCrossOriginRedirects] allow; [prepare] sets the headers of
  /// each hop.
  Future<HttpClientResponse> _get(
    Uri uri,
    String path,
    void Function(HttpClientRequest request, {required bool sameOrigin})
    prepare,
  ) async {
    var target = uri;
    for (var hops = 0; ; hops++) {
      final httpRequest = await _client.getUrl(target);
      httpRequest.followRedirects = false;
      prepare(httpRequest, sameOrigin: _sameOrigin(target, base));
      final response = await httpRequest.close();
      if (!response.isRedirect) return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      final next = location == null ? null : target.resolve(location);
      final refusal = switch (next) {
        null => 'has no Location',
        _ when hops >= maxRedirects =>
          'is over the limit of $maxRedirects (maxRedirects)',
        final Uri to
            when !allowCrossOriginRedirects && !_sameOrigin(to, base) =>
          'goes to another origin (allowCrossOriginRedirects is false)',
        _ => null,
      };
      if (refusal != null || next == null) {
        throw HttpException(
          'HTTP ${response.statusCode} reading $path: the redirect $refusal',
          uri: target,
        );
      }
      target = next;
    }
  }

  /// Not sent on a redirect hop to another origin.
  static const _credentialHeaders = {'authorization', 'cookie'};

  static bool _sameOrigin(Uri a, Uri b) =>
      a.scheme == b.scheme && a.host == b.host && a.port == b.port;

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
}
