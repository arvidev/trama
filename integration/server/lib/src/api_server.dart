import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'backend.dart';

/// The JSON API of Tramarket over `dart:io`, behind the gateway:
///
/// - `/api/...`: the routes of [MarketBackend];
/// - `POST /__test/reset`: puts sessions, carts and orders back as they
///   started (the gateway calls it for the tests);
/// - `GET /healthz`: `{"ok": true}`.
final class MarketApiServer {
  /// A server of [backend].
  MarketApiServer({MarketBackend? backend, this.quiet = false})
    : backend = backend ?? MarketBackend();

  /// The rules of the API.
  final MarketBackend backend;

  /// Whether to skip the access log on stdout.
  final bool quiet;

  HttpServer? _server;

  /// Listens on [port] of every interface and returns the port.
  Future<int> listen({int port = 8080, InternetAddress? address}) async {
    final server = _server = await HttpServer.bind(
      address ?? InternetAddress.anyIPv4,
      port,
    );
    server.listen((request) => unawaited(_serve(request)));
    return server.port;
  }

  /// Stops listening.
  Future<void> close() async => _server?.close(force: true);

  Future<void> _serve(HttpRequest request) async {
    final path = request.uri.path;
    try {
      final text = await utf8.decodeStream(request);
      if (path == '/healthz') {
        await _send(request, 200, {'ok': true});
        return;
      }
      if (path == '/__test/reset' && request.method == 'POST') {
        backend.reset();
        await _send(request, 200, {'ok': true});
        return;
      }
      if (!path.startsWith('/api/')) {
        await _send(request, 404, {'message': 'not found'});
        return;
      }
      Object? body;
      if (text.isNotEmpty) {
        try {
          body = jsonDecode(text);
        } on FormatException {
          await _send(request, 400, {'message': 'invalid JSON'});
          return;
        }
      }
      final headers = <String, String>{};
      request.headers.forEach(
        (name, values) => headers[name] = values.join(','),
      );
      final answer = backend.handle(
        ApiRequest(
          request.method,
          path.substring('/api'.length),
          query: request.uri.queryParameters,
          headers: headers,
          body: body,
        ),
      );
      await _send(request, answer.status, answer.body);
    } on Object catch (error) {
      stderr.writeln('error serving $path: ${error.runtimeType}');
      try {
        await _send(request, 500, {'message': 'internal error'});
      } on Object {
        // The connection is gone.
      }
    }
  }

  Future<void> _send(HttpRequest request, int status, Object? body) async {
    if (!quiet) stdout.writeln('${request.method} ${request.uri.path} $status');
    final response = request.response..statusCode = status;
    if (body != null && status != 204 && status != 304) {
      response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
    }
    await response.close();
  }
}

/// Answers whether a server on [port] of this machine answers `200` on
/// [path]: the images have no shell or curl for the health check of
/// Docker.
Future<bool> healthy(int port, {String path = '/healthz'}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 1);
  try {
    final request = await client.get('127.0.0.1', port, path);
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode == 200;
  } on Object {
    return false;
  } finally {
    client.close(force: true);
  }
}
