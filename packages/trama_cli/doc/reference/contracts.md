---
title: Contracts
description: What a contract is, who uses it, where a node of a screen becomes a real Flutter widget, a complete example on both sides, and what happens when the app does not have a component.
---

# Contracts

A **contract** is the shared Dart class of a component or an action of
your app. A component is a class that extends `TramaWidget`; an action is
a class that extends `TramaAction`. The class lives in a pure Dart
package (or folder) that both sides import:

- the **screens** use the class to write screens: `Rating(stars: stars)`;
- the **app** pairs the class with a Flutter builder (or an action
  handler) to render it: `registry.node(Rating.fromJson, const RatingBuilder())`.

The built-in components (`Text`, `Column`, `FilledButton`...) are
contracts too. Their classes are in `package:trama` and their builders in
`trama_components`. You write contracts for what your app adds: a product
card of your design system, a rating, a map, a payment step.

## Who uses what {#who-uses-what}

| | base_sdui and micro_sdui | base_app, micro_module or micro_app |
|---|---|---|
| imports | the contract class | the contract class |
| uses it to | write screens: `Rating(stars: stars)` | decode nodes: `Rating.fromJson` |
| adds | the class to the module catalog: `specOf(Rating.fromJson)` | a builder: `RatingBuilder extends TramaBuilder<Rating>` |
| checked by | `trama export` (`unknown-component` if missing) | the loader (`requires` against `capabilities`) |

The contract answers three questions:

1. **What may a screen use?** Only what the catalog lists. The export
   rejects anything else.
2. **What does a node look like?** Its `type`, its props with their
   kinds and types, its events and slots, all derived from `fromJson`.
3. **Which widget does the app draw for it?** The builder registered with
   the class.

## Where a node becomes a widget {#where-a-node-becomes-a-widget}

The link from a name in the JSON to a real Flutter widget is one line in
the app:

```dart
registry.node(Rating.fromJson, const RatingBuilder());
```

At run time, for each node of a screen:

```mermaid
flowchart TD
  json["The node in the JSON<br/>type: shop.rating · stars: the state stars"]
  decode["Rating.fromJson(reader)<br/>decodes it into a Rating"]
  build["RatingBuilder().build(context, rating, scope)<br/>returns a Flutter widget"]
  ui["Row(children: [Icon(Icons.star), ...])<br/>what the user sees"]
  json -->|"the registry looks up shop.rating"| decode
  decode --> build
  build -->|"scope.watch(rating.stars) evaluates the state and tracks it"| ui
```

The string `shop.rating` comes from the `type` getter of the class. The
screens write it at export; the app finds the builder by it. Both sides
use the same class, so they cannot disagree.

## A complete example {#a-complete-example}

A rating component and a toast action, from the contract to the screen.
The paths are those of a three-package project; in one package, they are
folders of `lib/`.

### 1. The contract (pure Dart) {#1-the-contract}

```dart
// contracts/lib/contracts.dart
import 'package:trama/widgets.dart';

/// A row of stars, drawn by the app.
final class Rating extends TramaWidget {
  const Rating({
    super.key,
    required this.stars,
    this.label,
    this.size,
    this.onTap,
  });

  factory Rating.fromJson(NodeReader r) => Rating(
    stars: r.require<int>('stars', PropType.integer),
    label: r.text('label'),
    size: r.config.number('size'),
    onTap: r.event('tap'),
  );

  final Value<int> stars; // variable: a state, an item field or .literal(4)
  final String? label; // text: 'Rated', 'Rated $stars' or name.asText
  final double? size; // configuration: a plain constant
  final Action? onTap; // event: any action

  @override
  String get type => 'shop.rating';

  @override
  void encode(NodeWriter w) => w
    ..value('stars', stars)
    ..text('label', label)
    ..config('size', size)
    ..event('tap', onTap);
}

/// Shows a short message at the bottom of the screen; the app does it.
final class ShowToast extends TramaAction {
  ShowToast({required this.message});

  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  final String message;

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

/// What the screens of `shop` may use besides the components of trama.
final shopCatalog = TramaCatalog(
  components: [specOf(Rating.fromJson)],
  actions: [actionSpecOf(ShowToast.fromJson)],
);
```

