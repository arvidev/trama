import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '_cart.dart';

/// The id of the product, such as `p07`.
final id = param<String>('id');

/// The product of `GET /products/<id>`.
final product = state<Map<String, Object?>?>('product', null);

/// How many to add.
final quantity = state('quantity', 1);

/// Why the product did not load, or could not be added.
final failure = state<String?>('failure', null);

/// While a request runs.
final busy = state('busy', false);

Action _load() {
  final answer = local<HttpResult>('answer');
  return Do.set(busy, true)
      .then(Do.get(marketApi, '/products/$id', into: answer))
      .onError((e) => Do.set(failure, 'Could not load the product (${e.type})'))
      .whenComplete(Do.set(busy, false))
      .then(Do.when(answer.ok, then: Do.set(product, answer.body)));
}

Action _add() {
  final added = local<HttpResult>('added');
  return Do.set(busy, true)
      .then(
        Do.post(
          marketApi,
          '/cart/items',
          body: {'productId': id, 'quantity': quantity},
          into: added,
        ),
      )
      .onError((e) => Do.set(failure, 'Could not add: ${e.message}'))
      .whenComplete(Do.set(busy, false))
      .then(
        Do.when(
          added.ok,
          then: Do.set(cart, added.body).then(Do.pop(quantity)),
        ),
      );
}

/// A product: its details, how long the delivery takes (the component
/// `market.deliveryEta`, which app 1.0 does not have) and a quantity to add
/// to the shared cart. Pops the quantity added.
final Screen screen = Screen(
  id: 'market/product',
  params: [id],
  shared: [cart],
  onInit: _load(),
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Visibility(visible: busy, child: const LinearProgressIndicator()),
        Visibility(
          visible: failure.neq(null),
          child: Text(
            failure.orElse(''),
            key: const Key('product-failure'),
            style: const TextStyle(color: Color.token('error')),
          ),
        ),
        Visibility(
          visible: product.neq(null),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 12,
            children: [
              Text(
                '${product['name']}',
                key: const Key('product-name'),
                style: const TextStyle.token('headlineSmall'),
              ),
              Text(
                '${money(product['price'].orElse(0))} / ${product['unit']}',
                key: const Key('product-price'),
              ),
              DeliveryEta(minutes: product['etaMinutes'].orElse(30)),
              Text('${product['description']}'),
              Row(
                mainAxisAlignment: .center,
                spacing: 16,
                children: [
                  IconButton(
                    key: const Key('less'),
                    enabled: quantity > 1,
                    onPressed: Do.set(quantity, quantity - 1),
                    icon: const Icon(Icons.remove),
                  ),
                  Text('$quantity', key: const Key('quantity')),
                  IconButton(
                    key: const Key('more'),
                    onPressed: Do.set(quantity, quantity + 1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              FilledButton(
                key: const Key('add-to-cart'),
                enabled: busy.not(),
                onPressed: _add(),
                child: Text(
                  'Add $quantity for '
                  '${money(product['price'].cast<num>().orElse(0) * quantity)}',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);
