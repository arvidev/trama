---
title: Load a list page by page
description: A lazy list fed by a service, with pull to refresh, an empty state and the next page loaded near the end.
---

# Load a list page by page

**Goal:** a list of orders that loads 20 at a time from a service, with
pull to refresh and a message when there are none.

```dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class OrdersScreen extends Screen {
  OrdersScreen() : super('shop/orders');

  late final orders = feed<Map<String, Object?>>(
    'orders',
    by: .cursor,
    key: (order) => order['id'],
    load: (page) {
      final r = local<HttpResult>('r');
      return Do.get(
        shopApi,
        '/orders',
        query: {'cursor': page.cursor, 'limit': page.size},
        into: r,
      ).then(
        Do.returns(.literal({'items': r.body['data'], 'next': r.body['next']})),
      );
    },
  );

  @override
  Widget build() => RefreshIndicator(
    onRefresh: orders.refresh(),
    child: ListView(
      feed: orders,
      empty: const Center(child: Text('No orders')),
      children: [
        ForEach(
          orders.items,
          (order) => ListTile(title: Text('${order['number']}')),
          key: (order) => order['id'],
        ),
      ],
    ),
  );
}
```

| Piece | What it does |
|---|---|
| `feed(..., by: .cursor)` | the next page starts at the `next` of the previous one; a `null` `next` is the end |
| `load: (page) => ...` | the action of one page, ending with `Do.returns(.literal({'items': ..., 'next': ...}))` |
| `ListView(feed: orders)` | loads the first page when it shows, and the next one near the end |
| `empty:` | shown when the first page has no items; `loading`, `error`, `end` and `moreError` work the same way |
| `orders.refresh()` | loads the first page again; the spinner stays until it arrives |

The feed handles the rest: one request at a time, late answers, repeated
items (by `key`) and retries after a failure. Page numbers and offsets
work too (`by: .page`, `by: .offset`). See
[Lists in pages](../reference/forms-and-lists.md#lists-in-pages).
