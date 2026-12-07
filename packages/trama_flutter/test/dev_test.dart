import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama_flutter/src/dev/hub.dart';
import 'package:trama_flutter/src/dev/reload.dart';
import 'package:trama_flutter/src/dev/transport.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

Map<String, Object?> _doc(
  String id,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?>? params,
}) => {'sdui': 1, 'id': id, 'params': ?params, 'state': state, 'root': root};

Map<String, Object?> _text(Object? text) => {'type': 'text', 'data': text};

Map<String, Object?> _expr(String source) => {r'$': source};

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

/// The files of an export of [docs] in [namespace], named after their
/// hash like `trama export` does.
Map<String, List<int>> _export(String namespace, Map<String, Object?> docs) {
  final files = <String, List<int>>{};
  final screens = <Object?>[];
  for (final MapEntry(:key, :value) in docs.entries) {
    final bytes = _bytes(value);
    final hash = sha256(bytes);
    final file = 'files/$key.${hash.substring(0, 12)}.json';
    files['$namespace/$file'] = bytes;
    screens.add({
      'candidates': [
        {
          'bytes': bytes.length,
          'file': file,
          'hash': hash,
          'requires': {
            'actions': <String, Object?>{},
            'components': <String, Object?>{},
            'expr': 1,
            'functions': <String, Object?>{},
            'sdui': 1,
          },
        },
      ],
      'id': '$namespace/$key',
      'source': 'lib/screens/$key.dart',
    });
  }
  files['$namespace/manifest.json'] = _bytes({
    'manifest': 1,
    'namespace': namespace,
    'package': '${namespace}_screens',
    'screens': screens,
  });
  return files;
}

/// The server of `trama dev`, played in this process: it serves [files]
/// and sends the events the test asks for.
final class _FakeDevServer {
  _FakeDevServer._(this._server) {
    _server.listen(_handle);
  }

  static Future<_FakeDevServer> start() async =>
      _FakeDevServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final Map<String, List<int>> files = {};
  final List<String> reads = [];
  final Set<HttpResponse> _streams = {};

  String get url => 'http://127.0.0.1:${_server.port}';

  int get listeners => _streams.length;

  Future<void> send(String event, Map<String, Object?> data) async {
    for (final response in [..._streams]) {
      response.write('event: $event\ndata: ${jsonEncode(data)}\n\n');
      await response.flush();
    }
  }

  Future<void> close() async {
    for (final response in [..._streams]) {
      await response.close();
    }
    await _server.close(force: true);
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    final path = request.uri.path.substring(1);
    if (path == 'events') {
      response
        ..bufferOutput = false
        ..headers.contentType = ContentType('text', 'event-stream');
      _streams.add(response);
      response.write(
        'event: ready\ndata: ${jsonEncode({
          'namespaces': ['dev'],
          'errors': <Object?>[],
        })}\n\n',
      );
      await response.flush();
      unawaited(response.done.whenComplete(() => _streams.remove(response)));
      return;
    }
    reads.add(path);
    final bytes = files[path];
    if (bytes == null) {
      response.statusCode = HttpStatus.notFound;
    } else {
      response.add(bytes);
    }
    await response.close();
  }
}

