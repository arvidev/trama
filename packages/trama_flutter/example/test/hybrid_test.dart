import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_flutter_example/hybrid/cart_fragments.dart';
import 'package:trama_flutter_example/hybrid/cart_page.dart';
import 'package:trama_flutter_example/journey/journey_app.dart';
import 'package:trama_flutter_example/journey/journey_trama.dart';
import 'package:trama_flutter_example/journey/fake_cdn.dart';

import 'support.dart';

TramaFlutter _trama() =>
    TramaFlutter(registry: (TramaWidgets()..use(materialComponents)).freeze());

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    TramaScope(
      trama: _trama(),
      child: const MaterialApp(home: CartPage()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

String _badge(WidgetTester tester) =>
    (tester.widget<Badge>(find.byKey(const Key('badge'))).label! as Text).data!;

void main() {
  test('both fragments validate and share the cart', () {
    final registry = _trama().registry;
    expect(registry.validate(summaryDocument), isEmpty);
    expect(registry.validate(itemsDocument), isEmpty);
    expect(summaryDocument.shared, ['cart']);
    expect(itemsDocument.shared, ['cart']);
  });

  testWidgets('adding in the items fragment updates the summary and the '
      'native badge', (tester) async {
    await _pump(tester);
    expect(find.text('0 items, total 0'), findsOneWidget);
    expect(_badge(tester), '0');

    await _tap(tester, 'add-Coffee');
    await _tap(tester, 'add-Tea');
    expect(find.text('2 items, total 20'), findsOneWidget);
    expect(_badge(tester), '2');
  });

  testWidgets('the controller of a fragment reads its state and hears its '
      'events', (tester) async {
    await _pump(tester);
    // The fragment around a node: its controller, state and events.
    final items = TramaTester.of(tester, find.byKey(const Key('add-Coffee')));
    expect(items.controller.documentId, 'local/cart_items');
    final count = items.controller.watch('cart.count');

    await items.tap('add-Coffee');
    await items.tap('add-Cake');
    expect(items.read('cart'), {'count': 2, 'total': 27, 'coupon': ''});
    expect(count.value, 2);

    await items.tap('checkout');
    expect(items.events.map((event) => (event.name, event.data)), [
      ('cart.checkout', 27),
    ]);
  });

  testWidgets('the native coupon field writes the shared cart', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('No coupon'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('coupon-field')), 'TRAMA10');
    await _tap(tester, 'apply-coupon');
    expect(find.text('Coupon TRAMA10'), findsOneWidget);
  });

  testWidgets('the page fills the hostSlot of the summary', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('native-promo')), findsOneWidget);
    expect(find.text('No offers today'), findsNothing);
  });

  testWidgets('alone, the summary shows the fallback of its hostSlot', (
    tester,
  ) async {
    await tester.pumpWidget(
      TramaScope(
        trama: _trama(),
        child: MaterialApp(
          home: Scaffold(body: TramaScreen.document(summaryDocument)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No offers today'), findsOneWidget);
  });

  testWidgets('checkout reaches the page as an event', (tester) async {
    await _pump(tester);
    await _tap(tester, 'add-Cake');
    await _tap(tester, 'checkout');
    expect(find.text('Paid 15'), findsOneWidget);
  });

  testWidgets('the app bar scrolls the list of the fragment with call', (
    tester,
  ) async {
    await _pump(tester);
    final list = find.byKey(const Key(productListId)).first;
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: list, matching: find.byType(Scrollable)).first,
    );
    expect(scrollable.position.pixels, greaterThan(0));
    await _tap(tester, 'to-top');
    expect(scrollable.position.pixels, 0);
  });

  testWidgets('the Start page opens the hybrid page', (tester) async {
    final trama = createJourneyTrama(cdn: FakeCdn(files: remoteFiles()));
    await tester.pumpWidget(JourneyApp(trama: trama, shopHost: testHost));
    await settle(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('open-hybrid')), 100);
    await tester.tap(find.byKey(const Key('open-hybrid')));
    await settle(tester);
    expect(find.text('Hybrid cart'), findsOneWidget);
    expect(find.text('0 items, total 0'), findsOneWidget);
  });
}
