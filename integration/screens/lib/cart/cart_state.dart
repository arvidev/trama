import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// The cart, as `GET /cart` answers it. Every screen that shows or changes
/// it lists it in `shared`: under the `TramaSharedScope` of the app they all
/// read and write the same one, and the native badge of the shell follows
/// it.
final cart = state<Map<String, Object?>>('cart', {
  'items': <Object?>[],
  'count': 0,
  'total': 0,
});

/// How many items the cart holds.
Expr<num> get cartCount => cart['count'].cast<num>();

/// Adds [quantity] of [productId] to the cart and keeps the answer, with
/// a toast either way. [name] is what the toast says.
Action addToCart(Object productId, Object name, {Object quantity = 1}) {
  final added = local<HttpResult>('added');
  return Do.post(
        marketApi,
        '/cart/items',
        body: .literal({'productId': productId, 'quantity': quantity}),
        into: added,
      )
      .onError((e) => ShowToast(message: 'Could not add $name (${e.type})'))
      .then(
        Do.when(
          added.ok,
          then: Do.set(
            cart,
            added.body,
          ).then(ShowToast(message: 'Added $name')),
        ),
      );
}
