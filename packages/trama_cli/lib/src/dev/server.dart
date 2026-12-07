import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:trama_core/trama.dart' show Manifest, ManifestEntry;

/// An export of a screens package that failed: what the `error` event of
/// [DevServer] carries.
final class DevFailure {
  /// The failure of the export of [package] with [exitCode].
  const DevFailure({
    required this.package,
    required this.exitCode,
    required this.message,
    this.namespace,
    this.problems = const [],
  });

  /// The screens package whose export failed.
  final String package;

  /// Its namespace, or `null` when it was never exported.
  final String? namespace;

  /// The exit code of the export (2 invalid screen, 70 the screens did not
  /// compile...).
  final int exitCode;

  /// One line that says what failed.
  final String message;

  /// The problems of the `--report` of the export: `severity`, `code`,
  /// `message`, `source` and, when known, `screen` and `path`.
  final List<Map<String, Object?>> problems;

  /// The data of the `error` event.
  Map<String, Object?> toJson() => {
    'package': package,
    'namespace': namespace,
    'exitCode': exitCode,
    'message': message,
    'problems': problems,
  };
}

/// What changed in a namespace after an export: the screens whose newest
/// candidate is another file, or that are new, and the ones that are gone.
final class DevChange {
  /// The change of [namespace].
  const DevChange(
    this.namespace, {
    this.screens = const [],
    this.removed = const [],
  });

  /// The namespace, as `shop`.
  final String namespace;

  /// The ids of the new or changed screens, as `shop/home`.
  final List<String> screens;

  /// The ids of the screens the manifest no longer lists.
  final List<String> removed;

  /// The data of the `change` event.
  Map<String, Object?> toJson() => {
    'namespace': namespace,
    'screens': screens,
    'removed': removed,
  };
}

/// The local server of `trama dev`: serves the exported folder (`<root>/
/// <namespace>/manifest.json` and its files, the same paths as in
/// production) and tells the app what changed with Server-Sent Events at
/// `/events`.
///
/// It serves a copy in memory, refreshed by [refresh] after an export that
/// succeeded, so a failed export never reaches the app: the last good
/// version stays. Files keep being served after a newer export drops them,
/// for an app that still holds the older manifest.
///
/// The events, each with a JSON `data`:
///
/// | Event | When | Data |
/// |---|---|---|
/// | `ready` | on connect | `{"namespaces": [...], "errors": [<error>...]}` |
/// | `change` | an export changed screens | `{"namespace", "screens": [ids], "removed": [ids]}` |
/// | `error` | an export failed | `{"package", "namespace", "exitCode", "message", "problems": [...]}` |
/// | `fixed` | the next export of that package succeeded | `{"package", "namespace"}` |
final class DevServer {
  DevServer._(this.root, this._servers, this._heartbeat)
    : port = _servers.first.port;

  /// Serves [root] on [port] (0 picks a free one): on the loopback
  /// addresses, or on every IPv4 address with [lan] (for a phone on the
  /// same network). Throws [SocketException] when the port is taken.
  static Future<DevServer> start(
    String root, {
    int port = 7357,
    bool lan = false,
    Duration heartbeat = const Duration(seconds: 15),
  }) async {
    final servers = <HttpServer>[];
    if (lan) {
      servers.add(await HttpServer.bind(InternetAddress.anyIPv4, port));
    } else {
      final first = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
      servers.add(first);
      try {
        servers.add(
          await HttpServer.bind(InternetAddress.loopbackIPv6, first.port),
        );
      } on SocketException {
        // No IPv6 loopback: localhost resolves to 127.0.0.1.
      }
    }
    final server = DevServer._(
      p.normalize(p.absolute(root)),
      servers,
      heartbeat,
    )..refresh(notify: false);
    for (final http in servers) {
      http.listen(server._handle);
    }
    return server;
  }

  /// The folder with one folder per namespace.
  final String root;

  final List<HttpServer> _servers;
  final Duration _heartbeat;
  final Map<String, List<int>> _files = {};
  final Map<String, Manifest> _manifests = {};
  final Map<String, DevFailure> _failures = {};
  final Set<_Client> _clients = {};
  bool _closed = false;

  /// The port it listens on.
  final int port;

  /// The namespaces served now.
  List<String> get namespaces => [..._manifests.keys]..sort();

  /// The namespace whose manifest says it comes from [package], or `null`.
  String? namespaceOf(String package) {
    for (final MapEntry(:key, :value) in _manifests.entries) {
      if (value.package == package) return key;
    }
    return null;
  }

  /// The bytes served at [path] (as `shop/manifest.json`), or `null`.
  List<int>? file(String path) => _files[path];

