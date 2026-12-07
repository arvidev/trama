import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trama_components_example/main.dart' as example;

void main() {
  testWidgets('the example counts taps', (tester) async {
    example.main();
    await tester.pumpAndSettle();
    expect(find.text('Tapped 0 times'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Tapped 1 times'), findsOneWidget);
  });
}
