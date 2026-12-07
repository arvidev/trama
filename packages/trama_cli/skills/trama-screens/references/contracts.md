# Contracts: what screens may use from the app

The export checks every screen against `basicCatalog` (the Flutter-like
components, the SDK actions, the built-in functions) merged with the
`catalog` of `screens/lib/catalog.dart`. Anything else is an error
(`unknown-component`, `unknown-action`, `unknown-function`,
`unknown-service`). `trama_catalog` of `trama mcp` lists what exists and
the props, events, slots and variants of each component.

A contract of the app has three parts:

1. the spec, in the contracts package, listed in its `TramaCatalog`;
2. a DSL helper (a widget class or a function) next to it, for screens;
3. the implementation, registered in `app/lib/trama/host.dart`.

Names of the app carry a namespace (`shop.rating`); names without a dot
belong to trama.

## Spec and DSL helper

```dart
// contracts/lib/rating.dart
import 'package:trama/widgets.dart';

/// Stars from 0 to 5, drawn by the app.
const shopRating = ComponentSpec(
  'shop.rating',
  props: {
    'value': Prop(PropType.number, required: true),
    'max': Prop(PropType.integer),
  },
  events: {'changed'},
);

/// Formats money; the expression language has no formatting.
const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

/// The DSL of `shop.rating`.
final class ShopRating extends StatelessWidget {
  const ShopRating({super.key, required this.value, this.max, this.onChanged});

  final Object value;
  final Object? max;
  final Action? onChanged;

  @override
  Widget build(BuildContext context) => Node(
    shopRating,
    key: key,
    props: {'value': value, 'max': max},
    on: {'changed': onChanged},
  );
}

/// `shop.money(amount)` in an expression.
Expr<String> money(Object amount) => invoke(formatMoney.name, [amount]);

/// The contracts of this file, merged into the catalog of the screens.
final ratingCatalog = TramaCatalog(
  components: const [shopRating],
  functions: const [formatMoney],
);
```

```dart
// screens/lib/catalog.dart
import 'package:shop_contracts/contracts.dart';
import 'package:shop_contracts/rating.dart';
import 'package:trama/trama.dart';

/// The contracts the export checks the screens against.
final catalog = TramaCatalog.merge([shopCatalog, ratingCatalog]);
```

```dart
// screens/lib/screens/review.dart
import 'package:shop_contracts/rating.dart';
import 'package:trama/widgets.dart';

final stars = state('stars', 3);
final price = state('price', 12.5);

final screen = Screen(
  id: 'shop/review',
  build: () => Column(
    children: [
      ShopRating(
        value: stars,
        onChanged: Do.set(stars, event.cast<num>()),
      ),
      Text('Price: ${money(price)}'),
    ],
  ),
);
```

`event` is the data of the event inside its handler.

## Implementation in the app

```dart
// app/lib/trama/rating.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop_contracts/rating.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The builder of `shop.rating`.
Widget rating(TramaContext c) {
  final value = c.number('value') ?? 0;
  final max = c.integer('max') ?? 5;
  // Fires the event with its data; null when the screen does not handle it.
  final changed = c.handlerWith('changed');
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= max; i++)
        IconButton(
          icon: Icon(i <= value ? Icons.star : Icons.star_border),
          onPressed: changed == null ? null : () => changed(i),
        ),
    ],
  );
}

/// The implementation of `shop.money`.
const money = FunctionDefinition(formatMoney, _money);

Object? _money(List<Object?> args) {
  final amount = args.first;
  return amount is num ? '\$${amount.toStringAsFixed(2)}' : '';
}
```

Register both in `buildTrama()` of `app/lib/trama/host.dart`:
`..component(const ComponentDefinition(shopRating, rating))` and
`..function(money)`. An action is the same with `ActionSpec`,
`Do.call(spec, {...})` in the DSL and `ActionDefinition(spec, handler)`
in the app; a service is a `ServiceSpec` (see `trama-actions`).

## Compatibility

Raise `version` of a spec when screens start to depend on a change. An
app released before a component opens an older candidate of the screen;
`Fallback(child: ShopRating(...), fallback: const Text('3 / 5'))` lets
an old app show something else instead.
