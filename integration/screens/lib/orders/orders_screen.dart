import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import 'order_detail_screen.dart';

/// The orders tab: pull to refresh, the next page near the end, and the
/// details of an order in a bottom sheet with a screen of its own.
final class OrdersScreen extends Screen {
  OrdersScreen() : super('market/orders');

  /// The orders of `GET /orders`, newest first, ten per page.
  late final orders = feed<Map<String, Object?>>(
    'orders',
    by: .cursor,
    pageSize: 10,
    key: (order) => order['id'],
    load: (page) {
      final answer = local<HttpResult>('answer');
      return Do.get(
        marketApi,
        '/orders',
        query: {'cursor': page.cursor, 'limit': page.size},
        into: answer,
      ).then(
        Do.returns(
          .literal({
            'items': answer.body['items'],
            'next': answer.body['next'],
            'total': answer.body['total'],
          }),
        ),
      );
    },
  );

  @override
  Map<String, Action> get on => {'refresh': orders.refresh()};

  @override
  Widget build() {
    final changed = local<bool?>('changed');
    return RefreshIndicator(
      key: const Key('orders-refresh'),
      onRefresh: orders.refresh(),
      child: ListView(
        key: const Key('order-list'),
        feed: orders,
        physics: 'alwaysScrollable',
        empty: const Center(child: Text('No orders yet')),
        end: const Padding(
          padding: .all(16),
          child: Center(child: Text('No older orders', key: Key('orders-end'))),
        ),
        error: Padding(
          padding: const .all(24),
          child: Column(
            spacing: 8,
            children: [
              const Text(
                'Could not load your orders',
                key: Key('orders-error'),
              ),
              OutlinedButton(
                onPressed: orders.refresh(),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
        children: [
          ForEach(
            orders.items,
            (order) => ListTile(
              title: Text('Order ${order['number']}'),
              subtitle: Text(
                '${order['status']} · ${money((order['total']).cast())}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap:
                  Do.showModalBottomSheet(
                    screen: OrderDetailScreen(),
                    params: {'orderId': order['id']},
                    isScrollControlled: true,
                    showDragHandle: true,
                    into: changed,
                  ).then(
                    Do.when(
                      changed.eq(const .literal(true)),
                      then: orders.refresh(),
                    ),
                  ),
            ),
            key: (order) => order['id'],
          ),
        ],
      ),
    );
  }
}
