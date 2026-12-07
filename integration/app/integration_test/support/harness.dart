import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/app.dart';
import 'package:market_app/src/host.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The Tramarket server the tests drive, at `MARKET_SERVER`.
final server = ServerControl(Uri.parse(defaultServer));

/// The user the tests sign in with.
const adaEmail = 'ada@tramarket.test';

/// Her password.
const adaPassword = 'correct-horse-42';

/// The `/__control` endpoint of the server.
final class ServerControl {
  /// The server at [base].
  ServerControl(this.base);

  /// Where the server listens.
  final Uri base;

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5);

  Future<Object?> _call(String method, String path, [Object? body]) async {
    final request = await _client.openUrl(method, base.resolve(path));
    if (body != null) {
      request
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
    }
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    if (response.statusCode != 200) {
      throw StateError('$method $path answered ${response.statusCode}: $text');
    }
    return jsonDecode(text);
  }

  /// Puts data, faults and the release back as they started, and clears
  /// the log.
  Future<void> reset() => _call('POST', '__control/reset');

  /// Changes faults: `latencyMs`, `apiStatus`, `apiPath`, `tramaStatus`,
  /// `offline`, `release`, `corrupt`.
  Future<void> set(Map<String, Object?> changes) =>
      _call('POST', '__control', changes);

  /// The requests the server received since the last reset.
  Future<List<Map<String, Object?>>> log() async =>
      ((await _call('GET', '__control/log'))! as List)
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
