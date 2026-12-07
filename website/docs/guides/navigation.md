---
title: Navigation and dialogs
description: The navigation actions with the names of the Flutter Navigator, dialogs, the Material actions and the exit guard.
---

# Navigation and dialogs

Navigation is a step of the screen like any other, with the names of the
Flutter `Navigator`. The target is a **trama screen** (`screen` and
`params`) or a **route of the app** (`route` and `arguments`), and the
value the opened route pops comes back to the step that opened it.

## The navigation actions {#the-navigation-actions}

| DSL | JSON | Flutter |
|---|---|---|
| `Do.push(product.screen, params: {'id': 7}, into: r)` | `{"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "r"}` | `push` |
| `Do.pushNamed('/profile', arguments: {'tab': 2}, into: r)` | `{"do": "push", "route": "/profile", "arguments": {"tab": 2}, "as": "r"}` | `pushNamed` |
| `Do.pushReplacement('shop/done', result: true)` | `{"do": "pushReplacement", "screen": "shop/done", "result": true}` | `pushReplacement` |
| `Do.pushReplacementNamed('/home')` | `{"do": "pushReplacement", "route": "/home"}` | `pushReplacementNamed` |
| `Do.pushAndRemoveUntil('auth/login', const RouteMatch.first())` | `{"do": "pushAndRemoveUntil", "screen": "auth/login", "until": "first"}` | `pushAndRemoveUntil` |
| `Do.pushNamedAndRemoveUntil('/home', const RouteMatch.first())` | `{"do": "pushAndRemoveUntil", "route": "/home", "until": "first"}` | `pushNamedAndRemoveUntil` |
| `Do.popAndPush('shop/receipt', result: true)` | `{"do": "popAndPush", "screen": "shop/receipt", "result": true}` | `popAndPushNamed`, with a trama screen |
| `Do.popAndPushNamed('/receipt', result: true)` | `{"do": "popAndPush", "route": "/receipt", "result": true}` | `popAndPushNamed` |
| `Do.pop({'ok': true})` | `{"do": "pop", "result": {"ok": true}}` | `pop` |
| `Do.maybePop().into(r)` | `{"do": "maybePop", "as": "r"}` | `maybePop` |
| `Do.popUntil(home)` | `{"do": "popUntil", "until": "shop/home"}` | `popUntil` |
| `Do.canPop(back)` | `{"do": "canPop", "as": "back"}` | `canPop` |
| `Do.showGeneralDialog(child: w, into: r)` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` | `showGeneralDialog` |

- `screen` takes a `Screen` of the same package (its `params` are checked
  while generating), a screen id or an expression. A constant id of the
  namespace of the package that the export does not produce is the error
  `unknown-screen`.
- `until` takes a `RouteMatch` (`RouteMatch.first()`, `RouteMatch.named`),
  a `Screen` or a route name.
- Screens that open each other need an explicit type
  (`final Screen screen = Screen(...)`) to break Dart's inference cycle.

## Going there and back {#going-there-and-back}

```dart
final picked = local<int?>('picked');

FilledButton(
  onPressed: Do.push(product.screen, params: {'id': item['id']}, into: picked)
      .then(Do.when(picked.neq(null), then: Do.set(cart, cart + picked))),
  child: const Text('Choose'),
)
```

The product screen closes with `Do.pop(quantity)` and the value lands in
`picked`, normalized to JSON (`null` when the user just goes back). The
same works with a route of the app: `Do.pushNamed('/scanner', into:
code)`, and the Flutter page does `Navigator.pop(context, code)`.

Rules worth knowing:

- `push` has no timeout: it waits for the user.
- `pushReplacement`: whoever opened the replaced screen receives `result`.
- `pop` closes the route of the node that fired, not the top route: a
  `pop` in a dialog closes the dialog; a `pop` of a screen that is no
  longer on top removes its route and still completes its opener.
- `pop` on the first route of a navigator fails (`error.type` `action`):
  there is nothing to pop to.
- `popUntil` with a name no route has stops at the first route and fails
  with `error.type` `route-match` (Flutter does not expose the stack, so
  it cannot look before popping).
- Every navigation goes through the `NavigationMiddleware`s of the app,
  which can block, rewrite or log it.

How the app builds the routes (`onRoute`, `pages`, `pageRoute`) and opens
screens from Flutter is in
[Integrate into an existing app](../integrate.md#10-open-flutter-routes-from-trama-screens).

## Dialogs: `child`, `screen` or `route` {#dialogs-child-screen-or-route}

`showGeneralDialog`, and every `show*` a design system adds, takes exactly
one content:

| Content | Session | Use |
|---|---|---|
| `child`: a node of the screen | the one of the screen: reads and writes its state | a filter panel that updates the list behind it |
| `screen` + `params` | its own | a picker of another team over the checkout |
| `route` + `arguments` (`routeName:` in the DSL; a name of `TramaFlutter.pages`) | the app | a native payment page as a dialog |

```dart
final confirm = local<bool?>('confirm');

