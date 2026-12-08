import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/testing.dart';
import 'package:trama_only_app/app.dart';
import 'package:trama_only_app/trama/host.dart';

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

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The text of the node with the key [key].
String? textOf(WidgetTester tester, String key) => tester
    .widget<Text>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
    )
    .data;

String? shownCount(WidgetTester tester) => textOf(tester, 'count');

void main() {
  testWidgets('count, save, open a saved count and restore it', (
    tester,
  ) async {
    await tester.pumpWidget(
      CounterApp(trama: buildTrama(screens: exportedScreens())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Counter'), findsOneWidget);
    expect(shownCount(tester), '0');

    for (var i = 0; i < 3; i++) {
      await tap(tester, find.byKey(const Key('increment')));
    }
    await tap(tester, find.byKey(const Key('save')));
    await tap(tester, find.byKey(const Key('increment')));
    await tap(tester, find.byKey(const Key('increment')));
    await tap(tester, find.byKey(const Key('save')));
    await tap(tester, find.byKey(const Key('decrement')));
    expect(shownCount(tester), '4');
    expect(find.text('Save 4 (2 saved)'), findsOneWidget);

    await tap(tester, find.byTooltip('Saved counts'));
    expect(find.text('Saved counts'), findsOneWidget);
    expect(find.text('Count 3'), findsOneWidget);
    expect(find.text('Count 5'), findsOneWidget);

    await tap(tester, find.text('Count 3'));
    expect(find.text('Saved count #1'), findsOneWidget);
    expect(textOf(tester, 'saved-count'), '3');

    await tap(tester, find.byKey(const Key('restore')));
    expect(find.text('Counter'), findsOneWidget);
    expect(shownCount(tester), '3');
  });

  testWidgets('the saved list says when it is empty', (tester) async {
    await tester.pumpWidget(
      CounterApp(trama: buildTrama(screens: exportedScreens())),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Saved counts'));
    expect(find.byKey(const Key('empty')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(shownCount(tester), '0');
  });
}
