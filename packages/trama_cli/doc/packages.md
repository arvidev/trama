---
title: Packages
description: The six packages of trama, what each one does, when you depend on it and how they relate.
---

# Packages

trama is six packages. They always share one version and are released
together.

```text
                trama_core            pure Dart: protocol, expressions, session, export runner
               /          \
           trama          trama_flutter
   (DSL + export)          (renderer)
               \          /
            trama_components         Flutter builders of the built-in components

   trama_cli    the `trama` command (dev dependency)
   trama_lint   analyzer rules (dev dependency)
```

## trama_core {#trama_core}

**What it does.** The pure Dart core, with no Flutter and a single
third-party dependency (the pure Dart `pointycastle`, for the encrypted
cache). It has the JSON protocol, the expression language, the
contracts (`ComponentSpec`, `ActionSpec`, `TramaCatalog`), the registry,
validation, the manifest, loading with cache and fallback, the session
that runs a screen, middlewares and observers, the base of the DSL
(`Screen`, `TramaModule`, `TramaWidget`, `TramaAction`, `Value`, `Do`)
and the export runner.

**When you depend on it.** Rarely directly: `trama` and `trama_flutter`
re-export it. Depend on it in a Dart server or tool that reads, validates
or serves screens without the DSL, or for `package:trama_core/io.dart`
(`HttpTramaSource`, `HttpTramaService`, `FileStorage`).

## trama {#trama}

**What it does.** The DSL of the built-in components: `Text`, `Column`,
`FilledButton`, `ListView`, `TextFormField` and the rest, with the names
and parameters of Flutter. Also `Icons`, the Material actions
(`Do.showDialog`, `Do.showSnackBar`...), `basicCatalog` (the contracts of
the built-in components) and the export over them.

**When you depend on it.** In the contracts package and in the screens
package. In a single-package project, the app depends on it too.

## trama_flutter {#trama_flutter}

**What it does.** The renderer. `TramaFlutter` (the composition root),
`TramaScope`, `TramaScreen`, `TramaPage`, `TramaView`, the base classes
`TramaBuilder` and `TramaActionHandler`, navigation in both directions,
fragments, `AssetSource` and `TramaDev`. It uses `flutter/widgets.dart`
only, no Material.

**When you depend on it.** In the Flutter app.

## trama_components {#trama_components}

**What it does.** The Flutter builders of the built-in components, in two
sets: `materialComponents` (`package:trama_components/material.dart`,
every component on Material, plus the Material dialogs, sheets and
pickers) and `widgetComponents` (`package:trama_components/widgets.dart`,
the components that need no Material).

**When you depend on it.** In the Flutter app, unless your design system
draws every component itself.

## trama_cli {#trama_cli}

**What it does.** The `trama` command: `create`, `dev`, `export`,
`check`, `capabilities`, `doctor` and `mcp`. It also ships the
documentation and the skills for AI agents that `trama mcp` searches.
See [CLI](./tools/cli.md).

**When you depend on it.** As a `dev_dependency` of the screens package
(for `trama export` and `trama check`), of the app (for
`trama capabilities`) and of the workspace root (for `trama dev`). You
can also activate it globally.

## trama_lint {#trama_lint}

**What it does.** An analyzer plugin with lint rules, quick fixes and
assists for the DSL. It runs in the IDE, `dart analyze` and
`flutter analyze`. See [Lint](./tools/lint.md).

**When you depend on it.** As a `dev_dependency` of the project, with
`include: package:trama_lint/strict.yaml` in `analysis_options.yaml`.

## What each role depends on {#what-each-part-depends-on}

The roles are in [Architecture](./architecture.md).

| Role | `dependencies` | `dev_dependencies` |
|---|---|---|
| contracts | `trama` | |
| base_sdui | `trama`, your contracts, each micro_sdui (path or git, no version) | `trama_cli`, `test` |
| micro_sdui | `trama`, your contracts | `test` |
| base_app | `trama_flutter`, `trama_components`, `material_ui` (for Material), your contracts | `trama_cli`, `flutter_test` |
| micro_module, micro_app | `trama_flutter`, your contracts when it registers builders or handlers | `flutter_test` |
| workspace root | | `trama_cli`, `trama_lint` |

In a single-package project, the app depends on `trama`,
`trama_flutter`, `trama_components` and `material_ui`, with `trama_cli`,
`trama_lint` and `test` as `dev_dependencies`.

The contracts and the screens never depend on Flutter: `trama export`
runs them on the Dart VM. The app side never depends on a base_sdui or a
micro_sdui: it reads their exported files
([`app_imports_sdui`](./tools/lint.md#app_imports_sdui)).

## Libraries {#libraries}

| Import | For |
|---|---|
| `package:trama/widgets.dart` | screens and contracts: the DSL (`Screen`, `TramaModule`, `state`, `param`, `Do`, the widget classes, `Icons`, `TramaWidget`, `TramaAction`) |
| `package:trama/trama.dart` | documents, specs, the registry, the session, validation, the manifest, `basicCatalog` |
| `package:trama/export.dart` | the export in code and tests: `runExport`, `planModule` |
| `package:trama/testing.dart` | tests: `TestModule`, `FakeService`, `FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource` |
| `package:trama_core/io.dart` | `dart:io` adapters: `HttpTramaSource`, `HttpTramaService`, `FileStorage` |
| `package:trama_core/renderer.dart` | writing a renderer of your own |
| `package:trama_flutter/trama_flutter.dart` | the app: the renderer, re-exporting `trama_core` |
| `package:trama_flutter/testing.dart` | widget tests: `pumpTramaScreen` |
| `package:trama_components/material.dart` | `materialComponents`, `showTramaDialog`, `showTramaModalBottomSheet` |
| `package:trama_components/widgets.dart` | `widgetComponents`, without Material |

A Flutter file that uses both the DSL and Flutter imports the DSL with a
prefix, because the names are the same:
`import 'package:trama/widgets.dart' as t;`.

## Versions {#versions}

The six packages share one version and depend on each other with
`^<version>`. What stays stable between versions is in
[Stability](./reference/stability.md).
