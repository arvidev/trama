/// Two trama fragments of the hybrid cart page, written with the DSL in
/// the app (they could come from the server the same way).
///
/// Both declare the state `cart` and list it in `shared`: alone, each one
/// has its own cart; under a `TramaSharedScope`, they read and write the
/// same one, together with the native widgets of the page.
library;

import 'package:trama/trama.dart' show TramaDocument;
import 'package:trama/widgets.dart';

/// The cart both fragments share, with its initial value.
final cart = state<Map<String, Object?>>('cart', {
  'count': 0,
  'total': 0,
  'coupon': '',
});

/// How many items the cart holds.
final _count = cart['count'].cast<num>();

/// What the items cost.
final _total = cart['total'].cast<num>();

/// The products the items fragment lists.
const products = [
  ('Coffee', 12),
  ('Tea', 8),
  ('Cake', 15),
  ('Juice', 9),
  ('Bread', 5),
  ('Cheese', 22),
  ('Honey', 18),
  ('Jam', 11),
];

/// The id of the node with the list of products, for `controller.call`.
const productListId = 'products';

/// The summary: what the cart holds, and a `hostSlot` the page fills with
/// a native widget.
final summaryScreen = Screen(
  id: 'local/cart_summary',
  shared: [cart],
  build: () => Padding(
    padding: const .all(16),
    child: Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Text(
          '${cart['count']} items, total ${cart['total']}',
          key: const Key('summary'),
          style: const TextStyle(fontSize: 18, fontWeight: .bold),
        ),
        Text(
          when(
            cart['coupon'].eq(''),
            'No coupon',
            'Coupon ${cart['coupon']}',
          ),
          key: const Key('coupon'),
        ),
        const HostSlot(
          name: 'promo',
          child: Text('No offers today', key: Key('no-promo')),
        ),
      ],
    ),
  ),
);

/// The items: a list of products that adds to the cart, and a checkout
/// button that tells the page with `emit`.
final itemsScreen = Screen(
  id: 'local/cart_items',
  shared: [cart],
  build: () => Column(
    children: [
      Expanded(
        child: ListView(
          key: const Key(productListId),
          children: [
            for (final (name, price) in products)
              Padding(
                padding: const .symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text('$name · $price')),
                    TextButton(
                      key: Key('add-$name'),
                      onPressed: Do.set(
                        _count,
                        _count + 1,
                      ).then(Do.set(_total, _total + price)),
                      child: const Text('Add'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const .all(16),
        child: FilledButton(
          key: const Key('checkout'),
          enabled: _count > 0,
          onPressed: Do.emit('cart.checkout', cart['total']),
          child: const Text('Checkout'),
        ),
      ),
    ],
  ),
);

/// [summaryScreen] as a document, parsed once.
final summaryDocument = TramaDocument.parse(summaryScreen.toJson());

/// [itemsScreen] as a document, parsed once.
final itemsDocument = TramaDocument.parse(itemsScreen.toJson());
