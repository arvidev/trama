import 'package:market_contracts/contracts.dart';
import 'package:market_screens/screens/cart.dart' as cart;
import 'package:market_screens/screens/catalog.dart' as catalog;
import 'package:market_screens/screens/checkout.dart' as checkout;
import 'package:market_screens/screens/feedback.dart' as feedback;
import 'package:market_screens/screens/home.dart' as home;
import 'package:market_screens/screens/home_banner.dart' as home_banner;
import 'package:market_screens/screens/home_recommendations.dart'
    as home_recommendations;
import 'package:market_screens/screens/login.dart' as login;
import 'package:market_screens/screens/order_detail.dart' as order_detail;
import 'package:market_screens/screens/orders.dart' as orders;
import 'package:market_screens/screens/product.dart' as product;
import 'package:market_screens/screens/profile_card.dart' as profile_card;
import 'package:test/test.dart';
import 'package:trama/export.dart';

/// Every screen of the package, as `trama export` finds them.
final entries = [
  ScreenEntry('lib/screens/cart.dart', () => cart.screen),
  ScreenEntry('lib/screens/catalog.dart', () => catalog.screen),
  ScreenEntry('lib/screens/checkout.dart', () => checkout.screen),
  ScreenEntry('lib/screens/feedback.dart', () => feedback.screen),
  ScreenEntry('lib/screens/home.dart', () => home.screen),
  ScreenEntry('lib/screens/home_banner.dart', () => home_banner.screen),
  ScreenEntry(
    'lib/screens/home_recommendations.dart',
    () => home_recommendations.screen,
  ),
  ScreenEntry('lib/screens/login.dart', () => login.screen),
  ScreenEntry('lib/screens/order_detail.dart', () => order_detail.screen),
  ScreenEntry('lib/screens/orders.dart', () => orders.screen),
  ScreenEntry('lib/screens/product.dart', () => product.screen),
  ScreenEntry('lib/screens/profile_card.dart', () => profile_card.screen),
];

void main() {
  final plan = ExportPlanner(
    catalog: marketCatalog,
    base: basicCatalog,
  ).plan(entries);
  final documents = {for (final s in plan.screens) s.id: s.document};

  test('every screen exports without diagnostics', () {
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(documents.keys, hasLength(entries.length));
  });

  test('the password is marked sensitive in the document', () {
    expect(documents['market/login']!.sensitive, contains('password'));
  });

  test('the screens that change the cart share it', () {
    for (final id in [
      'market/cart',
      'market/catalog',
      'market/checkout',
      'market/product',
      'market/home_recommendations',
    ]) {
      expect(documents[id]!.shared, contains('cart'), reason: id);
    }
  });

  test('only market/product needs market.deliveryEta', () {
    final manifest = plan.manifest!;
    final needing = [
      for (final entry in manifest.screens)
        if (entry.candidates.first.requires.components.containsKey(
          deliveryEta.name,
        ))
          entry.id,
    ];
    expect(needing, ['market/product']);
  });

  test('the checkout guards its exit and the catalog and orders page', () {
    expect(documents['market/checkout']!.guardsPop, isTrue);
    expect(documents['market/catalog']!.feeds.keys, ['products']);
    expect(documents['market/orders']!.feeds.keys, ['orders']);
  });
}
