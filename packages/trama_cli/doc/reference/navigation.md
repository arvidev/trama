---
title: Navigation and dialogs
description: The navigation actions with the names of the Flutter Navigator, results that come back, dialogs, the Material actions and the exit guard.
---

# Navigation and dialogs

Navigation is a step like any other, with the names of the Flutter
`Navigator`. The target is a **trama screen** or a **route of the app**.
The value the opened route pops comes back to the step that opened it.

## The navigation actions {#the-navigation-actions}

| DSL | JSON |
|---|---|
| `Do.push(ProductScreen(), params: {'id': .literal(7)}, into: r)` | `{"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "r"}` |
| `Do.push(.id('promo/banner'))` | `{"do": "push", "screen": "promo/banner"}` |
| `Do.pushNamed('/profile', arguments: .literal({'tab': 2}), into: r)` | `{"do": "push", "route": "/profile", "arguments": {"tab": 2}, "as": "r"}` |
| `Do.pushReplacement(DoneScreen(), result: const .literal(true))` | `{"do": "pushReplacement", "screen": "shop/done", "result": true}` |
| `Do.pushReplacementNamed('/home')` | `{"do": "pushReplacement", "route": "/home"}` |
| `Do.pushAndRemoveUntil(.id('auth/login'), const .first())` | `{"do": "pushAndRemoveUntil", "screen": "auth/login", "until": "first"}` |
| `Do.pushNamedAndRemoveUntil('/home', const .first())` | `{"do": "pushAndRemoveUntil", "route": "/home", "until": "first"}` |
| `Do.popAndPush(ReceiptScreen())` | `{"do": "popAndPush", "screen": "shop/receipt"}` |
| `Do.pop(quantity)` | `{"do": "pop", "result": {"$": "quantity"}}` |
| `Do.maybePop()` | `{"do": "maybePop"}` |
| `Do.popUntil(.named(HomeScreen().id))` | `{"do": "popUntil", "until": "shop/home"}` |
| `Do.canPop(back)` | `{"do": "canPop", "as": "back"}` |
| `Do.showGeneralDialog(child: w, into: r)` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` |

- **The target screen** is a `ScreenTarget`: an instance of a screen
  class of the package (`ProductScreen()`, whose `params` the export
  checks), or `.id('namespace/name')` for a screen of another package or
  one chosen at run time (`.id('shop/${kind}')`, `.id(next.asText)`).
- **`until`** is a `RouteMatch`: `const .first()` or `.named('/home')`.
  For a trama screen, `.named(HomeScreen().id)`.
- Two screens may push each other: creating an instance only runs its
  constructor.

## Going there and back {#going-there-and-back}

```dart
final picked = local<int?>('picked');

FilledButton(
  onPressed: Do.push(
    ProductScreen(),
    params: {'id': item['id']},
    into: picked,
  ).then(Do.when(picked.isNotNull, then: cart.set(cart + picked))),
  child: const Text('Choose'),
)
```

The product screen closes with `Do.pop(quantity)` and the value lands in
`picked` (`null` when the user just goes back). The same works with a
route of the app: `Do.pushNamed('/scanner', into: code)`, and the Flutter
page calls `Navigator.pop(context, code)`.

Rules worth knowing:

- `push` has no timeout: it waits for the user.
- `pop` closes the route of the node that fired, not the top route. A
  `pop` in a dialog closes the dialog.
- `pop` on the first route of a navigator fails: there is nothing to pop
  to.
- `pushReplacement` hands `result` to whoever opened the replaced screen.
- Every navigation goes through the `NavigationMiddleware`s of the app,
  which can block, rewrite or log it.

How the app builds its routes (`onRoute`, `pages`, `pageRoute`) and opens
screens from Flutter is in
[Integrating into an existing app](../app/flutter-and-trama.md#open-flutter-from-trama).

## Dialogs: `child`, `screen` or `route` {#dialogs-child-screen-or-route}

`showGeneralDialog`, and every `show*` action, takes exactly one content:

| Content | Session | Use |
|---|---|---|
| `child`: a node of this screen | the screen's own: it reads and writes its state | a filter panel that updates the list behind it |
| `screen` and `params` | its own | a picker owned by another team |
| `routeName` and `arguments` | the app | a native payment page as a dialog |

```dart
final confirm = local<bool?>('confirm');

FilledButton(
  onPressed: Do.showGeneralDialog(
    barrierDismissible: true,
    child: Center(
      child: Column(
        children: [
          const Text('Delete the order?'),
          FilledButton(
            onPressed: Do.pop(const .literal(true)),
            child: const Text('Delete'),
          ),
        ],
      ),
    ),
    into: confirm,
  ).then(Do.when(confirm.eq(const .literal(true)), then: Do.run(deleteOrder))),
  child: const Text('Delete'),
)
```

The app shows the content with the **presenter** registered for the type
of the action. `coreWidgets` registers `generalDialog`;
`materialComponents` adds `dialog`, `modalBottomSheet` and `snackBar`. A
design system adds its own with a `TramaAction` and `PresentHandler`:

```dart
// contracts (pure Dart)
final class ShowCupertinoSheet extends TramaAction {
  ShowCupertinoSheet({this.child});

