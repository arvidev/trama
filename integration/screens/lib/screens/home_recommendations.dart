import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '_cart.dart';
import 'product.dart' as product;

/// The products of `GET /home/recommendations`.
final picks = state<List<Object?>>('picks', []);

/// Whether the request is running.
final loading = state('loading', true);

Action _load() {
  final answer = local<HttpResult>('answer');
  return Do.get(marketApi, '/home/recommendations', into: answer)
      .onErrorDo(Do.nothing)
      .whenComplete(Do.set(loading, false))
      .then(Do.when(answer.ok, then: Do.set(picks, answer.body['items'])));
}

/// A deferred part of the home: four products picked for the user. It
/// shares the cart with the rest of the app.
final screen = Screen(
  id: 'market/home_recommendations',
  shared: [cart],
  onInit: _load(),
  build: () => Column(
    crossAxisAlignment: .stretch,
    spacing: 8,
    children: [
      Visibility(visible: loading, child: const LinearProgressIndicator()),
      ForEach(
        picks,
        (item) => ProductCard(
          title: item['name'],
          price: item['price'],
          unit: item['unit'],
          badge: item['badge'],
          color: item['color'],
          onTap: Do.push(product.screen, params: {'id': item['id']}),
          onAdd: addToCart(item['id'], item['name']),
        ),
        key: (item) => item['id'],
      ),
    ],
  ),
);
