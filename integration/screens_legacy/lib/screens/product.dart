import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// The id of the product.
final id = param<String>('id');

/// The product of `GET /products/<id>`.
final product = state<Map<String, Object?>?>('product', null);

/// The cart shared with the rest of the app.
final cart = state<Map<String, Object?>>('cart', {
  'items': <Object?>[],
  'count': 0,
  'total': 0,
});

/// Why a request failed.
final failure = state<String?>('failure', null);

Action _load() {
  final answer = local<HttpResult>('answer');
  return Do.get(marketApi, '/products/$id', into: answer)
      .onError((e) => Do.set(failure, 'Could not load the product (${e.type})'))
      .then(Do.when(answer.ok, then: Do.set(product, answer.body)));
}

Action _add() {
  final added = local<HttpResult>('added');
  return Do.post(
        marketApi,
        '/cart/items',
        body: {'productId': id, 'quantity': 1},
        into: added,
      )
      .onError((e) => Do.set(failure, 'Could not add: ${e.message}'))
      .then(Do.when(added.ok, then: Do.set(cart, added.body).then(Do.pop(1))));
}

/// `market/product` as release 1.0 of the app shipped it: the delivery time
/// is a plain text, since `market.deliveryEta` came with app 2.0.
final screen = Screen(
  id: 'market/product',
  params: [id],
  shared: [cart],
  onInit: _load(),
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          '${product['name'].orElse('')}',
          key: const Key('product-name'),
          style: const TextStyle.token('headlineSmall'),
        ),
        Text('${money(product['price'].orElse(0))} / ${product['unit']}'),
        Text(
          'Delivery in about ${product['etaMinutes'].orElse(30)} min',
          key: const Key('legacy-eta'),
        ),
        Visibility(
          visible: failure.neq(null),
          child: Text(failure.orElse(''), key: const Key('product-failure')),
        ),
        FilledButton(
          key: const Key('add-to-cart'),
          onPressed: _add(),
          child: const Text('Add 1 to the cart'),
        ),
      ],
    ),
  ),
);
