## 0.0.7

- No changes of its own; released with trama 0.0.7.
- The links of the README point to the new documentation site, and the API reference link to the documentation of the package on pub.dev.

## 0.0.6

- No changes of its own; released with trama 0.0.6.

## 0.0.5

- The `recommended` and `strict` presets name the version of the package again (0.0.4 shipped them with `trama_lint: ^0.0.3`).

## 0.0.4

- New rule `app_imports_sdui` (error): a library of a Flutter package that imports a library of another package exporting a `Screen`, a `TramaModule` or a `TramaScreens` (a base_sdui or a micro_sdui). The app reads the screens as exported files; `lib/main_dev.dart` of `trama link` ignores the rule.

## 0.0.3

- Released with trama 0.0.3 (encrypted cache, `BearerAuthSource`, runtime hardening and `trama_server`).
- New `example/README.md`: enabling the plugin and a rule with its quick fix.

## 0.0.2

- `unhandled_request_error` follows requests inside `Do.parallel([...])` and `Do.unawaited(...)`: the `onError` of the group handles them.

- The fixes write the typed DSL: `UseExprNullComparison` gives `a.isNull` / `a.isNotNull`, `UseExprEquality` wraps a constant (`count.eq(.literal(3))`), `GuardResult` guards with `Do.when(r.isNotNull, ...)`, and `Wrap with Visibility` writes `visible: const .literal(true)`.
- New test `repository_test.dart`: runs every rule of the plugin over every member of the workspace, outside the analysis server, so a finding fails on every run. `flutter analyze` at the root of the workspace printed the findings of the plugin only on some runs: it answers when the server is done, and the plugin had resolved the libraries of a few contexts only by then (measured: 5 to 6 libraries of `integration/` in 4 cold runs). The findings were real (`missing_foreach_key` in tests of `trama`, `app_name_needs_namespace` in two tests of `trama_components`); those tests now say why with an `ignore`.

Breaking: rules follow screen classes and modules, not folders.

- `screen_imports_flutter` checks the libraries of `lib/` that declare a class extending `Screen` or `TramaModule` (and contracts), in any folder.
- `screen_id_mismatch` checks the id a screen class passes to `super(...)` against the namespaces of the modules of the package; its fix changes the namespace.
- `screen_not_exported` reports a screen class that no `TramaModule` of the package lists (packages without modules are left alone).
- `unused_state` and `unused_param` check the `late final` fields of screen classes; a param only listed in `params` is unused, a state listed in `extraState` is used.
- `duplicate_node_key` scopes keys by the `build()` method of a screen class.

Breaking: rules follow the component and action classes.

- `component_outside_contract` and the "Create the component spec" assist are removed (`Node(ComponentSpec(...))` no longer exists).
- `app_name_needs_namespace` reads the `type` getter of a `TramaWidget` and the `name` getter of a `TramaAction` (and `FunctionSpec`), no longer `ComponentSpec`/`ActionSpec`.
- `screen_imports_flutter` treats a library that declares a `TramaWidget` or `TramaAction` class as a contract.

## 0.0.1

First public release.

- Lint rules for the trama DSL, with `recommended` and `strict` presets and data-driven fixes.