  /// Reads [root] again after an export of [package] that succeeded: new
  /// files and every manifest. Sends `fixed` when [package] had failed and
  /// one `change` per namespace whose screens changed, unless [notify] is
  /// false. Returns the changes.
  List<DevChange> refresh({String? package, bool notify = true}) {
    final changes = <DevChange>[];
    final folder = Directory(root);
    final found = <String, Manifest>{};
    if (folder.existsSync()) {
      for (final entity in folder.listSync()..sort(_byPath)) {
        if (entity is! Directory) continue;
        final namespace = p.basename(entity.path);
        final manifestFile = File(p.join(entity.path, 'manifest.json'));
        if (!manifestFile.existsSync()) continue;
        final bytes = manifestFile.readAsBytesSync();
        final Manifest manifest;
        try {
          manifest = Manifest.parse(utf8.decode(bytes));
        } on Object {
          // Another package is writing it right now: keep the last one.
          if (_manifests[namespace] case final last?) found[namespace] = last;
          continue;
        }
        if (manifest.namespace != namespace) continue;
        // The export writes the manifest last, so the files it lists are
        // complete. They are named after their hash: one already read is
        // the same.
        for (final screen in manifest.screens) {
          for (final candidate in screen.candidates) {
            final parts = candidate.file.split('/');
            if (parts.any((part) => part.isEmpty || part == '..')) continue;
            final path = '$namespace/${candidate.file}';
            final file = File(
              p.joinAll([entity.path, ...parts]),
            );
            if (!_files.containsKey(path) && file.existsSync()) {
              _files[path] = file.readAsBytesSync();
            }
          }
        }
        _files['$namespace/manifest.json'] = bytes;
        found[namespace] = manifest;
      }
    }
    for (final MapEntry(key: namespace, value: manifest) in found.entries) {
      final change = _compare(namespace, _manifests[namespace], manifest);
      if (change != null) changes.add(change);
    }
    _manifests
      ..clear()
      ..addAll(found);
    if (package != null) {
      final failure = _failures.remove(package);
      if (failure != null && notify) {
        _send('fixed', {
          'package': package,
          'namespace': failure.namespace ?? namespaceOf(package),
        });
      }
    }
    if (notify) {
      for (final change in changes) {
        _send('change', change.toJson());
      }
    }
    return changes;
  }

  /// Keeps [failure] (until the next [refresh] of its package) and sends
  /// it as an `error` event. What is served does not change.
  void fail(DevFailure failure) {
    _failures[failure.package] = failure;
    _send('error', failure.toJson());
  }

  /// Closes the event streams and stops listening.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final client in [..._clients]) {
      await client.close();
    }
    for (final server in _servers) {
      await server.close(force: true);
    }
  }

  static int _byPath(FileSystemEntity a, FileSystemEntity b) =>
      a.path.compareTo(b.path);

  static DevChange? _compare(
    String namespace,
    Manifest? before,
    Manifest after,
  ) {
    String files(ManifestEntry screen) =>
        [for (final candidate in screen.candidates) candidate.file].join(',');
    final old = {
      for (final screen in before?.screens ?? const <ManifestEntry>[])
        screen.id: files(screen),
    };
    final changed = [
      for (final screen in after.screens)
        if (old[screen.id] != files(screen)) screen.id,
    ];
    final ids = {for (final screen in after.screens) screen.id};
    final removed = [
      for (final id in old.keys)
        if (!ids.contains(id)) id,
    ];
    if (before != null && changed.isEmpty && removed.isEmpty) return null;
    if (before == null && changed.isEmpty) return null;
    return DevChange(namespace, screens: changed, removed: removed);
  }

  void _send(String event, Map<String, Object?> data) {
    final text = _event(event, data);
    for (final client in [..._clients]) {
      client.send(text);
    }
  }

  static String _event(String event, Map<String, Object?> data) =>
      'event: $event\ndata: ${jsonEncode(data)}\n\n';

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Cache-Control', 'no-store');
    try {
      if (request.method == 'OPTIONS') {
        response
          ..statusCode = HttpStatus.noContent
          ..headers.set('Access-Control-Allow-Methods', 'GET, OPTIONS')
          ..headers.set('Access-Control-Allow-Headers', '*');
        await response.close();
        return;
      }
      if (request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.methodNotAllowed;
        await response.close();
        return;
      }
      final path = request.uri.path;
      if (path == '/events') {
        await _events(request);
        return;
      }
      final bytes = _files[path.startsWith('/') ? path.substring(1) : path];
      if (bytes == null) {
        response
          ..statusCode = HttpStatus.notFound
          ..headers.contentType = ContentType.text
          ..write(
            path == '/'
                ? 'trama dev: serving ${namespaces.join(', ')}; '
                      'events at /events'
                : 'not found: $path',
          );
        await response.close();
        return;
      }
      response.headers.contentType = ContentType.json;
      response.contentLength = bytes.length;
      if (request.method == 'GET') response.add(bytes);
      await response.close();
    } on Object {
      // The client went away; nothing to answer.
    }
  }

  Future<void> _events(HttpRequest request) async {
    final response = request.response;
    response
      ..bufferOutput = false
      ..headers.contentType = ContentType(
        'text',
        'event-stream',
        charset: 'utf-8',
      )
      ..headers.set('Cache-Control', 'no-cache');
    final client = _Client(response);
    _clients.add(client);
    client.send(
      'retry: 1000\n'
      '${_event('ready', {
        'namespaces': namespaces,
        'errors': [for (final failure in _failures.values) failure.toJson()],
      })}',
    );
    final timer = Timer.periodic(_heartbeat, (_) => client.send(': ping\n\n'));
    try {
      await client.done;
    } finally {
      timer.cancel();
      _clients.remove(client);
    }
  }
}

/// One open `/events` stream.
final class _Client {
  _Client(this.response) {
    unawaited(
      response.done.then((_) => _end(), onError: (Object _) => _end()),
    );
  }

  final HttpResponse response;
  final Completer<void> _done = Completer();
  Future<void> _writing = Future.value();

  Future<void> get done => _done.future;

  void send(String text) {
    if (_done.isCompleted) return;
    _writing = _writing.then((_) async {
      if (_done.isCompleted) return;
      try {
        response.write(text);
        await response.flush();
      } on Object {
        _end();
      }
    });
  }

  Future<void> close() async {
    if (_done.isCompleted) return;
    await _writing;
    _end();
    try {
      await response.close();
    } on Object {
      // Already closed by the client.
    }
  }

  void _end() {
    if (!_done.isCompleted) _done.complete();
  }
}
