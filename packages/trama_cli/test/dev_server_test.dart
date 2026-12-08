import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/dev/server.dart';

import 'support.dart';

/// Writes an export of [screens] (id to file name) of namespace `shop` in
/// [root], as `trama export` lays it out.
void _export(String root, Map<String, String> screens) {
  final folder = Directory(p.join(root, 'shop'));
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  final entries = <Object?>[];
  for (final MapEntry(key: id, value: file) in screens.entries) {
    File(p.join(folder.path, 'files', file))
      ..createSync(recursive: true)
      ..writeAsStringSync('{"sdui":1,"id":"$id"}');
    entries.add({
      'id': id,
      'source': 'lib/${id.split('/').last}_screen.dart',
      'candidates': [
        {
          'file': 'files/$file',
          'hash': 'a' * 64,
          'bytes': 20,
          'requires': {
            'actions': <String, Object?>{},
            'components': <String, Object?>{},
            'expr': 1,
            'functions': <String, Object?>{},
            'sdui': 1,
          },
        },
      ],
    });
  }
  File(p.join(folder.path, 'manifest.json')).writeAsStringSync(
    jsonEncode({
      'manifest': 1,
      'namespace': 'shop',
      'package': 'shop_screens',
      'screens': entries,
    }),
  );
}

/// The events of the server at [port], decoded.
final class _Events {
  _Events._(this._client, this.events);

  static Future<_Events> open(int port) async {
    final client = HttpClient();
    final request = await client.getUrl(
      Uri.parse('http://localhost:$port/events'),
    );
    final response = await request.close();
    expect(response.statusCode, 200);
    expect(response.headers.contentType?.mimeType, 'text/event-stream');
    final events = StreamController<(String, Map<String, Object?>)>();
    var name = '';
    response.transform(utf8.decoder).transform(const LineSplitter()).listen((
      line,
    ) {
      if (line.startsWith('event: ')) name = line.substring(7);
      if (line.startsWith('data: ')) {
        events.add((
          name,
          jsonDecode(line.substring(6)) as Map<String, Object?>,
        ));
      }
    }, onError: (Object _) {});
    return _Events._(client, _Queue(events.stream));
  }

  final HttpClient _client;
  final _Queue<(String, Map<String, Object?>)> events;

  Future<(String, Map<String, Object?>)> next() =>
      events.next.timeout(const Duration(seconds: 5));

  void close() => _client.close(force: true);
}

/// A queue over a stream, enough for these tests.
final class _Queue<T> {
  _Queue(Stream<T> stream) {
    stream.listen((value) {
      if (_waiting.isNotEmpty) {
        _waiting.removeAt(0).complete(value);
      } else {
        _ready.add(value);
      }
    });
  }

  final List<T> _ready = [];
  final List<Completer<T>> _waiting = [];

  Future<T> get next {
    if (_ready.isNotEmpty) return Future.value(_ready.removeAt(0));
    final completer = Completer<T>();
    _waiting.add(completer);
    return completer.future;
  }
}

Future<void> _expectEvent(
  _Events events,
  String name,
  Map<String, Object?> data,
) async {
  final (event, payload) = await events.next();
  expect(event, name);
  expect(payload, data);
}

Future<(int, String)> _get(int port, String path) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.parse('http://localhost:$port/$path'),
    );
    final response = await request.close();
    return (response.statusCode, await utf8.decodeStream(response));
  } finally {
    client.close();
  }
}

