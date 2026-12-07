import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_flutter_example/shop/host.dart';
import 'package:trama_flutter_example/shop/shop_app.dart';
import 'package:trama_flutter_example/shop/shop_api.dart';

/// Every file under [root], keyed by its path relative to [root].
Map<String, List<int>> diskFiles(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    file.path.substring(root.length + 1).replaceAll(r'\', '/'): file
        .readAsBytesSync(),
};

/// The exported screens of `assets/trama` as an in-memory source: reads
/// complete in microtasks, so widget tests need no real I/O.
MapSource remoteFiles() => MapSource(diskFiles('assets/trama'));

/// The bundled snapshot of `assets/bundled` as an in-memory source.
MapSource bundledFiles() => MapSource(diskFiles('assets/bundled'));

/// The manifest of [namespace] in `assets/trama`, as JSON.
Map<String, Object?> manifestJson(String namespace) =>
    jsonDecode(File('assets/trama/$namespace/manifest.json').readAsStringSync())
        as Map<String, Object?>;

/// The `FakeService`s behind the APIs of the hosts made by [testHost] in
/// the running test; [settle] waits until none has a request in flight.
final List<FakeService> _services = [];

/// A host over the files on disk, with a fast API and quiet logs. Call it
/// inside a test: [settle] waits for the requests of its API.
ShopHost testHost({
  TramaSource? remote,
  TramaSource? bundled,
  TramaStorage? drafts,
  bool withCard = true,
  Duration latency = const Duration(milliseconds: 200),
}) {
  final api = ShopApi(latency: latency);
  if (_services.isEmpty) addTearDown(_services.clear);
  _services.add(api.fake);
  return ShopHost(
    api: api,
    remote: remote ?? remoteFiles(),
    bundled: bundled ?? bundledFiles(),
    drafts: drafts,
    withCard: withCard,
    printLogs: false,
  );
}

/// Pumps the app of [host] and lets the home screen load.
Future<void> pumpShop(WidgetTester tester, ShopHost host) async {
  await tester.pumpWidget(ShopApp(host: host));
  await settle(tester);
}

/// Pumps until the app is still: no frame scheduled (route transitions,
/// progress indicators) and no request of the fake API waiting for its
/// latency (`FakeService.inFlight` is zero). Everything runs on the fake
/// clock of the test, so this does not depend on the latencies or
/// transition lengths; it fails when the app does not settle within a
/// minute of fake time.
Future<void> settle(WidgetTester tester) async {
  final end = tester.binding.clock.now().add(const Duration(minutes: 1));
  while (true) {
    await tester.pumpAndSettle();
    if (_services.every((service) => service.inFlight == 0)) return;
    if (tester.binding.clock.now().isAfter(end)) {
      throw TestFailure('the app did not settle: a request is still waiting');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Advances the fake clock by [time] in frames of 50 ms, to look at the
/// app in the middle of something (a request, a debounce).
Future<void> advance(WidgetTester tester, Duration time) async {
  const frame = Duration(milliseconds: 50);
  var left = time;
  while (left > Duration.zero) {
    final step = left < frame ? left : frame;
    await tester.pump(step);
    left -= step;
  }
}

/// Pumps, letting real I/O (asset reads through `rootBundle`) complete,
/// until [finder] finds something; fails after [timeout] of real time.
Future<void> waitForAssets(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('timed out waiting for $finder');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await settle(tester);
}

/// Taps the widget with [text] and settles.
Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await settle(tester);
}

/// Taps the widget with [key] and settles.
Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await settle(tester);
}

/// The system back button, then settles.
Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// The text field labelled [label].
Finder field(String label) => find.widgetWithText(TextField, label);

/// The app bar title [title].
Finder appBarTitle(String title) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(title));