FilledButton(
  onPressed: Do.showGeneralDialog(
    barrierDismissible: true,
    child: Center(child: Column(children: [
      const Text('Delete the order?'),
      FilledButton(onPressed: Do.pop(true), child: const Text('Delete')),
    ])),
    into: confirm,
  ).then(Do.when(confirm.eq(true), then: Do.run(deleteOrder))),
  child: const Text('Delete'),
)
```

The app shows the content with the **presenter** registered for the type
of the action: `coreWidgets` registers `generalDialog`, and
`materialComponents` adds `dialog`, `modalBottomSheet` and `snackBar`. A
design system registers its own type, or swaps one, without touching the
navigation:

```dart
// in the app
registry
  ..action(presentAction(showCupertinoSheetSpec, 'cupertinoSheet'))
  ..presenter('cupertinoSheet', (context, presentation) =>
      showCupertinoSheet<Object?>(
        context: context,
        pageBuilder: (_) => presentation.content,
      ));
```

and adds it to `Do` for the screens with an extension on `DoActions` and
`Do.present` (see [Actions](./actions.md#the-classic-forms)). When the
sequence that opened a dialog is cancelled (the screen goes away, a
`restart`), the dialog closes; the `drop` policy (the default) keeps a
double tap from opening two.

## Material actions {#material-actions}

`package:trama` declares the Material actions with the names and the
parameters of the functions of Flutter, and `materialComponents` of
`trama_components` implements them:

| DSL | What it does | `into:` receives |
|---|---|---|
| `Do.showDialog(builder: ..., child: ..., screen: ..., routeName: ...)` | `showDialog` | the value of the `pop` inside |
| `Do.showModalBottomSheet(...)` | `showModalBottomSheet` | the value of the `pop` inside |
| `Do.showSnackBar(SnackBar(...))` | `ScaffoldMessenger.showSnackBar` | why it closed: `action`, `timeout`, `swipe`, `dismiss`, `hide` or `remove` |
| `Do.hideCurrentSnackBar()`, `Do.removeCurrentSnackBar()`, `Do.clearSnackBars()` | the `ScaffoldMessenger` methods | |
| `Do.showDatePicker(firstDate:, lastDate:, ...)` | `showDatePicker` | the day as ISO 8601 text (`'2026-12-04'`), or `null` |
| `Do.showDateRangePicker(...)` | `showDateRangePicker` | `{"start": ..., "end": ...}`, or `null` |
| `Do.showTimePicker(initialTime: '08:30', ...)` | `showTimePicker` | `'HH:mm'`, or `null` |

```dart
final confirm = local<bool?>('confirm');

TextButton(
  onPressed: Do.showDialog(
    builder: (context) => AlertDialog(
      title: const Text('Delete the order?'),
      actions: [
        TextButton(onPressed: Do.pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: Do.pop(true), child: const Text('Delete')),
      ],
    ),
    into: confirm,
  ).then(Do.when(confirm, then: Do.showSnackBar(
    const SnackBar(content: Text('Deleted')),
  ))),
  child: const Text('Delete'),
)
```

Dates and times are text: `Do.showDatePicker(firstDate: '2026-01-01',
lastDate: '2026-12-31', into: day)` gives `'2026-12-04'`. A sequence
cancelled by `restart` or by the screen going away closes its snack bar.
The pickers use the `MaterialLocalizations` of the app.

## Exit guard {#exit-guard}

A screen can protect unsaved work:

```dart
final dirty = state('dirty', false);
final leave = local<bool?>('leave');

final Screen screen = Screen(
  id: 'shop/checkout_form',
  canPop: dirty.not(),
  onPopRequest: Do.pushNamed('/confirm-leave', into: leave)
      .then(Do.returns(leave.eq(true))),
  build: ...,
);
```

```json
{"canPop": {"$": "!dirty"},
 "on": {"popRequest": [
   {"do": "push", "route": "/confirm-leave", "as": "leave"},
   {"do": "return", "value": {"$": "leave == true"}}]}}
```

`canPop` is `true`, `false` or an expression; with only `onPopRequest` it
is `false`. While it is true, the back button closes normally. When it is
false, the system back button and `Navigator.maybePop` run
`on.popRequest`, and the screen closes only if it ends with
`Do.returns(true)`. A second back while the handler runs is ignored.

- `Do.pop(value)` inside `on.popRequest` already closes the screen with
  that value, whether the handler then returns `true` or not.
- When the document allows leaving but another `PopScope` of the app
  blocks, `on.popRequest` does not run: the app decides.
- `Do.pop` from the screen itself and a direct `Navigator.pop` skip the
  guard; `Do.maybePop` goes through it.

## Chains across both worlds {#chains-across-both-worlds}

Navigation composes across trama and Flutter, and each value travels back
through every `await`:

```text
(1) StartPage (Flutter)
      openTramaScreen(context, 'journey/offer', params: {...})
(2)   journey/offer (trama, from the server)
        Do.pushNamed('/flutter-details', arguments: {...}, into: details)
(3)     DetailsPage (Flutter, built by onRoute)
          Navigator.push(... TramaScreen.document(localScreen) ...)
(4)       a local screen (trama, built with the DSL in the app)
            Do.pop({...})
(3)     DetailsPage receives it and pops it: Navigator.pop(context, answer)
(2)   journey/offer receives it in `details` and pops with it: Do.pop(details)
(1) StartPage receives it from openTramaScreen
```

The [example app](https://github.com/arvidev/trama/tree/main/packages/trama_flutter/example)
of the repository runs exactly this chain.
