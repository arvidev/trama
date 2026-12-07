import 'package:example_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final id = param<String>('id');
final name = param<String>('name');
final price = param<num>('price');
final quantity = state('quantity', 1);
final sending = state('sending', false);
final failure = state<String?>('failure', null);

final subtotal = DocFunction<num>(
  'subtotal',
  (Expr<num> unit, Expr<num> count) => unit * count,
);

final added = local<HttpResult>('added');

final Screen screen = Screen(
  id: 'shop/product',
  params: [id, name, price],
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          name,
          key: const Key('name'),
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Text(
          'Subtotal: ${money(subtotal(price, quantity))}',
          key: const Key('subtotal'),
        ),
        Row(
          mainAxisAlignment: .center,
          spacing: 16,
          children: [
            OutlinedButton(
              key: const Key('less'),
              enabled: quantity > 1,
              onPressed: Do.set(quantity, quantity - 1),
              child: const Text('−'),
            ),
            Text('$quantity', key: const Key('quantity')),
            FilledButton(
              key: const Key('more'),
              onPressed: Do.set(quantity, quantity + 1),
              child: const Text('+'),
            ),
          ],
        ),
        Visibility(
          visible: failure.neq(null),
          child: Text(
            failure.orElse(''),
            key: const Key('failure'),
            style: const TextStyle(color: Color(0xFFB00020)),
          ),
        ),
        FilledButton(
          key: const Key('add'),
          enabled: sending.not(),
          onPressed: Do.set(sending, true)
              .then(Do.set(failure, null))
              .then(
                Do.post(
                  shopApi,
                  '/cart/$id',
                  body: {'quantity': quantity},
                  into: added,
                ),
              )
              .onError((e) => Do.set(failure, 'Could not add: ${e.message}'))
              .whenComplete(Do.set(sending, false))
              .then(Do.when(added.ok, then: Do.pop(quantity))),
          child: const Text('Add to cart'),
        ),
      ],
    ),
  ),
);
