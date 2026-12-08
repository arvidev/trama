import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// `market/product` as release 1.0 of the app shipped it: the delivery time
/// is a plain text, since `market.deliveryEta` came with app 2.0.
final class ProductScreen extends Screen {
  ProductScreen() : super('market/product');

  /// The id of the product.
  late final productId = param<String>('id');

  /// The product of `GET /products/<id>`.
  late final product = state<Map<String, Object?>?>('product', null);

  /// The cart shared with the rest of the app.
  late final cart = state<Map<String, Object?>>('cart', {
    'items': <Object?>[],
    'count': 0,
    'total': 0,
  });

  /// Why a request failed.
  late final failure = state<String?>('failure', null);

  @override
  List<ParamRef<Object?>> get params => [productId];

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Action get onInit => _load();

  @override
  Widget build() => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          '${product['name'].orElse(const .literal(''))}',
          key: const Key('product-name'),
          style: const TextStyle.token('headlineSmall'),
        ),
        Text(
          '${money((product['price'].orElse(const .literal(0))).cast())} / ${product['unit']}',
        ),
        Text(
          'Delivery in about ${product['etaMinutes'].orElse(const .literal(30))} min',
          key: const Key('legacy-eta'),
        ),
        Visibility(
          visible: failure.isNotNull,
          child: Text(
            failure.orElse(const .literal('')).asText,
            key: const Key('product-failure'),
          ),
        ),
        FilledButton(
          key: const Key('add-to-cart'),
          onPressed: _add(),
          child: const Text('Add 1 to the cart'),
        ),
      ],
    ),
  );

  Action _load() {
    final answer = local<HttpResult>('answer');
    return Do.get(marketApi, '/products/$productId', into: answer)
        .onError(
          (e) => Do.set(
            failure,
            .literal('Could not load the product (${e.type})'),
          ),
        )
        .then(Do.when(answer.ok, then: Do.set(product, answer.body)));
  }

  Action _add() {
    final added = local<HttpResult>('added');
    return Do.post(
          marketApi,
          '/cart/items',
          body: .literal({'productId': productId, 'quantity': 1}),
          into: added,
        )
        .onError(
          (e) => Do.set(failure, .literal('Could not add: ${e.message}')),
        )
        .then(
          Do.when(
            added.ok,
            then: Do.set(cart, added.body).then(Do.pop(const .literal(1))),
          ),
        );
  }
}
