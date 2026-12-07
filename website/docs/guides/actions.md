---
title: Actions
description: Writing events with Do, chaining with then, onError, whenComplete and into, policies, debounce, named actions, typed errors and results.
---

# Actions

Every event of the DSL takes one value of type `Action`: `onPressed:`,
`onTap:`, `onChanged:`, `Screen(onInit:, onPopRequest:, on: {...})` and the
`on:` of a `Node`. An `Action` holds other actions (a sequence, a
condition, an error handler, a `finally`, a policy), so a handler reads
like code and still becomes the JSON of the protocol.

```dart
final order = local<HttpResult>('order');

FilledButton(
  child: const Text('Load'),
  onPressed: Do.set(loading, true)
      .then(Do.get(ordersApi, '/orders/1', into: order))
      .onError((e) => Do.set(failure, when(e.isHttp, e.status, e.message)))
      .whenComplete(Do.set(loading, false))
      .then(Do.set(details, order.body)),
)
```

```json
[
  {"do": "set", "path": "loading", "value": true},
  {"do": "fetch", "service": "shop.orders", "path": "/orders/1", "as": "order",
   "onError": [{"do": "set", "path": "failure",
                "value": {"$": "error.type == 'http' ? error.data.status : error.message"}}],
   "finally": [{"do": "set", "path": "loading", "value": false}]},
  {"do": "set", "path": "details", "value": {"$": "order.body"}}
]
```

## `Do` and the JSON it writes {#do-and-the-json-it-writes}

| `Do` | JSON |
|---|---|
| `Do.all([a, b])` | the steps of `a`, then those of `b` |
| `Do.nothing` | no step (an event with it gets no handler) |
| `Do.set(count, count + 1)` | `{"do": "set", "path": "count", "value": {"$": "count + 1"}}` |
| `Do.when(c, then: a)` | `{"do": "if", "when": ..., "then": [...]}` |
| `Do.when(c, then: a, orElse: b)` | `{"do": "if", "when": ..., "then": [...], "else": [...]}` |
| `Do.run(load, {'id': 1}, r)` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` |
| `Do.returns(r.body)` | `{"do": "return", "value": {"$": "r.body"}}` |
| `Do.emit('paid', {'total': total})` | `{"do": "emit", "name": "paid", "data": {...}}` |
| `Do.get(api, '/items', query: {...}, headers: {...}, into: r)` | `{"do": "fetch", "service": "api", "path": "/items", "query": {...}, "headers": {...}, "as": "r"}` |
| `Do.post(api, '/items', body: {...})` | `{"do": "fetch", "service": "api", "method": "POST", "path": "/items", "body": {...}}` |
| `Do.put`, `Do.patch`, `Do.delete` | the same with `"method": "PUT"`, `"PATCH"`, `"DELETE"` |
| `Do.fetch(api, '/items', method: .head)` | `{"do": "fetch", ..., "method": "HEAD"}` |
| `Do.call(toastSpec, {'message': 'Saved'}, r)` | `{"do": "shop.toast", "message": "Saved", "as": "r"}` |
| `Do.method(const Key('list'), 'jumpTo', {'value': 0})` | `{"do": "jumpTo", "target": "list", "value": 0}` |
| `Do.push`, `Do.pushNamed`, `Do.pop`, `Do.showGeneralDialog`... | the navigation actions, see [Navigation](./navigation.md) |
| `Do.showDialog`, `Do.showSnackBar`, `Do.showDatePicker`... | the Material actions, see [Navigation](./navigation.md#material-actions) |

## Chaining {#chaining}

| Method | What it does | JSON |
|---|---|---|
| `a.then(b)` | `a` and then `b`, as one action; chains are flat | the steps of both |
| `a.onError((e) => h)` | when the last step fails, runs `h` and the sequence goes on | `"onError": [...]` on that step |
| `a.onErrorDo(h)` | the same, for a handler that does not read the error; `onErrorDo(Do.nothing)` ignores it | `"onError": [...]` |
| `a.whenComplete(f)` | `finally`: runs `f` after the last step, whatever happened | `"finally": [...]` |
| `a.into(r)` | names the result of the last step (`run`, `fetch`, navigation, app actions) | `"as": "r"` |
| `a.policy(.restart)` | concurrency of the whole event | `{"do": [...], "policy": "restart"}` |
| `a.debounce(d, policy: .restart)` | waits `d` after the last firing | `{"do": [...], "policy": "restart", "debounce": 300}` |

`onError`, `whenComplete` and `into` apply to the **last step written
before them**: in `a.then(b).onError(h)` it is `b`. On `Do.all([...])`
they apply to the **whole group**:

```dart
Do.all([
  Do.get(api, '/cart'),
  Do.post(api, '/checkout'),
]).onError((e) => Do.set(failure, e.message))
```

```json
[{"do": "if", "when": true,
  "then": [{"do": "fetch", "service": "api", "path": "/cart"},
           {"do": "fetch", "service": "api", "method": "POST", "path": "/checkout"}],
  "onError": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}]}]
