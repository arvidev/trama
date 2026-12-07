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
`ForEach` without a key, a screen the export does not see, a component name
without a namespace.

## Enable it {#enable-it}

Add it to the `dev_dependencies` and include a preset from the
`analysis_options.yaml` at the root of the project (or of the pub
workspace):

```yaml
# pubspec.yaml
dev_dependencies:
  trama_lint: ^0.0.1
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
      version: ^0.0.1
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
| [`avoid_expr_null_comparison`](#avoid_expr_null_comparison) | error | use `.eq(null)` / `.neq(null)` |
| [`unhandled_request_error`](#unhandled_request_error) | warning | add `.onError(...)` |
| [`unused_state`](#unused_state) | warning | remove the state |
| [`unused_param`](#unused_param) | warning | remove the parameter and its entry in `params:` |
| [`missing_foreach_key`](#missing_foreach_key) | warning | add `key: (item) => item['id']` |
| [`duplicate_node_key`](#duplicate_node_key) | error | |
| [`app_name_needs_namespace`](#app_name_needs_namespace) | error | add the namespace |
| [`screen_imports_flutter`](#screen_imports_flutter) | error | remove the import |
| [`screen_not_exported`](#screen_not_exported) | warning | |
| [`screen_id_mismatch`](#screen_id_mismatch) | warning | change the id |
| [`dsl_import_needs_prefix`](#dsl_import_needs_prefix) | warning | import the DSL `as dsl` |
| [`input_action_without_debounce`](#input_action_without_debounce) | info (warning in `strict`) | add `.debounce(...)` |
| [`component_outside_contract`](#component_outside_contract) | warning | |
| [`result_after_on_error`](#result_after_on_error) | info (warning in `strict`) | wrap in `Do.when(x.neq(null), ...)` |

### `avoid_expr_equality` {#avoid_expr_equality}

`==` and `!=` on an `Expr` compare the Dart objects while the screen is
generated (and throw), instead of the values on the device. Comparing with
`null` is the next rule.

```dart
Visibility(visible: count == 0, child: empty); // bad
Visibility(visible: count.eq(0), child: empty); // good
```

### `avoid_expr_null_comparison` {#avoid_expr_null_comparison}

`== null` and `!= null` on an `Expr` never reach the `==` of the DSL: Dart
compares with `null` by identity. The result is a constant fixed while the
screen is generated (`false` for `==`, `true` for `!=`), and the export
accepts it. A nullable `Expr?` compared with `null` is a plain Dart null
check and is not reported.

```dart
Visibility(visible: failure != null, child: message); // bad: always shown
Visibility(visible: failure.neq(null), child: message); // good
```

### `unhandled_request_error` {#unhandled_request_error}

A request (`Do.get`, `Do.post`, `Do.put`, `Do.patch`, `Do.delete`,
`Do.fetch`, `fetch`) without `onError` stops the sequence when it fails.
`onError` applies to the last step before it, so in
`Do.get(...).then(b).onError(h)` it handles `b`, not the request; on
`Do.all`, `Do.when` and `If` it handles the whole group. Requests in the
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

A public `state(...)` of a screen file (`lib/screens/`, not a `_*.dart`
helper, whose states the screens that import it read) that the file never
reads nor writes. List it in `Screen(state: ...)` to keep it in the
document anyway. Private and local states are reported by the analyzer
(`unused_element`, `unused_local_variable`).

```dart
final draft = state('draft', ''); // bad: never used
final screen = Screen(id: 'shop/home', state: [draft], build: ...); // good
```

### `unused_param` {#unused_param}

A `param(...)` that is only declared in `Screen(params: ...)`: whoever opens
the screen still has to pass it. Checked when local, private, or public in
a screen file.

```dart
final id = param<String>('id');
Screen(id: 'shop/product', params: [id], build: () => Text('Product')); // bad
Screen(id: 'shop/product', params: [id], build: () => Text('$id')); // good
```

### `missing_foreach_key` {#missing_foreach_key}

Without `key:`, the items of a `ForEach` lose their state (focus, scroll,
animation) when the list changes.

```dart
ForEach(tasks, (task) => TaskRow(task)); // bad
ForEach(tasks, (task) => TaskRow(task), key: (task) => task['id']); // good
```

### `duplicate_node_key` {#duplicate_node_key}

Two `key: Key('x')` with the same value in one build (the `build:` of a
`Screen`, the `build` of a `StatelessWidget`, or one tree of widgets):
the document would have two nodes with the same `id`.

```dart
Column(children: [
  Text('a', key: const Key('title')),
  Text('b', key: const Key('title')), // bad
]);
```

### `app_name_needs_namespace` {#app_name_needs_namespace}

Names without a dot belong to trama; a `ComponentSpec`, `ActionSpec` or
`FunctionSpec` of an app is named `namespace.name`, or the registry refuses
it. The fix takes the namespace of the other specs and screens of the file.

```dart
const card = ComponentSpec('card'); // bad
const card = ComponentSpec('shop.card'); // good
```

### `screen_imports_flutter` {#screen_imports_flutter}

A screen (`lib/screens/`) or a contract (a library of `lib/` that declares
specs) importing `package:flutter/...`, `dart:ui` or `dart:io`: `trama
export` runs them on the Dart VM, without Flutter.

```dart
import 'package:flutter/material.dart'; // bad, in lib/screens/home.dart
import 'package:trama/widgets.dart'; // good
```

### `screen_not_exported` {#screen_not_exported}

`trama export` reads the top-level `final screen = Screen(...)` only from
the files of `lib/screens/` whose names do not start with `_`. Screens
built in an app under another name are not checked. In a package without
`lib/screens/` (the single package of `trama create`), the export and the
rules about screens use `lib/trama/screens/` instead.

```dart
// lib/home.dart or lib/screens/_home.dart: bad
final screen = Screen(id: 'shop/home', build: ...);
// lib/screens/home.dart: good
```

### `screen_id_mismatch` {#screen_id_mismatch}

In `lib/screens/`, the id of a screen is `<namespace>/<path of the file>`,
with the namespace most screens of the package use (the export accepts a
single one).

```dart
// lib/screens/cart/summary.dart, next to screens of "shop"
Screen(id: 'promo/summary', ...); // bad
Screen(id: 'shop/cart/summary', ...); // good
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

