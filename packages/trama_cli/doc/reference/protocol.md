---
title: The protocol
description: The JSON document of a screen, its nodes, data roots and action steps.
---

# The protocol

A screen is one JSON document, version `"sdui": 1`. The DSL writes it, but
knowing the format helps to read exports, write tools and debug. The
[JSON Schema](../tools/cli.md#trama-export) of the documents of your
catalog comes from `trama export --schema`.

## Document {#document}

A screen is one JSON object:

| Key | Meaning |
|---|---|
| `sdui` | protocol version (`1`); required |
| `id` | screen id, `namespace/path` (`shop/order_details`) |
| `params` | declared parameters, `{"orderId": {"type": "string", "required": true}}`; `"sensitive": true` hides the value from observers |
| `state` | the initial state, `{"count": 0}`; its keys are the writable roots |
| `functions` | document functions, `{"total": "(a, b) => a * b"}` |
| `actions` | named action lists, run with `{"do": "run", "name": ...}` |
| `templates` | reusable nodes, instantiated with `{"use": ..., "with": {...}}` |
| `on` | document handlers: `init`, `dispose`, `popRequest` and app events |
| `canPop` | exit guard: `true`, `false` or `{"$": ...}` |
| `shared` | keys of `state` the screen accepts from outside, `["cart"]`: opened with a `TramaSharedState`, it reads and writes them there, together with the other screens that share it |
| `sensitive` | keys of `state` that hold personal data or secrets, `["password"]`: observers and the inspector see `[REDACTED]` for every write under them; a key `state` does not declare is the error `sensitive-unknown` |
| `root` | the root node; required |

`TramaDocument.parse(json)` (a `String` or a decoded map) compiles every
expression once and throws `TramaFormatException` with the JSON path of the
problem. An unknown top-level key is an error: the SDK reads only the
current protocol. Keys starting with `$` are reserved: they are ignored and
reported as `reserved-key` warnings.

## Nodes, props, `id` and `Key` {#nodes-props-id-and-key}

```json
{"type": "filledButton", "id": "pay", "variant": "tonal", "enabled": {"$": "total > 0"},
 "on": {"pressed": [{"do": "app.pay"}]},
 "children": [{"type": "text", "data": "Pay"}]}
```

- `type` names a component of the catalog (`text`, `column`, `shop.orderLine`),
  with the name of the Flutter class in lower camel case (`filledButton`).
- `variant` names the named constructor of Flutter (`FilledButton.tonal` is
  `"variant": "tonal"`); the props are checked against that constructor.
- Every other key that is not structural is a **prop**. A prop is a JSON
  constant or an expression `{"$": "..."}`, at any depth of a list or map.
  A plain string is always constant; interpolation lives inside `{"$": ...}`:
  `{"$": "'Hello, ${name}'"}`.
- `id` is the stable identity of the node (tests, diffs, state of the
  widget). Without it, the id is derived from the position (`@root/2/0`).
  Ids must be unique and cannot start with `@`.
- `on` maps event names to handlers.
- `children` is the list of child nodes; the component spec says how many it
  accepts (`ChildPolicy.none`, `one`, `many`).
- `bind` is a state path the component reads and writes (`textField`,
  `checkbox`, `switch`).
- Props and events keep the names of the Flutter parameters: `onPressed` is
  the event `pressed`, `mainAxisAlignment` keeps its name.

In the DSL, a widget becomes a node and `key: const Key('pay')` becomes
`"id": "pay"`.

## `if`, `for`, slots, templates, `fallback` and `defer` {#if-for-slots-templates-fallback-and-defer}

```json
{"type": "text", "if": "items.length == 0", "data": "Your cart is empty"}

{"type": "shop.orderLine",
 "for": {"each": "order.items", "as": "item", "index": "i", "key": "item.sku"},
 "title": {"$": "item.name"}}

{"type": "image", "variant": "network", "src": "https://...",
 "slots": {"error": {"type": "text", "data": {"$": "'Failed: ${error}'"}}}}

{"type": "appBar", "slots": {"actions": [{"type": "iconButton"}, {"type": "iconButton"}]}}

{"templates": {"badge": {"type": "text", "data": {"$": "label"}, "style": {"color": {"$": "color"}}}},
 "root": {"type": "row", "children": [{"use": "badge", "with": {"label": "New", "color": "#2E7D32"}}]}}

{"type": "shop.rating", "value": 4, "fallback": {"type": "text", "data": "4 / 5"}}

{"type": "defer", "source": "promo/banner", "params": {"slot": "home"},
 "slots": {"placeholder": {"type": "circularProgressIndicator"}}}
```

- **`if`** (an expression string) shows the node while it is truthy. In the
  DSL: `Visibility(visible: cond, child: A())`; with a `replacement`, the
  DSL writes the `visibility` component instead.
- **`for`** repeats the node for each item of `each`. `as` (default `item`)
  and `index` (default `index`) are locals; `key` gives each item a stable
  identity, so rows keep their state when the list changes. `"for": "items"`
  is the short form. The root cannot have `for`. The item is an **alias** of
  its path, so `bind: "item.done"` writes `order.items[3].done`. In the DSL:
  `ForEach(list, (item) => W(item), key: (item) => item['id'])` or
  `ForEach.indexed`.
- **slots** are named children (`placeholder`, `error`, `leading`)
  declared by the component spec: a single node, or a list of nodes for a
  list slot (`actions`, from a `List<Widget>` parameter), each item with
  its own `for` and `if`. A slot that stands for a builder of Flutter (the
  `errorBuilder` of `Image`) sees the parameters of the builder as locals
  (`error`), and `{"type": "builderChild"}` shows the `child` the builder
  got.
- **props with locals** stand for a function of Flutter that answers at
  once (a predicate): the expression of the prop reads the parameters of
  each call by name, as the spec declares them in `locals`
  (`"selectableDayPredicate": {"$": "day != '2026-12-25'"}`).
- **methods** of a node are called with a step that names its `id` in
  `target`: `{"do": "animateTo", "target": "orderList", "offset": 0,
  "duration": 300, "curve": "easeOut"}`.
- **templates** are nodes defined once. A `use` node instantiates one with
  `with` values, visible inside the template as locals (paths stay aliases).
  The DSL does not need them: a `StatelessWidget` is inlined on export.
- **`fallback`** is shown when the app does not know `type`. The component
  is then not required by the manifest, and `unknown-component` becomes a
  warning. In the DSL:
  `Fallback(child: ShopRating(value: 4), fallback: const Text('4 / 5'))`.
- **`defer`** loads another screen (of any namespace) later, with `params`.
  The child session shares functions, actions and extensions, follows the
  `env` of its parent and is disposed with it. In the DSL:
  `Defer(source: 'promo/banner', params: {...}, placeholder: ...)`.
- **`hostSlot`** is a place the app that shows the screen fills with a
  widget of its own, by `name`: `{"type": "hostSlot", "name": "promo",
  "children": [...]}`. The child shows when the app gives nothing for the
  name, so the screen works alone. In the DSL: `HostSlot(name: 'promo',
  child: ...)`.

## The three data roots: `state`, `env` and `params` {#the-three-data-roots-state-env-and-params}

| Root | Written by | Read as | Notes |
|---|---|---|---|
| `state` | the screen (`set`, `bind`, `call.state.write`), the app (`session.write`) | `count`, `state.count`, `cart.items[0]` | declared in `state`; the only writable root; goes through `StateMiddleware`s |
| `env` | the app only (`TramaSession(env:)`, `session.setEnv`) | `env.user.name` | shared environment: user, locale, theme, feature flags; read-only for the screen; `defer` children follow it |
| `params` | whoever opens the screen (`push` params, `TramaScreen(params:)`, `TramaSession(params:)`) | `params.orderId` | declared and typed in `params`; checked at open; read-only |

A bare identifier is a state key: `count` is `state.count`. Locals shadow
it: the `for` item, the `as` results, the arguments of a named action or of
a lambda, `event` and `error`. Writing `env` or `params` is the validation
error `read-only`; reading an undeclared name is `unknown-identifier`, and
writing one (`set`, `bind`) is the warning `undeclared-state`: declare every
state key with its initial value.

Constant values of a decoded document (the initial `state`, constant props
and arguments) are frozen: their maps and lists are unmodifiable, so the
`TramaDocument` a repository caches and many sessions share never changes.
`session.read('form')` may hand out one of them; copy it before changing it
in Dart, or write through `session.write`.

In the DSL: `state('count', 0)` declares and reads a state (a `late final`
field of the screen class), `env['user']` reads the environment and
`param<String>('id')` declares a parameter, listed in the `params` getter
of the screen. The other getters of the screen class fill the rest of the
document: `extraState` adds states to `state` (even when no node reads
them), `shared` and `canPop` write the keys of the same names, `on` writes
`on`, and `onInit` and `onPopRequest` write `on.init` and
`on.popRequest`.

### Shared state {#shared-state}

A key listed in `shared` is still declared in `state`, with its initial
value, and read the same way (`cart.total`): no new root. When the session
opens with a `TramaSharedState` (`TramaSession(shared:)`, or a
`TramaSharedScope` in Flutter), the key lives there: a write in one screen
notifies the paths that overlap it in every screen linked to the same key.
A key the shared state does not have yet takes the initial value of the
first screen that opens with it. Without a shared state, the key is local.
The `StateMiddleware`s and observers of a screen see the writes made by
that screen; the app writes with `TramaSharedState.write`, which goes
straight to the state. A key in `shared` that `state` does not declare is
the error `shared-unknown`.

```dart
final checkout = TramaSharedState({'cart': {'total': 0}});
final summary = TramaSession(document: summaryDocument, shared: checkout);
final items = TramaSession(document: itemsDocument, shared: checkout);
items.write('cart.total', 12);
summary.read('cart.total'); // 12
```

## Action steps {#action-steps}

An event handler is a list of steps, or `{"do": [...], "policy": ...,
"debounce": ...}`. Each step is an object with `do`. Handlers live in
`on` of a node (`tap`, `change`…), in `on` of the document (`init`,
`dispose`, `popRequest`, app events) and in `actions` (named actions).

### Every action at a glance {#every-action-at-a-glance}

| `do` | JSON | DSL ([`Do`](./actions.md)) | DSL (classic form) |
|---|---|---|---|
| `set` | `{"do": "set", "path": "count", "value": {"$": "count + 1"}}` | `Do.set(count, count + const .literal(1))` | `count.set(count + const .literal(1))` |
| `if` | `{"do": "if", "when": "count > 9", "then": [...], "else": [...]}` | `Do.when(count > const .literal(9), then: a, orElse: b)` | `If(count > const .literal(9), then: a, orElse: b)` |
| `run` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` | `Do.run(load, {'id': .literal(1)}, r)` | `load({'id': .literal(1)}, result: r)` |
| `return` | `{"do": "return", "value": {"$": "r.body"}}` | `Do.returns(r.body)` | `Return(r['body'])` |
| `emit` | `{"do": "emit", "name": "paid", "data": {"$": "total"}}` | `Do.emit('paid', total)` | `Emit('paid', total)` |
| `parallel` | `{"do": "parallel", "branches": [[...], [...]]}` | `Do.parallel([a, b])` | |
| `unawaited` | `{"do": "unawaited", "steps": [...]}` | `Do.unawaited(a)` | |
| `fetch` | `{"do": "fetch", "service": "shop.orders", "method": "POST", "path": "/orders", "body": {...}, "as": "r"}` | `Do.post(ordersApi, '/orders', body: .literal({...}), into: r)` | `fetch(ordersApi, method: .post, path: '/orders', body: .literal({...}), result: r)` |
| `push` (screen) | `{"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "r"}` | `Do.push(ProductScreen(), params: {'id': .literal(7)}, into: r)` | |
| `push` (route) | `{"do": "push", "route": "/profile", "arguments": {"tab": 2}}` | `Do.pushNamed('/profile', arguments: .literal({'tab': 2}))` | |
| `pushReplacement` | `{"do": "pushReplacement", "screen": "shop/done", "result": true}` | `Do.pushReplacement(DoneScreen(), result: const .literal(true))` | |
| `pushAndRemoveUntil` | `{"do": "pushAndRemoveUntil", "route": "/home", "until": "first"}` | `Do.pushNamedAndRemoveUntil('/home', const .first())` | |
| `popAndPush` | `{"do": "popAndPush", "route": "/receipt", "result": true}` | `Do.popAndPushNamed('/receipt', result: const .literal(true))` | |
| `pop` | `{"do": "pop", "result": {"ok": true}}` | `Do.pop(.literal({'ok': true}))` | |
| `maybePop` | `{"do": "maybePop", "as": "r"}` | `Do.maybePop().into(r)` | |
| `popUntil` | `{"do": "popUntil", "until": "shop/home"}` | `Do.popUntil(.named(HomeScreen().id))` | |
| `canPop` | `{"do": "canPop", "as": "r"}` | `Do.canPop(r)` | |
| `showGeneralDialog` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` | `Do.showGeneralDialog(child: ..., into: r)` | |
| host action | `{"do": "shop.toast", "message": "Saved", "as": "r"}` | `ShowToast(message: 'Saved').into(r)` (its class) | |

Common keys of every step: `onError` (a list run with `error` in scope),
`finally` (a list that always runs). `as` is accepted on `run`, `fetch`,
the navigation actions that return a value and host actions. In the DSL they are `.onError(...)`,
`.whenComplete(...)` and `into:` / `.into(...)` on any action.

### Control flow: `set`, `if`, `run`, `return`, `emit`, `parallel`, `unawaited` {#control-flow-set-if-run-return-emit}

These seven are the grammar of the protocol, interpreted by the SDK itself;
their names can never be registered.

- **`set`** writes `value` at `path`, a state path that may index
  (`cart.items[i].qty`) or write through a `for` item alias. The write is
  synchronous: the next step already sees it. It goes through the
  `StateMiddleware`s and notifies the subscribers.
- **`if`** runs `then` or `else`. `when` is an expression string,
  `{"$": ...}`, `true` or `false`.
- **`run`** runs the named action `name` of the document with `args`
  (visible inside as locals). A named action sees only its arguments, the
  roots (`state`, `env`, `params`) and the functions, not the locals of its
  caller. With `as`, the caller receives the value of its `return`.
- **`return`** ends the named action and hands `value` to `as`. In an event
  list it just stops the list; in `on.popRequest` `return true` lets the
  screen close. Outside these, validation reports `return-outside-action`.
- **`emit`** sends `TramaEvent(name, data)` to `onEvent` of the session
  (`TramaFlutter(onEvent:)` in Flutter) and to the observers. With
  `"sensitive": true`, observers get `[REDACTED]` as the data; `onEvent`
  still gets it.
- **`parallel`** starts every list of `branches` at once and goes on when
  all of them have ended. The `as` of the steps at the top of each branch
  are visible after the `parallel`, not in the other branches. When a
  branch fails without its own `onError`, the others still run to the end;
  then the `parallel` fails with the first failure, which its `onError`
  receives, and the `as` of the failed branch are `null`. Cancelling the
  sequence cancels every branch.
- **`unawaited`** starts `steps` and goes on right away. Its `onError` and
  `finally` run with that background work; a failure without `onError` is
  reported and does not stop the sequence. Its `as` stay among its steps.
  The work is cancelled when the screen is disposed, not by a `restart` of
  the event, and the event policy does not wait for it.
- Inside `parallel` and `unawaited`, `return` is an error:
  validation reports `return-in-parallel` and `return-in-unawaited`.

### Effects: `fetch`, navigation and host actions {#effects-fetch-navigation-and-host-actions}

Effects are registered actions. `fetch` and the navigation
actions come with `registry.use(sdkActions)` (included in `coreWidgets` in Flutter); host
actions are yours: `TramaAction` classes registered with
`registry.handler`, with a namespaced name (`shop.toast`).

**`fetch`** sends a request to a named service of the app:

| Key | Value |
|---|---|
| `service` | the `ServiceSpec` name; must be a constant (the manifest lists it) |
| `method` | `GET` (default), `POST`, `PUT`, `PATCH`, `DELETE`, `HEAD` |
| `path` | relative to the service, starts with `/`, no host (`'/orders/${id}'`) |
| `query`, `headers` | maps; values become strings, `null` values are dropped |
| `body` | any JSON value |

A 2xx response goes to `as` as `{status, body, headers}`. Any other status
throws `error.type == 'http'` with `error.data = {status, body, headers}`;
an exception of the service becomes `network`; the `ServiceSpec.timeout`
becomes `timeout`.

**Navigation** has the names of the Flutter `Navigator`: `push`,
`pushReplacement`, `pushAndRemoveUntil`, `popAndPush`, `pop`, `maybePop`,
`popUntil`, `canPop` and `showGeneralDialog`. The target is a trama screen
(`screen` + `params`) or an app route (`route` + `arguments`), exactly one;
`showGeneralDialog` also takes `child`, a node of the screen shown with its
state. The `push*` and `show*` wait until the opened route pops; `as`
receives the value of its `pop` (or of `Navigator.pop`), normalized to
JSON. **`pop`** closes the route of the node that fired (the screen, or the
dialog it is in) and hands `result` to whoever opened it. `until` is
`"first"` or a route name (a screen id or a route). Every navigation goes
through the `NavigationMiddleware`s to the `TramaNavigator` of the screen;
`present` of the navigator shows the dialogs, with the presenter the app
registered for the type (`registry.presenter`). A design system adds its
own `show*` as a `TramaAction` class that reads the content arguments
(`SdkActionSpecs.contentArgs`) next to its options, registered with
`registry.handler(ShowSideSheet.fromJson, const PresentHandler('sideSheet'))`;
screens write the class.
`package:trama` declares the Material ones (`showDialog`,
`showModalBottomSheet`, `showSnackBar`...), which `trama_components`
implements.

**Host actions** are the `TramaAction` classes the app registers. Arguments
are evaluated, checked against the contract (what `fromJson` reads) when
constant, and handed to the handler decoded into the class (the raw values
stay in `ActionCall.args`); the result is normalized to JSON (enums become
their `name`, `DateTime` ISO-8601, objects with `toJson()` their JSON) and
goes to `as`.

### `as`, `onError`, `finally` {#as-onerror-finally}

```json
{"do": "fetch", "service": "shop.orders", "path": {"$": "'/orders/${id}'"}, "as": "r",
 "onError": [{"do": "set", "path": "failure", "value": {"$": "error.type == 'http' ? error.data.status : error.message"}}],
 "finally": [{"do": "set", "path": "loading", "value": false}]}
```

- **`as`** names the result; it is a local of the **following steps of the
  same list**.
- **`onError`** catches the failure of its step. For `run` and `if`, the
  failure of a step inside that has no `onError` of its own is a failure of
  the `run` or `if`: the innermost `onError` on the way handles it, with
  the `error` of the step that failed. Inside it, `error` is:

  | Field | Value |
  |---|---|
  | `error.type` | `action` (default), `expression`, `timeout`, `http`, `network`, or the `type` of the `ActionException` a host action threw |
  | `error.message` | a human readable text |
  | `error.data` | the `data` of the `ActionException` (for `http`, `{status, body, headers}`), else `null` |

  After `onError` the sequence **continues** with `as` set to `null`, so
  guard what depends on it: `Do.when(r.ok, then: ...)`. A
  `run` whose action failed inside continues the same way, with its `as`
  `null`. Without any `onError` on the way, the failure is reported once
  (`TramaError` of kind `action`, with the location of the step that
  failed) and the whole sequence stops, callers included. A failure inside
  an `onError` goes up the same way.

  ```json
  {"do": "run", "name": "checkout", "as": "order",
   "onError": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}]}
  ```

  Here any unhandled failure inside `checkout` (or inside the actions it
  runs) lands in this `onError`.
- **`finally`** runs after the step succeeded, after its `onError` and when
  the sequence is cancelled. It does not see `as` nor `error`. A failure
  inside `finally` is reported and does not change the outcome of the step
  (a `return` still returns); a `return` inside `finally` only ends the
  `finally` list. In the DSL it
  is `whenComplete` (`finally` is a reserved word in Dart):
  `action.whenComplete(...)` on any action, or the `whenComplete:`
  parameter of `fetch`, the navigation actions and named action calls.

### Policies, `debounce` and cancellation {#policies-debounce-and-cancellation}

```json
{"on": {"tap": {"do": [{"do": "run", "name": "save"}], "policy": "drop"},
        "change": {"do": [{"do": "run", "name": "search"}], "policy": "restart", "debounce": 300}}}
