import 'package:example_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// What the search field holds; both tabs filter by it.
final search = state('search', '');

/// The orders with [status], ten per page, from `GET /orders`. The two
/// tabs share the service and differ only in the `status` argument.
Feed<Map<String, Object?>> orderFeed(String name, String status) =>
    feed<Map<String, Object?>>(
      name,
      by: .cursor,
      pageSize: 10,
      key: (order) => order['id'],
      args: {'status': status, 'q': search},
      load: (page) {
        final response = local<HttpResult>('response');
        return Do.get(
          shopApi,
          '/orders',
          query: {
            'status': page.arg<String>('status'),
            'q': page.arg<String>('q'),
            'cursor': page.cursor,
            'limit': page.size,
          },
          into: response,
        ).then(
          Do.returns({
            'items': response.body['data'],
            'next': response.body['next'],
          }),
        );
      },
    );

final open = orderFeed('open', 'open');
final done = orderFeed('done', 'done');

/// The list of one tab: pull to refresh, the next page near the end and
/// the texts of an empty list and of the end.
Widget orderList(Feed<Map<String, Object?>> orders) => RefreshIndicator(
  onRefresh: orders.refresh(),
  child: ListView(
    key: Key('${orders.name}-orders'),
    feed: orders,
    physics: 'alwaysScrollable',
    empty: const Padding(
      padding: .all(24),
      child: Center(child: Text('No orders')),
    ),
    end: const Padding(
      padding: .all(16),
      child: Center(child: Text('That is all')),
    ),
    children: [
      ForEach(
        orders.items,
        (order) => ListTile(
          title: Text('${order['number']}'),
          subtitle: Text(money(order['total'])),
        ),
        key: (order) => order['id'],
      ),
    ],
  ),
);

final screen = Screen(
  id: 'shop/orders',
  build: () => DefaultTabController(
    length: 2,
    child: Column(
      children: [
        Padding(
          padding: const .all(16),
          child: TextField(
            key: const Key('order-search'),
            bind: search,
            decoration: const InputDecoration(labelText: 'Search orders'),
            // A tab never opened has not loaded yet: it loads with the
            // search when it opens.
            onChanged: Do.all([
              Do.when(open.status.neq('idle'), then: open.refresh()),
              Do.when(done.status.neq('idle'), then: done.refresh()),
            ]).debounce(const Duration(milliseconds: 300), policy: .restart),
          ),
        ),
        const TabBar(
          tabs: [
            Tab(text: 'Open'),
            Tab(text: 'Done'),
          ],
        ),
        Expanded(
          child: TabBarView(children: [orderList(open), orderList(done)]),
        ),
      ],
    ),
  ),
);
