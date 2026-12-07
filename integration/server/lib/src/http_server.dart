import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'backend.dart';
import 'negotiation.dart';
import 'screen_store.dart';

/// What the tests can change on a running server, through `/__control`.
final class Faults {
  /// Delay before every answer of `/api` and `/trama`.
  Duration latency = Duration.zero;

  /// When set, every `/api` request whose path starts with [apiPath]
  /// answers this status.
  int? apiStatus;

  /// The path prefix [apiStatus] applies to; empty is every path.
  String apiPath = '';

  /// When set, every `/trama` request answers this status.
  int? tramaStatus;

  /// When true, `/api` and `/trama` close the connection without an
  /// answer, as a device without network sees it.
  bool offline = false;

  /// The JSON of the current values.
  Map<String, Object?> toJson() => {
    'latencyMs': latency.inMilliseconds,
    'apiStatus': apiStatus,
    'apiPath': apiPath,
    'tramaStatus': tramaStatus,
    'offline': offline,
  };
}

/// One request the server received, for the tests to inspect.
typedef LogEntry = ({
  String method,
  String path,
  int status,
  String? ifNoneMatch,
  String? capabilities,
});

/// The HTTP server of Tramarket:
///
/// - `GET /trama/<path>`: the exported screens, with `ETag` and `304`; a
///   manifest asked with `x-trama-capabilities` keeps, for each screen,
///   the candidate that app opens ([Negotiator]);
/// - `/api/...`: the JSON API of [MarketBackend];
/// - `/__control`: `GET` the state, `POST` changes it (`latencyMs`,
///   `apiStatus`, `apiPath`, `tramaStatus`, `offline`, `release`,
///   `corrupt`), `POST /__control/reset` puts everything back,
///   `GET /__control/log` lists the requests since the last reset and
///   `GET /__control/health` answers `ok`.
final class MarketServer {
  /// A server over the exported screens read by [loadScreens].
  MarketServer({
    required this.loadScreens,
    MarketBackend? backend,
    this.negotiator,
    this.quiet = false,
  }) : backend = backend ?? MarketBackend(),
       screens = ScreenStore(loadScreens());

  /// Reads the exported screens again (on reset).
  final Map<String, List<int>> Function() loadScreens;

  /// The JSON API.
  final MarketBackend backend;

  /// Chooses the candidates of each app that sends its capabilities hash;
  /// without it every app gets the whole manifest.
  final Negotiator? negotiator;

  /// Whether to skip the access log on stdout.
  final bool quiet;

  /// The published screens.
  ScreenStore screens;

  /// What the tests injected.
  Faults faults = Faults();

  /// The requests since the last reset.
  final List<LogEntry> log = [];

  HttpServer? _server;

