import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// The id of the order.
final orderId = param<String>('orderId');

/// The order of `GET /orders/<id>`.
final order = state<Map<String, Object?>?>('order', null);

/// Why the last request failed.
final failure = state<String?>('failure', null);

Action _load() {
  final answer = local<HttpResult>('answer');
  return Do.get(marketApi, '/orders/$orderId', into: answer)
      .onError((e) => Do.set(failure, 'Could not load the order (${e.type})'))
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
          onPressed: Do.pop(false),
          child: const Text('Keep it'),
        ),
        FilledButton(
          key: const Key('confirm-cancel'),
          onPressed: Do.pop(true),
          child: const Text('Cancel order'),
        ),
      ],
    ),
    into: sure,
  ).then(
    Do.when(
      sure.eq(true),
      then: Do.post(marketApi, '/orders/$orderId/cancel', into: cancelled)
          .onError(
            (e) => Do.set(
              failure,
              when(e.isHttp, e.body['message'], 'Could not cancel (${e.type})'),
            ),
          )
          .then(Do.when(cancelled.ok, then: Do.pop(true))),
    ),
  );
}

/// The details of an order, shown in a bottom sheet over the orders.
final Screen screen = Screen(
  id: 'market/order_detail',
  params: [orderId],
  onInit: _load(),
  build: () => Padding(
    padding: const .fromLTRB(24, 0, 24, 24),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text(
          'Order ${order['number'].orElse('')}',
          key: const Key('order-title'),
          style: const TextStyle.token('titleLarge'),
        ),
        Text(
          '${order['status'].orElse('loading')} · '
          '${money(order['total'].orElse(0))}',
          key: const Key('order-status'),
        ),
        ForEach(
          order['items'].cast<List<Object?>>().orElse(const []),
          (item) => Text('${item['quantity']} × ${item['name']}'),
          key: (item) => item['id'],
        ),
        Visibility(
          visible: failure.neq(null),
          child: Text(
            failure.orElse(''),
            key: const Key('order-failure'),
            style: const TextStyle(color: Color.token('error')),
          ),
        ),
        Visibility(
          visible: order['status']
              .eq('placed')
              .or(order['status'].eq('preparing')),
          child: OutlinedButton(
            key: const Key('cancel-order'),
            onPressed: _cancel(),
            child: const Text('Cancel order'),
          ),
        ),
        TextButton(
          key: const Key('close-order'),
          onPressed: Do.pop(false),
          child: const Text('Close'),
        ),
      ],
    ),
  ),
);
