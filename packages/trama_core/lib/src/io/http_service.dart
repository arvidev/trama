import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../application/ports/service.dart';
import 'limited_read.dart';

/// HTTP [TramaService] built on `dart:io`'s [HttpClient].
///
/// Resolves each relative `request.path` against [base], encodes non-null
/// request bodies as JSON, decodes JSON responses (falling back to plain text
/// for non-JSON payloads and `null` for empty responses) and returns every
/// status code in a [TramaResponse] so `fetch` can map non-2xx responses to
/// `error.type == 'http'`.
///
/// Watches `request.cancelled` and aborts the in-flight [HttpClientRequest]
/// when the calling screen closes, restarts or times out.
///
/// ```dart
/// import 'package:trama_core/io.dart';
///
/// final ordersService = HttpTramaService(
///   Uri.parse('https://api.example.com/v1'),
///   headers: {'accept': 'application/json'},
///   timeout: const Duration(seconds: 15),
/// );
/// ```
///
/// The request headers come from the screen (`fetch` `headers`), so the
/// service keeps what the app decided:
///
/// - a header of [headers] named in [protectedHeaders] (`authorization`,
///   `cookie` and `proxy-authorization` by default) is never replaced by
///   one of the request; when the app did not set it, the request may
///   still send it (a screen that sends a token it got itself);
/// - `set-cookie` is left out of the response headers the screen gets,
///   unless [forwardSetCookie] is `true`;
/// - a body larger than [maxResponseBytes] (8 MiB by default) fails with
///   an [HttpException], so `fetch` fails with `error.type == 'network'`.
///
/// Call [close] when the service is no longer needed if you did not pass an
/// external [HttpClient].
final class HttpTramaService implements TramaService {
  /// Creates a service rooted at [base].
  ///
  /// [headers] are added to every request; `request.headers` override them,
  /// except the ones named in [protectedHeaders] (see the class). [timeout]
  /// applies to sending the request and reading the response body.
  /// [maxResponseBytes] is 8 MiB (`null` for no limit) and
  /// [forwardSetCookie] is `false`.
  HttpTramaService(
    this.base, {
    HttpClient? client,
    Map<String, String> headers = const {},
    this.timeout,
    Set<String> protectedHeaders = defaultProtectedHeaders,
    this.maxResponseBytes = defaultMaxResponseBytes,
    this.forwardSetCookie = false,
  }) : _client = client ?? HttpClient(),
       _ownsClient = client == null,
       headers = Map.unmodifiable(headers),
       protectedHeaders = Set.unmodifiable({
         for (final name in protectedHeaders) name.toLowerCase(),
       });

  /// The default of [protectedHeaders].
  static const defaultProtectedHeaders = {
    'authorization',
    'cookie',
    'proxy-authorization',
  };

  /// The default of [maxResponseBytes]: 8 MiB.
  static const defaultMaxResponseBytes = 8 * 1024 * 1024;

  /// Base URL of the upstream API.
  final Uri base;

  /// Default headers attached to every request.
  final Map<String, String> headers;

  /// Optional per-request timeout.
  final Duration? timeout;

  /// The names (lower case) of the [headers] a request never replaces;
  /// pass `const {}` to let `request.headers` override every default.
  ///
  /// A `ServiceMiddleware` that sets `authorization` in `request.headers`
  /// (a token refresh) works as long as [headers] has no `authorization`
  /// of its own: give the token in one place.
  final Set<String> protectedHeaders;

  /// The largest response body read, in bytes; `null` reads without limit.
  final int? maxResponseBytes;

  /// Whether `set-cookie` reaches `TramaResponse.headers` (and so the
  /// screen, as `r.headers`). `false` by default: a session cookie stays
  /// out of the state of screens, of the observers and of the error
  /// reports. Turn it on only for a service whose screens need it, or read
  /// it in a `ServiceMiddleware` around a service of your own.
  final bool forwardSetCookie;

  final HttpClient _client;
  final bool _ownsClient;

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    if (request.isCancelled) {
      throw const HttpException('request cancelled');
    }

    final uri = _resolveUri(request.path, request.query);

    Future<TramaResponse> perform() async {
      final httpRequest = await _client.openUrl(request.method, uri);
      var completed = false;
      unawaited(
        request.cancelled.then((_) {
          if (!completed) httpRequest.abort();
        }),
      );

      try {
        headers.forEach(httpRequest.headers.set);
        request.headers.forEach((name, value) {
          final lower = name.toLowerCase();
          if (protectedHeaders.contains(lower) && _hasHeader(headers, lower)) {
            return;
          }
          httpRequest.headers.set(name, value);
        });

        if (request.body != null) {
          if (!_hasHeader(headers, 'content-type') &&
              !_hasHeader(request.headers, 'content-type')) {
            httpRequest.headers.contentType = ContentType.json;
          }
          final encoded = utf8.encode(jsonEncode(request.body));
          httpRequest.contentLength = encoded.length;
          httpRequest.add(encoded);
        }

        final response = await httpRequest.close();
        final bytes = await readLimited(
          response,
          maxBytes: maxResponseBytes,
          uri: uri,
        );
        completed = true;

        final responseHeaders = _flattenHeaders(response.headers);
        if (!forwardSetCookie) responseHeaders.remove('set-cookie');
        final body = _decodeBody(bytes, responseHeaders['content-type']);
        return TramaResponse(
          response.statusCode,
          body: body,
          headers: responseHeaders,
        );
      } finally {
        completed = true;
      }
    }

    final limit = timeout;
    return limit == null ? perform() : perform().timeout(limit);
  }

  /// Releases the underlying [HttpClient] if this service created it.
  void close({bool force = false}) {
    if (_ownsClient) _client.close(force: force);
  }

  Uri _resolveUri(String path, Map<String, String> query) {
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    final relativePath = path.startsWith('/') ? path : '/$path';
    final mergedQuery = <String, String>{
      ...base.queryParameters,
      ...query,
    };
    return base.replace(
      path: '$basePath$relativePath',
      queryParameters: mergedQuery.isEmpty ? null : mergedQuery,
    );
  }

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

  static Object? _decodeBody(Uint8List bytes, String? contentType) {
    if (bytes.isEmpty) return null;
    final text = utf8.decode(bytes, allowMalformed: true);
    final isJson =
        contentType == null ||
        contentType.toLowerCase().contains('json') ||
        contentType.toLowerCase().contains('+json');
    if (isJson) {
      try {
        return jsonDecode(text);
      } on FormatException {
        return text;
      }
    }
    return text;
  }
}
