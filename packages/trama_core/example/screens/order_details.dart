import 'package:trama/widgets.dart';

import '../design_system.dart';
import 'confirm.dart' as confirm;

/// The page: order details with items, total, a note for the courier,
/// help and cancellation.
final class OrderDetailsScreen extends Screen {
  OrderDetailsScreen() : super('shop/order_details');

  /// Required: whoever opens the page passes the order id.
  late final orderId = param<String>('orderId');

  /// Optional: whether the page was opened from a push notification.
  late final fromPush = param<bool?>('fromPush');

  /// The order as the API returns it, `null` until it loads.
  late final order = state<Map<String, Object?>?>('order', null);

  /// The items of [order].
  late final items = order.field<List<Object?>>('items');

  /// Whether a request for the order is running.
  late final loading = state('loading', false);

  /// The last error shown to the user, or `null`.
  late final failure = state<String?>('failure', null);

  /// A note for the courier, typed by the user.
  late final note = state('note', '');

  /// Whether the cancellation request is running.
  late final cancelling = state('cancelling', false);

  /// A document function: written once in `functions` and called by name.
  late final lineTotal = DocFunction<num>(
    'lineTotal',
    (Expr<num> price, Expr<num> quantity) => price * quantity,
  );

  /// Another document function, with nested conditions.
  late final statusLabel = DocFunction<String>(
    'statusLabel',
    (Expr<String?> status) => when(
      status.eq(const .literal('shipped')),
      const .literal('On the way'),
      when(
        status.eq(const .literal('delivered')),
        const .literal('Delivered'),
        const .literal('Being prepared'),
      ),
    ),
  );

  /// What `loadOrder` hands back, read after it runs.
  late final loaded = local<Map<String, Object?>?>('loaded');

  /// What the confirm dialog hands back.
  late final discard = local<bool?>('discard');

  /// What the confirm dialog of the cancellation hands back.
  late final sure = local<bool?>('sure');

  /// The answer of the cancellation request.
  late final cancelled = local<HttpResult>('cancelled');

  /// A named action that returns a value: `run ... as` plus `return`.
  late final loadOrder = NamedAction<Map<String, Object?>>(
    'loadOrder',
    params: ['id'],
    build: (p) {
      final response = local<HttpResult>('response');
      return Do.set(loading, const .literal(true))
          .then(Do.set(failure, const .literal(null)))
          .then(Do.get(ordersApi, '/orders/${p('id')}', into: response))
          .onError(
            (e) => Do.set(
              failure,
              when(
                e.isHttp,
                .literal('The server answered ${e.status}'),
                e.message,
              ),
            ),
          )
          .whenComplete(Do.set(loading, const .literal(false)))
          .then(Do.when(response.isNotNull, then: Do.returns(response.body)));
    },
  );

  /// A named action that calls another one and keeps the order on failure.
  late final reload = NamedAction<void>(
    'reload',
    build: (_) => Do.run(loadOrder, {
      'id': orderId,
    }, loaded).then(Do.when(loaded.isNotNull, then: Do.set(order, loaded))),
  );

  @override
  List<ParamRef<Object?>> get params => [orderId, fromPush];

  @override
  Action get onInit => Do.emit(
    'order_viewed',
    .literal({
      'id': orderId,
      'fromPush': fromPush.orElse(const .literal(false)),
    }),
  ).then(Do.run(reload));

  @override
  Map<String, Action> get on => {'refresh': Do.run(reload).policy(.restart)};

  @override
  Value<bool> get canPop => note.isEmpty;

  @override
  Action get onPopRequest => Do.push(
    confirm.ConfirmScreen(),
    params: {'message': const .literal('Discard the note for the courier?')},
    into: discard,
  ).then(Do.returns(discard.eq(const .literal(true))));

  @override
  Widget build() => Column(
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
        visible: failure.isNotNull,
        child: Row(
          children: [
            Expanded(
              child: Text(
                failure.orElse(const .literal('')).asText,
                key: const Key('failure'),
              ),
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
        visible: order.isNotNull,
        child: Column(
          spacing: 8,
          children: [
            Text(statusLabel(order['status']).asText, key: const Key('status')),
            ForEach(
              items,
              (item) => OrderLine(
                title: item['name'].asText,
                quantity: item.field<int>('quantity'),
                price: money(
                  lineTotal(item['price'], item['quantity']),
                  (env['currency']).cast(),
                ).asText,
                onTap: ShowToast(
                  message:
                      '${item['name']}: '
                      '${money((item['price']).cast(), (env['currency']).cast())} each',
                ),
              ),
              key: (item) => item['sku'],
            ),
            Text(
              'Total: ${money((order['total']).cast(), (env['currency']).cast())}',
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
                  body: .literal({'note': event}),
                )
                .onError(
                  (e) => ShowToast(
                    message: 'Could not save the note: ${e.message}',
                  ),
                )
                .debounce(const Duration(milliseconds: 300), policy: .restart),
      ),
      Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          OutlinedButton(
            key: const Key('help'),
            onPressed: Do.pushNamed(
              '/support',
              arguments: .literal({'orderId': orderId}),
            ),
            child: const Text('Help'),
          ),
          FilledButton(
            key: const Key('cancel'),
            enabled: cancelling.not().and(
              order['status'].neq(const .literal('delivered')),
            ),
            onPressed:
                Do.push(
                  confirm.ConfirmScreen(),
                  params: {'message': .literal('Cancel order $orderId?')},
                  into: sure,
                ).then(
                  Do.when(
                    sure.eq(const .literal(true)),
                    then: Do.set(cancelling, const .literal(true))
                        .then(
                          Do.post(
                            ordersApi,
                            '/orders/$orderId/cancel',
                            body: .literal({'reason': note}),
                            into: cancelled,
                          ),
                        )
                        .onError(
                          (e) => ShowToast(
                            message: 'Could not cancel: ${e.message}',
                          ),
                        )
                        .whenComplete(Do.set(cancelling, const .literal(false)))
                        .then(
                          Do.when(
                            cancelled.ok,
                            then: ShowToast(message: 'Order $orderId cancelled')
                                .then(
                                  Do.pop(
                                    .literal({
                                      'cancelled': true,
                                      'orderId': orderId,
                                    }),
                                  ),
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
  );
}
