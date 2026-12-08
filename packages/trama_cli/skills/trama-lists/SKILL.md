---
name: trama-lists
description: Show lists in trama screens - ForEach with keys, lazy ListView and GridView, lists loaded page by page from a service with feed (cursor, page or offset), infinite scroll, pull to refresh, empty and error states. Use when a trama screen shows a collection.
---

# Lists and pagination

A list in the state repeats with `ForEach` inside a lazy `ListView`. A
list that comes from a service page by page is a `feed`: its `load`
writes the request of one page, the session keeps the rest (the cursor,
one load at a time, late answers, repeated items, the end).

```dart
// screens/lib/orders.dart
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
          (order) => ListTile(
            title: Text('Order ${order['number']}'),
            subtitle: Text('${order['status']}'),
          ),
          key: (order) => order['id'],
        ),
      ],
    ),
  );
}
```

## Rules

1. Every `ForEach` has a `key:` that reads the item (`item['id']`); a key
   that reads neither the item nor the index is `duplicate-item-key`.
2. Long lists go in `ListView`, `GridView`, `SliverList` or `SliverGrid`
   (lazy), never in a `Column`.
3. A feed ends its `load` with `Do.returns`: `.literal({'items': [...],
   'next': cursor})` with `.cursor` (a `null` next is the end); the list
   or `.literal({'items': [...], 'total': n})` with `.page` and
   `.offset`. Expressions go inside the map (`r.body['data']`).
4. Requests inside `load` need no `onError`: a failure becomes the
   `error` (or `moreError`) status with a retry.
5. Never `Do.set` the state of a feed (`feed-readonly`); call
   `orders.refresh()` (after a filter changes) and `orders.loadMore()`.
   Read its status with values: `orders.status.eq(const
   .literal('ready'))`, `orders.error.isNotNull`.
6. A feed is a `late final` field of the screen class, like a state.
7. Filters go in `args:` of the feed, read in `load` with
   `page.arg('filter')`; an argument cannot have the name of a state.

## References

- `references/feeds.md`: every parameter of `feed`, its state and
  actions, the slots of the scrollables, filters.
