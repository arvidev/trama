---
title: Flutter and trama on the same page
description: Put a trama screen inside a Flutter page and talk to it, put a Flutter widget inside a trama screen, share state between both and give every screen data of the app.
---

# Flutter and trama on the same page

[Routes and routers](./routing.md) moved between whole pages: a Flutter
page opens a trama screen, a screen opens a Flutter page. This page mixes
them **inside one page**. **At the end** you can put a trama part in a
Flutter page, a Flutter widget in a trama screen, and make both read the
same state.

Each section stands alone; read the one you need.

| I want to | Section |
|---|---|
| a part of my Flutter page to be a trama screen | [trama inside a Flutter page](#trama-inside-flutter) |
| my Flutter code to read or change that part | [Talk to the screen](#talk-to-the-screen) |
| a Flutter widget in the middle of a trama screen | [Flutter inside a trama screen](#flutter-inside-trama) |
| a Flutter page and trama screens to show the same data | [Shared state](#shared-state) |
| every screen to know the user, the locale, a flag | [Data of the app: `env`](#env) |

A finished app that does all of it:
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways).

## trama inside a Flutter page {#trama-inside-flutter}

`TramaScreen` is a widget. Put it where a widget fits: a tab, a card, a
section of a list.

```dart
Scaffold(
  appBar: AppBar(title: const Text('Cart')),
  body: Column(
    children: [
      const Expanded(child: TramaScreen('cart/items')),
      const CheckoutBar(), // a Flutter widget
    ],
  ),
)
```

It loads the screen by id, shows the `placeholder` of the app while it
loads and takes `params:` like a whole page does.

A `Do.pop` inside it pops the route of the page that holds it. To get a
value back from a screen, open it as a page of its own
([Routes and routers](./routing.md#params-and-results)).

## Talk to the screen {#talk-to-the-screen}

Take the controller of the screen with `onController`:

```dart
TramaScreen(
  'shop/catalog',
  onController: (controller) => setState(() => catalog = controller),
)
```

| From the page | What happens in the screen |
|---|---|
| `controller.write('filters.q', 'mug')` | the nodes that read `filters.q` rebuild |
| `controller.read('cart.total')` | returns the current value |
| `controller.watch('cart.total')` | a `ValueListenable` of the value, for a `ValueListenableBuilder` |
| `controller.dispatch('refresh', data)` | runs the `'refresh'` entry of the screen's `on` getter, with `event` = data |
| `controller.run('reload', args: {...})` | runs a named action of the screen and returns its value |
| `controller.setEnv('user', {...})` | the nodes that read `env.user` rebuild |

The other direction, from the screen to the page, is an event: the screen
runs `Do.emit('added', data)` and the page listens with
`TramaScreen(onEvent: ...)` or `controller.events`.

## Flutter inside a trama screen {#flutter-inside-trama}

The screen marks a place with `HostSlot`, with a child for when the page
gives nothing:

```dart
// the screen
const HostSlot(name: 'promo', child: Text('No offers today'))
```

The page fills it by name:

```dart
// the page
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

Use a slot for a widget that belongs to **one page**. For a widget every
screen may use anywhere, write a component with a
[contract](../reference/contracts.md) instead: screens then place it
themselves, with no slot.

## Shared state {#shared-state}

By default the state of a screen is its own. To make a Flutter page and
one or more screens read and write the same values, do two things.

**1. The screen lists the state keys it accepts from outside:**

```dart
final class CartSummaryScreen extends Screen {
  CartSummaryScreen() : super('cart/summary');

  late final cart = state<Map<String, Object?>>('cart', {
    'items': [],
    'total': 0,
  });

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Widget build() => Text('Total: ${cart['total']}');
}
```

**2. The page puts a `TramaSharedState` above them:**

```dart
final checkout = TramaSharedState();

TramaSharedScope(
  state: checkout,
  child: Column(
    children: [
      const TramaScreen('cart/summary'),
      ValueListenableBuilder(
        valueListenable: checkout.watch('cart.total'),
        builder: (context, total, _) => Text('Total: $total'),
      ),
      const Expanded(child: TramaScreen('cart/items')),
    ],
  ),
)
```

A write in one screen rebuilds the nodes that read the same path in
every screen under the scope, and the Flutter widgets that watch it.
Without the scope the keys are local, so each screen still works alone
and in tests.

To share the state with every route of the app, put the scope in
`MaterialApp.builder`, above the navigator:

```dart
MaterialApp(
  builder: (context, navigator) =>
      TramaSharedScope(state: checkout, child: navigator!),
)
```

## Data of the app: `env` {#env}

`env` is read-only data that **every** screen reads as `env.<key>`: the
user, the locale, feature flags. What the app knows when it starts goes
in `TramaFlutter(env: {...})`. What comes later (the user after a
sign-in, a flag) goes in a `ValueListenable`:

```dart
final session = ValueNotifier<Map<String, Object?>>({'user': null});

TramaFlutter(
  registry: registry,
  env: {'locale': 'en'},
  envListenable: session,
);

// after the sign-in
session.value = {'user': {'name': 'Ada'}};
```

Open screens get the new keys without loading again, and only the nodes
that read them rebuild. One screen gets more keys with
`TramaScreen('shop/home', env: {'tab': 'offers'})`.

How a screen reads it: [env](../reference/state-and-expressions.md#env).

## Which one do I use? {#which-one}

| The data or the widget | Use |
|---|---|
| belongs to one screen | the state of the screen |
| is passed once, when the screen opens | `params` |
| is the same for the whole app and the screens only read it | `env` |
| is read and written by Flutter and by screens | shared state |
| is a Flutter widget one page supplies | `HostSlot` |
| is a Flutter widget any screen may use | a component with a contract |

## Next {#next}

[Live edits](./live-edits.md): see each saved screen in the running app,
with `trama link` or `trama dev`.
