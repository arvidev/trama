import 'package:market_screens/market_module.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  final module = MarketModule();
  final plan = planModule(module);
  final documents = {for (final s in plan.screens) s.id: s.document};

  test('every screen exports without diagnostics', () {
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(documents.keys, hasLength(module.screens.length));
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
          'market.deliveryEta',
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
