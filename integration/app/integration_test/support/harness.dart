import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/app.dart';
import 'package:market_app/src/host.dart';
import 'package:market_server/http.dart' show TestFaults;
import 'package:market_server/market_server.dart' show ScreenStore;
import 'package:material_ui/material_ui.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

export 'package:market_server/http.dart' show TestFaults;

/// The Tramarket back end the tests drive: the gateway at `MARKET_SERVER`.
final server = ServerControl(Uri.parse(defaultServer));

/// The user the tests sign in with.
const adaEmail = 'ada@tramarket.test';

/// Her password.
const adaPassword = 'correct-horse-42';

/// The key of the publish API of trama_server, as `run.sh` passes it
/// (`--dart-define=MARKET_PUBLISH_KEY=...`). A local test value.
const publishKey = String.fromEnvironment(
  'MARKET_PUBLISH_KEY',
  defaultValue: 'tramarket-local-only-publish-key-0123456789',
);

/// What the tests do to the back end, through the gateway:
///
/// - [faults]: the `x-test-*` headers every request of the apps of
///   [AppRun] carries (latency, a status, no network, corrupted files);
/// - [reset] and [log]: `/__test/reset` and `/__test/log` of the gateway;
/// - [publishRelease2]: a new release of the screens, published to
///   trama_server through its publish API as a deploy would, and rolled
///   back by the next [reset].
final class ServerControl {
  /// The gateway at [base].
  ServerControl(this.base);

  /// Where the gateway listens.
  final Uri base;

  /// The faults the requests of the apps carry, until the next [reset].
  TestFaults faults = const TestFaults();

  /// The manifest live before the tests changed it, restored by [reset].
  String? _baseline;

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5);

  Future<({int status, List<int> body})> _send(
    String method,
    String path, {
    Map<String, String> headers = const {},
    List<int>? body,
  }) async {
    final request = await _client.openUrl(method, base.resolve(path));
    headers.forEach(request.headers.set);
    if (body != null) {
      request
        ..contentLength = body.length
        ..add(body);
    }
    final response = await request.close();
    final bytes = <int>[];
    await response.forEach(bytes.addAll);
    return (status: response.statusCode, body: bytes);
  }

  Future<Object?> _json(
    String method,
    String path, {
    Map<String, String> headers = const {},
    Object? body,
  }) async {
    final answer = await _send(
      method,
      path,
      headers: {
        ...headers,
        'accept': 'application/json',
        if (body != null) 'content-type': 'application/json',
      },
      body: body == null ? null : utf8.encode(jsonEncode(body)),
    );
    final text = utf8.decode(answer.body);
    if (answer.status < 200 || answer.status > 299) {
      throw StateError('$method $path answered ${answer.status}: $text');
    }
    return text.isEmpty ? null : jsonDecode(text);
  }

  Map<String, String> get _publish => {'authorization': 'Bearer $publishKey'};

  /// Clears the faults and the log, puts sessions, carts and orders back as
  /// they started, and the screens of the first release live again.
  Future<void> reset() async {
    faults = const TestFaults();
    await _json('POST', '__test/reset');
    final history =
        (await _json('GET', 'publish/market/history', headers: _publish))!
            as Map;
    final live = history['live'] as String?;
    _baseline ??= live;
    if (live != _baseline) {
      await _json(
        'POST',
        'publish/market/rollback?id=$_baseline',
        headers: _publish,
      );
    }
  }

  /// Signs [email] in through the API: the token and the user.
  Future<({String token, Map<String, Object?> user})> login(
    String email,
    String password,
  ) async {
    final answer =
        (await _json(
              'POST',
              'api/auth/login',
              body: {'email': email, 'password': password},
            ))!
            as Map;
    return (
      token: answer['token']! as String,
      user: (answer['user']! as Map).cast<String, Object?>(),
    );
  }

  /// Publishes release 2 of the screens, as a deploy would: uploads the new
  /// file of `market/home` and posts the manifest that points to it.
  Future<void> publishRelease2() async {
    final current = await _send(
      'GET',
      'publish/market/current',
      headers: _publish,
    );
    final manifest =
        jsonDecode(utf8.decode(current.body)) as Map<String, Object?>;
    final home = (manifest['screens']! as List)
        .cast<Map<String, Object?>>()
        .firstWhere((s) => s['id'] == 'market/home');
    final file =
        ((home['candidates']! as List).first as Map)['file']! as String;
    final (:token, user: _) = await login(adaEmail, adaPassword);
    final bytes = await _send(
      'GET',
      'trama/market/$file',
      headers: {'authorization': 'Bearer $token'},
    );
    final release = ScreenStore.release2({
      'market/manifest.json': current.body,
      'market/$file': bytes.body,
    });
    for (final MapEntry(:key, :value) in release.entries) {
      if (!key.startsWith('market/files/') || key == 'market/$file') continue;
      final uploaded = await _send(
        'PUT',
        'publish/$key',
        headers: {..._publish, 'content-type': 'application/json'},
        body: value,
      );
      if (uploaded.status != 201 && uploaded.status != 200) {
        throw StateError('upload of $key answered ${uploaded.status}');
      }
    }
    await _send(
      'POST',
      'publish/market/manifest',
      headers: {..._publish, 'content-type': 'application/json'},
      body: release['market/manifest.json'],
    ).then((answer) {
      if (answer.status != 201) {
        throw StateError(
          'the manifest answered ${answer.status}: '
          '${utf8.decode(answer.body)}',
        );
      }
    });
  }

  /// The `/trama` and `/api` requests since the last [reset].
  Future<List<Map<String, Object?>>> log() async =>
      ((await _json('GET', '__test/log'))! as List)
          .cast<Map<String, Object?>>();

  /// The requests for [path] (a suffix, such as `market/manifest.json`).
  Future<List<Map<String, Object?>>> requestsTo(String path) async => [
    for (final entry in await log())
      if ('${entry['path']}'.endsWith(path)) entry,
  ];
}