  /// Listens on [port] of every interface.
  Future<int> listen({int port = 8790, InternetAddress? address}) async {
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
      if (path.startsWith('/__control')) {
        await _control(request);
        return;
      }
      if (!path.startsWith('/trama/') && !path.startsWith('/api/')) {
        await _send(request, 404, {'message': 'not found'});
        return;
      }
      if (faults.latency > Duration.zero) {
        await Future<void>.delayed(faults.latency);
      }
      if (faults.offline) {
        _record(request, 0);
        final socket = await request.response.detachSocket(
          writeHeaders: false,
        );
        socket.destroy();
        return;
      }
      if (path.startsWith('/trama/')) {
        await _trama(request, path.substring('/trama/'.length));
      } else {
        await _api(request, path.substring('/api'.length));
      }
    } on Object catch (error) {
      stderr.writeln('error serving $path: $error');
      try {
        await _send(request, 500, {'message': '$error'});
      } on Object {
        // The connection is gone.
      }
    }
  }

  Future<void> _trama(HttpRequest request, String path) async {
    final status = faults.tramaStatus;
    if (status != null) {
      await _send(request, status, {'message': 'injected $status'});
      return;
    }
    var bytes = screens.read(path);
    final negotiator = this.negotiator;
    if (bytes != null && negotiator != null && path.endsWith('manifest.json')) {
      bytes = negotiator.manifestFor(
        bytes,
        request.headers.value('x-trama-capabilities'),
      );
    }
    if (bytes == null) {
      await _send(request, 404, {'message': 'no file $path'});
      return;
    }
    final etag = ScreenStore.etagOf(bytes);
    final response = request.response
      ..headers.set(HttpHeaders.etagHeader, etag)
      ..headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    if (request.headers.value(HttpHeaders.ifNoneMatchHeader) == etag) {
      _record(request, 304);
      response.statusCode = 304;
      await response.close();
      return;
    }
    _record(request, 200);
    response
      ..statusCode = 200
      ..headers.contentType = ContentType.json
      ..add(bytes);
    await response.close();
  }

  Future<void> _api(HttpRequest request, String path) async {
    final text = await utf8.decodeStream(request);
    final injected = faults.apiStatus;
    if (injected != null && path.startsWith(faults.apiPath)) {
      await _send(request, injected, {'message': 'Injected error $injected'});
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
    request.headers.forEach((name, values) => headers[name] = values.join(','));
    final answer = backend.handle(
      ApiRequest(
        request.method,
        path,
        query: request.uri.queryParameters,
        headers: headers,
        body: body,
      ),
    );
    await _send(request, answer.status, answer.body);
  }

  Future<void> _control(HttpRequest request) async {
    final path = request.uri.path;
    final text = await utf8.decodeStream(request);
    switch ((request.method, path)) {
      case ('GET', '/__control/health'):
        await _send(request, 200, {'ok': true});
      case ('GET', '/__control/log'):
        await _send(request, 200, [
          for (final e in log)
            {
              'method': e.method,
              'path': e.path,
              'status': e.status,
              'ifNoneMatch': e.ifNoneMatch,
              'capabilities': e.capabilities,
            },
        ]);
      case ('POST', '/__control/reset'):
        faults = Faults();
        screens = ScreenStore(loadScreens());
        backend.reset();
        log.clear();
        await _send(request, 200, _state());
      case ('POST', '/__control'):
        _apply(text.isEmpty ? const {} : jsonDecode(text));
        await _send(request, 200, _state());
      case ('GET', '/__control'):
        await _send(request, 200, _state());
      default:
        await _send(request, 404, {'message': 'no control $path'});
    }
  }

  void _apply(Object? changes) {
    if (changes is! Map) return;
    for (final MapEntry(:key, :value) in changes.entries) {
      switch (key) {
        case 'latencyMs':
          faults.latency = Duration(
            milliseconds: (value as num?)?.toInt() ?? 0,
          );
        case 'apiStatus':
          faults.apiStatus = (value as num?)?.toInt();
        case 'apiPath':
          faults.apiPath = '${value ?? ''}';
        case 'tramaStatus':
          faults.tramaStatus = (value as num?)?.toInt();
        case 'offline':
          faults.offline = value == true;
        case 'release':
          screens.release = (value as num?)?.toInt() ?? 1;
        case 'corrupt':
          screens.corrupt
            ..clear()
            ..addAll([
              for (final id in value is List ? value : const <Object?>[]) '$id',
            ]);
      }
    }
  }

  Map<String, Object?> _state() => {
    ...faults.toJson(),
    'release': screens.release,
    'corrupt': screens.corrupt.toList(),
    'screens': screens.paths.length,
  };

  void _record(HttpRequest request, int status) {
    if (!quiet) stdout.writeln('${request.method} ${request.uri} $status');
    log.add((
      method: request.method,
      path: request.uri.path,
      status: status,
      ifNoneMatch: request.headers.value(HttpHeaders.ifNoneMatchHeader),
      capabilities: request.headers.value('x-trama-capabilities'),
    ));
  }

  Future<void> _send(HttpRequest request, int status, Object? body) async {
    if (!request.uri.path.startsWith('/__control')) _record(request, status);
    final response = request.response..statusCode = status;
    if (body != null && status != 204 && status != 304) {
      response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
    }
    await response.close();
  }
}

/// Every file under [root], keyed by its path relative to [root] with `/`.
Map<String, List<int>> readTree(Directory root) {
  if (!root.existsSync()) return {};
  final prefix = root.absolute.path.length + 1;
  return {
    for (final file
        in root.absolute.listSync(recursive: true).whereType<File>())
      if (!file.path.endsWith('.DS_Store'))
        file.path.substring(prefix).replaceAll(r'\', '/'): file
            .readAsBytesSync(),
  };
}
