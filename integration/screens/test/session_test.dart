// The screens of Tramarket running without Flutter, against the same
// in-memory back end the Docker server runs.
import 'dart:convert';

import 'package:market_screens/catalog/catalog_screen.dart';
import 'package:market_screens/catalog/product_screen.dart';
import 'package:market_screens/home/home_screen.dart';
import 'package:market_screens/orders/order_detail_screen.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('the product loads, adds three to the cart and pops 3', () async {
    final screen = OpenedScreen(ProductScreen(), params: {'id': 'p07'});
    await screen.start();
    expect(screen.session.read('product.name'), 'Pears');

    await screen.fire('more', 'pressed');
    await screen.fire('more', 'pressed');
    await screen.fire('add-to-cart', 'pressed');

    expect(screen.session.read('cart.count'), 3);
    expect(screen.navigator.popped, [3]);
    expect(screen.errors, isEmpty);
  });

  test('an unknown product shows the failure and keeps the screen', () async {
    final screen = OpenedScreen(
      ProductScreen(),
      params: {'id': 'nope'},
    );
    await screen.start();
    expect(screen.session.read('product'), isNull);
    expect(
      screen.session.read('failure'),
      'Could not load the product (http)',
    );
    expect(screen.session.read('busy'), isFalse);
  });

  test('the catalog pages the products of a category', () async {
    final screen = OpenedScreen(
      CatalogScreen(),
      params: {'category': 'bakery'},
    );
    await screen.start();
    expect(screen.session.read('category'), 'bakery');
    final firstPage = screen.api.requests.single;
    expect(firstPage.query, containsPair('category', 'bakery'));
    expect(firstPage.query, containsPair('limit', '12'));
    expect(screen.errors, isEmpty);
  });

  test('a refused categories request shows a line, not an error', () async {
    final screen = OpenedScreen(HomeScreen());
    screen.backend.sessions.clear();
    await screen.start();
    expect(
      screen.session.read('failure'),
      'Categories are unavailable (401)',
    );
    expect(screen.errors, isEmpty);
  });

  test('cancelling a delivered order shows the 409 of the server', () async {
    final screen = OpenedScreen(
      OrderDetailScreen(),
      params: {'orderId': 'o5001'},
    );
    screen.navigator.answer('dialog', (_) => true);
    await screen.start();
    expect(screen.session.read('order.status'), 'delivered');
    await screen.fire('cancel-order', 'pressed');
    expect(
      screen.session.read('failure'),
      'A delivered order cannot be cancelled',
    );
    expect(screen.navigator.popped, isEmpty);
  });

  test('cancelling an order being prepared pops true', () async {
    final screen = OpenedScreen(
      OrderDetailScreen(),
      params: {'orderId': 'o5025'},
    );
    screen.navigator.answer('dialog', (_) => true);
    await screen.start();
    expect(screen.session.read('order.status'), 'preparing');
    await screen.fire('cancel-order', 'pressed');
    expect(screen.navigator.popped, [true]);
    expect(screen.backend.orders.values.first.first['status'], 'cancelled');
    expect(screen.errors, isEmpty, reason: '${screen.errors}');
  });

  test('the screens never name a host or a token', () {
    final json = jsonEncode(ProductScreen().toJson());
    expect(json, isNot(contains('authorization')));
    expect(json, isNot(contains('localhost')));
  });
}
