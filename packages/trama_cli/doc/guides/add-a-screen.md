---
title: Add a screen
description: A new screen in four steps, from the class to the app showing it.
---

# Add a screen

**Goal:** a new screen `shop/orders` that the app can open.

## 1. Write the class {#1-write-the-class}

In any file of `lib/` of the screens package:

```dart
// screens/lib/orders/orders_screen.dart
import 'package:trama/widgets.dart';

final class OrdersScreen extends Screen {
  OrdersScreen() : super('shop/orders');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count orders'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('Add'),
      ),
    ],
  );
}
```

The id starts with the namespace of the module.

## 2. List it in the module {#2-list-it-in-the-module}

```dart
@override
List<Screen> get screens => [HomeScreen(), OrdersScreen()];
```

A screen class that no module lists fails the export with
`unlisted-screen`.

## 3. Export and check {#3-export-and-check}

With the app linked (`trama link`, see [Live edits](../app/live-edits.md))
or `trama dev` running, saving is enough. Without either:

```bash
trama export --out ../app/assets/trama
dart test
```

## 4. Open it {#4-open-it}

From another screen:

```dart
FilledButton(onPressed: Do.push(OrdersScreen()), child: const Text('Orders'))
```

From Flutter:

```dart
await openTramaScreen(context, 'shop/orders');
```

To register it in `go_router`, flutter_modular or your named routes, see
[Routes and routers](../app/routing.md).

## Next {#next}

- Params and state: [State and expressions](../reference/state-and-expressions.md).
- Options such as `onInit` and `canPop`:
  [Screens and modules](../reference/screens-and-modules.md#screen-options).
- A test for it: [Testing](../reference/testing.md).
