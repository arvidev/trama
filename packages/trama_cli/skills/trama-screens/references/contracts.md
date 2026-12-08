# Contracts: what screens may use from the app

The export checks every screen against `basicCatalog` (the Flutter-like
components, the SDK actions, the built-in functions) merged with the
`catalog` of the module that lists it (`ShopModule` in
`screens/lib/shop_module.dart`). Anything else is an error
(`unknown-component`, `unknown-action`, `unknown-function`,
`unknown-service`). `trama_catalog` of `trama mcp` lists what exists and
the props, events, slots and variants of each component.

A component or an action of the app is a class pair:

1. the class, in the contracts package (pure Dart): a `TramaWidget` (or
   a `TramaAction`) whose `fromJson` is the contract; screens write the
   class itself, and the `TramaCatalog` lists it with `specOf(X.fromJson)`
   (or `actionSpecOf(Y.fromJson)`);
2. the implementation, in the app: a `TramaBuilder<X>` (or a
   `TramaActionHandler<Y>`), registered in `app/lib/trama/host.dart`.

Functions and services stay a `FunctionSpec` or a `ServiceSpec` plus their
implementation.

Names of the app carry a namespace (`shop.rating`); names without a dot
belong to trama.

## The contract class

```dart
// contracts/lib/rating.dart
import 'package:trama/widgets.dart';

/// Stars from 0 to 5, drawn by the app.
final class ShopRating extends TramaWidget {
  const ShopRating({
    super.key,
    required this.value,
    this.max,
    this.onChanged,
  });

  /// Reads a `shop.rating` node; what it reads is the contract.
  factory ShopRating.fromJson(NodeReader r) => ShopRating(
    value: r.require<double>('value', PropType.number),
    max: r.config.integer('max'),
    onChanged: r.event('changed'),
  );

  final Value<double> value; // variable: a state or `.literal(4.5)`
  final int? max; // configuration: a constant
  final Action? onChanged;

  @override
  String get type => 'shop.rating';

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..config('max', max)
    ..event('changed', onChanged);
}

/// Formats money; the expression language has no formatting.
const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

/// `shop.money(amount)` in an expression.
Expr<String> money(Value<num?> amount) => invoke(formatMoney.name, [amount]);

/// The contracts of this file, merged into the catalog of the screens.
final ratingCatalog = TramaCatalog(
  components: [specOf(ShopRating.fromJson)],
  functions: const [formatMoney],
);
```

```dart
// screens/lib/shop_module.dart
import 'package:shop_contracts/contracts.dart';
import 'package:shop_contracts/rating.dart';
import 'package:trama/widgets.dart';

import 'home.dart';
import 'review.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  /// The contracts the export checks the screens against, merged with the
  /// basic catalog.
  @override
  TramaCatalog get catalog => TramaCatalog.merge([shopCatalog, ratingCatalog]);

  @override
  List<Screen> get screens => [HomeScreen(), ReviewScreen()];
}
```

```dart
// screens/lib/review.dart
import 'package:shop_contracts/rating.dart';
import 'package:trama/widgets.dart';

final class ReviewScreen extends Screen {
  ReviewScreen() : super('shop/review');

  late final stars = state<double>('stars', 3);
  late final price = state('price', 12.5);

  @override
  Widget build() => Column(
    children: [
      ShopRating(value: stars, onChanged: Do.set(stars, event.cast())),
      Text('Price: ${money(price)}'),
    ],
  );
}
```

Each prop has a kind, checked by the compiler: a variable prop is a
`Value<T>` (a state as it is, `.literal(x)`, `.when(...)`, `.match(...)`),
a text is a `String` (constant, `'Hi $name'` or `name.asText`) and
configuration is the plain type, with no expression. No parameter is
`Object` and no constructor casts. `fromJson` only reads and
builds (the SDK runs it with placeholders to derive the contract), and
`encode` writes back every field it reads. `event` is the data of the
event inside its handler. The `catalog` of a
module is optional (only the basic components without it); its
`validators` getter adds `TramaValidator`s that run after the protocol
validation of each screen. A package may have several modules, each with
its own namespace and catalog.

## Implementation in the app

```dart
// app/lib/trama/rating.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop_contracts/rating.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The builder of `shop.rating`.
final class ShopRatingBuilder extends TramaBuilder<ShopRating> {
  const ShopRatingBuilder();

  @override
  Widget build(BuildContext context, ShopRating node, TramaBuildScope s) {
    final value = s.watch(node.value) ?? 0;
    final max = node.max ?? 5;
    // Fires the event with its data; null when the screen does not handle it.
    final changed = s.handlerWith(node.onChanged);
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
}

/// The implementation of `shop.money`.
const money = FunctionDefinition(formatMoney, _money);

Object? _money(List<Object?> args) {
  final amount = args.first;
  return amount is num ? '\$${amount.toStringAsFixed(2)}' : '';
}
```

Register both in `buildTrama()` of `app/lib/trama/host.dart`:
`..node(ShopRating.fromJson, const ShopRatingBuilder())` and
`..function(money)`. The builder reads the fields of the node through the
scope: `s.watch(node.value)` (a `Value<T>`), `s.text(node.label)` (a
`String`), configuration as it is (`node.max`), `s.raw(node.color)`,
`s.child(node.child)`,
`s.handler(node.onTap)`, `s.icon(node.icon)`. A registry that does not
render (a server, a tool, a test) declares the class without a builder:
`TramaRegistry<void>()..declare(ShopRating.fromJson)`.

An action is the same with a `TramaAction` class (`String get name`,
`encode(ArgsWriter w)`, `factory Y.fromJson(ArgsReader r)`), written
directly in screens (`onPressed: ShowToast(message: 'Saved')`), and a
`TramaActionHandler<Y>` registered with
`..handler(ShowToast.fromJson, const ShowToastHandler())`; a service is a
`ServiceSpec` (see `trama-actions`).

```dart
// contracts
final class ShowToast extends TramaAction {
  ShowToast({required this.message});

  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  final String message; // a text: 'Saved' or 'Saved $name'

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

// app
final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(action.message)),
      );
    }
    return null;
  }
}
```

## Compatibility

Raise the `version` of a class (`int get version => 2`) when screens
start to depend on a change. An
app released before a component opens an older candidate of the screen;
`Fallback(child: ShopRating(...), fallback: const Text('3 / 5'))` lets
an old app show something else instead.
