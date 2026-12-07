# trama_lint

Lint rules, quick fixes and assists for the screens written with the
Dart DSL of [trama](https://github.com/arvidev/trama), a Server-Driven UI
SDK for Flutter. It is an analyzer plugin (`analysis_server_plugin`), so its
diagnostics show in the IDE, in `dart analyze` and in `flutter analyze`,
with no extra process.

It catches, while you type, what would otherwise fail only when the
screen is exported or opened: `==` on an expression, a `ForEach` without a
key, a screen the export does not see, a component name without a
namespace.

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**

## Enable it

```yaml
# pubspec.yaml
dev_dependencies:
  trama_lint: ^0.0.1
```

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Then restart the analysis server; it reads the plugins only when it
starts. Plugins need Dart 3.10 or newer. `recommended.yaml` keeps each
rule with its own severity; `strict.yaml` raises the `info` rules to
warnings.

## Rules

`avoid_expr_equality`, `avoid_expr_null_comparison`,
`unhandled_request_error`, `unused_state`, `unused_param`,
`missing_foreach_key`, `duplicate_node_key`,
`app_name_needs_namespace`, `screen_imports_flutter`,
`screen_not_exported`, `screen_id_mismatch`, `dsl_import_needs_prefix`,
`input_action_without_debounce`, `component_outside_contract` and
`result_after_on_error`.

Suppress one with the plugin name before the code:

```dart
// ignore: trama_lint/missing_foreach_key
```

Every rule with a bad and a good example, the configuration and the
assists are in the [lint reference](https://trama.arvidev.com/docs/reference/lint/).
