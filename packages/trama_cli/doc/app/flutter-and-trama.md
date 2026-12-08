---
title: Flutter and trama together
description: Open trama screens from Flutter and Flutter pages from trama, put one inside the other, and share state between them.
---

# Flutter and trama together

A base_app mixes trama screens and Flutter pages freely. Everything on this
page runs inside the app, under the `TramaScope` of
[Integrating](../integrate.md#6-tramascope-above-the-app); where the
screens come from is [another subject](../delivery/where-screens-come-from.md).

To see a finished app that mixes both worlds, look at
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways).

## Open trama from Flutter {#open-trama-from-flutter}

| You want | API |
|---|---|
| a screen inside a page (a tab, a section) | `TramaScreen('shop/home', params: {...})` |
| a document you already have | `TramaScreen.document(doc)` or `TramaScreen.json(json)` |
| a screen as a route, awaiting its `pop` | `await openTramaScreen(context, 'shop/size_picker', params: {...})` |
| a screen by route name (deep links) | `MaterialApp(onGenerateRoute: trama.onGenerateRoute)` |
| a screen in a dialog or sheet | `showTramaGeneralDialog`, `showTramaDialog`, `showTramaModalBottomSheet` |

```dart
final size = await openTramaScreen(
  context,
  'shop/size_picker',
  params: {'sku': 'p1'},
);
```

Each one completes with the value the screen passes to `Do.pop(value)`,
or `null` when the user goes back.

## Open Flutter from trama {#open-flutter-from-trama}

A screen opens a route of the app with `Do.pushNamed('/profile',
arguments: ..., into: result)`. The app builds that route with, in order:

1. `TramaFlutter(onRoute: (settings) => ...)`: the whole route, or `null`;
2. `TramaFlutter(pages: {'/profile': (context, arguments) => ProfilePage()})`:
   a page, wrapped in `pageRoute`;
3. `Navigator.pushNamed`: the routes of your `MaterialApp`, for the names
   `TramaFlutter(allowNamedRoute: ...)` allows (all of them when it is
   not given; see [Named routes](../reference/flutter-app.md#named-routes)).

The page answers with `Navigator.pop(context, value)`; the value lands in
the `into:` of the screen.

## trama inside a Flutter page {#trama-inside-flutter}

A `TramaScreen` is a widget: put it anywhere. To talk to it, take its
controller with `onController`:

```dart
TramaScreen(
  'shop/catalog',
  onController: (controller) => setState(() => catalog = controller),
)
```

| From the page | Reaches the screen as |
|---|---|
| `controller.dispatch('refresh', data)` | the `'refresh'` entry of its `on` getter, with `event` = data |
| `controller.setEnv('user', {...})` | the nodes that read `env.user` rebuild |
| `controller.write('filters.q', 'mug')` | the nodes that read `filters.q` rebuild |
| `controller.read('cart.total')`, `controller.watch('cart.total')` | the current value, or a `ValueListenable` |
| `controller.run('reload', args: {...})` | a named action; returns its value |
| `controller.events`, `TramaScreen(onEvent:)` | `Do.emit(...)` of the screen |

## Flutter inside a trama screen {#flutter-inside-trama}

The screen marks a place with `HostSlot`, with a child for when the page
gives nothing:

```dart
const HostSlot(name: 'promo', child: Text('No offers today'))
```

The page fills it by name:

```dart
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

For a widget every screen may use, write a component with a
[contract](../reference/contracts.md) instead.

## Shared state {#shared-state}

Screens list the state keys they accept from outside in `shared`:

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

The page puts a `TramaSharedState` above them:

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

A write in one fragment rebuilds the nodes that read the same path in
every fragment. Without the scope, the keys are local, so each fragment
works alone and in tests.

To share the state with every route of the app, put the scope in
`MaterialApp.builder`, above the navigator:
`builder: (context, navigator) => TramaSharedScope(state: counter, child: navigator!)`.
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways)
does this: its screens list `count` in `shared` through a mixin, and its
Flutter pages read the same `TramaSharedState` with a `ListenableBuilder`.

## Your own navigator {#your-own-navigator}

Each `TramaScreen` navigates with the `Navigator` of its route by
default. To route through `go_router` or another router, give trama a
`TramaNavigator` (`push` and `pop` are required):
`TramaFlutter(navigator: (context) => AppNavigator(context))`, or per
namespace with `navigators:`. Every navigation also goes through the
`NavigationMiddleware`s of the registry.
