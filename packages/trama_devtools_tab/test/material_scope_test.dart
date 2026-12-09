import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_devtools_tab/src/material_scope.dart';

/// An app without the ancestors of `material_ui`, as the `MaterialApp` of
/// `package:flutter/material.dart` that DevTools builds is to the tab: its
/// navigator, localizations and theme are of another package.
Widget _foreignApp(Widget home) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
  ),
  home: home,
);

void main() {
  testWidgets('a dropdown of the tab opens its menu and picks an item', (
    tester,
  ) async {
    String? picked;
    await tester.pumpWidget(
      _foreignApp(
        MaterialUiScope(
          child: StatefulBuilder(
            builder: (context, setState) => DropdownButton<String>(
              hint: const Text('choose a session'),
              value: picked,
              items: const [
                DropdownMenuItem(value: '#1', child: Text('#1 market/home')),
                DropdownMenuItem(value: '#2', child: Text('#2 market/cart')),
              ],
              onChanged: (value) => setState(() => picked = value),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('choose a session'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('#2 market/cart').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(picked, '#2');
  });

  testWidgets('the theme follows the dark flag, read when it builds', (
    tester,
  ) async {
    final dark = ValueNotifier(false);
    var reads = 0;
    await tester.pumpWidget(
      _foreignApp(
        MaterialUiScope(
          dark: () {
            reads++;
            return dark;
          },
          child: Builder(
            builder: (context) => Text('${Theme.of(context).brightness.name}'),
          ),
        ),
      ),
    );
    expect(find.text('light'), findsOneWidget);
    dark.value = true;
    await tester.pumpAndSettle();
    expect(find.text('dark'), findsOneWidget);
    expect(reads, greaterThan(0));
  });

  testWidgets('a tab bar finds its localizations', (tester) async {
    await tester.pumpWidget(
      _foreignApp(
        const MaterialUiScope(
          child: DefaultTabController(
            length: 2,
            child: TabBar(
              tabs: [
                Tab(text: 'Sessions'),
                Tab(text: 'Load'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Load'), findsOneWidget);
  });
}
