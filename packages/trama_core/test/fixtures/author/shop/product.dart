import 'package:trama/widgets.dart';

import 'api.dart';

final id = param<String>('id');

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final price = param<num?>('price');
  late final quantity = state('quantity', 1);
  late final changed = state('changed', false);

  @override
  List<ParamRef<Object?>> get params => [id, price];

  @override
  Value<bool> get canPop => changed.not();

  @override
  Action get onPopRequest => Do.all([
    Do.push(const .id('shop/discard'), into: local('discard')),
    Return(local<bool?>('discard').eq(const .literal(true))),
  ]);

  @override
  Widget build() => Column(
    children: [
      Text('Product $id', key: const Key('title')),
      Text(
        subtotal(price.orElse(const .literal(0)), quantity).asText,
        key: const Key('subtotal'),
      ),
      FilledButton(
        key: const Key('plus'),
        onPressed: Do.all([
          quantity.set(quantity + const .literal(1)),
          changed.set(const .literal(true)),
        ]),
        child: const Text('+'),
      ),
      FilledButton(
        key: const Key('add'),
        onPressed: Handler(
          Do.all([
            // The flow tests drive this request without onError on purpose.
            // ignore: trama_lint/unhandled_request_error
            fetch(
              api,
              method: .post,
              path: '/cart/$id',
              body: .literal({'quantity': quantity}),
            ),
            Do.pop(quantity),
          ]),
        ),
        child: const Text('Add'),
      ),
    ],
  );
}
