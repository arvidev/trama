# Navigation and dialogs

Navigation steps have the names of the Flutter `Navigator`. The target is
a trama screen (an instance of its class, or `.id('ns/name')`, with
`params`) or a route of the app (`route` and `arguments`); what the
opened route pops comes back in `into:`.

| DSL | Flutter |
|---|---|
| `Do.push(ProductScreen(), params: {'id': const .literal(7)}, into: r)`, `Do.push(.id('promo/banner'))` | `push` |
| `Do.pushNamed('/profile', arguments: .literal({'tab': 2}), into: r)` | `pushNamed` |
| `Do.pushReplacement(DoneScreen(), result: const .literal(true))` | `pushReplacement` |
| `Do.pushAndRemoveUntil(HomeScreen(), const .first())` | `pushAndRemoveUntil` |
| `Do.pop(const .literal(true))`, `Do.maybePop()`, `Do.popUntil(const .first())`, `Do.popUntil(.named('/home'))` | `pop`, `maybePop`, `popUntil` |
| `Do.showDialog(child: ...)`, `Do.showModalBottomSheet(child: ...)` | Material dialogs |
| `Do.showSnackBar(SnackBar(content: Text(...)))` | `ScaffoldMessenger` |
| `Do.showDatePicker(...)`, `Do.showTimePicker(...)` | pickers; ISO 8601 text back |

## There and back

```dart
// screens/lib/quantity.dart
import 'package:trama/widgets.dart';

final class QuantityScreen extends Screen {
  QuantityScreen() : super('shop/quantity');

  late final quantity = state('quantity', 1);

  @override
  Widget build() => Column(
    children: [
      Text('$quantity'),
      FilledButton(
        onPressed: Do.set(quantity, quantity + const .literal(1)),
        child: const Text('+'),
      ),
      FilledButton(
        key: const Key('done'),
        onPressed: Do.pop(quantity),
        child: const Text('Done'),
      ),
    ],
  );
}
```

```dart
// screens/lib/picker.dart
import 'package:trama/widgets.dart';

import 'quantity.dart';

final class PickerScreen extends Screen {
  PickerScreen() : super('shop/picker');

  late final cart = state('cart', 0);

  @override
  Widget build() {
    final picked = local<int?>('picked');
    final confirm = local<bool?>('confirm');
    return Column(
      children: [
        Text('$cart in the cart'),
        FilledButton(
          key: const Key('choose'),
          onPressed: Do.push(QuantityScreen(), into: picked).then(
            Do.when(picked.isNotNull, then: Do.set(cart, cart + picked)),
          ),
          child: const Text('Choose'),
        ),
        TextButton(
          onPressed: Do.showGeneralDialog(
            barrierDismissible: true,
            child: Center(
              child: FilledButton(
                onPressed: Do.pop(const .literal(true)),
                child: const Text('Empty the cart'),
              ),
            ),
            into: confirm,
          ).then(
            Do.when(
              confirm.eq(const .literal(true)),
              then: Do.set(cart, const .literal(0)),
            ),
          ),
          child: const Text('Empty'),
        ),
      ],
    );
  }
}
```

- The target is a new instance of the screen class (`QuantityScreen()`);
  creating it only reads its id and params, so screens may open each
  other freely. An id works too: `Do.push(.id('shop/quantity'))`.
- `push` passes the `params` the target declares; the export checks them
  (`screen-missing-param`, `screen-param-type`).
- A constant screen id of the namespace that no module of the package
  lists is the error `unknown-screen`.
- A dialog with `child:` shares the state of the screen; with `screen:`
  it opens another screen; with `routeName:` a page of the app.
- `pop` closes the route of the node that fired it (in a dialog, the
  dialog). A `null` result means the user went back.
- Native pages answer with `Navigator.pop(context, value)`; the app
  builds routes in `TramaFlutter(onRoute:, pages:)`.
