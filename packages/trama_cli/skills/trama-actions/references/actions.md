# Actions in detail

## `Do`

| `Do` | Does |
|---|---|
| `Do.set(count, count + const .literal(1))`, `Do.set(form['name'], const .literal(''))` | writes a state or a path inside it |
| `Do.all([a, b])` | `a`, then `b` |
| `Do.parallel([a, b])` | `a` and `b` at once; goes on when both end; their `into:` are read after the group |
| `Do.unawaited(a)` | starts `a` and goes on right away; its `onError`/`whenComplete` run with `a`; its `into:` stay inside it |
| `Do.when(c, then: a, orElse: b)` | a condition |
| `Do.run(named, {'id': const .literal(1)}, result)` | runs a `NamedAction` |
| `Do.returns(response.body)` | ends a named action with a value |
| `Do.emit('paid', .literal({'total': total}))` | an event to the app |
| `Do.get(api, '/items', query: {...}, into: r)` | HTTP; also `post`, `put`, `patch`, `delete`, `fetch` |
| `ShowToast(message: 'Saved')` | an action of the app: its `TramaAction` class of the contracts |
| `Do.method(const Key('list'), 'jumpTo', {'value': const .literal(0)})` | a method of a node |
| `Do.push`, `Do.pop`, `Do.showDialog`... | navigation (see `navigation.md`) |
| `Do.nothing` | no step |

Every value is a `Value<T>`. A constant is `.literal(x)` (`const
.literal(x)` in a const context). Bodies, `Do.returns`, `Do.emit` data
and `Do.pop` results are a `Value<Object?>`: a state as it is, or
`.literal({...})` for a map, with expressions inside. The args of
`Do.run` and `Do.method`, and `query:` and `headers:`, are
`Map<String, Value<Object?>>`.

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
`e.isNetwork`, `e.isTimeout`, `e.isType('payment_declined')`. Compare
with values: `e.status.eq(const .literal(409))`. After `onError`, read
the `into:` local only under `Do.when(r.ok, then: ...)` or
`Do.when(r.isNotNull, ...)`.

## Named actions, events and app actions

```dart
// screens/lib/order_detail.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class OrderDetailScreen extends Screen {
  OrderDetailScreen() : super('shop/order_detail');

  late final orderId = param<String>('orderId');
  late final order = state<Map<String, Object?>?>('order', null);
  late final failure = state<String?>('failure', null);

  late final loadOrder = NamedAction<Map<String, Object?>>(
    'loadOrder',
    params: ['id'],
    build: (p) {
      final response = local<HttpResult>('response');
      return Do.get(shopApi, '/orders/${p('id')}', into: response)
          .onError((e) => Do.set(failure, e.message))
          .then(Do.when(response.ok, then: Do.returns(response.body)));
    },
  );

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit => _reload();

  @override
  Map<String, Action> get on => {'refresh': _reload().policy(.restart)};

  @override
  Widget build() => Column(
    children: [
      Text('Order ${order['number']}'),
      FilledButton(
        onPressed: ShowToast(message: 'Saved')
            .then(Do.emit('order.viewed', .literal({'id': orderId}))),
        child: const Text('Done'),
      ),
    ],
  );

  Action _reload() {
    final loaded = local<Map<String, Object?>?>('loaded');
    return Do.run(loadOrder, {'id': orderId}, loaded)
        .then(Do.when(loaded.isNotNull, then: Do.set(order, loaded)));
  }
}
```

- A `NamedAction` is stored once in the document; its body sees only its
  `params` (`p('id')`), the state, `env`, `params` and other named
  actions. The app can run it: `controller.run('loadOrder', args: {...})`.
- `on => {'refresh': ...}` runs when the app calls
  `controller.dispatch('refresh')`.
- A helper method of the class (`_reload()`) builds a chain inlined where
  it is called; a `NamedAction` is written once.
- `ShowToast(...)` is the class of the contracts for the action
  `shop.toast` (a `TramaAction`); screens write it directly, and
  `.into(local)` takes its result.

## Concurrency

The default policy `drop` ignores a firing while the previous run of the
same handler is going: a double tap pays once. `restart` cancels the
running sequence (its `finally` runs); `queue` runs them one after the
other. A policy belongs to the whole event, never inside `Do.all` or
`then(...)`.
