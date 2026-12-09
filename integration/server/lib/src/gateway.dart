import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The headers a request may carry to make the gateway misbehave, as a
/// network, a load balancer or a server in trouble would. They only change
/// the request that carries them, and never reach the services.
///
/// | Header | Effect |
/// |---|---|
/// | `x-test-latency-ms: 1500` | waits before answering |
/// | `x-test-status: 503` | answers this status without asking the service |
/// | `x-test-offline: 1` | closes the connection without an answer |
/// | `x-test-corrupt: 1` | appends a byte to a screen file (its SHA-256 no longer matches) |
/// | `x-test-path: /trama/market/files/login.` | applies the others only to paths that start with it |
final class TestFaults {
  /// No faults.
  const TestFaults({
    this.latency = Duration.zero,
    this.status,
    this.offline = false,
    this.corrupt = false,
    this.path = '',
  });

  /// Reads the `x-test-*` headers of [headers].
  factory TestFaults.of(HttpHeaders headers) {
    final latency = int.tryParse(headers.value(latencyHeader) ?? '') ?? 0;
    final status = int.tryParse(headers.value(statusHeader) ?? '');
    return TestFaults(
      latency: Duration(milliseconds: latency.clamp(0, 60000)),
      status: status != null && status >= 100 && status <= 599 ? status : null,
      offline: _flag(headers.value(offlineHeader)),
      corrupt: _flag(headers.value(corruptHeader)),
      path: headers.value(pathHeader) ?? '',
    );
  }

  /// `x-test-latency-ms`.
  static const latencyHeader = 'x-test-latency-ms';

  /// `x-test-status`.
  static const statusHeader = 'x-test-status';

  /// `x-test-offline`.
  static const offlineHeader = 'x-test-offline';

  /// `x-test-corrupt`.
  static const corruptHeader = 'x-test-corrupt';

  /// `x-test-path`.
  static const pathHeader = 'x-test-path';

  /// The delay before answering.
  final Duration latency;

  /// The status to answer instead of asking the service.
  final int? status;

  /// Whether to close the connection without an answer.
  final bool offline;

  /// Whether to alter the bytes of the screen files.
  final bool corrupt;

  /// The path prefix the faults apply to; empty is every path.
  final String path;

  /// Whether any fault is set.
  bool get any =>
      latency > Duration.zero || status != null || offline || corrupt;

  /// The headers that ask for these faults.
  Map<String, String> toHeaders() => {
    if (latency > Duration.zero) latencyHeader: '${latency.inMilliseconds}',
    if (status case final int status) statusHeader: '$status',
    if (offline) offlineHeader: '1',
    if (corrupt) corruptHeader: '1',
    if (any && path.isNotEmpty) pathHeader: path,
  };

  static bool _flag(String? value) =>
      value != null && const {'1', 'true', 'yes'}.contains(value.toLowerCase());
}

/// One request the gateway answered, for the tests to inspect.
typedef GatewayLogEntry = ({
  String method,
  String path,
  int status,
  String? ifNoneMatch,
  String? capabilities,
});

/// The front door of the Tramarket back end, the only port the app knows:
///
/// - `/trama/...` and `/publish/...` go to [trama] (trama_server: the
///   screens, behind the token, and the publish API);
/// - `/api/...` goes to [market] (the JSON API);
/// - the `x-test-*` headers of a request inject a fault into it
///   ([TestFaults]); without them the gateway only forwards;
/// - `GET /__test/log` lists the `/trama` and `/api` requests since the
///   last `POST /__test/reset`, which also resets the data of the API;
/// - `GET /healthz` answers `{"ok": true}`.
final class Gateway {
  /// A gateway in front of [trama] and [market].
  Gateway({
    required this.trama,
    required this.market,
    this.quiet = false,
    HttpClient? client,
  }) : _client = client ?? (HttpClient()..autoUncompress = false);

  /// trama_server.
  final Uri trama;

  /// The JSON API.
  final Uri market;

  /// Whether to skip the access log on stdout.
  final bool quiet;

  /// The requests since the last reset.
  final List<GatewayLogEntry> log = [];

  final HttpClient _client;
  HttpServer? _server;

  /// Headers that belong to one connection and are never forwarded.
  static const _hopByHop = {
    'connection',
    'keep-alive',
    'proxy-authenticate',
    'proxy-authorization',
    'te',
    'trailer',
    'transfer-encoding',
    'upgrade',
    'host',
    'content-length',
  };

  /// Listens on [port] of every interface and returns the port.
  Future<int> listen({int port = 8790, InternetAddress? address}) async {
    final server = _server = await HttpServer.bind(
      address ?? InternetAddress.anyIPv4,
      port,
    );
    // The default headers of dart:io are lists every response shares: a
    // response that adds to one of them adds to all the next ones. The
    // gateway sends the headers of the service instead, and its own.
    server
      ..defaultResponseHeaders.clear()
      ..autoCompress = false
      ..listen((request) => unawaited(_serve(request)));
    return server.port;
  }