```

| Policy | When the event fires again while its previous run has not finished |
|---|---|
| `drop` (default) | the new firing is ignored: a double tap pays once |
| `restart` | the running sequence is cancelled (its `finally` runs) and a new one starts |
| `queue` | the new firing waits and runs after the previous one |

`debounce` (milliseconds) waits after the last firing and runs once with the
last data: typing "r", "ri", "ring" sends one request. The policy applies per
handler and per node instance.

In the DSL a plain action is `drop`; `.policy(...)` and `.debounce(...)`
(or `Handler(action, policy:, debounce:)`) set the others, always on the
whole action of the event:

```dart
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
)
```

**Cancellation** is cooperative. `dispose` of the screen and `restart`
cancel the running sequence: it stops before the next step, the result of
the running action is discarded, `onError` is not called and nothing is
reported; `finally` still runs. Host handlers see it in `call.isCancelled` /
`call.cancelled`, and services in `TramaRequest.cancellation`, so they can
abort.

### Timeouts and `sensitive` {#timeouts-and-sensitive}

```dart
final class Pay extends TramaAction {
  Pay({required this.card});

  factory Pay.fromJson(ArgsReader r) =>
      Pay(card: r.require<String>('card', PropType.string));

  final Value<String> card; // variable: the token in the state

  @override
  String get name => 'shop.pay';

