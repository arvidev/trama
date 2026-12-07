# Actions in detail

## `Do`

| `Do` | Does |
|---|---|
| `Do.set(count, count + 1)`, `Do.set(form['name'], '')` | writes a state or a path inside it |
| `Do.all([a, b])` | `a`, then `b` |
| `Do.when(c, then: a, orElse: b)` | a condition |
| `Do.run(named, {'id': 1}, result)` | runs a `NamedAction` |
| `Do.returns(value)` | ends a named action with a value |
| `Do.emit('paid', {'total': total})` | an event to the app |
| `Do.get(api, '/items', query: {...}, into: r)` | HTTP; also `post`, `put`, `patch`, `delete`, `fetch` |
| `Do.call(spec, {'message': 'Saved'})` | an action of the app |
| `Do.method(const Key('list'), 'jumpTo', {'value': 0})` | a method of a node |
| `Do.push`, `Do.pop`, `Do.showDialog`... | navigation (see `navigation.md`) |
| `Do.nothing` | no step |

## Chaining

| Method | Does |
|---|---|
| `a.then(b)` | `a` and then `b` |
| `a.onError((e) => h)` | handles a failure of the last step; the sequence goes on |
| `a.onErrorDo(h)` | the same without reading the error (`onErrorDo(Do.nothing)` ignores it) |
| `a.whenComplete(f)` | `finally` of the last step |
| `a.into(r)` | names the result of the last step |
| `a.policy(.restart)` | what a new firing does while one runs: `drop` (default), `restart`, `queue` |
| `a.debounce(d, policy: .restart)` | waits `d` after the last firing |

The error `e` of `onError` has `e.type` (`http`, `network`, `timeout`,
`action`...), `e.message`, `e.status`, `e.body`, `e.isHttp`,
`e.isNetwork`, `e.isTimeout`, `e.isType('payment_declined')`.

## Named actions, events and app actions

```dart
// screens/lib/screens/order_detail.dart
import 'package:shop_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final orderId = param<String>('orderId');
final order = state<Map<String, Object?>?>('order', null);
final failure = state<String?>('failure', null);

final loadOrder = NamedAction<Map<String, Object?>>(
  'loadOrder',
  params: ['id'],
  build: (p) {
    final response = local<HttpResult>('response');
    return Do.get(shopApi, '/orders/${p('id')}', into: response)
        .onError((e) => Do.set(failure, e.message))
        .then(Do.when(response.ok, then: Do.returns(response.body)));
  },
);

Action reload() {
  final loaded = local<Map<String, Object?>?>('loaded');
  return Do.run(loadOrder, {'id': orderId}, loaded)
      .then(Do.when(loaded.neq(null), then: Do.set(order, loaded)));
}

final screen = Screen(
  id: 'shop/order_detail',
  params: [orderId],
  onInit: reload(),
  on: {'refresh': reload().policy(.restart)},
  build: () => Column(
    children: [
      Text('Order ${order['number']}'),
      FilledButton(
        onPressed: toast('Saved')
            .then(Do.emit('order.viewed', {'id': orderId})),
        child: const Text('Done'),
      ),
    ],
  ),
);
```

- A `NamedAction` is stored once in the document; its body sees only its
  `params` (`p('id')`), the state, `env`, `params` and other named
  actions. The app can run it: `controller.run('loadOrder', args: {...})`.
- `on: {'refresh': ...}` runs when the app calls
  `controller.dispatch('refresh')`.
- `toast(...)` is the helper of the contracts for the action
  `shop.toast`; `Do.call(showToast, {'message': ...})` is the same.

## Concurrency

The default policy `drop` ignores a firing while the previous run of the
same handler is going: a double tap pays once. `restart` cancels the
running sequence (its `finally` runs); `queue` runs them one after the
other. A policy belongs to the whole event, never inside `Do.all` or
`then(...)`.
