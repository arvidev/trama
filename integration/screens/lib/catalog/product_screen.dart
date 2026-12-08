import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '../cart/cart_state.dart';

/// A product: its details, how long the delivery takes (the component
/// `market.deliveryEta`, which app 1.0 does not have) and a quantity to add
/// to the shared cart. Pops the quantity added.
final class ProductScreen extends Screen {
  ProductScreen() : super('market/product');

  /// The id of the product, such as `p07`.
  late final productId = param<String>('id');

  /// The product of `GET /products/<id>`.
  late final product = state<Map<String, Object?>?>('product', null);

  /// How many to add.
  late final quantity = state('quantity', 1);

  /// Why the product did not load, or could not be added.
  late final failure = state<String?>('failure', null);

  /// While a request runs.
  late final busy = state('busy', false);

  @override
  List<ParamRef<Object?>> get params => [productId];

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Action get onInit => _load();

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Visibility(visible: busy, child: const LinearProgressIndicator()),
        Visibility(
          visible: failure.isNotNull,
          child: Text(
            failure.orElse(const .literal('')).asText,
            key: const Key('product-failure'),
            style: const TextStyle(color: Color.token('error')),
          ),
        ),
        Visibility(
          visible: product.isNotNull,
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
                '${money((product['price'].orElse(const .literal(0))).cast())} / ${product['unit']}',
                key: const Key('product-price'),
              ),
              DeliveryEta(
                minutes: product
                    .field<int>('etaMinutes')
                    .orElse(const .literal(30)),
              ),
              Text('${product['description']}'),
              Row(
                mainAxisAlignment: .center,
                spacing: 16,
                children: [
                  IconButton(
                    key: const Key('less'),
                    enabled: quantity > const .literal(1),
                    onPressed: Do.set(quantity, quantity - const .literal(1)),
                    icon: const Icon(Icons.remove),
                  ),
                  Text('$quantity', key: const Key('quantity')),
                  IconButton(
                    key: const Key('more'),
                    onPressed: Do.set(quantity, quantity + const .literal(1)),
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
                  '${money(product['price'].cast<num>().orElse(const .literal(0)) * quantity)}',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Action _load() {
    final answer = local<HttpResult>('answer');
    return Do.set(busy, const .literal(true))
        .then(Do.get(marketApi, '/products/$productId', into: answer))
        .onError(
          (e) => Do.set(
            failure,
            .literal('Could not load the product (${e.type})'),
          ),
        )
        .whenComplete(Do.set(busy, const .literal(false)))
        .then(Do.when(answer.ok, then: Do.set(product, answer.body)));
  }

  Action _add() {
    final added = local<HttpResult>('added');
    return Do.set(busy, const .literal(true))
        .then(
          Do.post(
            marketApi,
            '/cart/items',
            body: .literal({'productId': productId, 'quantity': quantity}),
            into: added,
          ),
        )
        .onError(
          (e) => Do.set(failure, .literal('Could not add: ${e.message}')),
        )
        .whenComplete(Do.set(busy, const .literal(false)))
        .then(
          Do.when(
            added.ok,
            then: Do.set(cart, added.body).then(Do.pop(quantity)),
          ),
        );
  }
}
