import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter_example/journey/journey_app.dart';
import 'package:trama_flutter_example/journey/journey_trama.dart';
import 'package:trama_flutter_example/shop/host.dart';
import 'package:trama_flutter_example/shop/shop_app.dart';
import 'package:trama_flutter_example/shop/shop_api.dart';

/// Pumps every 100 ms until [finder] finds something, with real time:
/// on a device the assets and the simulated latencies are real.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('timed out waiting for $finder');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Taps the text [tap] and waits for the text [expected].
Future<void> tapAndWait(
  WidgetTester tester,
  String tap,
  String expected,
) async {
  await tester.tap(find.text(tap));
  await waitFor(tester, find.text(expected));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the journey runs from the real assets and the value comes '
      'back to Start', (tester) async {
    await tester.pumpWidget(JourneyApp(trama: createJourneyTrama()));
    await tapAndWait(tester, 'Open the server screen', 'Team plan for Ada');
    await tapAndWait(
      tester,
      'Open the native details page',
      'Fill the local trama form',
    );
    await tapAndWait(tester, 'Fill the local trama form', 'Confirm');
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'ada@example.com',
    );
    await tester.pump();
    await tapAndWait(
      tester,
      'Confirm',
      'Back from details: details ← local form: ada@example.com',
    );
    await tapAndWait(
      tester,
      'Accept and go back to Start',
      'Start ← offer ← details ← local form: ada@example.com',
    );
  });

  testWidgets('the shop opens from the assets, browses the catalog and adds '
      'a product to the cart', (tester) async {
    final host = ShopHost(
      api: ShopApi(latency: const Duration(milliseconds: 200)),
    );
    await tester.pumpWidget(ShopApp(host: host));
    await waitFor(tester, find.text('Hello, Ada'));
    await waitFor(tester, find.text('Deals for Ada'));

    await tapAndWait(tester, 'Catalog', 'Coffee beans');
    await tapAndWait(tester, 'Coffee beans', 'Subtotal: \$12.50');
    await tapAndWait(tester, '+', 'Subtotal: \$25.00');
    await tapAndWait(tester, 'Add to cart', '2 items in your cart');
    expect(host.api.cart, {'p1': 2});
    expect(host.errors, isEmpty);
  });

  testWidgets('the checkout guard asks the native confirmation', (
    tester,
  ) async {
    final host = ShopHost();
    await tester.pumpWidget(ShopApp(host: host));
    await waitFor(tester, find.text('Hello, Ada'));
    await tapAndWait(tester, 'Checkout', 'Shipping details');
    await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Ada');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await waitFor(tester, find.text('Leave checkout?'));
    await tapAndWait(tester, 'Leave', 'Hello, Ada');
    expect(host.errors, isEmpty);
  });
}
