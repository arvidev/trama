# Feeds in detail

| `feed(...)` | What it is |
|---|---|
| `by` | `.cursor` (`page.cursor`), `.page` (`page.page`, from `firstPage`) or `.offset` (`page.offset`) |
| `load` | the action of one page, ending with `Do.returns` |
| `pageSize` | `page.size`, 20 by default |
| `key` | the identity of an item, to drop repeated ones |
| `args` | more arguments, a `Map<String, Value<Object?>>` evaluated on each page (`page.arg('status')`) |
| `firstPage` | the first page number with `.page` |
| `autoload` | whether the first page loads when a list shows (default `true`) |

State: `orders.items`, `orders.status` (`idle`, `loading`, `ready`,
`loadingMore`, `refreshing`, `error`, `moreError`), `orders.end`,
`orders.error`, `orders.total`. Actions: `orders.loadMore()`,
`orders.refresh()`. The status is an `Expr<String>`:
`orders.status.eq(const .literal('ready'))`.

The scrollables take `feed:` and the slots `loading`, `error`, `empty`,
`end`, `loadingMore` and `moreError`; without them the components show a
progress indicator and a retry button.

## A filtered feed by page number

```dart
// screens/lib/products_by_status.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class ProductsByStatusScreen extends Screen {
  ProductsByStatusScreen() : super('shop/products_by_status');

  late final status = state('status', 'open');

  late final products = feed<Map<String, Object?>>(
    'products',
    by: .page,
    pageSize: 30,
    args: {'filter': status},
    key: (product) => product['id'],
    load: (page) {
      final r = local<HttpResult>('r');
      return Do.get(
        shopApi,
        '/products',
        query: {
          'page': page.page,
          'size': page.size,
          'status': page.arg('filter'),
        },
        into: r,
      ).then(
        Do.returns(
          .literal({'items': r.body['items'], 'total': r.body['total']}),
        ),
      );
    },
  );

  @override
  Widget build() => Column(
    children: [
      Row(
        children: [
          TextButton(
            onPressed: Do.set(
              status,
              const .literal('open'),
            ).then(products.refresh()),
            child: const Text('Open'),
          ),
          TextButton(
            onPressed: Do.set(
              status,
              const .literal('closed'),
            ).then(products.refresh()),
            child: const Text('Closed'),
          ),
        ],
      ),
      Text('${products.total} products'),
      Expanded(
        child: ListView(
          feed: products,
          error: const Center(child: Text('Could not load')),
          children: [
            ForEach(
              products.items,
              (product) => ListTile(title: Text('${product['name']}')),
              key: (product) => product['id'],
            ),
          ],
        ),
      ),
    ],
  );
}
```

Refresh the feed when a filter changes; with a search field, debounce
the refresh (`products.refresh().debounce(...)`).
