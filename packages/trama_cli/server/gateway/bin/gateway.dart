// The gateway of the local server of trama, the only port the app knows:
//
// - `/trama/...` and `/publish/...` go to trama_server (TRAMA_UPSTREAM);
// - the `x-test-*` headers of a request inject a fault into it, as a
//   network, a load balancer or a server in trouble would; without them
//   the gateway only forwards;
// - `GET /__test/log` lists the `/trama` requests since the last
//   `POST /__test/reset`;
// - `GET /healthz` answers `{"ok": true}`.
//
// | Header                         | Effect                                     |
// |--------------------------------|--------------------------------------------|
// | `x-test-latency-ms: 1500`      | waits before answering                     |
// | `x-test-status: 503`           | answers this status without asking         |
// | `x-test-offline: 1`            | closes the connection without an answer    |
// | `x-test-corrupt: 1`            | appends a byte to a screen file            |
// | `x-test-path: /trama/foo/`     | applies the others only under this path    |
//
// `--health` asks a running gateway instead and exits with 0 when it
// answers. For tests on this machine, never for production.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final port = int.parse(env['PORT'] ?? '8080');
  if (args.contains('--health')) exit(await _healthy(port) ? 0 : 1);
  final gateway = Gateway(
    Uri.parse(env['TRAMA_UPSTREAM'] ?? 'http://trama:8080'),
  );
  await gateway.listen(port);
  stdout.writeln('gateway: listening on :$port (trama ${gateway.trama})');
  ProcessSignal.sigterm.watch().listen((_) async {
    await gateway.close();
    exit(0);
  });
}

Future<bool> _healthy(int port) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final request = await client.get('127.0.0.1', port, '/healthz');
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode == 200;
  } on Object {
    return false;
  } finally {
    client.close(force: true);
  }
}

/// The faults the `x-test-*` headers of one request ask for.
final class TestFaults {
  TestFaults._(
    this.latency,
    this.status,
    this.offline,
    this.corrupt,
    this.path,
  );

  factory TestFaults.of(HttpHeaders headers) {
    final latency = int.tryParse(headers.value('x-test-latency-ms') ?? '');
    return TestFaults._(
      Duration(milliseconds: latency ?? 0),
      int.tryParse(headers.value('x-test-status') ?? ''),
      headers.value('x-test-offline') == '1',
      headers.value('x-test-corrupt') == '1',
      headers.value('x-test-path') ?? '',
    );
  }

  final Duration latency;
  final int? status;
  final bool offline;
  final bool corrupt;
  final String path;

  bool get any =>
      latency > Duration.zero || status != null || offline || corrupt;
}

/// The front door of the local server.
final class Gateway {
  Gateway(this.trama) : _client = HttpClient()..autoUncompress = false;

  /// trama_server.
  final Uri trama;

  /// The `/trama` requests since the last reset.
  final List<Map<String, Object?>> log = [];

  final HttpClient _client;
  HttpServer? _server;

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

  Future<int> listen(int port) async {
    final server = _server = await HttpServer.bind(
      InternetAddress.anyIPv4,
      port,
    );
    server
      ..defaultResponseHeaders.clear()
      ..autoCompress = false
      ..listen((request) => unawaited(_serve(request)));
    return server.port;
  }

  Future<void> close() async {
    await _server?.close(force: true);
    _client.close(force: true);
  }

  Future<void> _serve(HttpRequest request) async {
    final path = request.uri.path;
    try {
      switch ((request.method, path)) {
        case ('GET', '/healthz'):
          // Not logged: Docker asks every two seconds.
          request.response
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'ok': true}));
          return await request.response.close();
        case ('GET', '/__test/log'):
          return await _json(request, 200, log);
        case ('POST', '/__test/reset'):
          log.clear();
          return await _json(request, 200, {'ok': true});
      }
      if (!path.startsWith('/trama/') && !path.startsWith('/publish/')) {
        return await _json(request, 404, {'message': 'not found'});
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
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
        return;
      }
      if (applies && faults.status != null) {
        return await _json(request, faults.status!, {
          'message': 'Injected ${faults.status}',
        });
      }
      final answer = await _forward(request, body);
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
    List<int> body,
  ) async {
    final target = trama.replace(
      path: request.uri.path,
      query: request.uri.hasQuery ? request.uri.query : null,
    );
    final outgoing = await _client.openUrl(request.method, target);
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
    stdout.writeln('${request.method} ${request.uri} $status');
    if (!request.uri.path.startsWith('/trama/')) return;
    log.add({
      'method': request.method,
      'path': request.uri.path,
      'status': status,
      'ifNoneMatch': request.headers.value(HttpHeaders.ifNoneMatchHeader),
      'capabilities': request.headers.value('x-trama-capabilities'),
    });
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
