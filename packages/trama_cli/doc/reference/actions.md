---
title: Actions
description: Events take an Action. Do and its JSON, chaining with then, onError, whenComplete and into, parallel and unawaited, errors, results, named actions, policies, debounce, events to the app.
---

# Actions

Every event of the DSL takes one `Action`: `onPressed:`, `onTap:`,
`onChanged:`, and the getters `onInit`, `onPopRequest` and `on` of a
screen. An action is a list of steps that the device runs. You write it
like code; it becomes the JSON of the protocol.

```dart
late final loading = state('loading', false);
late final failure = state<String?>('failure', null);
late final details = state<Object?>('details', null);

Action load() {
  final order = local<HttpResult>('order');
  return loading.set(const .literal(true))
      .then(Do.get(shopApi, '/orders/1', into: order))
      .onError(
        (e) => failure.set(
          when(e.isHttp, .literal('Server said ${e.status}'), e.message),
        ),
      )
      .whenComplete(loading.set(const .literal(false)))
      .then(Do.when(order.ok, then: details.set(order.body)));
}
```

```json
[
  {"do": "set", "path": "loading", "value": true},
  {"do": "fetch", "service": "shop.api", "path": "/orders/1", "as": "order",
   "onError": [{"do": "set", "path": "failure",
     "value": {"$": "error.type == 'http' ? 'Server said ${error.data.status}' : error.message"}}],
   "finally": [{"do": "set", "path": "loading", "value": false}]},
  {"do": "if", "when": "order != null",
   "then": [{"do": "set", "path": "details", "value": {"$": "order.body"}}]}
]
```

After `onError` the sequence goes on, so the last step checks `order.ok`
before it reads the answer.

## Values in actions {#values-in-actions}

Actions are typed like props:

- the value written to a `Ref<T>` is a `Value<T>`: `count.set(count +
  const .literal(1))`, `Do.set(name, const .literal(''))`;
- a condition is a `Value<bool?>`;
- a path, a route name and a screen id are texts;
- arguments, params, bodies and event data are JSON chosen by the screen,
  so they take `Value<Object?>`: a map of values (`{'id': item['id'],
  'page': const .literal(1)}`) or `.literal({...})` for a whole body.

## `Do` and the JSON it writes {#do-and-the-json-it-writes}

| `Do` | JSON |
|---|---|
| `Do.all([a, b])` | the steps of `a`, then those of `b` |
| `Do.nothing` | no step |
| `Do.parallel([a, b])` | `{"do": "parallel", "branches": [[...a], [...b]]}` |
| `Do.unawaited(a)` | `{"do": "unawaited", "steps": [...a]}` |
| `count.set(v)`, `Do.set(count, v)` | `{"do": "set", "path": "count", "value": ...}` |
| `Do.when(c, then: a, orElse: b)` | `{"do": "if", "when": ..., "then": [...], "else": [...]}` |
| `Do.run(load, {'id': .literal(1)}, r)` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` |
| `Do.returns(r.body)` | `{"do": "return", "value": {"$": "r.body"}}` |
| `Do.emit('paid', total)` | `{"do": "emit", "name": "paid", "data": {"$": "total"}}` |
| `Do.get(api, '/items', query: {...}, into: r)` | `{"do": "fetch", "service": "api", "path": "/items", "query": {...}, "as": "r"}` |
| `Do.post(api, '/items', body: .literal({...}))` | `{"do": "fetch", ..., "method": "POST", "body": {...}}` |
| `Do.put`, `Do.patch`, `Do.delete` | the same with `PUT`, `PATCH`, `DELETE` |
| `Do.method(const Key('list'), 'jumpTo', {'value': .literal(0)})` | `{"do": "jumpTo", "target": "list", "value": 0}` |
| `ShowToast(message: 'Saved')`, an action of your app | `{"do": "shop.toast", "message": "Saved"}` |
| `Do.push`, `Do.pop`, `Do.pushNamed`... | see [Navigation](./navigation.md) |
| `Do.showDialog`, `Do.showSnackBar`... | see [Navigation](./navigation.md#material-actions) |

`count.set(v)` checks that `v` has exactly the type of `count`.
`Do.set(count, v)` lets Dart widen the type. Both write the same JSON.

## Chaining {#chaining}

| Method | What it does | JSON |
|---|---|---|
| `a.then(b)` | `a`, then `b` | the steps of both |
| `a.onError((e) => h)` | when the last step fails, runs `h`; the sequence goes on | `"onError": [...]` on that step |
| `a.onErrorDo(h)` | the same, without reading the error; `onErrorDo(Do.nothing)` ignores it | `"onError": [...]` |
| `a.whenComplete(f)` | runs `f` after the last step, whatever happened | `"finally": [...]` |
| `a.into(r)` | names the result of the last step | `"as": "r"` |
| `a.policy(.restart)` | what happens when the event fires again while running | `{"do": [...], "policy": "restart"}` |
| `a.debounce(d, policy: .restart)` | waits `d` after the last firing | `{"do": [...], "policy": "restart", "debounce": 300}` |

`onError`, `whenComplete` and `into` apply to the **last step written
before them**: in `a.then(b).onError(h)`, to `b`. On `Do.all([...])` they
apply to the whole group:

```dart
Do.all([
  Do.get(shopApi, '/cart'),
  Do.post(shopApi, '/checkout'),
]).onError((e) => failure.set(e.message))
```

## Running at the same time {#running-at-the-same-time}

`Do.all` and `then` run one step after the other: two `Do.get` in a row
make one request, wait for it, then make the other. Two calls change
that:

| Call | What it does | The next step runs |
|---|---|---|
| `Do.parallel([a, b])` | starts `a` and `b` at once | when both have ended |
| `Do.unawaited(a)` | starts `a` on its own | right away, without waiting for `a` |

```dart
final profile = local<HttpResult>('profile');
final orders = local<HttpResult>('orders');

