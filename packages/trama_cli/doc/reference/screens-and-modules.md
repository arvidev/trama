---
title: Screens and modules
description: A screen is a class that extends Screen; a TramaModule lists the screens of one namespace. Ids, options, lifecycle and what the export checks.
---

# Screens and modules

A **screen** is a class that extends `Screen`. A **module** is a class
that extends `TramaModule` and lists the screens of one namespace. Both
are pure Dart and import `package:trama/widgets.dart`.

## A screen {#a-screen}

```dart
import 'package:trama/widgets.dart';

final class OrderScreen extends Screen {
  OrderScreen() : super('shop/order');

  late final orderId = param<String>('orderId');
  late final loading = state('loading', false);

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit => loading.set(const .literal(true));

  @override
  Widget build() => Text(
    when(loading, const .literal('Loading'), .literal('Order $orderId'))
        .asText,
  );
}
```

- **The id** goes to `super`: `<namespace>/<name>`, with lowercase
  letters, digits, `_` and `-`. The name may have `/`
  (`shop/cart/summary`). An invalid id throws `AuthorException` in the
  constructor.
- **`build()`** returns the root widget. It runs once, at export time,
  to build the document. It does not run on the device.
- **Handles** (states, params, named actions, feeds, document functions)
  are `late final` fields. Each one is created once, the first time it is
  read, so they may refer to each other in any order. No field may be
  named `id`, because it would hide the id of the screen.

## The options of a screen {#screen-options}

Every option is a getter with an empty default. Override only what the
screen needs.

| Getter | Type | What it is |
|---|---|---|
| `params` | `List<ParamRef<Object?>>` | the parameters the screen takes; see [State and expressions](./state-and-expressions.md#params) |
| `extraState` | `List<StateRef<Object?>>` | states to keep even if no node reads them (a draft only the app writes) |
| `shared` | `List<StateRef<Object?>>` | states a Flutter page may share between screens; see [Shared state](../app/flutter-and-trama.md#shared-state) |
| `onInit` | `Action?` | runs once, after the first frame |
| `on` | `Map<String, Action>` | handlers by name: `dispose`, and the events the app sends with `controller.dispatch(name, data)` |
| `canPop` | `Value<bool>?` | whether the user may leave; see [Exit guard](./navigation.md#exit-guard) |
| `onPopRequest` | `Action?` | runs when the user tries to leave and `canPop` is false |
| `build()` | `Widget` | the root widget (required) |

States that `build()` or an action reads are added to the document on
their own. `extraState` is only for states that nothing reads.

```dart
@override
Map<String, Action> get on => {
  'refresh': Do.run(load).policy(.restart),
  'dispose': Do.emit('order.closed'),
};
```

## A module {#a-module}

```dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'cart/cart_screen.dart';
import 'home_screen.dart';
import 'order_screen.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen(), CartScreen(), OrderScreen()];
}
```

| Getter | Default | What it is |
|---|---|---|
| `namespace` | (required) | the first segment of every id, and the folder of the export: lowercase letters, digits and `_`, starting with a letter |
| `catalog` | empty | the [contracts](./contracts.md) of the app the screens may use, merged with the built-in components |
| `validators` | none | extra `TramaValidator`s that run on each screen after the protocol validation |
| `screens` | (required) | a new instance of each screen class |

The module needs a public constructor without arguments: the export
calls it.

## Every module: `TramaScreens` {#trama-screens}

A base_sdui declares one `TramaScreens`: the list of every module that
`trama export` publishes and that [`trama link`](../app/live-edits.md)
links to the app in debug. A micro_sdui may declare its own, to group its
modules, and the base_sdui spreads them
([Architecture](../architecture.md#screens-side)):

```dart
final class AcmeScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [
    ShopModule(),
    ...WalletScreens().modules, // a micro_sdui, by path or git
  ];
}
```

With a `TramaScreens`, the export takes exactly its `modules`; without
one, it creates every module of `lib/`. A package has at most one that
is not abstract, with a public constructor without arguments. Two
modules may not share a namespace.

## Where files live {#where-files-live}

There is no folder convention. `trama export` (and `trama dev`,
`trama check`, `trama mcp`) scans the whole `lib/` of the package for
non-abstract classes that extend `TramaScreens`, `TramaModule` and
`Screen` (and, from a `TramaScreens`, the `lib/` of the micro_sdui it
depends on). Group screens
by feature if you like:

```text
lib/
  shop_module.dart
  home_screen.dart
  order_screen.dart
  cart/cart_screen.dart
  cart/cart_state.dart      helpers shared by cart screens
```

A file without a `Screen` class is not exported, so helpers may live
anywhere.

## What the export checks {#what-the-export-checks}

| Code | When |
|---|---|
| `unlisted-screen` | a non-abstract `Screen` class that no module lists. Add it to `screens`, or make it `abstract` if it is a base class |
| `namespace` | an id that does not start with `<namespace>/`, or an invalid namespace |
| `duplicate-id` | two screens with the same id |
| `duplicate-namespace` | two modules with the same namespace |
| `no-screens` | a module with no screens |
| `dsl` | the DSL refused something while building the screen (see below) |

A package may have several modules. Each one is exported to its own
folder: `<out>/<namespace>/manifest.json` and `<out>/<namespace>/files/`.

The DSL throws an `AuthorException` while it builds a screen for, among
others: `==` on an expression, a `push` whose params do not match the
target screen, a local read outside the steps that filled it, an
expression in a configuration prop, a param or shared state listed twice,
`init` in both `on` and `onInit`. `trama export` and `trama dev` print it
with the file of the screen.

## The document of a screen {#the-document-of-a-screen}

`OrderScreen().toJson()` builds the document without exporting. It is
the JSON the app receives:

```dart
final json = OrderScreen().toJson();
final document = TramaDocument.parse(json); // runs in a test, see Testing
```

The keys of that JSON are described in [Protocol](./protocol.md). The
app can also show such a document directly, without a file:
`TramaScreen.document(document)`. See
[Integrating into an existing app](../app/flutter-and-trama.md#open-trama-from-flutter).
