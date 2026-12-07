# Navigation and dialogs

Navigation steps have the names of the Flutter `Navigator`. The target is
a trama screen (`screen` and `params`) or a route of the app (`route`
and `arguments`); what the opened route pops comes back in `into:`.

| DSL | Flutter |
|---|---|
| `Do.push(other.screen, params: {'id': 7}, into: r)` | `push` |
| `Do.pushNamed('/profile', arguments: {...}, into: r)` | `pushNamed` |
| `Do.pushReplacement('shop/done')` | `pushReplacement` |
| `Do.pushAndRemoveUntil('shop/home', const RouteMatch.first())` | `pushAndRemoveUntil` |
| `Do.pop(value)`, `Do.maybePop()`, `Do.popUntil(...)` | `pop`, `maybePop`, `popUntil` |
| `Do.showDialog(child: ...)`, `Do.showModalBottomSheet(child: ...)` | Material dialogs |
| `Do.showSnackBar(SnackBar(content: Text(...)))` | `ScaffoldMessenger` |
| `Do.showDatePicker(...)`, `Do.showTimePicker(...)` | pickers; ISO 8601 text back |

## There and back

```dart
// screens/lib/screens/quantity.dart
import 'package:trama/widgets.dart';

final quantity = state('quantity', 1);

final Screen screen = Screen(
  id: 'shop/quantity',
  build: () => Column(
    children: [
      Text('$quantity'),
      FilledButton(
        onPressed: Do.set(quantity, quantity + 1),
        child: const Text('+'),
      ),
      FilledButton(
        key: const Key('done'),
        onPressed: Do.pop(quantity),
        child: const Text('Done'),
      ),
    ],
  ),
);
```

```dart
// screens/lib/screens/picker.dart
import 'package:trama/widgets.dart';

import 'quantity.dart' as quantity;

final cart = state('cart', 0);

final Screen screen = Screen(
  id: 'shop/picker',
  build: () {
    final picked = local<int?>('picked');
    final confirm = local<bool?>('confirm');
    return Column(
      children: [
        Text('$cart in the cart'),
        FilledButton(
          key: const Key('choose'),
          onPressed: Do.push(quantity.screen, into: picked).then(
            Do.when(picked.neq(null), then: Do.set(cart, cart + picked)),
          ),
          child: const Text('Choose'),
        ),
        TextButton(
          onPressed: Do.showGeneralDialog(
            barrierDismissible: true,
            child: Center(
              child: FilledButton(
                onPressed: Do.pop(true),
                child: const Text('Empty the cart'),
              ),
            ),
            into: confirm,
          ).then(Do.when(confirm.eq(true), then: Do.set(cart, 0))),
          child: const Text('Empty'),
        ),
      ],
    );
  },
);
```

- Screens that open each other need the explicit type
  `final Screen screen = ...` (Dart cannot infer the cycle).
- `push` passes the `params` the target declares; the export checks them
  (`screen-missing-param`, `screen-param-type`).
- A constant screen id of the namespace that the package does not export
  is the error `unknown-screen`.
- A dialog with `child:` shares the state of the screen; with `screen:`
  it opens another screen; with `routeName:` a page of the app.
- `pop` closes the route of the node that fired it (in a dialog, the
  dialog). A `null` result means the user went back.
- Native pages answer with `Navigator.pop(context, value)`; the app
  builds routes in `TramaFlutter(onRoute:, pages:)`.
