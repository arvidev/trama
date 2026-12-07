import 'package:example_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import 'product.dart' as product;

final products = state<List<Object?>>('products', []);
final loading = state('loading', false);
final failure = state<String?>('failure', null);
final cart = state('cart', 0);
final query = state('query', '');

final cartLabel = DocFunction<String>(
  'cartLabel',
  (Expr<num> n) => when(
    n.eq(0),
    'Your cart is empty',
    when(n.eq(1), '1 item in your cart', '$n items in your cart'),
  ),
);

final load = NamedAction<List<Object?>>(
  'load',
  params: ['q'],
  build: (p) {
    final response = local<HttpResult>('response');
    return Do.set(loading, true)
        .then(Do.set(failure, null))
        .then(
          Do.get(
            shopApi,
            '/products',
            query: {'q': p<String>('q')},
            into: response,
          ),
        )
        .onError(
          (e) => Do.set(
            failure,
            when(
              e.status.neq(null),
              'Could not load products (${e.type} ${e.status})',
              'Could not load products (${e.type})',
            ),
          ),
        )
        .whenComplete(Do.set(loading, false))
        .then(Do.returns(response.body.orElse(const <Object?>[])));
  },
);

final list = local<List<Object?>?>('list');
final quantity = local<int?>('quantity');

final reload = Do.run(load, {'q': query}, list).then(Do.set(products, list));

final Screen screen = Screen(
  id: 'shop/catalog',
  onInit: reload,
  on: {'refresh': reload.policy(.restart)},
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          cartLabel(cart),
          key: const Key('cart'),
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        TextField(
          key: const Key('search'),
          bind: query,
          decoration: const InputDecoration(labelText: 'Search'),
          onChanged: reload.debounce(
            const Duration(milliseconds: 300),
            policy: .restart,
          ),
        ),
        Visibility(visible: loading, child: const LinearProgressIndicator()),
        Visibility(
          visible: failure.neq(null),
          child: Text(
            failure.orElse(''),
            key: const Key('failure'),
            style: const TextStyle(color: Color(0xFFB00020)),
          ),
        ),
        ForEach(
          products,
          (item) => ShopCard(
            title: item['name'],
            subtitle: money(item['price']),
            onTap:
                Do.push(
                  product.screen,
                  params: {
                    'id': item['id'],
                    'name': item['name'],
                    'price': item['price'],
                  },
                  into: quantity,
                ).then(
                  Do.when(
                    quantity.neq(null),
                    then: Do.set(
                      cart,
                      cart + quantity,
                    ).then(toast('Added $quantity × ${item['name']}')),
                  ),
                ),
          ),
          key: (item) => item['id'],
        ),
      ],
    ),
  ),
);