```

The `if` with `"when": true` is how the protocol protects a group (a
failure inside an `if` goes to its `onError`), so a local created inside
the group is visible only inside it. Without `onError` or `whenComplete`,
`Do.all` adds its steps straight to the enclosing sequence.

## Errors: `onError` and `ActionError` {#errors-onerror-and-actionerror}

A failing step stops the sequence, unless an `onError` on the way handles
it. After `onError` the sequence **goes on**, with the `into:` of the
failed step set to `null`: guard what reads it.

The handler of `onError` receives an `ActionError`, whose members are
expressions over `error`:

| Member | Expression |
|---|---|
| `e.type` | `error.type`: `action`, `http`, `network`, `timeout`, `expression` or the `type` of an `ActionException` |
| `e.message` | `error.message` |
| `e.data` | `error.data` |
| `e.status`, `e.body`, `e.headers` | `error.data.status`, `.body`, `.headers` (HTTP failures) |
| `e.isHttp`, `e.isNetwork`, `e.isTimeout` | `error.type == 'http'`, `'network'`, `'timeout'` |
| `e.isType('payment_declined')` | `error.type == 'payment_declined'` |
| `e.value` | `error`, the whole object |

```dart
Do.post(api, '/orders', body: draft).onError((e) => Do.when(
  e.isHttp.and(e.status.eq(409)),
  then: Do.set(failure, 'The order changed, reload it'),
  orElse: Do.set(failure, e.message),
))
```

- For `run` and `if`, the failure of a step inside that has no `onError`
  of its own is a failure of the `run` or `if`: the innermost `onError`
  on the way handles it.
- Without any `onError`, the failure is reported once (a `TramaError` of
  kind `action` to `TramaFlutter.onError`) and the whole sequence stops,
  callers included.
- A cancelled sequence never runs `onError`.

The lint rules `unhandled_request_error` (a request without `onError`)
and `result_after_on_error` (reading a result after its `onError` without
a guard) catch both mistakes while you type.

## Results: `into` and `HttpResult` {#results-into-and-httpresult}

`local<HttpResult>('r')` is the type of the `into:` of the HTTP verbs. It
has `r.status`, `r.body`, `r.headers` and `r.ok` (`r != null`: the request
answered 2xx; after a handled failure the local is `null`):

```dart
final page = local<HttpResult>('page');

Do.get(api, '/products', query: {'q': query}, into: page)
    .onErrorDo(Do.nothing)
    .then(Do.when(page.ok, then: Do.set(products, page.body)))
```

`Do.run` types `into:` with the `T` of the `NamedAction<T>`; `Do.push`,
`Do.pushNamed` and `Do.call` take a local of any type.

## Named actions {#named-actions}

A `NamedAction` is written once in the document and run by name, with
arguments, and may return a value:

```dart
final loadOrder = NamedAction<Map<String, Object?>>(
  'loadOrder',
  params: ['id'],
  build: (p) {
    final response = local<HttpResult>('response');
    return Do.get(ordersApi, '/orders/${p('id')}', into: response)
        .then(Do.returns(response.body));
  },
);

final loaded = local<Map<String, Object?>?>('loaded');

