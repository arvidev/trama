import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// The details of an order, shown in a bottom sheet over the orders.
final class OrderDetailScreen extends Screen {
  OrderDetailScreen() : super('market/order_detail');

  /// The id of the order.
  late final orderId = param<String>('orderId');

  /// The order of `GET /orders/<id>`.
  late final order = state<Map<String, Object?>?>('order', null);

  /// Why the last request failed.
  late final failure = state<String?>('failure', null);

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit => _load();

  @override
  Widget build() => Padding(
    padding: const .fromLTRB(24, 0, 24, 24),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text(
          'Order ${order['number'].orElse(const .literal(''))}',
          key: const Key('order-title'),
          style: const TextStyle.token('titleLarge'),
        ),
        Text(
          '${order['status'].orElse(const .literal('loading'))} · '
          '${money((order['total'].orElse(const .literal(0))).cast())}',
          key: const Key('order-status'),
        ),
        ForEach(
          order['items'].cast<List<Object?>>().orElse(const .literal([])),
          (item) => Text('${item['quantity']} × ${item['name']}'),
          key: (item) => item['id'],
        ),
        Visibility(
          visible: failure.isNotNull,
          child: Text(
            failure.orElse(const .literal('')).asText,
            key: const Key('order-failure'),
            style: const TextStyle(color: Color.token('error')),
          ),
        ),
        Visibility(
          visible: order['status']
              .eq(const .literal('placed'))
              .or(order['status'].eq(const .literal('preparing'))),
          child: OutlinedButton(
            key: const Key('cancel-order'),
            onPressed: _cancel(),
            child: const Text('Cancel order'),
          ),
        ),
        TextButton(
          key: const Key('close-order'),
          onPressed: Do.pop(const .literal(false)),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Action _load() {
    final answer = local<HttpResult>('answer');
    return Do.get(marketApi, '/orders/$orderId', into: answer)
        .onError(
          (e) =>
              Do.set(failure, .literal('Could not load the order (${e.type})')),
        )
        .then(Do.when(answer.ok, then: Do.set(order, answer.body)));
  }

  /// Asks for a confirmation, cancels and closes the sheet with `true`. A
  /// `409` (already delivered) shows the message of the server.
  Action _cancel() {
    final sure = local<bool?>('sure');
    final cancelled = local<HttpResult>('cancelled');
    return Do.showDialog(
      child: AlertDialog(
        title: const Text('Cancel this order?'),
        content: Text('Order ${order['number']} will not be delivered.'),
        actions: [
          TextButton(
            key: const Key('keep-order'),
            onPressed: Do.pop(const .literal(false)),
            child: const Text('Keep it'),
          ),
          FilledButton(
            key: const Key('confirm-cancel'),
            onPressed: Do.pop(const .literal(true)),
            child: const Text('Cancel order'),
          ),
        ],
      ),
      into: sure,
    ).then(
      Do.when(
        sure.eq(const .literal(true)),
        then: Do.post(marketApi, '/orders/$orderId/cancel', into: cancelled)
            .onError(
              (e) => Do.set(
                failure,
                when(
                  e.isHttp,
                  e.body['message'],
                  .literal('Could not cancel (${e.type})'),
                ),
              ),
            )
            .then(Do.when(cancelled.ok, then: Do.pop(const .literal(true)))),
      ),
    );
  }
}
