import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import 'cart_state.dart';
import 'checkout_screen.dart';

/// The cart tab: the lines with their quantities, the total, a native
/// widget the shell puts in the `delivery` slot, and the checkout.
final class CartScreen extends Screen {
  CartScreen() : super('market/cart');

  /// Why the last change of the cart failed.
  late final failure = state<String?>('failure', null);

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Action get onInit => _sync();

  @override
  Map<String, Action> get on => {'refresh': _sync()};

  @override
  Widget build() {
    final placed = local<Map<String, Object?>?>('placed');
    return Visibility(
      visible: cartCount > const .literal(0),
      replacement: const Center(
        child: Padding(
          padding: .all(32),
          child: Text(
            'Your cart is empty',
            key: Key('cart-empty'),
            style: TextStyle.token('titleMedium'),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Expanded(
            child: ListView(
              key: const Key('cart-lines'),
              padding: const .all(16),
              children: [
                ForEach(
                  cart['items'].cast<List<Object?>>(),
                  (item) => ListTile(
                    title: Text('${item['name']}'),
                    subtitle: Text(
                      '${item['quantity']} × ${money((item['price']).cast())}',
                    ),
                    trailing: Row(
                      mainAxisSize: .min,
                      children: [
                        IconButton(
                          onPressed: _setQuantity(
                            item,
                            item['quantity'].cast<num>() - const .literal(1),
                          ),
                          icon: const Icon(Icons.remove),
                        ),
                        IconButton(
                          onPressed: _setQuantity(
                            item,
                            item['quantity'].cast<num>() + const .literal(1),
                          ),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),
                  key: (item) => item['id'],
                ),
              ],
            ),
          ),
          Visibility(
            visible: failure.isNotNull,
            child: Text(
              failure.orElse(const .literal('')).asText,
              key: const Key('cart-failure'),
              style: const TextStyle(color: Color.token('error')),
            ),
          ),
          const HostSlot(
            name: 'delivery',
            child: Padding(
              padding: .symmetric(horizontal: 16),
              child: Text('Standard delivery', key: Key('delivery-default')),
            ),
          ),
          Padding(
            padding: const .all(16),
            child: Row(
              spacing: 16,
              children: [
                Expanded(
                  child: Text(
                    'Total ${money((cart['total']).cast())}',
                    key: const Key('cart-total'),
                    style: const TextStyle.token('titleLarge'),
                  ),
                ),
                FilledButton(
                  key: const Key('go-checkout'),
                  onPressed: Do.push(CheckoutScreen(), into: placed).then(
                    Do.when(
                      placed.isNotNull,
                      then: Do.emit('order.placed', placed),
                    ),
                  ),
                  child: const Text('Checkout'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Reads the cart of the server into the shared state.
  Action _sync() {
    final answer = local<HttpResult>('answer');
    return Do.get(marketApi, '/cart', into: answer)
        .onError(
          (e) =>
              Do.set(failure, .literal('Could not load the cart (${e.type})')),
        )
        .then(Do.when(answer.ok, then: Do.set(cart, answer.body)));
  }

  /// Sets the quantity of the line [item] to [quantity]; zero removes it.
  Action _setQuantity(Ref<Object?> item, Object quantity) {
    final answer = local<HttpResult>('changed');
    return Do.patch(
          marketApi,
          '/cart/items/${item['id']}',
          body: .literal({'quantity': quantity}),
          into: answer,
        )
        .onError(
          (e) => Do.set(
            failure,
            .literal('Could not change the cart (${e.type})'),
          ),
        )
        .then(Do.when(answer.ok, then: Do.set(cart, answer.body)));
  }
}