FilledButton(
  child: const Text('Open'),
  onPressed: Do.all([
    loading.set(const .literal(true)),
    Do.parallel([
      Do.get(shopApi, '/profile', into: profile),
      Do.get(shopApi, '/orders', into: orders),
    ])
        .onError((e) => failure.set(e.message))
        .whenComplete(loading.set(const .literal(false))),
    name.set(profile.body.field<String?>('name')),
    Do.unawaited(Track(event: 'home_opened')).onErrorDo(Do.nothing),
    Do.push(.id('shop/home')),
  ]),
)
```

The two requests go out together. `name.set` runs when both have
answered, so it can read `profile`. `Track` starts and `Do.push` runs
without waiting for it.

**`Do.parallel`**

- Each item is a branch, and a branch can be a chain (`a.then(b)`): its
  steps run in order, while the other branches run at the same time.
- A result kept with `into:` in a branch is visible **after** the group,
  not in the other branches (they have not ended yet). Two branches
  cannot keep their results in the same local.
- When a branch fails without its own `onError`, the other branches still
  run to the end. Then the group fails with the first failure, which the
  `onError` of the group receives. After it, the results of the branches
  that ended are set and those of the failed branch are `null`.
- Cancelling the sequence (the screen goes away, `restart`) cancels every
  branch.

**`Do.unawaited`**

- `onError` and `whenComplete` on it belong to the background work:
  `Do.unawaited(a).onErrorDo(Do.nothing)` ignores a failure of `a`, and
  `whenComplete` runs when `a` ends, not right away. A failure without
  `onError` goes to `TramaFlutter.onError` and does not stop the sequence
  that started it.
- A result kept with `into:` inside it is only visible inside it. Reading
  it after `Do.unawaited` would read a value that may not exist yet, so
  the export refuses it.
- It runs until it ends or the screen goes away. A `restart` of the event
  does not cancel it, and the `policy` does not wait for it: with `drop`,
  the button accepts a new tap as soon as the steps that wait have ended.

To show a value as soon as it arrives, without holding the rest, write it
to a state inside `Do.unawaited`; the screen redraws when it arrives:

```dart
final news = local<HttpResult>('news');

Do.unawaited(
  Do.get(shopApi, '/news', into: news).then(latest.set(news.body.cast())),
).onErrorDo(Do.nothing)
```

`Return` cannot go inside `Do.parallel` or `Do.unawaited`.

## Errors {#errors}

A failing step stops the sequence, unless an `onError` handles it. After
`onError`, the sequence **goes on**, and the `into:` of the failed step is
`null`. Guard what reads it.

The handler receives an `ActionError`. Its members are expressions:

| Member | What it is |
|---|---|
| `e.type` | `action`, `http`, `network`, `timeout`, `expression`, or the `type` of an `ActionException` of the app |
| `e.message` | the message |
| `e.status`, `e.body`, `e.headers` | of an HTTP failure |
| `e.isHttp`, `e.isNetwork`, `e.isTimeout` | shortcuts for `e.type` |
| `e.isType('payment_declined')` | an error type of your app |

```dart
Do.post(shopApi, '/orders', body: draft).onError(
  (e) => Do.when(
    e.isHttp.and(e.status.eq(const .literal(409))),
    then: failure.set(const .literal('The order changed, reload it')),
    orElse: failure.set(e.message),
  ),
)
```

Without any `onError`, the failure goes to `TramaFlutter.onError` (kind
`action`) and the whole sequence stops. A cancelled sequence never runs
`onError`. The lint rules `unhandled_request_error` and
`result_after_on_error` catch both mistakes while you type.

## Results {#results}

`local<HttpResult>('r')` is the type of the `into:` of the HTTP verbs:
`r.status`, `r.body`, `r.headers` and `r.ok` (true after a 2xx answer;
after a handled failure, `r` is `null`):

```dart
final page = local<HttpResult>('page');

