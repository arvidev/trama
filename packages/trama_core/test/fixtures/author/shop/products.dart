import 'package:trama/widgets.dart';

import '../catalog.dart';
import 'api.dart';
import 'product.dart' as product;

final class ProductsScreen extends Screen {
  ProductsScreen() : super('shop/products');

  late final products = state<List<Object?>>('products', []);
  late final loading = state('loading', false);
  late final errorText = state<String?>('errorText', null);
  late final cart = state('cart', 0);
  late final load = NamedAction<List<Object?>>(
    'load',
    build: (_) {
      final response = local<Map<String, Object?>>('response');
      return Do.all([
        loading.set(const .literal(true)),
        fetch(
          api,
          path: '/products',
          query: {'page': const .literal(1)},
          result: response,
          onError: errorText.set(error['message'].cast()),
          whenComplete: loading.set(const .literal(false)),
        ),
        Return(response['body']),
      ]);
    },
  );

  @override
  Action get onInit => Do.all([
    load({}, result: local('list')),
    products.set(local('list')),
  ]);

  @override
  Map<String, Action> get on => {
    'refresh': Handler(
      Do.all([
        load({}, result: local('list')),
        products.set(local('list')),
      ]),
      policy: .restart,
    ),
  };

  @override
  Widget build() => Column(
    children: [
      Text(itemsLabel(cart).asText, key: const Key('cart')),
      Visibility(
        visible: errorText.isNotNull,
        child: Text(errorText.orElse(const .literal('')).asText),
      ),
      // The flow tests check the list without a key on purpose.
      // ignore: trama_lint/missing_foreach_key
      ForEach(
        products,
        (item) => InfoCard(
          title: item['name'].asText,
          onTap: Do.all([
            Do.push(
              product.ProductScreen(),
              params: {'id': item['id']},
              into: local('quantity'),
            ),
            If(
              local<int?>('quantity').isNotNull,
              then: cart.set(cart + local<int>('quantity')),
            ),
          ]),
        ),
      ),
    ],
  );
}