  @override
  Duration? get timeout => const Duration(seconds: 15);

  @override
  bool get sensitive => true;

  @override
  void encode(ArgsWriter w) => w.value('card', card);
}

const wallet = ServiceSpec('shop.wallet', timeout: Duration(seconds: 10), sensitive: true);
```

- `timeout` of the action (`ActionSpec.timeout` in its contract) fails the action with `error.type == 'timeout'` and
  cancels its `call.cancelled`. It runs inside the action middlewares, so a
  confirmation middleware is not cut short and a retry gets a fresh
  deadline. `ServiceSpec.timeout` works the same way around the service
  itself. There is no default timeout.
- `sensitive` of the action (`ActionSpec.sensitive`): arguments, results and errors never appear in
  messages, in the reported `TramaError` or in observations.
  `ServiceSpec.sensitive`: observers see only method, path and status, and
  every `fetch` to it counts as a sensitive action.
- Besides these, every observation is redacted: the values of keys such as
  `password` or `token`, what the document marks as `sensitive` and JWT
  or `Bearer` values become `[REDACTED]`. See [Keeping personal data out
  of observations](./flutter-app.md#redaction).

## Theme tokens {#theme-tokens}

A color prop (`PropType.color`) takes `#RRGGBB`, `#AARRGGBB` or a token of
the theme prefixed with `@` (`@primary`, `@surfaceContainer`,
`@brand.accent`); a text style takes the name of a typography role
(`headlineMedium`) or a map of its fields, with `theme` to start from a
role:

```json
{"type": "container", "padding": 16,
 "decoration": {"color": "@surfaceContainer", "borderRadius": 12,
                "border": {"color": "@outlineVariant"}},
 "children": [{"type": "text", "data": "Adapts to the theme",
               "style": {"theme": "headlineMedium", "color": "@primary"}}]}
```

The app resolves them (see [Components](./components.md#theme-tokens)).

## Validation {#validation}

`tramaValidate(document, catalog)` checks a document against the
contracts without running it, and the export runs it on every screen. The
codes it reports are listed in the [CLI reference](../tools/cli.md#check-codes).