/// Lets real input and output (the sockets) and the fake clock of the
/// test take turns until [done].
Future<void> _until(
  WidgetTester tester,
  bool Function() done, {
  required String reason,
}) async {
  for (var i = 0; i < 250; i++) {
    if (done()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  fail('timed out waiting for $reason');
}

Widget _app(TramaFlutter trama, Widget child) => TramaScope(
  trama: trama,
  child: plainApp(home: child),
);

TramaFlutter _trama(TramaSource remote, {List<TramaError>? errors}) =>
    TramaFlutter(
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
      remote: remote,
      onError: errors?.add,
    );

void main() {
  late _FakeDevServer server;

  setUp(() async {
    // flutter_test answers every HTTP request with 400; these tests talk
    // to a real server.
    HttpOverrides.global = null;
    server = await _FakeDevServer.start();
  });

  tearDown(() async {
    DevHub.instance.reset();
    await server.close();
  });

  test('without TRAMA_DEV_URL the fallback itself comes back', () {
    const fallback = AssetSource('assets/trama');
    expect(TramaDev.url, isEmpty);
    expect(identical(TramaDev.sourceOr(fallback), fallback), isTrue);
    expect(
      identical(TramaDev.sourceOr(fallback, server: ''), fallback),
      isTrue,
    );
    expect(DevHub.instance.active, isFalse);
  });

  test('parseEvents reads events, data lines and comments', () async {
    final messages = await parseEvents(
      Stream.fromIterable([
        'retry: 1000',
        'event: ready',
        'data: {"a":',
        'data: 1}',
        '',
        ': ping',
        '',
        'event: change',
        'data:{"b":2}',
        '',
      ]),
    ).toList();
    expect(
      [for (final m in messages) (m.event, m.data)],
      [
        ('ready', '{"a":\n1}'),
        ('change', '{"b":2}'),
      ],
    );
  });

  test('sameJsonType: same kind, numbers together, null fits', () {
    expect(sameJsonType(1, 2.5), isTrue);
    expect(sameJsonType('a', ''), isTrue);
    expect(sameJsonType({'a': 1}, <String, Object?>{}), isTrue);
    expect(sameJsonType([1], <Object?>[]), isTrue);
    expect(sameJsonType(true, false), isTrue);
    expect(sameJsonType(null, 'a'), isTrue);
    expect(sameJsonType('a', null), isTrue);
    expect(sameJsonType('1', 1), isFalse);
    expect(sameJsonType([1], {'a': 1}), isFalse);
    expect(sameJsonType(true, 1), isFalse);
  });

  testWidgets('a change reloads the open screen keeping the compatible '
      'state', (tester) async {
    server.files.addAll(
      _export('dev', {
        'counter': _doc(
          'dev/counter',
          _text(_expr(r'"v1 ${count} ${label} ${note}"')),
          state: {'count': 0, 'label': 'a', 'note': 'n'},
        ),
      }),
    );
    final errors = <TramaError>[];
    final trama = _trama(
      TramaDev.sourceOr(MapSource(const {}), server: server.url),
      errors: errors,
    );
    TramaController? controller;
    await tester.pumpWidget(
      _app(
        trama,
        TramaScreen('dev/counter', onController: (c) => controller = c),
      ),
    );
    await _until(
      tester,
      () => find.text('v1 0 a n').evaluate().isNotEmpty,
      reason: 'the first version',
    );
    await _until(tester, () => server.listeners == 1, reason: 'the events');
    controller!
      ..write('count', 3)
      ..write('label', 'zz')
      ..write('note', 'kept');
    await tester.pump();
    expect(find.text('v1 3 zz kept'), findsOneWidget);
    final opened = controller;

    // count keeps its value; label becomes a number (starts again); note
    // is gone; size is new.
    server.files.addAll(
      _export('dev', {
        'counter': _doc(
          'dev/counter',
          _text(_expr(r'"v2 ${count} ${label} ${size}"')),
          state: {'count': 0, 'label': 5, 'size': 'm'},
        ),
      }),
    );
    await tester.runAsync(
      () => server.send('change', {
        'namespace': 'dev',
        'screens': ['dev/counter'],
        'removed': <String>[],
      }),
    );
    await _until(
      tester,
      () => find.text('v2 3 5 m').evaluate().isNotEmpty,
      reason: 'the second version',
    );
    expect(identical(controller, opened), isTrue, reason: 'same controller');
    expect(errors, isEmpty);
    // The manifest was read again: the repository was expired.
    expect(
      server.reads.where((path) => path == 'dev/manifest.json'),
      hasLength(2),
    );
    DevHub.instance.reset();
  });

  testWidgets('a version whose params no longer fit opens as a new screen, '
      'with the error of its params', (tester) async {
    server.files.addAll(
      _export('dev', {'page': _doc('dev/page', _text('v1'))}),
    );
    final errors = <TramaError>[];
    final trama = _trama(
      TramaDev.sourceOr(MapSource(const {}), server: server.url),
      errors: errors,
    );
    await tester.pumpWidget(_app(trama, const TramaScreen('dev/page')));
    await _until(
      tester,
      () => find.text('v1').evaluate().isNotEmpty && server.listeners == 1,
      reason: 'the first version',
    );

    server.files.addAll(
      _export('dev', {
        'page': _doc(
          'dev/page',
          _text('v2'),
          params: {
            'id': {'type': 'string', 'required': true},
          },
        ),
      }),
    );
    await tester.runAsync(
      () => server.send('change', {
        'namespace': 'dev',
        'screens': ['dev/page'],
        'removed': <String>[],
      }),
    );
    await _until(tester, () => errors.isNotEmpty, reason: 'the error');
    await tester.pump();
    expect(find.text('v1'), findsNothing);
    expect(find.text('v2'), findsNothing);
    expect(errors.single.message, contains('id'));
    DevHub.instance.reset();
  });

  testWidgets('a failed export keeps the last good version under a '
      'banner until it is fixed', (tester) async {
    server.files.addAll(
      _export('dev', {'home': _doc('dev/home', _text('good'))}),
    );
    final trama = _trama(
      TramaDev.sourceOr(MapSource(const {}), server: server.url),
    );
    await tester.pumpWidget(_app(trama, const TramaScreen('dev/home')));
    await _until(
      tester,
      () => find.text('good').evaluate().isNotEmpty && server.listeners == 1,
      reason: 'the screen and the events',
    );
    expect(find.byKey(const ValueKey('trama-dev-banner')), findsNothing);

    await tester.runAsync(
      () => server.send('error', {
        'package': 'dev_screens',
        'namespace': 'dev',
        'exitCode': 2,
        'message': 'trama: 1 problem; nothing was written',
        'problems': [
          {
            'severity': 'error',
            'code': 'unknown-component',
            'message': 'unknown component "x"',
            'source': 'lib/screens/home.dart',
            'screen': 'dev/home',
          },
        ],
      }),
    );
    await _until(
      tester,
      () =>
          find.byKey(const ValueKey('trama-dev-banner')).evaluate().isNotEmpty,
      reason: 'the banner',
    );
    expect(find.text('good'), findsOneWidget);
    expect(
      find.textContaining('dev/home: unknown component "x"'),
      findsOneWidget,
    );

    await tester.runAsync(
      () => server.send('fixed', {
        'package': 'dev_screens',
        'namespace': 'dev',
      }),
    );
    await _until(
      tester,
      () => find.byKey(const ValueKey('trama-dev-banner')).evaluate().isEmpty,
      reason: 'the banner to go',
    );
    expect(find.text('good'), findsOneWidget);
    DevHub.instance.reset();
  });

  testWidgets('what the server does not have comes from the fallback, and '
      'a defer part reloads', (tester) async {
    server.files.addAll(
      _export('dev', {
        'host': _doc('dev/host', {
          'type': 'column',
          'children': [
            _text('host'),
            {'type': 'defer', 'source': 'dev/part'},
          ],
        }),
        'part': _doc(
          'dev/part',
          _text(_expr(r'"part v1 ${n}"')),
          state: {'n': 0},
        ),
      }),
    );
    final fallback = MapSource(
      _export('other', {'page': _doc('other/page', _text('from fallback'))}),
    );
    final trama = _trama(TramaDev.sourceOr(fallback, server: server.url));
    await tester.pumpWidget(
      _app(
        trama,
        const Column(
          children: [
            TramaScreen('other/page'),
            TramaScreen('dev/host'),
          ],
        ),
      ),
    );
    await _until(
      tester,
      () =>
          find.text('from fallback').evaluate().isNotEmpty &&
          find.text('part v1 0').evaluate().isNotEmpty &&
          server.listeners == 1,
      reason: 'both screens and the part',
    );

    server.files.addAll(
      _export('dev', {
        'host': _doc('dev/host', {
          'type': 'column',
          'children': [
            _text('host'),
            {'type': 'defer', 'source': 'dev/part'},
          ],
        }),
        'part': _doc(
          'dev/part',
          _text(_expr(r'"part v2 ${n}"')),
          state: {'n': 0},
        ),
      }),
    );
    await tester.runAsync(
      () => server.send('change', {
        'namespace': 'dev',
        'screens': ['dev/part'],
        'removed': <String>[],
      }),
    );
    await _until(
      tester,
      () => find.text('part v2 0').evaluate().isNotEmpty,
      reason: 'the new part',
    );
    expect(find.text('host'), findsOneWidget);
    expect(find.text('from fallback'), findsOneWidget);
    DevHub.instance.reset();
  });
}