final screen = Screen(
  id: 'shop/order',
  onInit: Do.run(loadOrder, {'id': orderId}, loaded).then(Do.set(order, loaded)),
  build: () => ...,
);
```

The body sees only `p('name')` of its declared `params`, the roots
(`state`, `env`, `params`) and other named actions, not the locals of its
caller. `Do.returns` ends it and hands the value to `into:`. From the app,
`await controller.run('loadOrder', args: {'id': 'A-1'})` returns the same
value. The assist "Extract to a NamedAction" of `trama_lint` moves a chain
into one.

## Policies, `debounce` and cancellation {#policies-debounce-and-cancellation}

| Policy | When the event fires again while its previous run has not finished |
|---|---|
| `drop` (default) | the new firing is ignored: a double tap pays once |
| `restart` | the running sequence is cancelled (its `finally` runs) and a new one starts |
| `queue` | the new firing waits and runs after the previous one |

```dart
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
)
```

`debounce` waits after the last firing and runs once with the last data:
typing "r", "ri", "ring" sends one request. The policy applies per
handler and per node instance, and belongs to the whole action of the
event: it can be written anywhere in the chain, but not inside `Do.all`
or `then(...)`. `Handler(action, policy:, debounce:)` is the same thing as
a class. The lint rule `input_action_without_debounce` warns about an
`onChanged` that makes a request without `debounce`.

**Cancellation** is cooperative. The screen going away and `restart`
cancel the running sequence: it stops before the next step, the result of
the running action is discarded, `onError` is not called and nothing is
reported; `finally` still runs. Handlers of the app see it in
`call.isCancelled` and `call.cancelled`, and services in
`TramaRequest.cancellation`, so they can abort.

## Events to the app {#events-to-the-app}

`Do.emit('purchase', {'total': total})` sends a `TramaEvent(name, data)` to
`TramaFlutter(onEvent:)`, to `TramaScreen(onEvent:)`, to
`controller.events` and to the observers. Use it for "this happened"
(analytics, a native badge); for "do this and maybe answer", use an
[action of the app](../by-hand/action.md).

In the other direction, `controller.dispatch('refresh', data)` runs the
handler `Screen(on: {'refresh': ...})`, with the data in `event`:

```dart
Screen(
  id: 'shop/cart',
  on: {
    'refresh': Do.run(reload).policy(.restart),
    'cartChanged': Do.set(cartCount, event['count']),
  },
  build: ...,
)
```

## Timeouts and sensitive data {#timeouts-and-sensitive-data}

```dart
const pay = ActionSpec(
  'shop.pay',
  args: {'card': Prop(PropType.string, required: true)},
  timeout: Duration(seconds: 15),
  sensitive: true,
);
const wallet = ServiceSpec('shop.wallet', timeout: Duration(seconds: 10), sensitive: true);
```

- `timeout` fails the action (or the request) with `error.type`
  `timeout` and cancels it. It runs inside the middlewares, so a
  confirmation middleware is not cut short and a retry gets a fresh
  deadline. There is no default timeout.
- `sensitive: true` keeps arguments, results and errors out of messages,
  reported errors and observations. A sensitive service shows only the
  method, the path and the status.

## The classic forms {#the-classic-forms}

Besides `Do`, the same actions exist as classes and methods, and both
styles mix in one chain:

| `Do` | Classic form |
|---|---|
| `Do.set(count, count + 1)` | `count.set(count + 1)` |
| `Do.when(c, then: a, orElse: b)` | `If(c, then: a, orElse: b)` |
| `Do.run(load, {'id': 1}, r)` | `load({'id': 1}, result: r)` |
| `Do.returns(r.body)` | `Return(r['body'])` |
| `Do.emit('paid', total)` | `Emit('paid', total)` |
| `Do.post(api, '/orders', body: {...}, into: r)` | `fetch(api, method: .post, path: '/orders', body: {...}, result: r)` |
| `Do.call(toastSpec, {'message': 'Saved'}, r)` | `HostAction(toastSpec, args: {'message': 'Saved'}, result: r)` |

Extend `Do` for your design system with an extension on `DoActions`:

```dart
extension SideSheetActions on DoActions {
  Action showSideSheet({Widget? child, Object? screen, Ref<Object?>? into}) =>
      present(showSideSheetSpec, child: child, screen: screen, into: into);
}
```
