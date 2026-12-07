import 'package:trama/widgets.dart';

import '../design_system.dart';
import 'confirm.dart' as confirm;

/// Required: whoever opens the page passes the order id.
final orderId = param<String>('orderId');

/// Optional: whether the page was opened from a push notification.
final fromPush = param<bool?>('fromPush');

/// The order as the API returns it, `null` until it loads.
final order = state<Map<String, Object?>?>('order', null);

/// Whether a request for the order is running.
final loading = state('loading', false);

/// The last error shown to the user, or `null`.
final failure = state<String?>('failure', null);

/// A note for the courier, typed by the user.
final note = state('note', '');

/// Whether the cancellation request is running.
final cancelling = state('cancelling', false);

/// The items of [order].
final items = order.field<List<Object?>>('items');

/// A document function: written once in `functions` and called by name.
final lineTotal = DocFunction<num>(
  'lineTotal',
  (Expr<num> price, Expr<num> quantity) => price * quantity,
);

/// Another document function, with nested conditions.
final statusLabel = DocFunction<String>(
  'statusLabel',
  (Expr<String?> status) => when(
    status.eq('shipped'),
    'On the way',
    when(status.eq('delivered'), 'Delivered', 'Being prepared'),
  ),
);

/// What `loadOrder` hands back, read after it runs.
final loaded = local<Map<String, Object?>?>('loaded');

/// What the confirm dialog hands back.
final discard = local<bool?>('discard');

/// What the confirm dialog of the cancellation hands back.
final sure = local<bool?>('sure');

/// The answer of the cancellation request.
final cancelled = local<HttpResult>('cancelled');

/// A named action that returns a value: `run ... as` plus `return`.
final loadOrder = NamedAction<Map<String, Object?>>(
  'loadOrder',
  params: ['id'],
  build: (p) {
    final response = local<HttpResult>('response');
    return Do.set(loading, true)
        .then(Do.set(failure, null))
        .then(Do.get(ordersApi, '/orders/${p('id')}', into: response))
        .onError(
          (e) => Do.set(
            failure,
            when(e.isHttp, 'The server answered ${e.status}', e.message),
          ),
        )
        .whenComplete(Do.set(loading, false))
        .then(Do.when(response.neq(null), then: Do.returns(response.body)));
  },
);

/// A named action that calls another one and keeps the order on failure.
final reload = NamedAction<void>(
  'reload',
  build: (_) => Do.run(loadOrder, {
    'id': orderId,
  }, loaded).then(Do.when(loaded.neq(null), then: Do.set(order, loaded))),
);

/// The page: order details with items, total, a note for the courier,
/// help and cancellation.
final screen = Screen(
  id: 'shop/order_details',
  params: [orderId, fromPush],
  onInit: Do.emit('order_viewed', {
    'id': orderId,
    'fromPush': fromPush.orElse(false),
  }).then(Do.run(reload)),
  on: {'refresh': Do.run(reload).policy(.restart)},
  canPop: note.isEmpty,
  onPopRequest: Do.push(
    confirm.screen,
    params: {'message': 'Discard the note for the courier?'},
    into: discard,
  ).then(Do.returns(discard.eq(true))),
  build: () => Column(
    crossAxisAlignment: .stretch,
    spacing: 12,
    children: [
      Text('Hi, ${env['user']['name']}', key: const Key('greeting')),
      Text(
        'Order $orderId',
        key: const Key('title'),
        style: const TextStyle(fontSize: 20, fontWeight: .bold),
      ),
      Visibility(
        visible: loading,
        child: const LinearProgressIndicator(key: Key('loading')),
      ),
      Visibility(
        visible: failure.neq(null),
        child: Row(
          children: [
            Expanded(
              child: Text(failure.orElse(''), key: const Key('failure')),
            ),
            TextButton(
              key: const Key('retry'),
              onPressed: Do.run(reload),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      Visibility(
        visible: order.neq(null),
        child: Column(
          spacing: 8,
          children: [
            Text(statusLabel(order['status']), key: const Key('status')),
            ForEach(
              items,
              (item) => OrderLine(
                title: item['name'],
                quantity: item['quantity'],
                price: money(
                  lineTotal(item['price'], item['quantity']),
                  env['currency'],
                ),
                onTap: toast(
                  '${item['name']}: ${money(item['price'], env['currency'])} '
                  'each',
                ),
              ),
              key: (item) => item['sku'],
            ),
            Text(
              'Total: ${money(order['total'], env['currency'])}',
              key: const Key('total'),
            ),
          ],
        ),
      ),
      TextField(
        key: const Key('note'),
        bind: note,
        decoration: const InputDecoration(labelText: 'Note for the courier'),
        onChanged:
            Do.put(
                  ordersApi,
                  '/orders/$orderId/note',
                  body: {'note': event},
                )
                .onError((e) => toast('Could not save the note: ${e.message}'))
                .debounce(const Duration(milliseconds: 300), policy: .restart),
      ),
      Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          OutlinedButton(
            key: const Key('help'),
            onPressed: Do.pushNamed(
              '/support',
              arguments: {'orderId': orderId},
            ),
            child: const Text('Help'),
          ),
          FilledButton(
            key: const Key('cancel'),
            enabled: cancelling.not().and(order['status'].neq('delivered')),
            onPressed:
                Do.push(
                  confirm.screen,
                  params: {'message': 'Cancel order $orderId?'},
                  into: sure,
                ).then(
                  Do.when(
                    sure.eq(true),
                    then: Do.set(cancelling, true)
                        .then(
                          Do.post(
                            ordersApi,
                            '/orders/$orderId/cancel',
                            body: {'reason': note},
                            into: cancelled,
                          ),
                        )
                        .onError((e) => toast('Could not cancel: ${e.message}'))
                        .whenComplete(Do.set(cancelling, false))
                        .then(
                          Do.when(
                            cancelled.ok,
                            then: toast('Order $orderId cancelled').then(
                              Do.pop({'cancelled': true, 'orderId': orderId}),
                            ),
                          ),
                        ),
                  ),
                ),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    ],
  ),
);
