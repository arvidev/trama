<!-- Generated from https://trama.arvidev.com/tools/lint/; edit the site. -->

# trama_lint

An analyzer plugin: the mistakes the export would catch, and some it cannot, shown while you type, with assists to edit the DSL.

## Turn it on

```bash
dart pub add --dev trama_lint   # flutter pub add --dev in a Flutter package
```

`analysis_options.yaml`:

```yaml
include: package:trama_lint/strict.yaml
```

Restart the analysis server once. A rule firing:

```text
warning - lib/home.dart:11:14 - The state 'unused' is never read nor written. Try removing it, or listing it in the extraState of the screen. - unused_state
```

## Presets

|   |   |
| --- | --- |
| `package:trama_lint/recommended.yaml` | every rule, each with its own severity |
| `package:trama_lint/strict.yaml` | every rule, with `input_action_without_debounce` and `result_after_on_error` raised to warnings, so `--fatal-warnings` fails on them |

## Rules

| Rule | Severity | What it finds |
| --- | --- | --- |
| `app_imports_sdui` | error | A Flutter package (a base_app, a micro_app, a micro_module) importing a library of another package that exports screens, modules or a TramaScreens: a base_sdui or a micro_sdui |
| `app_name_needs_namespace` | error | A component, action or function of the app named without a namespace, such as String get type => 'card' in a TramaWidget, String get name => 'toast' in a TramaAction or FunctionSpec('money'): the registry refuses it when the app registers it. |
| `avoid_expr_equality` | error | == or != with an Expr: it compares the Dart objects while the screen is generated (and throws), instead of comparing the values on the device. |
| `avoid_expr_null_comparison` | error | == or != between an Expr and null: Dart compares with null by identity, without calling ==, so the comparison is a constant (false or true) frozen while the screen is generated, never a test of the value on the device. |
| `dsl_import_needs_prefix` | warning | A file that imports Flutter and the DSL of trama without a prefix: both have Text, Column, Key and the other names of Flutter, so the shared names are ambiguous |
| `duplicate_node_key` | error | Two Key('x') of the DSL with the same value in one build: the document would have two nodes with the same id. |
| `input_action_without_debounce` | info | An onChanged: of a widget of the DSL whose action makes a request and has no debounce: one request per key typed. |
| `missing_foreach_key` | warning | A ForEach without key:: when the list changes, items lose their state (focus, scroll, animation) to their neighbours. |
| `result_after_on_error` | info | A request whose onError lets the sequence go on, followed by a then that reads the into of the request without a guard: after a failure, that local is null. |
| `screen_id_mismatch` | warning | A screen class whose id (the literal it passes to super(...)) has a namespace that no module of the package declares: the export reports it as namespace once a module lists the screen |
| `screen_imports_flutter` | error | A screen or a module (a library of lib/ that declares a class that extends Screen or TramaModule, in any folder) or a contract (a library of lib/ that declares a component or an action class, or a function or service spec) importing Flutter, dart:ui or dart:io: trama export runs them on the Dart VM, without Flutter, and screens also run on the web. |
| `screen_not_exported` | warning | A class of lib/ that extends Screen and that no TramaModule of the package lists in its screens: trama export and trama check fail with unlisted-screen until a module lists it |
| `unhandled_request_error` | warning | A request of the DSL whose failure no onError handles: the failure stops the sequence and is only reported to the app. |
| `unused_state` | warning | A state('x', ...) field of a screen class (or a public top-level one of a file that declares a screen) that the library never reads nor writes |

## Assists

On a node of the DSL, the quick actions of the editor offer:

`Wrap with Column`, `Wrap with Row`, `Wrap with Padding`, `Wrap with Center`, `Wrap with Visibility`, `Wrap with GestureDetector`, `Wrap with ForEach`, `Remove this node, keeping its child`, `Extract to a NamedAction`

Source: https://trama.arvidev.com/tools/lint/
