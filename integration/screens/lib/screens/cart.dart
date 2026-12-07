import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '_cart.dart';
import 'checkout.dart' as checkout;

/// Why the last change of the cart failed.
final failure = state<String?>('failure', null);

/// Reads the cart of the server into the shared state.
Action _sync() {
  final answer = local<HttpResult>('answer');
  return Do.get(marketApi, '/cart', into: answer)
      .onError((e) => Do.set(failure, 'Could not load the cart (${e.type})'))
      .then(Do.when(answer.ok, then: Do.set(cart, answer.body)));
}

/// Sets the quantity of the line [item] to [quantity]; zero removes it.
Action _setQuantity(Ref<Object?> item, Object quantity) {
  final answer = local<HttpResult>('changed');
  return Do.patch(
        marketApi,
        '/cart/items/${item['id']}',
        body: {'quantity': quantity},
        into: answer,
      )
      .onError((e) => Do.set(failure, 'Could not change the cart (${e.type})'))
      .then(Do.when(answer.ok, then: Do.set(cart, answer.body)));
}

/// The cart tab: the lines with their quantities, the total, a native
/// widget the shell puts in the `delivery` slot, and the checkout.
final Screen screen = Screen(
  id: 'market/cart',
  shared: [cart],
  onInit: _sync(),
  on: {'refresh': _sync()},
  build: () {
    final placed = local<Map<String, Object?>?>('placed');
    return Visibility(
      visible: cartCount > 0,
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
                      '${item['quantity']} × ${money(item['price'])}',
                    ),
                    trailing: Row(
                      mainAxisSize: .min,
                      children: [
                        IconButton(
                          onPressed: _setQuantity(
                            item,
                            item['quantity'].cast<num>() - 1,
                          ),
                          icon: const Icon(Icons.remove),
                        ),
                        IconButton(
                          onPressed: _setQuantity(
                            item,
                            item['quantity'].cast<num>() + 1,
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
            visible: failure.neq(null),
            child: Text(
              failure.orElse(''),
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
                    'Total ${money(cart['total'])}',
                    key: const Key('cart-total'),
                    style: const TextStyle.token('titleLarge'),
                  ),
                ),
                FilledButton(
                  key: const Key('go-checkout'),
                  onPressed: Do.push(checkout.screen, into: placed).then(
                    Do.when(
                      placed.neq(null),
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
  },
);
