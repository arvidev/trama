---
name: trama-hybrid
description: Mix trama and Flutter in a hybrid app - a trama screen or fragment inside a Flutter page (TramaScreen, TramaController), a Flutter widget inside a trama screen (HostSlot), shared state between fragments, and navigation both ways with results. Use when a Flutter page shows trama content or a trama screen needs native parts.
---

# Hybrid pages

trama and Flutter mix at two levels, always in both directions:

| Level | Flutter → trama | trama → Flutter |
|---|---|---|
| screen | `openTramaScreen(context, 'shop/size_picker')`, `TramaPage.route(...)` | `Do.pushNamed('/profile', into: r)` |
| fragment | `TramaScreen('shop/catalog')` anywhere in a page | `HostSlot(name: 'promo', child: ...)` filled by the page |

The screen side:

```dart
// screens/lib/summary.dart
import 'package:trama/widgets.dart';

final class SummaryScreen extends Screen {
  SummaryScreen() : super('shop/summary');

  late final cart = state<Map<String, Object?>>('cart', {
    'count': 0,
    'total': 0,
  });

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Map<String, Action> get on => {
    'clear': Do.set(cart, const .literal({'count': 0, 'total': 0})),
  };

  @override
  Widget build() => Column(
    children: [
      Text('${cart['count']} items, total ${cart['total']}'),
      const HostSlot(name: 'promo', child: Text('No offers today')),
      FilledButton(
        key: const Key('checkout'),
        onPressed: Do.emit('cart.checkout', .literal({'total': cart['total']})),
        child: const Text('Checkout'),
      ),
    ],
  );
}
```

## Rules

1. A screen works alone: a `HostSlot` has a child for when the page gives
   nothing, and a `shared` key is local without a `TramaSharedScope`.
2. The page talks to a fragment through its `TramaController`
   (`onController:`): `dispatch`, `write`, `read`, `watch`, `run`,
   `events`. It arrives only while the `TramaScreen` is mounted, and
   `null` arrives when the screen reopens with another id or params.
   The screen owns it; never dispose it.
3. Fragments that share state list the states in their `shared` getter
   (`List<StateRef<Object?>> get shared => [cart]`) and sit under one
   `TramaSharedScope`.
4. Screens open Flutter pages by route name (`Do.pushNamed`), never by
   class; the page answers with `Navigator.pop(context, value)`.
5. A file of the app that uses the DSL and Flutter imports the DSL with a
   prefix: `import 'package:trama/widgets.dart' as dsl;`.
6. A widget every screen may use is a component with a contract, not a
   `HostSlot` (see `trama-screens`, `references/contracts.md`).

## References

- `references/fragments.md`: the Flutter page side with
  `TramaScreen`, the controller, host slots, shared state and opening a
  screen awaiting its result.