  factory ShowCupertinoSheet.fromJson(ArgsReader r) =>
      ShowCupertinoSheet(child: r.node('child'));

  final Widget? child;

  @override
  String get name => 'brand.showCupertinoSheet';

  @override
  void encode(ArgsWriter w) => w.node('child', child);
}

// app
registry
  ..handler(ShowCupertinoSheet.fromJson, const PresentHandler('cupertinoSheet'))
  ..presenter(
    'cupertinoSheet',
    (context, presentation) => showCupertinoSheet<Object?>(
      context: context,
      pageBuilder: (_) => presentation.content,
    ),
  );
```

When the sequence that opened a dialog is cancelled (the screen goes
away, a `restart`), the dialog closes. The default `drop` policy keeps a
double tap from opening two.

## Material actions {#material-actions}

`package:trama` has the Material actions, with the names and parameters
of Flutter's functions. `materialComponents` implements them.

| DSL | Flutter | `into:` receives |
|---|---|---|
| `Do.showDialog(builder: ..., into: r)` | `showDialog` | the value of the `pop` inside |
| `Do.showModalBottomSheet(...)` | `showModalBottomSheet` | the value of the `pop` inside |
| `Do.showSnackBar(SnackBar(...))` | `ScaffoldMessenger.showSnackBar` | why it closed: `action`, `timeout`, `swipe`, `dismiss`, `hide` or `remove` |
| `Do.hideCurrentSnackBar()`, `Do.removeCurrentSnackBar()`, `Do.clearSnackBars()` | the `ScaffoldMessenger` methods | |
| `Do.showDatePicker(firstDate: ..., lastDate: ...)` | `showDatePicker` | the day as ISO 8601 text, or `null` |
| `Do.showDateRangePicker(...)` | `showDateRangePicker` | `{"start": ..., "end": ...}`, or `null` |
| `Do.showTimePicker(initialTime: ...)` | `showTimePicker` | `'HH:mm'`, or `null` |

```dart
final confirm = local<bool?>('confirm');

TextButton(
  onPressed: Do.showDialog(
    builder: (context) => AlertDialog(
      title: const Text('Delete the order?'),
      actions: [
        TextButton(
          onPressed: Do.pop(const .literal(false)),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: Do.pop(const .literal(true)),
          child: const Text('Delete'),
        ),
      ],
    ),
    into: confirm,
  ).then(
    Do.when(
      confirm,
      then: Do.showSnackBar(const SnackBar(content: Text('Deleted'))),
    ),
  ),
  child: const Text('Delete'),
)
```

Dates and times are text:
`Do.showDatePicker(firstDate: const .literal('2026-01-01'), lastDate:
const .literal('2026-12-31'), into: day)` gives `'2026-12-04'`. The
pickers use the `MaterialLocalizations` of the app.

## Exit guard {#exit-guard}

A screen can protect unsaved work:

```dart
final class CheckoutFormScreen extends Screen {
  CheckoutFormScreen() : super('shop/checkout_form');

  late final note = state('note', '');
  late final dirty = state('dirty', false);
  late final leave = local<bool?>('leave');

  @override
  Value<bool> get canPop => dirty.not();

  @override
  Action get onPopRequest => Do.pushNamed('/confirm-leave', into: leave)
      .then(Do.returns(leave.eq(const .literal(true))));

  @override
  Widget build() => TextField(
    bind: note,
    onChanged: dirty.set(const .literal(true)),
    decoration: const InputDecoration(labelText: 'Note'),
  );
}
```

```json
{"canPop": {"$": "!dirty"},
 "on": {"popRequest": [
   {"do": "push", "route": "/confirm-leave", "as": "leave"},
   {"do": "return", "value": {"$": "leave == true"}}]}}
```

While `canPop` is true, the back button closes the screen normally. When
it is false, the system back button and `Navigator.maybePop` run
`onPopRequest`, and the screen closes only if it ends with
`Do.returns(const .literal(true))`.

- `Do.pop(value)` inside `onPopRequest` closes the screen with that
  value.
- `Do.pop` from the screen and a direct `Navigator.pop` skip the guard;
  `Do.maybePop` goes through it.

## Chains across both worlds {#chains-across-both-worlds}

Navigation composes across trama and Flutter, and each value travels back
through every `await`:

```mermaid
sequenceDiagram
  participant Start as StartPage · Flutter
  participant Offer as journey/offer · trama
  participant Details as DetailsPage · Flutter
  Start->>Offer: openTramaScreen('journey/offer')
  Note over Start: awaits
  Offer->>Details: Do.pushNamed('/details', into: details)
  Note over Offer: awaits
  Details-->>Offer: Navigator.pop(context, answer)
  Note over Offer: details = answer
  Offer-->>Start: Do.pop(details)
  Note over Start: openTramaScreen returns it
```

The example
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways)
moves between Flutter pages and trama screens that share one counter.