Each part has one job:

| Part | Job |
|---|---|
| the constructor | what screens write, with the same style as Flutter |
| the fields | the props, each of one [kind](./props.md): `Value<int>`, `String`, a plain type, an `Action` |
| `fromJson` | reads a node back into the class. It is also the contract: `specOf` runs it once to learn every prop, its type and its kind |
| `encode` | writes the fields into the node, in a fixed order |
| `type` (or `name` for an action) | the name in the JSON. App names carry a namespace (`shop.`); names without a dot belong to trama |

`fromJson` only reads and builds. No logic that depends on a value, and
no I/O: the SDK runs it with placeholders to derive the contract.

### 2. The module lists the catalog {#2-the-module-lists-the-catalog}

```dart
// screens/lib/shop_module.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'product_screen.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [ProductScreen()];
}
```

### 3. A screen uses the classes {#3-a-screen-uses-the-classes}

```dart
// screens/lib/product_screen.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final stars = state('stars', 3);

  @override
  Widget build() => Column(
    children: [
      const Text('How was it?'),
      Rating(
        stars: stars,
        label: '$stars of 5',
        size: 28,
        onTap: Do.set(stars, stars + const .literal(1))
            .then(ShowToast(message: 'Thanks!')),
      ),
    ],
  );
}
```

`trama export` writes:

```json
{"sdui": 1, "id": "shop/product", "state": {"stars": 3},
 "root": {"type": "column", "children": [
   {"type": "text", "data": "How was it?"},
   {"type": "shop.rating", "stars": {"$": "stars"}, "label": {"$": "'${stars} of 5'"},
    "size": 28,
    "on": {"tap": [
      {"do": "set", "path": "stars", "value": {"$": "stars + 1"}},
      {"do": "shop.toast", "message": "Thanks!"}]}}]}}
```

and in the manifest, the screen requires `shop.rating` and `shop.toast`:

```json
"requires": {"sdui": 1, "expr": 1,
  "components": {"column": 1, "shop.rating": 1, "text": 1},
  "actions": {"shop.toast": 1}, "functions": {}, "services": {}}
```

### 4. The app renders them (Flutter) {#4-the-app-renders-them}

```dart
// app/lib/trama/rating.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop_contracts/contracts.dart';
import 'package:trama_flutter/trama_flutter.dart';

final class RatingBuilder extends TramaBuilder<Rating> {
  const RatingBuilder();

  @override
  Widget build(BuildContext context, Rating node, TramaBuildScope s) {
    final stars = s.watch(node.stars) ?? 0; // evaluated and tracked
    final label = s.text(node.label); // the final text, or null
    return InkWell(
      onTap: s.handler(node.onTap),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= stars ? Icons.star : Icons.star_border, size: node.size),
          if (label != null) Text(label),
        ],
      ),
    );
  }
}

final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(action.message)));
    }
    return null;
  }
}
```

The builder reads each prop by its kind:

| Read | For |
|---|---|
| `s.watch(node.stars)` | a variable prop: evaluates it and rebuilds the node when it changes |
| `s.text(node.label)` | a text prop: the constant, or the evaluated interpolation |
| `node.size` | a configuration prop, as it is |
| `s.handler(node.onTap)` | an event: a `VoidCallback`, or `null` when the screen gave no action |
| `s.raw(node.color)`, `s.icon(node.icon)` | a value class of the DSL, an icon |
| `s.child(node.child)`, `s.children(node.children)` | child nodes and slots |

The handler gets the action already decoded, with its arguments
evaluated: `action.message` is the final text.

### 5. The registration {#5-the-registration}