Do.get(shopApi, '/products', query: {'q': query}, into: page)
    .onErrorDo(Do.nothing)
    .then(Do.when(page.ok, then: products.set(page.body.cast())))
```

`Do.run` types its `into:` with the `T` of the `NamedAction<T>`.
`Do.push` and `.into(...)` of an app action take a local of any type.

## Named actions {#named-actions}

A `NamedAction` is written once in the document and run by name, with
arguments. It may return a value.

```dart
final class OrderScreen extends Screen {
  OrderScreen() : super('shop/order');

  late final orderId = param<String>('orderId');
  late final order = state<Map<String, Object?>?>('order', null);
  late final loaded = local<Map<String, Object?>?>('loaded');

  late final loadOrder = NamedAction<Map<String, Object?>>(
    'loadOrder',
    params: ['id'],
    build: (p) {
      final response = local<HttpResult>('response');
      return Do.get(shopApi, '/orders/${p('id')}', into: response)
          .then(Do.returns(response.body));
    },
  );

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit =>
      Do.run(loadOrder, {'id': orderId}, loaded).then(order.set(loaded));

  @override
  Widget build() => Text('Order ${order['number']}');
}
```

The body sees only its `p('name')` arguments, the roots (`state`, `env`,
`params`) and other named actions. `Do.returns` ends it and hands the
value to `into:`. From the app, `await controller.run('loadOrder', args:
{'id': 'A-1'})` returns the same value.

## Policies, debounce and cancellation {#policies-debounce-and-cancellation}

| Policy | When the event fires again while the previous run is not done |
|---|---|
| `drop` (default) | the new firing is ignored: a double tap pays once |
| `restart` | the running sequence is cancelled (its `finally` runs) and a new one starts |
| `queue` | the new firing waits for the previous one |

```dart
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
)
```

`debounce` waits after the last firing: typing "r", "ri", "ring" sends
one request. The policy belongs to the whole action of the event, so it
cannot go inside `Do.all` or `then(...)`.

Cancellation is cooperative. When the screen goes away, or `restart`
cancels a run, the sequence stops before its next step and `finally`
still runs. Handlers of the app see it in `call.isCancelled`, and
services in `TramaRequest.cancellation`.

## Events to the app {#events-to-the-app}

`Do.emit('purchase', total)` sends a `TramaEvent(name, data)` to
`TramaFlutter(onEvent:)`, `TramaScreen(onEvent:)`, `controller.events`
and the observers. Use it to say "this happened" (analytics, a native
badge). To say "do this and maybe answer", use an
[action of the app](./contracts.md).

In the other direction, `controller.dispatch('refresh', data)` runs the
`'refresh'` entry of the `on` getter of the screen, with the data in
`event`:

```dart
@override
Map<String, Action> get on => {
  'refresh': Do.run(reload).policy(.restart),
  'cartChanged': cartCount.set(event['count'].cast()),
};
```

## Timeouts and sensitive data {#timeouts-and-sensitive-data}

An action class of the app can set `timeout` and `sensitive`:

```dart
final class Pay extends TramaAction {
  Pay({required this.card});

  factory Pay.fromJson(ArgsReader r) =>
      Pay(card: r.require<String>('card', PropType.string));

  final Value<String> card; // the token in the state

  @override
  String get name => 'shop.pay';

  @override
  Duration? get timeout => const Duration(seconds: 15);

  @override
  bool get sensitive => true;

  @override
  void encode(ArgsWriter w) => w.value('card', card);
}

const wallet = ServiceSpec(
  'shop.wallet',
  timeout: Duration(seconds: 10),
  sensitive: true,
);
```

- `timeout` fails the action (or the request) with `e.type` `timeout`
  and cancels it. There is no default timeout.
- `sensitive: true` keeps arguments, results and errors out of messages
  and observations. A sensitive service shows only the method, the path
  and the status.

## Adding to `Do` {#adding-to-do}

A design system can add its actions to `Do` with an extension on
`DoActions` that returns its `TramaAction` classes:

```dart
extension SideSheetActions on DoActions {
  Action showSideSheet({Widget? child, double? width, Ref<Object?>? into}) {
    final action = ShowSideSheet(child: child, width: width);
    return into == null ? action : action.into(into);
  }
}
```
