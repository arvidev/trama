## 0.0.7

- No changes of its own; released with trama 0.0.7.
- The links of the README point to the new documentation site, and the API reference link to the documentation of the package on pub.dev.

## 0.0.6

- No changes of its own; released with trama 0.0.6.

## 0.0.5

- No changes of its own; released with trama 0.0.5.

## 0.0.4

- No changes of its own; released with trama 0.0.4.

## 0.0.3

- No changes of its own; released with trama 0.0.3 (encrypted cache, `BearerAuthSource`, runtime hardening and `trama_server`).

## 0.0.2

- The builders read the shapes, constraints, themes, styles and the other value classes of the DSL with `s.raw`, and the props by widget state (`ByState`) with the same `WidgetStateProperty` they built from the map by state.
- The builders read texts with `s.text`, configuration as plain fields and variable props with `s.watch`; the value classes with the names of a Flutter enum with `s.enumOfValue`. No builder uses `s.watchLegacy`.

Breaking: one builder class per component; icons by code point.

- `IconBuilder`, `ImageBuilder`, `SelectableTextBuilder`, `SwitchBuilder` and `SwitchListTileBuilder` replace the last builder functions; the legacy maps (`WidgetBuilders`, `_registerMaterial`) and the files `material/surfaces.dart`, `material/selection.dart`, `material/progress.dart` and `widgets/text.dart` are gone (the feed placeholder of Material lives with `materialComponents`).
- `materialIcons` and the icon set of `materialComponents` are gone: `icon` builds the `IconData` from the code point, so apps build with `--no-tree-shake-icons`. `TokenFallbacks.iconPlaceholder` is gone. `inputDecorationOf(TramaContext, ...)` is no longer exported.
- The Material `show*` actions use `PresentHandler` of `trama_core`; the icons of the pickers are read by code point.

## 0.0.1

First public release.

- A catalog of ready widgets for trama: layout, text, buttons, lists with paging, forms, date and time pickers, dialogs and snack bars.
- Adaptive variants that follow the platform.