  /// Stops listening.
  Future<void> close() async {
    await _server?.close(force: true);
    _client.close(force: true);
  }

  Future<void> _serve(HttpRequest request) async {
    final path = request.uri.path;
    try {
      switch ((request.method, path)) {
        case ('GET', '/healthz'):
          await _json(request, 200, {'ok': true});
          return;
        case ('GET', '/__test/log'):
          await _json(request, 200, [
            for (final e in log)
              {
                'method': e.method,
                'path': e.path,
                'status': e.status,
                'ifNoneMatch': e.ifNoneMatch,
                'capabilities': e.capabilities,
              },
          ]);
          return;
        case ('POST', '/__test/reset'):
          log.clear();
          final answer = await _forward(
            request,
            market,
            method: 'POST',
            path: '/__test/reset',
            body: const [],
          );
          await _json(request, answer.status, {'ok': answer.status == 200});
          return;
      }
      final Uri upstream;
      if (path.startsWith('/trama/') || path.startsWith('/publish/')) {
        upstream = trama;
      } else if (path.startsWith('/api/')) {
        upstream = market;
      } else {
        await _json(request, 404, {'message': 'not found'});
        return;
      }
      final faults = TestFaults.of(request.headers);
      final applies = faults.any && path.startsWith(faults.path);
      final body = <int>[];
      await request.forEach(body.addAll);
      if (applies && faults.latency > Duration.zero) {
        await Future<void>.delayed(faults.latency);
      }
      if (applies && faults.offline) {
        _record(request, 0);
        final socket = await request.response.detachSocket(
          writeHeaders: false,
        );
        socket.destroy();
        return;
      }
      if (applies && faults.status != null) {
        await _json(request, faults.status!, {
          'message': 'Injected ${faults.status}',
        });
        return;
      }
      final answer = await _forward(request, upstream, body: body);
      var bytes = answer.body;
      if (applies &&
          faults.corrupt &&
          answer.status == 200 &&
          path.startsWith('/trama/') &&
          path.contains('/files/')) {
        bytes = [...bytes, ...utf8.encode('\n')];
      }
      final response = request.response..statusCode = answer.status;
      answer.headers.forEach((name, values) {
        if (!_hopByHop.contains(name)) response.headers.set(name, values);
      });
      _record(request, answer.status);
      if (bytes.isNotEmpty) {
        response
          ..contentLength = bytes.length
          ..add(bytes);
      }
      await response.close();
    } on Object catch (error) {
      stderr.writeln('gateway: $path: ${error.runtimeType}');
      try {
        await _json(request, 502, {'message': 'bad gateway'});
      } on Object {
        // The connection is gone.
      }
    }
  }

  Future<({int status, HttpHeaders headers, List<int> body})> _forward(
    HttpRequest request,
    Uri upstream, {
    String? method,
    String? path,
    List<int> body = const [],
  }) async {
    final target = upstream.replace(
      path: path ?? request.uri.path,
      query: path == null && request.uri.hasQuery ? request.uri.query : null,
    );
    final outgoing = await _client.openUrl(method ?? request.method, target);
    outgoing.followRedirects = false;
    request.headers.forEach((name, values) {
      if (_hopByHop.contains(name) || name.startsWith('x-test-')) return;
      for (final value in values) {
        outgoing.headers.add(name, value, preserveHeaderCase: true);
      }
    });
    final client = request.connectionInfo?.remoteAddress.address;
    if (client != null) outgoing.headers.add('x-forwarded-for', client);
    if (body.isNotEmpty) {
      outgoing
        ..contentLength = body.length
        ..add(body);
    }
    final response = await outgoing.close();
    final bytes = <int>[];
    await response.forEach(bytes.addAll);
    return (
      status: response.statusCode,
      headers: response.headers,
      body: bytes,
    );
  }

  void _record(HttpRequest request, int status) {
    final path = request.uri.path;
    if (!quiet) stdout.writeln('${request.method} ${request.uri} $status');
    if (!path.startsWith('/trama/') && !path.startsWith('/api/')) return;
    log.add((
      method: request.method,
      path: path,
      status: status,
      ifNoneMatch: request.headers.value(HttpHeaders.ifNoneMatchHeader),
      capabilities: request.headers.value('x-trama-capabilities'),
    ));
  }

  Future<void> _json(HttpRequest request, int status, Object? body) async {
    _record(request, status);
    final response = request.response
      ..statusCode = status
      ..headers.set('x-content-type-options', 'nosniff');
    if (body != null && status != 204 && status != 304) {
      response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
    }
    await response.close();
  }
}
