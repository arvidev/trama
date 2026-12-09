---
title: Lint
description: The trama_lint analyzer plugin, every rule with a bad and a good example, the presets, suppression and the assists.
---

# Lint reference

`trama_lint` is an analyzer plugin (`analysis_server_plugin`) with lint
rules, quick fixes and assists for screens written with the DSL. Its
diagnostics show in the IDE, in `dart analyze` and in `flutter analyze`,
with no extra process. It catches, while you type, what would otherwise
fail only when the screen is exported or opened: `==` on an expression, a
`ForEach` without a key, a screen class that no module lists, a component
name without a namespace.

## Enable it {#enable-it}

Add it to the `dev_dependencies` and include a preset from the
`analysis_options.yaml` at the root of the project (or of the pub
workspace):

```yaml
# pubspec.yaml
dev_dependencies:
  trama_lint: ^0.0.5
```

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Then restart the analysis server (in VS Code, "Dart: Restart Analysis
Server"); it reads the plugins only when it starts. Plugins need Dart 3.10
or newer.

| Preset | Severities |
|---|---|
| `recommended.yaml` | each rule with its own severity (below) |
| `strict.yaml` | the same, with the `info` rules raised to warnings, so `dart analyze --fatal-warnings` fails on them |

Notes on the configuration:

- Only the `analysis_options.yaml` files that include a preset run the
  plugin. A nested `analysis_options.yaml` (of a package in a workspace)
  replaces the one above it, so it includes the preset too.
- A `trama_lint:` entry under `plugins:` replaces the one of the preset,
  with its severities. To change a severity, copy the entry of the preset
  and edit its `diagnostics:`:

  ```yaml
  plugins:
    trama_lint:
      version: ^0.0.5
      diagnostics:
        input_action_without_debounce: error
        screen_id_mismatch: false
  ```

- To load the plugin from a local folder (a fork, a monorepo), keep the
  preset and add an override:

  ```yaml
  include: package:trama_lint/strict.yaml

  plugins:
    dependency_overrides:
      trama_lint:
        path: ../trama_lint
  ```

## Suppress a diagnostic {#suppress-a-diagnostic}

The plugin name comes before the code:

```dart
// ignore: trama_lint/missing_foreach_key
ForEach(tags, (tag) => Chip(label: Text('$tag'))),
```

```dart
// ignore_for_file: trama_lint/unhandled_request_error
```

## Rules {#rules}

| Code | Severity | Quick fix |
|---|---|---|
| [`avoid_expr_equality`](#avoid_expr_equality) | error | use `.eq()` / `.neq()` |
| [`avoid_expr_null_comparison`](#avoid_expr_null_comparison) | error | use `.isNull` / `.isNotNull` |
| [`unhandled_request_error`](#unhandled_request_error) | warning | add `.onError(...)` |
| [`unused_state`](#unused_state) | warning | remove the state |
| [`unused_param`](#unused_param) | warning | remove the parameter and its entry in `params` |
| [`missing_foreach_key`](#missing_foreach_key) | warning | add `key: (item) => item['id']` |
| [`duplicate_node_key`](#duplicate_node_key) | error | |
| [`app_name_needs_namespace`](#app_name_needs_namespace) | error | add the namespace |
| [`screen_imports_flutter`](#screen_imports_flutter) | error | remove the import |
| [`app_imports_sdui`](#app_imports_sdui) | error | |
| [`screen_not_exported`](#screen_not_exported) | warning | |
| [`screen_id_mismatch`](#screen_id_mismatch) | warning | change the namespace of the id |
| [`dsl_import_needs_prefix`](#dsl_import_needs_prefix) | warning | import the DSL `as dsl` |
| [`input_action_without_debounce`](#input_action_without_debounce) | info (warning in `strict`) | add `.debounce(...)` |
| [`result_after_on_error`](#result_after_on_error) | info (warning in `strict`) | wrap in `Do.when(x.isNotNull, ...)` |

### `avoid_expr_equality` {#avoid_expr_equality}

`==` and `!=` on an `Expr` compare the Dart objects while the screen is
generated (and throw), instead of the values on the device. Comparing with
`null` is the next rule.

```dart
Visibility(visible: count == 0, child: empty); // bad
Visibility(visible: count.eq(const .literal(0)), child: empty); // good
```

### `avoid_expr_null_comparison` {#avoid_expr_null_comparison}

`== null` and `!= null` on an `Expr` never reach the `==` of the DSL: Dart
compares with `null` by identity. The result is a constant fixed while the
screen is generated (`false` for `==`, `true` for `!=`), and the export
accepts it. A nullable `Expr?` compared with `null` is a plain Dart null
check and is not reported.

```dart
Visibility(visible: failure != null, child: message); // bad: always shown
Visibility(visible: failure.isNotNull, child: message); // good
```

### `unhandled_request_error` {#unhandled_request_error}

A request (`Do.get`, `Do.post`, `Do.put`, `Do.patch`, `Do.delete`,
`Do.fetch`, `fetch`) without `onError` stops the sequence when it fails.
`onError` applies to the last step before it, so in
`Do.get(...).then(b).onError(h)` it handles `b`, not the request; on
`Do.all`, `Do.parallel`, `Do.unawaited`, `Do.when` and `If` it handles
the whole group. Requests in the
`load:` of a `feed` are handled by the feed. A request returned by a
helper function or kept in a variable is followed to where the same file
uses it (`on: {'refresh': reload()}` reports the request inside
`reload`); one used only by other files is left to them.

```dart
onPressed: Do.post(api, '/orders', body: draft), // bad
onPressed: Do.post(api, '/orders', body: draft)
    .onError((e) => Do.set(failure, e.message)), // good
```

### `unused_state` {#unused_state}

A `late final` state field of a screen class (or a public top-level
`state(...)` of a file that declares a screen class) that the library never
reads nor writes. List it in the `extraState` getter to keep it in the
document anyway: that counts as a use. Private and local states are
reported by the analyzer (`unused_element`, `unused_local_variable`).

```dart
final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final draft = state('draft', ''); // bad: never used

  @override
  List<StateRef<Object?>> get extraState => [draft]; // good

  @override
  Widget build() => const Text('Home');
}
```

### `unused_param` {#unused_param}

A `param(...)` that is only listed in the `params` getter: whoever opens
the screen still has to pass it. Checked on the `late final` fields of
screen classes, and on local, private, or public top-level params of a file
that declares a screen class.

```dart
final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final productId = param<String>('id');

  @override
  List<ParamRef<Object?>> get params => [productId];

  @override
  Widget build() => const Text('Product'); // bad
  // Widget build() => Text('Product $productId'); // good
}
```

### `missing_foreach_key` {#missing_foreach_key}

Without `key:`, the items of a `ForEach` lose their state (focus, scroll,
animation) when the list changes.

```dart
ForEach(tasks, (task) => TaskRow(task)); // bad
ForEach(tasks, (task) => TaskRow(task), key: (task) => task['id']); // good
```

### `duplicate_node_key` {#duplicate_node_key}

Two `key: Key('x')` with the same value in one build (the `build()`
method of a `Screen` class or of a `StatelessWidget`, or one tree of
widgets): the document would have two nodes with the same `id`.

```dart
Column(children: [
  Text('a', key: const Key('title')),
  Text('b', key: const Key('title')), // bad
]);
```

### `app_name_needs_namespace` {#app_name_needs_namespace}

Names without a dot belong to trama; the components and actions of an
app (the `type` of a `TramaWidget` class, the `name` of a `TramaAction`
class) and its functions (`FunctionSpec`) are named `namespace.name`, or
the registry refuses them. The rule reads the literal the `type` or
`name` getter returns. The fix takes the namespace of the other classes,
specs and screens of the file.

```dart
@override
String get type => 'badge'; // bad, in a TramaWidget
@override
String get type => 'shop.badge'; // good
const money = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1); // good
```

### `screen_imports_flutter` {#screen_imports_flutter}

A screen or a module (a library of `lib/`, in any folder, that declares a
class extending `Screen` or `TramaModule`) or a contract (a library of
`lib/` that declares a component or an action class, extending
`TramaWidget` or `TramaAction`, or a top-level `FunctionSpec` or
`ServiceSpec`) importing `package:flutter/...`, `dart:ui` or
`dart:io`: `trama export` runs them on the Dart VM, without Flutter.

```dart
// lib/home/home_screen.dart, which declares a class extending Screen
import 'package:flutter/material.dart'; // bad
import 'package:trama/widgets.dart'; // good
```

### `app_imports_sdui` {#app_imports_sdui}

A library of `lib/` of a Flutter package (a base_app, a micro_module or a
micro_app: its `pubspec.yaml` depends on the Flutter SDK) that imports a
library of another package which exports a class extending `Screen`,
`TramaModule` or `TramaScreens`: a base_sdui or a micro_sdui. The app
reads the screens as exported files and never ships their code
([Architecture](../architecture.md#rules)). Open screens by id, with the
ids kept in the contracts. `lib/main_dev.dart`, which
[`trama link`](./cli.md#trama-link) writes out of git for debug, ignores
the rule.

```dart
// app/lib/home_page.dart
import 'package:wallet_sdui/wallet_sdui.dart'; // bad: a micro_sdui
import 'package:shop_contracts/contracts.dart'; // good: walletEntry
```

### `screen_not_exported` {#screen_not_exported}

A non-abstract class that extends `Screen` and that no `TramaModule` of
the package lists in its `screens`: `trama export` and `trama check` fail
with `unlisted-screen` until a module lists it. The modules are read
anywhere in `lib/`, as the export finds them. Abstract classes (bases of
other screens) are left out, and so is a package without modules (an app
that builds screens on the device). Fix it by adding `Name()` to the
`screens` of a module, or by making the class `abstract`.

```dart
// lib/cart/cart_screen.dart
final class CartScreen extends Screen {
  CartScreen() : super('shop/cart');

  @override
  Widget build() => const Text('Cart');
}

// lib/shop_module.dart
final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  List<Screen> get screens => [HomeScreen()]; // bad: CartScreen is missing
  // List<Screen> get screens => [HomeScreen(), CartScreen()]; // good
}
```

### `screen_id_mismatch` {#screen_id_mismatch}

The id a screen class passes to `super(...)` starts with the namespace of
a module of the package (the `namespace` of the classes of `lib/` that
extend `TramaModule`, in any folder); the export reports any other id as
`namespace`. The file path does not matter. The quick fix changes the
namespace of the id.

```dart
// the package has one module, with the namespace "shop"
final class CartSummaryScreen extends Screen {
  CartSummaryScreen() : super('promo/cart/summary'); // bad
  // CartSummaryScreen() : super('shop/cart/summary'); // good

  @override
  Widget build() => const Text('Summary');
}
```

### `dsl_import_needs_prefix` {#dsl_import_needs_prefix}

Flutter and the DSL share `Text`, `Column`, `Key` and the other widget
names, so a file of a hybrid app that imports both without a prefix gets
ambiguous names. The fix adds `as dsl` and prefixes the names the file
already uses from the DSL.

```dart
import 'package:flutter/material.dart';
import 'package:trama/widgets.dart'; // bad
import 'package:trama/widgets.dart' as dsl; // good
```

### `input_action_without_debounce` {#input_action_without_debounce}

An `onChanged:` whose action makes a request (directly or through a
`NamedAction` of the same library) runs it on every key typed.

```dart
TextField(bind: query, onChanged: Do.run(search)); // bad
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
); // good
```

### `result_after_on_error` {#result_after_on_error}

When a request fails and its `onError` handles the failure, the sequence
goes on with the `into:` (or `.into(...)`, or the `result:` of `fetch`) of
the request set to `null`. A `then` after the `onError` that reads it
needs a guard: a `Do.when`, `If` or `when` whose condition reads it, or
`.orElse(...)` on what it reads. `onError` applies to the last step
before it, as in `unhandled_request_error`; a handler that reads or writes
the local, and a step that fills it again, end the check.

```dart
Do.get(api, '/orders', into: response)
    .onError((e) => Do.set(failure, e.message))
    .then(Do.set(orders, response.body)); // bad
Do.get(api, '/orders', into: response)
    .onError((e) => Do.set(failure, e.message))
    .then(Do.when(response.isNotNull,
        then: Do.set(orders, response.body))); // good
```

## Assists {#assists}

Dart's "Wrap with widget" assists only know the widgets of Flutter; the
widgets of the DSL get their own. Put the cursor on the name of a widget
of the DSL (or select it whole) and open the code actions:

- **Wrap with Visibility, Column, Row, Padding, Center or
  GestureDetector**: `Visibility(visible: const .literal(true), ...)`,
  `Padding(padding: EdgeInsets.all(8), ...)` and
  `GestureDetector(onTap: Do.nothing, ...)` leave the placeholder
  selected. The widget must be one the file sees (with its import prefix);
  `GestureDetector` is not offered in a constant context.
- **Wrap with ForEach**: for an item of a list of widgets, outside a
  constant context; the list to repeat over is picked among the lists of
  the DSL the file declares (and the parameters around), and the key is
  `(item) => item['id']`.
- **Remove this node, keeping its child**: when a single argument holds
  widgets (`child:`, or a `children:` with one item).
- **Extract to a NamedAction**: with the cursor on `Do` or its method,
  moves the chain (with its `then`, `onError`, `whenComplete` and `into`)
  to a top-level `NamedAction<void>` and calls it with `Do.run(...)`. Not
  offered when the chain reads a local variable, a parameter (such as the
  item of a `ForEach`), a member of the class, or a local of the sequence
  it does not fill itself, nor when it has a `Do.returns`.
