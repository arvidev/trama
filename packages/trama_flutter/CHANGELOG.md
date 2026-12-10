## 0.0.7

- No changes of its own; released with trama 0.0.7.
- The links of the README point to the new documentation site, and the API reference link to the documentation of the package on pub.dev.

## 0.0.6

- The menus of the trama tab of DevTools open again ("choose a session" of State, Tree and Load showed a grey box): the tab runs in a `MaterialApp` of `material_ui` of its own, so the routes of its menus stay under its localizations and theme. The theme still follows the light or dark choice of DevTools.

## 0.0.5

- The trama tab of DevTools shows again: inside the `MaterialApp` of `package:flutter/material.dart` that DevTools builds, the `material_ui` widgets of the tab found no `MaterialLocalizations` of their own and a release build drew only a grey box. The extension config is on the version of the package again.

## 0.0.4

- New `TramaDev.link(screens, base:)`: links the `TramaScreens` of a base_sdui in debug (as `lib/main_dev.dart` of `trama link` does). `TramaDev.sourceOr` then plans the screens in memory, as `trama export` would, and every hot reload plans them again: the open screens that changed load again and keep their state when it fits; a module that fails keeps its last good version under the warning of `trama dev`, and its errors go to the console. Nothing of it runs outside debug builds.
- `TramaScope` tells the dev hub about hot reloads (its element's `reassemble`).

## 0.0.3

- New `TramaFlutter(allowNamedRoute:)`: an optional allowlist of the named routes a screen may open through the `pushNamed` fallback; a refused name fails the action and nothing opens. Without it nothing changes; `SECURITY.md` recommends setting it.
- `TramaStyle.textInputFormatters` skips the patterns `PropType.formatterPatternProblem` refuses, so a pattern prone to catastrophic backtracking never runs on the UI thread.
- The docs of `TramaFlutter` build the cache with a key (`StorageCache(storage, key: ...)`, see trama_core 0.0.3).

## 0.0.2

Breaking: the build scope reads each kind of prop.

- `TramaBuildScope.watch` takes a `Value<T>` (the sealed class of `trama_core`); new `TramaBuildScope.text` reads a text prop (the constant, or the expression of a decoded node, evaluated and tracked). Configuration props are plain fields, read as they are.
- `TramaBuildScope.raw` takes a `Value<Object?>` (a value class of the DSL or any value). `enumOf` takes the Dart enum of a configuration prop (`Enum?`); the new `enumOfValue` reads a value class with the names of a Flutter enum (`MainAxisAlignment`, `TextAlign`...) or a `Value<E>`. `watchLegacy` is gone.
- `TramaController` passes `registry.actions` (a `TramaActions`) to its sessions.

- `pumpTramaScreen` takes an instance of a DSL screen class, as `pumpTramaScreen(tester, CartScreen())` (screens are classes now; see `trama_core`).

Breaking: builders are classes; icons are built from their code points.

- `TramaContext` and `ComponentBuilder` are no longer exported: a component is drawn by a `TramaBuilder` registered with `registry.node(X.fromJson, const XBuilder())`. `TramaComponent.definition` is private. `pumpTramaScreen` takes `void Function(TramaWidgets) components`.
- New `TramaStyle.icon(json)` and `TramaBuildScope.icon(node.icon)`: Flutter's `IconData` built from the code point of the screen. The app keeps the whole icon font, so every `flutter build` of an app that uses trama needs `--no-tree-shake-icons` (without it the Android, iOS and macOS builds stop with "This application cannot tree shake icons fonts", and a web build trims the font, so the icons of the screens show as empty boxes). `TramaContext.icon`, `iconNamed` and the icon sets are gone.

## 0.0.1

First public release.

- Renders trama screens in Flutter: loads the manifest, opens screens, binds actions, host actions and components to the app, and passes `env` down.
- A DevTools extension and an in-app overlay to inspect sessions, loads, actions, state and the node tree, with breakpoints, stepping and evaluation. Nothing of it reaches a release build.
- `trama_flutter/testing.dart` with `pumpTramaScreen` and `TramaTester`.