### `component_outside_contract` {#component_outside_contract}

A `Node` with its `ComponentSpec` written in place, whose name no
top-level `ComponentSpec` visible to the file declares (in the file, in
what it imports or exports, transitively, the basic catalog included): no
catalog lists the component, so the export refuses it
(`unknown-component`). Names that are not literals, and names without a
namespace (left to `app_name_needs_namespace`), are skipped. There is no
quick fix: the widget of an undeclared component cannot be found. The
assist "Create the component spec" declares one.

```dart
Node(ComponentSpec('shop.map'), props: {'zoom': 3}); // bad
const mapSpec = ComponentSpec(
  'shop.map',
  props: {'zoom': Prop(PropType.integer)},
);
Node(mapSpec, props: {'zoom': 3}); // good, with mapSpec in the catalog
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
    .then(Do.when(response.neq(null),
        then: Do.set(orders, response.body))); // good
```

## Assists {#assists}

Dart's "Wrap with widget" assists only know the widgets of Flutter; the
widgets of the DSL get their own. Put the cursor on the name of a widget
of the DSL (or select it whole) and open the code actions:

- **Wrap with Visibility, Column, Row, Padding, Center or
  GestureDetector**: `Visibility(visible: true, ...)`,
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
- **Create the component spec**: on a `Node(ComponentSpec('shop.map'))`,
  declares `const mapSpec = ComponentSpec('shop.map', ...)` with the props
  (typed from their values), events, children, slots, variant and `bind`
  the node uses, and points the node at it.
