# Services (HTTP)

A service is an API the screens call by name. The screen gives the
`ServiceSpec` and a path relative to it; the app decides the host, the
headers and the token, and registers a `TramaService` for the spec.

## In the screen

```dart
// screens/lib/cart_actions.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class CartActionsScreen extends Screen {
  CartActionsScreen() : super('shop/cart_actions');

  late final items = state<List<Object?>>('items', []);
  late final failure = state<String?>('failure', null);
  late final saving = state('saving', false);

  @override
  Widget build() => FilledButton(
    onPressed: _addItem('p1'),
    child: const Text('Add to cart'),
  );

  Action _addItem(String sku) {
    final added = local<HttpResult>('added');
    return Do.set(saving, const .literal(true))
        .then(
          Do.post(
            shopApi,
            '/cart/items',
            body: .literal({'sku': sku, 'quantity': 1}),
            into: added,
          ),
        )
        .onError(
          (e) => Do.when(
            e.isHttp.and(e.status.eq(const .literal(409))),
            then: Do.set(failure, const .literal('Out of stock')),
            orElse: Do.set(failure, e.message),
          ),
        )
        .whenComplete(Do.set(saving, const .literal(false)))
        .then(
          Do.when(
            added.ok,
            then: Do.set(items, added.body['items'].cast()),
          ),
        );
  }
}
```

- `Do.get(api, path, query: {...}, headers: {...}, into: r)`,
  `Do.post`/`put`/`patch(api, path, body: ..., into: r)`,
  `Do.delete(api, path)`. `query:` and `headers:` are
  `Map<String, Value<Object?>>` (`{'q': query, 'page': const
  .literal(1)}`); `body:` is a `Value<Object?>`: a state as it is, or
  `.literal({...})` with expressions inside.
- A 2xx answer lands in `into:` as `HttpResult`: `r.status`, `r.body`,
  `r.headers`, `r.ok`.
- Another status fails with `e.type == 'http'` and `e.status`, `e.body`;
  an exception of the service is `network`; a deadline is `timeout`.
- After a handled failure `r` is `null`: read it only under
  `Do.when(r.ok, then: ...)` or `Do.when(r.isNotNull, ...)`. The lint rules `unhandled_request_error` and
  `result_after_on_error` catch both mistakes.
- Paths never leave the service (no host, `..`, `?` or `#`); the query
  goes in `query:`.

## The contract and the app

The spec lives in the contracts and in their `TramaCatalog`:
`const shopApi = ServiceSpec('shop.api')` (with `timeout:` and
`sensitive: true` when needed). The app registers the implementation in
`buildTrama()`: `..service(shopApi, HttpTramaService(Uri.parse(
'https://api.example.com')))` (`package:trama_core/io.dart`), and adds
authentication with a `ServiceMiddleware`, so screens never see a token.
Tests use `FakeService` (see `trama-testing`).