```dart
// app/lib/trama/host.dart
TramaFlutter buildTrama() => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..node(Rating.fromJson, const RatingBuilder())
        ..handler(ShowToast.fromJson, const ShowToastHandler()))
      .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
);
```

`node` pairs a component class with its builder. `handler` pairs an
action class with its handler. From here, every node of type
`shop.rating` in any screen becomes a `RatingBuilder` widget.

## When the app does not have a component {#when-the-app-does-not-have-a-component}

trama checks at three moments.

**1. At export: the catalog.** A screen that uses a class the module
catalog does not list fails:

```text
trama: ProductScreen (shop/product): error unknown-component at root.children[1]:
  component "shop.rating" is not in the catalog; declare the component in the
  catalog of the module or use one of the basic catalog
trama: ProductScreen (shop/product): error unknown-action at root.children[1].on.tap[1]:
  action "shop.toast" is not in the catalog; declare the action in the catalog of
  the module or fix the name
```

**2. At load: requirements and capabilities.** Each exported screen lists
what it requires (`shop.rating: 1`). Each build of the app knows what it
can open: `registry.capabilities`, written to a file by
`trama capabilities`. When the app opens a screen, it picks the newest
version whose requirements it meets. An app released before `Rating`
existed does not open the new version. It opens:

- an older version of the screen that the manifest still keeps
  (`trama export --previous ... --keep-for ...`), or else
- the copy bundled in its assets, or else
- nothing: `TramaScreen` shows its `errorBuilder` with a
  `TramaLoadError` of kind `ErrorKind.version`, whose `missing` says
  `component shop.rating v1`. The app can show an update screen.

```dart
TramaScreen(
  'shop/product',
  errorBuilder: (context, error) =>
      error is TramaLoadError && error.kind == ErrorKind.version
          ? const UpdateAppView()
          : const RetryView(),
)
```

**3. Inside a screen: `Fallback`.** To keep one version that works in old
and new apps, wrap the new component:

```dart
Fallback(
  child: Rating(stars: stars),
  fallback: Text('$stars / 5'),
)
```

The screen no longer requires `shop.rating`, and the export reports a
missing class as a warning instead of an error. An app that has the
builder draws `Rating`; an older one draws the text.

If a node of an unknown type reaches the app anyway (a document written
by hand, a test), the node shows its `fallback`, or the `unknownBuilder`
of `TramaFlutter`. The rest of the screen still renders.

The details, with the CI flags, are in
[Compatibility and versions](./compatibility.md).

## Changing a contract {#changing-a-contract}

- Add optional props rather than change the meaning of existing ones.
- Raise `int get version => 2` on the class when new screens depend on a
  change (a new prop, a new event). Screens that use it then require
  `shop.rating: 2`, and older apps keep their older candidates.
- Keep the order of `encode`. It decides the bytes, and so the hash, of
  every exported screen that uses the component.

## Functions and services {#functions-and-services}

Functions and services are contracts with no class to write:

| Contract | In the contracts | In the screens | In the app |
|---|---|---|---|
| function | `const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1)` | `invoke(formatMoney.name, [price])`, usually through a helper | `..function(FunctionDefinition(formatMoney, impl))` |
| service | `const shopApi = ServiceSpec('shop.api')` | `Do.get(shopApi, '/products')` | `..service(shopApi, HttpTramaService(...))` |

List them in the catalog: `TramaCatalog(functions: [...], services: [...])`.
See [Functions](./state-and-expressions.md#functions) and
[Services](./services.md).

## A registry that does not render {#a-registry-that-does-not-render}

A Dart server, a tool or a test can know the contracts without Flutter:

```dart
final registry = TramaRegistry<void>()..declare(Rating.fromJson);
```

It validates documents and computes capabilities, but draws nothing.

## Recipes {#recipes}

- [Add a component](../guides/add-a-component.md), step by step.
- [Add an action](../guides/add-an-action.md), step by step.
- [Components](./components.md): the built-in components, icons, tokens
  and how to replace their builders with your design system.
