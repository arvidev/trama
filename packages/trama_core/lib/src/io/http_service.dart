import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../application/ports/service.dart';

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
/// Call [close] when the service is no longer needed if you did not pass an
/// external [HttpClient].
final class HttpTramaService implements TramaService {
  /// Creates a service rooted at [base].
  ///
  /// [headers] are added to every request; `request.headers` override them.
  /// [timeout] applies to sending the request and reading the response body.
  HttpTramaService(
    this.base, {
    HttpClient? client,
    Map<String, String> headers = const {},
    this.timeout,
  }) : _client = client ?? HttpClient(),
       _ownsClient = client == null,
       headers = Map.unmodifiable(headers);

  /// Base URL of the upstream API.
  final Uri base;

  /// Default headers attached to every request.
  final Map<String, String> headers;

  /// Optional per-request timeout.
  final Duration? timeout;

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
        request.headers.forEach(httpRequest.headers.set);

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
        final bytes = await _readBytes(response);
        completed = true;

        final responseHeaders = _flattenHeaders(response.headers);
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

  static Future<Uint8List> _readBytes(HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
    }
    return builder.takeBytes();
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
