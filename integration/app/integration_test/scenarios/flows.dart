// What a user does: sign in, browse, buy, follow the orders, and the
// screens that cross between trama and Flutter.
import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/pages/shell_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../support/harness.dart';

/// Waits until the profile page holds the controller of its fragment (its
/// refresh button turns on).
Future<void> waitForController(WidgetTester tester) => waitUntil(
  tester,
  () => tester.widget<IconButton>(byKey('profile-refresh')).onPressed != null,
  reason: 'onController of the profile fragment',
);

/// The error text under the field [key], as `forceErrorText` shows it.
Finder fieldError(String key, String text) =>
    find.descendant(of: byKey(key), matching: find.text(text));

void flowScenarios() {
  group('flows', () {
    setUp(server.reset);

    testWidgets('login: the form checks the fields, then the server answers '
        '422 under each field, then signs in', (tester) async {
      final run = AppRun();
      await run.launch(tester);

      await tapKey(tester, 'sign-in');
      expect(fieldError('email', 'Enter your e-mail'), findsOneWidget);
      expect(fieldError('password', 'Enter your password'), findsOneWidget);
      expect(await server.requestsTo('auth/login'), isEmpty);

      await enter(tester, 'email', 'ada@tramarket');
      await enter(tester, 'password', 'short');
      await tapKey(tester, 'sign-in', expected: byKey('login-message'));
      expect(fieldError('email', 'Enter a valid e-mail'), findsOneWidget);
      expect(fieldError('password', 'At least 8 characters'), findsOneWidget);
      expect(find.text('Check the fields'), findsOneWidget);

      await enter(tester, 'email', adaEmail);
      await enter(tester, 'password', 'wrong-password');
      await tapKey(tester, 'sign-in', expected: find.text('Wrong password'));
      expect(fieldError('password', 'Wrong password'), findsOneWidget);
      expect(fieldError('email', 'Enter a valid e-mail'), findsNothing);
      final attempts = await server.requestsTo('auth/login');
      expect(attempts.map((r) => r['status']), [422, 422]);

      await enter(tester, 'password', adaPassword);
      await tapKey(tester, 'sign-in', expected: find.text('Hi, Ada'));
      expect(run.host.session.signedIn, isTrue);
      expect(find.byType(ShellPage), findsOneWidget);
      // The login route was replaced: there is nothing to go back to.
      expect(
        tester.state<NavigatorState>(find.byType(Navigator).first).canPop(),
        isFalse,
      );
      expect(run.host.errors, isEmpty);
    });

    testWidgets('home: the deferred parts load, the offer opens a sheet and '
        'a category opens the catalog with params', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      await run.signIn(tester);

      await waitFor(tester, byKey('offer-text'));
      await waitFor(tester, find.text('Strawberries'));
      expect(run.loadsOf('market/home_banner'), hasLength(1));
      expect(run.loadsOf('market/home_recommendations'), hasLength(1));

      await tapKey(tester, 'offer-terms', expected: byKey('offer-terms-text'));
      expect(find.textContaining('Shown on the home.'), findsOneWidget);
      await tapKey(tester, 'offer-terms-close');
      await waitForNone(tester, byKey('offer-terms-text'));

      await tapText(tester, 'Dairy', expected: find.text('Butter'));
      expect(find.text('10 products'), findsOneWidget);
      final pages = await server.requestsTo('api/products');
      expect(pages, isNotEmpty);
      await systemBack(tester);
      expect(find.text('Hi, Ada'), findsOneWidget);
      expect(run.host.errors, isEmpty);
    });

    testWidgets('catalog: pages with a cursor, filters, searches and pulls '
        'to refresh', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      await run.signIn(tester);
      await openTab(tester, 'Catalog');
      await waitFor(tester, find.text('60 products'));
      expect(find.text('Bananas'), findsOneWidget);

      // Scroll to the end: the feed asks page after page.
      final list = find.descendant(
        of: byKey('product-list'),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        byKey('catalog-end'),
        600,
        scrollable: list.first,
        maxScrolls: 80,
      );
      await waitFor(tester, byKey('catalog-end'));
      final cursors = [
        for (final r in await server.requestsTo('api/products'))
          Uri.parse('${r['path']}').path,
      ];
      expect(cursors.length, greaterThanOrEqualTo(5));

      await tester.drag(list.first, const Offset(0, 20000));
      await idle(tester);
      await tapKey(tester, 'filter-bakery', expected: find.text('10 products'));
      await waitFor(tester, find.text('Bagels'));
      expect(find.text('Bananas'), findsNothing);

      await enter(tester, 'search', 'bread');
      await waitFor(tester, find.text('4 products'));
      expect(find.text('Banana bread'), findsOneWidget);

      await enter(tester, 'search', 'zzz');
      await waitFor(tester, byKey('no-products'));

      await enter(tester, 'search', '');
      await tapKey(tester, 'filter-all', expected: find.text('60 products'));
      final before = (await server.requestsTo('api/products')).length;
      await tester.fling(list.first, const Offset(0, 500), 1500);
      await idle(tester, 1500);
      await waitUntil(
        tester,
        () async => (await server.requestsTo('api/products')).length > before,
        reason: 'pull to refresh asks the first page again',
      );
      expect(run.host.errors, isEmpty);
    });

    testWidgets('buying: product, shared cart, checkout with a date picker, '
        'the orders and an order sheet with a dialog', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      await run.signIn(tester);

      // The add button of a deferred part changes the shared cart.
      await waitFor(tester, find.byTooltip('Add Strawberries'));
      await tester.tap(find.byTooltip('Add Strawberries'));
      await waitFor(tester, find.text('Added Strawberries'));
      expect(textOf(byKey('cart-count')), '1');
      await clearSnackBars(tester, run);

      // A product opened from the catalog pops what it added.
      await openTab(tester, 'Catalog');
      await waitFor(tester, find.text('Bananas'));
      // Each item of the catalog is the widget `product/<id>`.
      await tapKey(tester, 'product/p01', expected: byKey('add-to-cart'));
      expect(find.byKey(const ValueKey('delivery-eta')), findsOneWidget);
      await tapKey(tester, 'more');
      await tapKey(tester, 'add-to-cart');
      await waitFor(tester, find.text('60 products'));
      await clearSnackBars(tester, run);
      expect(textOf(byKey('cart-count')), '3');

      await openTab(tester, 'Cart');
      await waitFor(tester, find.text('Bananas'));
      expect(find.text('Strawberries'), findsOneWidget);
      expect(byKey('delivery-pass'), findsOneWidget);
      expect(byKey('delivery-default'), findsNothing);

      await tapKey(tester, 'go-checkout', expected: byKey('place-order'));
      expect(find.text('3 items, \$${_money(run)}'), findsOneWidget);
      expect(find.text('12 Elm Street'), findsWidgets);

      await tapKey(tester, 'pick-day', expected: find.text('Delivery day'));
      await tester.tap(find.text('OK'));
      await idle(tester, 600);
      final today = '${run.host.trama.env['today']}';
      expect(find.text('Delivery on $today'), findsOneWidget);

      await tapKey(tester, 'slot');
      await tester.tap(find.text('Afternoon').last);
      await idle(tester, 600);
      await tapKey(tester, 'pay-cash');
      await enter(tester, 'notes', 'Ring twice');

      await tapKey(tester, 'place-order', expected: byKey('order-placed-text'));
      expect(find.text('Order placed'), findsOneWidget);
      await tapKey(tester, 'order-placed-ok', expected: byKey('cart-empty'));
      // The native badge follows the shared cart back to zero.
      expect(run.host.shared.read('cart.count'), 0);
      expect(byKey('cart-count'), findsNothing);
      expect(run.host.events.map((e) => e.name), contains('order.placed'));
      final placed = run.host.events.last.data! as Map;
      expect(placed['slot'], 'afternoon');
      expect(placed['payment'], 'cash');
      expect(placed['deliveryDate'], today);

      // The orders list shows it first; its sheet cancels it.
      await openTab(tester, 'Orders');
      await waitFor(tester, find.text('Order ${placed['number']}'));
      await tapText(
        tester,
        'Order ${placed['number']}',
        expected: byKey('cancel-order'),
      );
      expect(find.text('Ring twice'), findsNothing);
      await tapKey(tester, 'cancel-order', expected: byKey('confirm-cancel'));
      await tapKey(tester, 'confirm-cancel');
      await waitForNone(tester, byKey('cancel-order'));
      await waitFor(tester, find.textContaining('cancelled'));
      expect(run.host.errors, isEmpty);
    });

    testWidgets('checkout: the server refuses an address without a number '
        'and the exit guard asks before leaving', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      await run.signIn(tester);
      await openTab(tester, 'Catalog');
      await waitFor(tester, find.byTooltip('Add Bananas'));
      await tester.tap(find.byTooltip('Add Bananas'));
      await waitFor(tester, find.text('Added Bananas'));
      await clearSnackBars(tester, run);
      await openTab(tester, 'Cart');
      await tapKey(tester, 'go-checkout', expected: byKey('place-order'));

      await enter(tester, 'address', 'Elm Street');
      await tapKey(tester, 'pick-day', expected: find.text('OK'));
      await tester.tap(find.text('OK'));
      await idle(tester, 600);
      await tapKey(tester, 'slot');
      await tester.tap(find.text('Morning').last);
      await idle(tester, 600);
      await tapKey(tester, 'place-order', expected: byKey('checkout-message'));
      expect(fieldError('address', 'Add the house number'), findsOneWidget);
      expect(find.text('Check the delivery details'), findsOneWidget);

      // A day is picked: going back asks first.
      await systemBack(tester);
      await waitFor(tester, find.text('Leave checkout?'));
      await tapKey(tester, 'stay');
      expect(byKey('place-order'), findsOneWidget);
      await systemBack(tester);
      await tapKey(tester, 'leave', expected: byKey('go-checkout'));
      expect(run.host.errors, isEmpty);
    });

    testWidgets('hybrid: a trama screen opens a native page and gets its '
        'value, and shows a native map component', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      await run.signIn(tester);
      await openTab(tester, 'Catalog');
      await waitFor(tester, find.byTooltip('Add Bananas'));
      await tester.tap(find.byTooltip('Add Bananas'));
      await waitFor(tester, find.text('Added Bananas'));
      await clearSnackBars(tester, run);
      await openTab(tester, 'Cart');
      await tapKey(tester, 'go-checkout', expected: byKey('place-order'));
      expect(byKey('native-map'), findsOneWidget);
      expect(textOf(byKey('map-label')), '12 Elm Street');

      await tapKey(
        tester,
        'pick-on-map',
        expected: find.text('Pick the address'),
      );
      await tapText(tester, '7 Harbor Road', expected: byKey('place-order'));
      expect(textOf(byKey('map-label')), '7 Harbor Road · 5.1 km');
      expect(find.text('7 Harbor Road'), findsWidgets);
      expect(run.host.errors, isEmpty);
    });

    testWidgets('hybrid: a native page hosts a trama fragment, talks to it '
        'both ways and opens a trama sheet', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      await run.signIn(tester);
      await tapKey(tester, 'open-profile', expected: byKey('profile-name'));
      expect(textOf(byKey('profile-name')), 'Ada');
      expect(byKey('profile-since'), findsNothing);

      // Native to trama: dispatch runs the handler of the fragment.
      await waitForController(tester);
      await tapKey(tester, 'profile-refresh', expected: byKey('profile-since'));
      expect(find.text('Member since 2024-03-01'), findsOneWidget);

      // A trama screen in a native bottom sheet gives its value back.
      await tapKey(tester, 'rate-app', expected: byKey('send-feedback'));
      await enter(tester, 'comment', 'Fast delivery');
      await tapKey(tester, 'send-feedback');
      await waitFor(tester, find.text('You rated us 5 stars'));
      // ...and the page writes it into the fragment.
      expect(textOf(byKey('profile-note')), 'You rated us 5 stars');

      // Trama to native: an emit makes the page pop to the orders tab.
      await tapKey(
        tester,
        'profile-orders',
        expected: find.text('Order #5025'),
      );
      final shell = tester.state<ShellPageState>(find.byType(ShellPage));
      expect(shell.tab, 3);
      expect(run.host.errors, isEmpty);
    });

    testWidgets('errors: a 500 shows each screen fallback, an unhandled one '
        'reaches onError, latency shows progress', (tester) async {
      final run = AppRun();
      await run.launch(tester);
      // The catalog tab loads with the shell: its first page fails.
      server.faults = const TestFaults(status: 500, path: '/api/products');
      await run.signIn(tester);
      await openTab(tester, 'Catalog');
      await waitFor(tester, byKey('catalog-error'));
      server.faults = const TestFaults();
      await tapKey(tester, 'catalog-retry', expected: find.text('Bananas'));

      // A refresh that fails keeps the products and says so.
      server.faults = const TestFaults(status: 500, path: '/api/products');
      await openTab(tester, 'Home');
      await openTab(tester, 'Catalog');
      await waitFor(tester, byKey('catalog-stale'));
      expect(find.text('Bananas'), findsOneWidget);
      server.faults = const TestFaults();

      server.faults = const TestFaults(status: 500, path: '/api/categories');
      await openTab(tester, 'Home');
      await waitFor(tester, find.text('Categories are unavailable (500)'));
      server.faults = const TestFaults();
      await tapKey(tester, 'categories-retry', expected: find.text('Dairy'));
      expect(byKey('categories-failure'), findsNothing);
      expect(run.host.errors, isEmpty);

      // profile_card has no onError on purpose: the app hears it.
      server.faults = const TestFaults(status: 503, path: '/api/me');
      await tapKey(tester, 'open-profile', expected: byKey('profile-name'));
      await waitForController(tester);
      await tapKey(tester, 'profile-refresh');
      await waitFor(tester, find.byKey(const ValueKey('global-error')));
      final error = run.host.errors.single;
      expect(error.kind, ErrorKind.action);
      expect(error.message, contains('503'));
      await systemBack(tester);

      // A slow API: the product shows its progress bar while it waits.
      server.faults = const TestFaults(
        latency: Duration(milliseconds: 1500),
      );
      await openTab(tester, 'Catalog');
      await idle(tester, 2000);
      final started = DateTime.now();
      await tester.tap(find.text('Bananas').first);
      await waitFor(tester, find.byType(LinearProgressIndicator));
      await waitFor(tester, byKey('add-to-cart'));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(
        DateTime.now().difference(started),
        greaterThan(const Duration(milliseconds: 1400)),
      );
    });
  });
}

/// The price of 2 bananas and 1 strawberries, as the cart shows it.
String _money(AppRun run) {
  final cart = run.host.shared.read('cart.total')! as num;
  return (cart / 100).toStringAsFixed(2);
}
