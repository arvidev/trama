import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '../cart/cart_state.dart';
import '../catalog/product_screen.dart';

/// A deferred part of the home: four products picked for the user. It
/// shares the cart with the rest of the app.
final class HomeRecommendationsScreen extends Screen {
  HomeRecommendationsScreen() : super('market/home_recommendations');

  /// The products of `GET /home/recommendations`.
  late final picks = state<List<Object?>>('picks', []);

  /// Whether the request is running.
  late final loading = state('loading', true);

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Action get onInit => _load();

  @override
  Widget build() => Column(
    crossAxisAlignment: .stretch,
    spacing: 8,
    children: [
      Visibility(visible: loading, child: const LinearProgressIndicator()),
      ForEach(
        picks,
        (item) => ProductCard(
          title: item['name'].asText,
          price: item.field<int>('price'),
          unit: item['unit'].asText,
          badge: item['badge'].asText,
          color: item.field<String>('color'),
          onTap: Do.push(ProductScreen(), params: {'id': item['id']}),
          onAdd: addToCart(item['id'], item['name']),
        ),
        key: (item) => item['id'],
      ),
    ],
  );

  Action _load() {
    final answer = local<HttpResult>('answer');
    return Do.get(marketApi, '/home/recommendations', into: answer)
        .onErrorDo(Do.nothing)
        .whenComplete(Do.set(loading, const .literal(false)))
        .then(Do.when(answer.ok, then: Do.set(picks, answer.body['items'])));
  }
}