/// One run of the app: its own cache folder (a fresh install unless one is
/// given), an observer that records everything, and the host.
final class AppRun {
  AppRun._(this.host, this.observer, this.cacheDir);

  /// Builds a run. [cacheDir] reuses the disk of an earlier run, as the
  /// same install starting again; [legacy] is app 1.0; [negotiate] sends
  /// the capabilities hash with every manifest request.
  factory AppRun({
    Directory? cacheDir,
    bool legacy = false,
    bool negotiate = false,
  }) {
    final observer = RecordingObserver();
    final dir =
        cacheDir ?? Directory.systemTemp.createTempSync('market-cache-');
    final host = MarketHost(
      cacheDir: dir,
      legacy: legacy,
      negotiate: negotiate,
      requestHeaders: () => server.faults.toHeaders(),
      observers: [observer],
      printLogs: false,
    );
    addTearDown(host.close);
    return AppRun._(host, observer, dir);
  }

  /// The composition root.
  final MarketHost host;

  /// Every observation, as the observers see them.
  final RecordingObserver observer;

  /// The disk of the cache.
  final Directory cacheDir;

  /// The loads of [screen] the observers saw.
  List<ScreenLoaded> loadsOf(String screen) => [
    for (final event in observer.of<ScreenLoaded>())
      if (event.screen == screen) event,
  ];

  /// Pumps the app and waits for the login screen.
  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(MarketApp(host: host));
    await waitFor(tester, find.byKey(const ValueKey('sign-in')));
  }

  /// Signs in as Ada through the API, without the login screen: the
  /// repository reads the whole manifest from then on.
  Future<void> authorize() async {
    final (:token, :user) = await server.login(adaEmail, adaPassword);
    host.session.signIn(token, user);
    host.repository.expire();
  }

  /// Signs in as Ada and waits for the home.
  Future<void> signIn(WidgetTester tester) async {
    await enter(tester, 'email', adaEmail);
    await enter(tester, 'password', adaPassword);
    await tester.tap(find.byKey(const ValueKey('sign-in')));
    await waitFor(tester, find.text('Hi, Ada'));
  }
}

/// Closes the snack bars of [run], which would cover the buttons at the
/// bottom for four seconds.
Future<void> clearSnackBars(WidgetTester tester, AppRun run) async {
  run.host.messengerKey.currentState?.clearSnackBars();
  await idle(tester);
}

/// Pumps with real time until [finder] finds something.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('timed out waiting for $finder\n${screenTexts()}');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(milliseconds: 100));
}

/// The texts on screen, for the message of a failure.
String screenTexts() => [
  for (final element in find.byType(Text).evaluate())
    if ((element.widget as Text).data case final String data) data,
].join(' | ');

/// Pumps with real time until [finder] finds nothing.
Future<void> waitForNone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isNotEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('timed out waiting for $finder to go away');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps with real time until [condition] holds.
Future<void> waitUntil(
  WidgetTester tester,
  FutureOr<bool> Function() condition, {
  String reason = 'a condition',
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);
  while (!await condition()) {
    if (DateTime.now().isAfter(end)) throw TestFailure('timed out: $reason');
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Lets time pass with frames, for animations and debounces.
Future<void> idle(WidgetTester tester, [int ms = 400]) async {
  for (var left = ms; left > 0; left -= 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The widget whose trama node id is [key].
Finder byKey(String key) => find.byKey(ValueKey(key));

/// Types [text] in the field with the node id [key].
Future<void> enter(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: byKey(key),
    matching: find.byType(EditableText),
  );
  await tester.enterText(
    field.evaluate().isEmpty ? byKey(key) : field.first,
    text,
  );
  await tester.pump();
}

/// Taps the node [key] (scrolling it into view) and waits for [expected].
Future<void> tapKey(
  WidgetTester tester,
  String key, {
  Finder? expected,
}) async {
  await waitFor(tester, byKey(key));
  await tester.ensureVisible(byKey(key).first);
  await tester.pump();
  await tester.tap(byKey(key).first);
  if (expected != null) {
    await waitFor(tester, expected);
  } else {
    await idle(tester);
  }
}

/// Taps the text [text] and waits for [expected].
Future<void> tapText(
  WidgetTester tester,
  String text, {
  Finder? expected,
}) async {
  await waitFor(tester, find.text(text));
  await tester.ensureVisible(find.text(text).first);
  await tester.pump();
  await tester.tap(find.text(text).first);
  if (expected != null) {
    await waitFor(tester, expected);
  } else {
    await idle(tester);
  }
}

/// The shell tab [label] of the navigation bar.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await idle(tester);
}

/// The system back button.
Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await idle(tester, 600);
}

/// The text of the one `Text` at or below [finder].
String textOf(Finder finder) {
  final text = find.descendant(
    of: finder,
    matching: find.byType(Text),
    matchRoot: true,
  );
  return (text.evaluate().first.widget as Text).data ?? '';
}
