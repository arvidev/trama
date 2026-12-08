import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/app.dart';
import 'package:market_app/src/host.dart';
import 'package:market_server/market_server.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// Every file under [root], keyed by its path relative to [root].
Map<String, List<int>> diskFiles(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    file.path.substring(root.length + 1).replaceAll(r'\', '/'): file
        .readAsBytesSync(),
};

/// The bundled copy of the screens, in memory.
MapSource bundledFiles() => MapSource(diskFiles('assets/trama'));

/// The CDN of the server in memory: the same [ScreenStore] the Docker image
/// serves, with its releases and corrupted files, over the bundled export.
final class StoreSource implements TramaSource {
  /// Serves [store].
  StoreSource(this.store);

  /// The published files.
  final ScreenStore store;

  /// While false, every read fails as a device without network.
  bool online = true;

  /// The paths read.
  final List<String> reads = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    reads.add(request.path);
    if (!online) throw const SocketException('offline');
    final bytes = store.read(request.path);
    if (bytes == null) throw SourceNotFound(request.path);
    return SourceResponse(bytes);
  }
}

/// `market.api` answered in memory by the [MarketBackend] the server runs.
final class BackendService implements TramaService {
  /// Answers with [backend].
  BackendService(this.backend);

  /// The rules of the API.
  final MarketBackend backend;

  /// When set, every request answers this status.
  int? outage;

  /// Every request, in order.
  final List<TramaRequest> requests = [];

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    requests.add(request);
    final status = outage;
    if (status != null) {
      return TramaResponse(status, body: {'message': 'Injected $status'});
    }
    final answer = backend.handle(
      ApiRequest(
        request.method,
        request.path,
        query: request.query,
        headers: {
          for (final MapEntry(:key, :value) in request.headers.entries)
            key.toLowerCase(): value,
        },
        body: request.body,
      ),
    );
    return TramaResponse(answer.status, body: answer.body);
  }
}

/// A host whose server lives in memory: [store] as the CDN, [backend] as
/// the API and [storage] as the disk of the cache.
final class TestApp {
  /// Builds the host. Pass the [store] and [storage] of an earlier
  /// [TestApp] to start the same install again; [cacheKey] replaces the
  /// key of the cache.
  TestApp({
    ScreenStore? store,
    TramaStorage? storage,
    List<int>? cacheKey,
    MarketBackend? backend,
    bool legacy = false,
  }) : store = store ?? ScreenStore(diskFiles('assets/trama')),
       storage = storage ?? MemoryStorage(),
       backend = backend ?? MarketBackend(today: () => DateTime(2026, 12, 6)) {
    remote = StoreSource(this.store);
    api = BackendService(this.backend);
    host = MarketHost(
      remote: remote,
      bundled: bundledFiles(),
      api: api,
      storage: this.storage,
      cacheKey: cacheKey,
      legacy: legacy,
      observers: [observer],
      printLogs: false,
      clock: () => DateTime(2026, 12, 6),
    );
  }

  /// The published screens.
  final ScreenStore store;

  /// The disk of the cache.
  final TramaStorage storage;

  /// The rules of the API.
  final MarketBackend backend;

  /// The CDN.
  late final StoreSource remote;

  /// The API.
  late final BackendService api;

  /// Every observation.
  final RecordingObserver observer = RecordingObserver();

  /// The composition root.
  late final MarketHost host;

  /// The loads of [screen].
  List<ScreenLoaded> loadsOf(String screen) => [
    for (final e in observer.of<ScreenLoaded>())
      if (e.screen == screen) e,
  ];

  /// Pumps the app on the login screen.
  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(MarketApp(host: host));
    await tester.pumpAndSettle();
  }

  /// Signs in as Ada.
  Future<void> signIn(WidgetTester tester) async {
    await type(tester, 'email', MarketBackend.users.first.email);
    await type(tester, 'password', MarketBackend.users.first.password);
    await tap(tester, 'sign-in');
  }
}

/// The widget with the trama node id [key].
Finder byKey(String key) => find.byKey(ValueKey(key));

/// Types [text] into the field [key].
Future<void> type(WidgetTester tester, String key, String text) async {
  await tester.enterText(
    find.descendant(of: byKey(key), matching: find.byType(EditableText)),
    text,
  );
  await tester.pumpAndSettle();
}

/// Taps [key] after scrolling to it, and settles.
Future<void> tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(byKey(key).first);
  await tester.pumpAndSettle();
}

/// Taps the text [text] and settles.
Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

/// The tab [label] of the shell.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// The error text [text] under the field [key].
Finder fieldError(String key, String text) =>
    find.descendant(of: byKey(key), matching: find.text(text));

/// Closes the snack bars of [app], which would cover the buttons at the
/// bottom while their timers run on the fake clock.
Future<void> clearSnackBars(WidgetTester tester, TestApp app) async {
  app.host.messengerKey.currentState?.clearSnackBars();
  await tester.pumpAndSettle();
}
