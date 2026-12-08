# The Flutter side of a hybrid page

```dart
// app/lib/pages/cart_page.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// A Flutter page with the trama fragment `shop/summary`, sharing the
/// `cart` with a native counter.
class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final checkout = TramaSharedState({
    'cart': {'count': 2, 'total': 24},
  });
  TramaController? summary;
  StreamSubscription<TramaEvent>? events;

  void _attach(TramaController? controller) {
    unawaited(events?.cancel());
    events = controller?.events.listen((event) {
      if (event.name == 'cart.checkout' && mounted) {
        unawaited(Navigator.of(context).pushNamed('/payment'));
      }
    });
    setState(() => summary = controller);
  }

  @override
  void dispose() {
    unawaited(events?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: [
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: summary == null ? null : () => summary!.dispatch('clear'),
        ),
      ],
    ),
    body: TramaSharedScope(
      state: checkout,
      child: Column(
        children: [
          TramaScreen(
            'shop/summary',
            onController: _attach,
            hostSlots: const {'promo': Text('10% off today')},
          ),
          ValueListenableBuilder(
            valueListenable: checkout.watch('cart.count'),
            builder: (context, count, _) => Text('Native: $count items'),
          ),
          TextButton(
            onPressed: () => checkout.write('cart.count', 0),
            child: const Text('Empty from Flutter'),
          ),
          TextButton(
            onPressed: () async {
              final quantity = await openTramaScreen(context, 'shop/quantity');
              if (quantity is int) checkout.write('cart.count', quantity);
            },
            child: const Text('Pick a quantity'),
          ),
        ],
      ),
    ),
  );
}
```

| From the page | Reaches the screen as |
|---|---|
| `controller.dispatch('clear', data)` | the `on` getter of the screen (`{'clear': ...}`), data in `event` |
| `controller.write('cart.count', 3)`, `controller.read(...)`, `controller.watch(...)` | the state |
| `controller.setEnv('user', {...})`, `TramaScreen(env: {...})` | `env` |
| `controller.run('reload', args: {...})` | a `NamedAction`, with its return |
| `controller.events`, `TramaScreen(onEvent:)` | `Do.emit(...)` |
| `TramaScreen(hostSlots: {'promo': widget})` | `HostSlot(name: 'promo')` |

- `onController` gets the controller after the frame, only while the
  `TramaScreen` is mounted (so `setState` is safe), and `null` when the
  screen opens again with another id, params or document: drop the old
  controller then. When the page removes the `TramaScreen` it is not
  called; clean up in `dispose`, as above.
- `openTramaScreen` completes with the value of `Do.pop(value)`, `null`
  when the user goes back. `showTramaDialog` and
  `showTramaModalBottomSheet` (`package:trama_components/material.dart`)
  open a screen as a dialog or a sheet.
- Routes a screen opens with `Do.pushNamed` come from
  `TramaFlutter(onRoute:, pages:)` or the routes of the `MaterialApp`.
- Dialogs opened below a `TramaSharedScope` see it; pushed pages do not.
