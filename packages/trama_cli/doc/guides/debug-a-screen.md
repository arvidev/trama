---
title: Debug a screen
description: A walk through the DevTools tab on a hybrid app, Tramarket, from a symptom to its cause, with trama fragments inside Flutter pages, shared state and a native slot.
---

# Debug a screen

This guide follows a real app through the [trama tab of DevTools](../tools/devtools.md):
**Tramarket**, the reference app of the repository
([`integration/`](https://github.com/arvidev/trama/tree/main/integration)).
It is hybrid in the ways that make debugging interesting:

- the tabs of the home page (home, catalog, cart, orders) are trama screens
  inside a **native shell page** (`ShellPage`, an `IndexedStack` of
  `TramaScreen`s);
- the cart lives in a **`TramaSharedState`** above the `MaterialApp`: the
  catalog, the cart and the native badge of the shell read and write the
  same one;
- the cart screen has a **`hostSlot`** named `delivery` that the shell fills
  with a native `SwitchListTile`;
- the profile page is native, with a **trama fragment**
  (`market/profile_card`) in it; the page dispatches `refresh` to the
  fragment and writes its `note` state.

## Run it {#run-it}

```bash
cd integration
./run.sh up                       # exports the screens and starts the server on :8790
cd app && fvm flutter run --dart-define=MARKET_SERVER=http://localhost:8790
```

Sign in with `ada@tramarket.test` / `correct-horse-42`, open DevTools from
the link `flutter run` prints and choose the **trama** tab.

## 1. Where am I? Sessions {#sessions}

The Sessions panel lists the screens under the route of the shell:
`market/home`, `market/catalog`, `market/cart` and `market/orders` are
**fragments** (they are `TramaScreen`s inside a Flutter page, not
`TramaPage`s), and the two `defer` parts of home appear under it. The
catalog and the cart belong to the same **shared group**: a write to
`cart` by one of them is seen by the other, and by the badge of the shell,
which is Flutter code.

Open the profile (the icon of the app bar): a new route appears with one
fragment, `market/profile_card`, inside the native `ProfilePage`.

Each session says how long it took to open and to draw its first frame, and
lists the **issues** of its document against the contracts of this app
build. An issue here means a screen was published that this app does not
fully support.

## 2. Why this version, and why so slow? Load {#load}

Choose `market/cart` in the Load panel. The line reads where the manifest
came from (from memory, with its age, after the first load), where the file
came from (`remote`, or `cache` by hash after the first run), whether the
server answered `304`, and the candidate this app opened.

Tramarket also runs as its version 1.0 (`MarketHost(legacy: true)`, as
its integration tests do), which lacks the component `market.deliveryEta`.
There the product screen opens an older candidate, and the Load panel says
why the newest one was skipped: it `needs component market.deliveryEta`.
That is the whole answer to "my phone shows the old screen".

The second line splits the time: if `fetch` dominates, look at the CDN;
if `parse` or `validate` do, the document is large; if `first draw` does,
look at the widgets of the components.

## 3. What happened when I tapped? Actions {#actions}

In the cart, tap **+** on a line. The Actions panel gets one execution,
`pressed`, with the node and the location of its handler. Open it:

```text
pressed  #...  (root...ForEach...on.pressed)  48 ms  ok
  fetch {service: market.api, method: PATCH, path: /cart/items/7, body: {quantity: 3}}  45 ms  ok
    market.api PATCH /cart/items/7  45 ms  200
  if {condition: true}  0.1 ms  ok
    set {path: cart, value: {items: [...], count: 4, total: 37.9}}  0.0 ms  ok
```

The `fetch` step shows the request it made under it; `.then(...)` is the
`if` that follows, and the `set` writes the cart.

Stop the server (`./run.sh down`) and tap **+** again: the `fetch` step
turns red with `error http`, the `onError` step under it writes
`failure`, and the message *Could not change the cart* shows on the
screen. Filter by **errors** to see only these.

## 4. What is in the state now? State {#state}

Choose `market/cart` in the State panel. `cart` is there with its items,
and the log below says who wrote each change: `step` with the location of
the `set` above, after your tap.

Now go to the catalog and add a product: the log of the cart does not get
the write (it was a step of the catalog session), but the value of `cart`
changes, because both share it. Double click `cart.count` and write
`99`: the native badge of the shell follows at once, and the log records
the write as the tab's. That is a quick way to see how a screen behaves
with data you cannot easily produce.

## 5. Why did that rebuild, or not? Tree {#tree}

Choose `market/cart` in the Tree panel. `#cart-total` shows how many times
it rebuilt and why: `last: cart`. The lines of the `ForEach` show
`for cart.items: 3 items`. The `hostSlot` shows
`host: SwitchListTile`: the widget the shell gives to the `delivery` slot.
If the shell gave none, it would read `fallback` and the child of the node
(*Standard delivery*) would show.

Choose `#cart-total` to see its JSON as in the document and the value of
its `data` right now: `Total $37.90`. When a value on screen looks wrong,
this tells whether the expression or the data is to blame.

## 6. Stop at the right moment: Breakpoints {#breakpoints}

**A failure nobody handles.** The profile fragment reads `GET /me` on
`refresh` with no `onError`, on purpose: a failure goes to the `onError` of
the app, which shows a native snack bar. Add a **failure** breakpoint with
*only steps without onError*, stop the server and, in the profile, tap
**Refresh** in its app bar. trama stops on the `fetch` step before the
failure goes up; the UI keeps running. Evaluate `error.type` (`http`) and
`error.message`, then **Continue**: the snack bar shows.

**Who wrote this?** The native profile page writes the `note` of the
fragment after the user rates the app (`_card?.write('note', text)`, Flutter
code). Add a **state change** breakpoint on `note`, with **whole app**. Rate
the app: the Dart debugger stops inside the write, and the stack shows
`_ProfilePageState._rate`, the Flutter code that wrote. Without whole app,
trama would stop before the next step of any sequence instead.

**Only when it matters.** On the cart, add an **action** breakpoint on
`fetch` limited to `market/cart`, with the condition
`args.body.quantity > 5`. Tapping **+** runs freely until the sixth unit.
Change it to a **logpoint** with the message
`quantity ${args.body.quantity}`: each tap writes a line in Actions and
nothing stops.

**Step by step.** Add a **node** breakpoint on `go-checkout` and tap
*Checkout*: trama stops before the first step of its handler, the `push`
of the checkout. While it waits, tap the delivery switch of the shell: it
still works, because only trama is paused; a trama action you start
meanwhile waits for your **Continue**. **Next** runs the `push`: the
checkout opens, and the sequence waits for what it returns.

## 7. On a device, without a computer {#on-a-device}

For QA on a phone, wrap a screen in `TramaInspectorOverlay` in a debug or
profile build. It shows the same Load, Actions and State, without
breakpoints. In release it is not there.

## Where next {#where-next}

- [DevTools](../tools/devtools.md): every panel and breakpoint option.
- [Debugging in VS Code](../tools/vscode.md): the same breakpoints on the
  lines of the screen DSL.
- [AI agents](../tools/ai-agents.md): the MCP server reads and pauses the running
  app with the same channel.
