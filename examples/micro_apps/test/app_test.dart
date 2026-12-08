import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:micro_apps_app/app.dart';
import 'package:micro_apps_app/micro_apps.dart';
import 'package:micro_apps_app/trama/host.dart';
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

Future<void> launch(WidgetTester tester) async {
  await tester.pumpWidget(
    BaseApp(
      trama: buildTrama(screens: exportedScreens()),
      apps: microApps,
    ),
  );
  await tester.pumpAndSettle();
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

void main() {
  testWidgets('the launcher lists every micro-app', (tester) async {
    await launch(tester);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('the wallet sends money through its payments module', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('Wallet'));
    expect(textOf(tester, 'balance'), r'$120');

    await tap(tester, find.byKey(const Key('send')));
    expect(find.text('Available: \$120'), findsOneWidget);
    await tap(tester, find.byTooltip('More'));
    expect(textOf(tester, 'amount'), r'$15');
    await tap(tester, find.byKey(const Key('confirm')));

    expect(textOf(tester, 'balance'), r'$105');
    expect(find.text('1 payments'), findsOneWidget);
    await tap(tester, find.byKey(const Key('activity')));
    expect(find.text(r'Payment 1: sent $15'), findsOneWidget);
  });

  testWidgets('the profile opens its settings and the wallet, another '
      'micro-app', (tester) async {
    await launch(tester);
    await tap(tester, find.text('Profile'));
    expect(textOf(tester, 'name'), 'Ada Lovelace');

    await tap(tester, find.byKey(const Key('settings')));
    expect(find.text('On'), findsOneWidget);
    await tap(tester, find.text('Notifications'));
    expect(find.text('Off'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(tester, find.byKey(const Key('open-wallet')));
    expect(find.widgetWithText(AppBar, 'Wallet'), findsOneWidget);
    expect(textOf(tester, 'balance'), r'$120');
  });
}
