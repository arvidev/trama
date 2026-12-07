---
title: Create a screen
description: Add a trama screen by hand, in either project layout.
---

# Create a screen

## 1. Create the file {#1-create-the-file}

| Layout | File | Id |
|---|---|---|
| three packages | `screens/lib/screens/product.dart` | `shop/product` |
| one package | `lib/trama/screens/product.dart` | `shop/product` |
| either, in a subfolder | `.../screens/orders/details.dart` | `shop/orders/details` |

The id is `<namespace>/<path of the file without .dart>`: lowercase
letters, digits, `_` and `-`. All screens of a package share one
namespace. Files whose names start with `_` (`_shared.dart`) are helpers,
not screens, and so are `part of` files.

## 2. Declare `final screen` {#2-declare-final-screen}

```dart
// screens/lib/screens/product.dart
import 'package:shop_contracts/widgets.dart';
// one package: import 'package:shop/trama/contracts/widgets.dart';
import 'package:trama/widgets.dart';

final id = param<String>('id');
final quantity = state('quantity', 1);

final Screen screen = Screen(
  id: 'shop/product',
  params: [id],
  build: () => Padding(
    padding: const .all(16),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text('Product $id', style: const TextStyle.token('titleLarge')),
        Row(children: [
          IconButton(
            onPressed: Do.set(quantity, maxOf(1, quantity - 1)),
            icon: const Icon(Icons.remove),
          ),
          Text('$quantity'),
          IconButton(
            onPressed: Do.set(quantity, quantity + 1),
            icon: const Icon(Icons.add),
          ),
        ]),
        FilledButton(
          onPressed: Do.pop(quantity),
          child: const Text('Add to cart'),
        ),
      ],
    ),
  ),
);
```

- `trama export` reads the top-level `final screen` (or
  `final Screen screen`) of each file. The lint warns when a screen is
  elsewhere (`screen_not_exported`) or when its id does not match the path
  (`screen_id_mismatch`).
- `param<String>('id')` declares a parameter; a non-nullable type makes it
  required. Whoever opens the screen passes it, and the export checks
  every `push` of the package against it.
- `state('quantity', 1)` declares a state key with its initial value.
- Screens that open each other need the explicit type
  `final Screen screen` to break Dart's inference cycle.

The [DSL guide](../guides/dsl.md) covers widgets, state, params and
expressions.

## 3. Open it {#3-open-it}

From another trama screen, pass the `Screen` itself when it is in the same
package (its params are checked while generating), or its id:

```dart
import 'product.dart' as product;

final picked = local<int?>('picked');

FilledButton(
  onPressed: Do.push(product.screen, params: {'id': 'p1'}, into: picked),
  child: const Text('Choose'),
)
```

From Flutter, with `openTramaScreen(context, 'shop/product', params:
{'id': 'p1'})`, a `TramaScreen('shop/product', params: {...})` inside a
page, or a route name with `onGenerateRoute` (see
[Integrate](../integrate.md#9-open-trama-screens-from-flutter)).

## 4. Test it without Flutter {#4-test-it-without-flutter}

```dart
// screens/test/product_test.dart  (one package: test/product_test.dart)
import 'package:shop_screens/screens/product.dart' as product;
// one package: import 'package:shop/trama/screens/product.dart' as product;
import 'package:test/test.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';

void main() {
  test('the quantity starts at 1 and pops with the screen', () async {
    final navigator = FakeNavigator();
    final registry = (TramaRegistry<void>()
          ..use(coreFunctions)
          ..use(sdkActions))
        .freeze();
    final session = TramaSession(
      document: TramaDocument.parse(product.screen.toJson()),
      params: {'id': 'p1'},
      functions: registry.functions,
      actions: registry.actions,
      extensions: registry.extensions,
    );
    await session.start(context: navigator.context);

    expect(session.read('quantity'), 1);
  });
}
```

Register in the test registry the contracts the screen uses: a fake
handler for each action (`ActionDefinition(showToast, (_) => null)`), a
`FakeService` for each service. More recipes (firing a button, navigation
results, `debounce` on a fake clock) are in [Testing](../guides/testing.md).

## 5. Export and run {#5-export-and-run}

With `trama dev` running, saving the file is enough. Without it:

```bash
# three packages, in screens/
trama export --out ../app/assets/trama
# one package, at the root
trama export --out assets/trama
```

The new file appears in `assets/trama/shop/files/` and in
`manifest.json`; the assets folders of the namespace are already declared
in the `pubspec.yaml` of the app. A screen of a **new** namespace needs a
new screens package and two new asset lines
(`assets/trama/<namespace>/` and `assets/trama/<namespace>/files/`).

## Checklist {#checklist}

- [ ] the file is in the screens folder and its name does not start with `_`;
- [ ] it declares a top-level `final screen` with the id
      `<namespace>/<path>`;
- [ ] it imports `package:trama/widgets.dart` and the contracts, never
      Flutter;
- [ ] `trama check --out <assets>` passes after the export.
