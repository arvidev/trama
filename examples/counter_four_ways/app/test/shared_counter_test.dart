import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:counter_four_ways_app/app.dart';
import 'package:counter_four_ways_app/counter/shared_counter.dart';
import 'package:counter_four_ways_app/trama/host.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/testing.dart';

/// The exported screens of `assets/trama`, read from the disk.
MapSource exportedScreens() {
  const root = 'assets/trama';
  return MapSource({
    for (final file in Directory(root).listSync(recursive: true))
      if (file is File)
        file.path.substring(root.length + 1).replaceAll(r'\', '/'): file
            .readAsBytesSync(),
  });
}

/// The four screens, by the title of their tile and app bar.
const screens = [
  'Flutter only',
  'trama only',
  'Flutter with trama',
  'trama with Flutter',
];

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The count the open screen shows, whoever draws it.
String? shownCount(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const Key('count')),
        matching: find.byType(Text),
        matchRoot: true,
      ),
    )
    .data;

Future<void> open(WidgetTester tester, String title) async {
  await tap(tester, find.widgetWithText(ListTile, title));
  expect(find.widgetWithText(AppBar, title), findsOneWidget);
}

Future<void> back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the four screens show and change one count', (tester) async {
    final counter = SharedCounter();
    await tester.pumpWidget(
      CounterApp(
        trama: buildTrama(screens: exportedScreens()),
        counter: counter,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Count: 0'), findsOneWidget);

    // Each screen starts at the count the one before left, and adds one.
    for (final (index, title) in screens.indexed) {
      await open(tester, title);
      expect(shownCount(tester), '$index', reason: title);
      await tap(tester, find.byKey(const Key('increment')));
      expect(shownCount(tester), '${index + 1}', reason: title);
      await back(tester);
      expect(find.text('Count: ${index + 1}'), findsOneWidget, reason: title);
    }

    // Every screen now shows the four increments.
    for (final title in screens) {
      await open(tester, title);
      expect(shownCount(tester), '4', reason: title);
      await back(tester);
    }
    expect(counter.value, 4);
  });

  testWidgets('a change made outside the screens shows in them', (
    tester,
  ) async {
    final counter = SharedCounter();
    await tester.pumpWidget(
      CounterApp(
        trama: buildTrama(screens: exportedScreens()),
        counter: counter,
      ),
    );
    await tester.pumpAndSettle();

    for (final title in screens) {
      await open(tester, title);
      final before = counter.value;
      counter.increment();
      await tester.pumpAndSettle();
      expect(shownCount(tester), '${before + 1}', reason: title);
      await back(tester);
    }
  });
}