void main() {
  late String root;
  late DevServer server;

  setUp(() async {
    root = temporary('trama_dev_server').path;
    _export(root, {'shop/home': 'home.111111111111.json'});
    server = await DevServer.start(root, port: 0);
    addTearDown(server.close);
  });

  test('serves the manifest and the files of the folder, with CORS', () async {
    expect(server.port, greaterThan(0));
    expect(server.namespaces, ['shop']);
    expect(server.namespaceOf('shop_screens'), 'shop');
    final (status, manifest) = await _get(server.port, 'shop/manifest.json');
    expect(status, 200);
    expect(jsonDecode(manifest), containsPair('namespace', 'shop'));
    final (fileStatus, file) = await _get(
      server.port,
      'shop/files/home.111111111111.json',
    );
    expect(fileStatus, 200);
    expect(file, '{"sdui":1,"id":"shop/home"}');
    expect((await _get(server.port, 'shop/files/nope.json')).$1, 404);
    expect((await _get(server.port, '../secret')).$1, 404);

    final client = HttpClient();
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:${server.port}/shop/manifest.json'),
    );
    final response = await request.close();
    await response.drain<void>();
    expect(response.headers.value('access-control-allow-origin'), '*');
    expect(response.headers.value('cache-control'), 'no-store');
    client.close();
  });

  test('ready on connect, change after an export, the old file still '
      'served', () async {
    final events = await _Events.open(server.port);
    addTearDown(events.close);
    await _expectEvent(events, 'ready', {
      'namespaces': ['shop'],
      'errors': <Object?>[],
    });

    _export(root, {
      'shop/home': 'home.222222222222.json',
      'shop/cart': 'cart.333333333333.json',
    });
    final changes = server.refresh(package: 'shop_screens');
    expect(changes.single.screens, ['shop/cart', 'shop/home']);
    await _expectEvent(events, 'change', {
      'namespace': 'shop',
      'screens': ['shop/cart', 'shop/home'],
      'removed': <Object?>[],
    });
    expect(
      (await _get(server.port, 'shop/files/home.222222222222.json')).$1,
      200,
    );
    // An app that still holds the older manifest can read its file.
    expect(
      (await _get(server.port, 'shop/files/home.111111111111.json')).$1,
      200,
    );

    _export(root, {'shop/home': 'home.222222222222.json'});
    server.refresh(package: 'shop_screens');
    await _expectEvent(events, 'change', {
      'namespace': 'shop',
      'screens': <Object?>[],
      'removed': ['shop/cart'],
    });
    // Nothing changed: no event.
    expect(server.refresh(package: 'shop_screens'), isEmpty);
  });

  test(
    'a failed export serves nothing new and sends error, then fixed',
    () async {
      final events = await _Events.open(server.port);
      addTearDown(events.close);
      await events.next();

      // The export failed: whatever is on disk is not read.
      server.fail(
        const DevFailure(
          package: 'shop_screens',
          namespace: 'shop',
          exitCode: 2,
          message: 'trama: 1 problem; nothing was written',
          problems: [
            {'severity': 'error', 'code': 'unknown-component', 'message': 'x'},
          ],
        ),
      );
      final (event, data) = await events.next();
      expect(event, 'error');
      expect(data['package'], 'shop_screens');
      expect(data['namespace'], 'shop');
      expect(data['exitCode'], 2);
      expect(data['problems'], hasLength(1));
      final (_, manifest) = await _get(server.port, 'shop/manifest.json');
      expect(manifest, contains('home.111111111111.json'));

      // An app that connects now learns about it in ready.
      final late = await _Events.open(server.port);
      addTearDown(late.close);
      final (_, ready) = await late.next();
      expect(ready['errors'], hasLength(1));

      _export(root, {'shop/home': 'home.444444444444.json'});
      server.refresh(package: 'shop_screens');
      await _expectEvent(events, 'fixed', {
        'package': 'shop_screens',
        'namespace': 'shop',
      });
      expect((await events.next()).$1, 'change');
    },
  );

  test(
    'a taken port fails with SocketException; --port of runDev says so',
    () async {
      await expectLater(
        DevServer.start(root, port: server.port),
        throwsA(isA<SocketException>()),
      );
      final project = temporary('trama_dev_port').path;
      File(p.join(project, 'lib', 'trama', 'shop_module.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('final class ShopModule extends TramaModule {}\n');
      File(p.join(project, 'pubspec.yaml')).writeAsStringSync(
        'name: app\ndependencies:\n  flutter:\n    sdk: flutter\n',
      );
      final run = await runInProcess(project, [
        'dev',
        '--port',
        '${server.port}',
      ]);
      expect(run.exitCode, 64);
      expect(run.err, contains('could not serve on port ${server.port}'));
      expect(run.err, contains('--port'));

      final wrong = await runInProcess(project, ['dev', '--port', 'x']);
      expect(wrong.exitCode, 64);
      expect(wrong.err, contains('--port takes a number'));
    },
  );
}
