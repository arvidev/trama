<!-- Generated from https://trama.arvidev.com/docs/app/shared-state/; edit the site. -->

# Shared and kept state

The state of a screen lives while it is open, and only in it. Two tools change that: a state shared by screens open at the same time, and a state kept between sessions.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## Shared between screens

Each screen lists in `shared` the states it accepts from outside:

`foo_cart_screens.dart`:

```dart
import 'package:trama/widgets.dart';

/// The count of the cart; the app shares `cart` with other screens.
final class FooCartSummaryScreen extends Screen {
  FooCartSummaryScreen() : super('foo/cart_summary');

  late final cart = state('cart', 0);

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Widget build() => Text('$cart in the cart');
}

/// Adds to the cart.
final class FooCartAddScreen extends Screen {
  FooCartAddScreen() : super('foo/cart_add');

  late final cart = state('cart', 0);

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Widget build() => FilledButton(
    onPressed: cart.set(cart + const .literal(1)),
    child: const Text('Add'),
  );
}
```

The page of the app puts a `TramaSharedState` above them; a write in one redraws the other, and the app reads and writes it too:

```dart
final cart = TramaSharedState({'cart': 0}); // create it once, in a State

TramaSharedScope(
  state: cart,
  child: Column(
    children: [
      TramaScreen('foo/cart_summary'),
      TramaScreen('foo/cart_add'),
    ],
  ),
)

cart.write('cart', 5);
cart.read('cart'); // 5
```

Without the scope, each screen keeps `cart` to itself, with its first value: it works alone and in tests.

## Kept between sessions

`PersistedState` saves the states you name in a storage and gives them back to any screen that declares them, the next time it opens:

```dart
import 'package:trama_core/io.dart';

TramaWidgets()
  ..use(materialComponents)
  ..stateMiddleware(PersistedState(FileStorage(folder), keys: ['cart']))
```

`folder` is a `Directory` of the app. `FileStorage` writes to disk; `MemoryStorage` keeps the values in memory, for tests. The keys are shared by every screen of the app; `prefix:` separates users.

## Next

[Testing in the app](https://trama.arvidev.com/docs/app/testing/)

Source: https://trama.arvidev.com/docs/app/shared-state/
