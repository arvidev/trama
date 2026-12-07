---
title: Packages
description: The six packages of trama, what each one is for and who depends on what.
---

# Packages

trama is six packages, all on the same version and released together.
Three of them are pure Dart (they run on the Dart VM, on the web and in a
server), two are Flutter packages, and one is an analyzer plugin.

| Package | What it is for | Depends on | Who depends on it |
|---|---|---|---|
| [`trama_core`](https://pub.dev/packages/trama_core) | The pure Dart core: the JSON protocol, expressions, contracts, registry, validation, manifest, loading, the session that runs a screen, middlewares and ports, the base of the DSL and the export runner. No Flutter, no third-party dependency | the Dart SDK | every other package; tools and servers that read screens |
| [`trama`](https://pub.dev/packages/trama) | The contracts of the components (`basicCatalog`) and their DSL classes (`Text`, `Column`, `FilledButton`...), the Material actions (`Do.showDialog`...) and the export over them. Re-exports `trama_core` | `trama_core` | the contracts package and the screens package |
| [`trama_flutter`](https://pub.dev/packages/trama_flutter) | The Flutter renderer: `TramaFlutter`, `TramaScope`, `TramaScreen`, `TramaPage`, `TramaView`, navigation both ways, fragments, `AssetSource`, `TramaDev`. Uses `flutter/widgets.dart` only, no Material | `trama_core`, Flutter | the app |
| [`trama_components`](https://pub.dev/packages/trama_components) | The builders of the components: `widgetComponents` (`widgets.dart`, without Material) and `materialComponents` (`material.dart`, every component on Material, the Material actions and icons) | `trama`, `trama_flutter`, `material_ui` | the app (or replace it with your design system) |
| [`trama_cli`](https://pub.dev/packages/trama_cli) | The `trama` executable: `create`, `dev`, `export`, `check`, `capabilities` and `doctor` | `trama_core` | the screens package and the app, as a `dev_dependency` |
| [`trama_lint`](https://pub.dev/packages/trama_lint) | Analyzer plugin with lint rules, quick fixes and assists for the DSL, in the IDE, `dart analyze` and `flutter analyze` | `analysis_server_plugin` | the project, as a `dev_dependency` |

## Your project: three roles {#your-project-three-roles}

A project that uses trama has three roles. They can be three packages (the
layout `trama create --layout three` writes) or folders of one Flutter
package (`--layout single`).

- **Contracts** (pure Dart): what screens may use from the app besides the
  components of trama. The specs (`ComponentSpec`, `ActionSpec`,
  `FunctionSpec`, `ServiceSpec`), a `TramaCatalog` that lists them, and
  their DSL (a widget class per component, a function per action). Both
  the screens and the app depend on it.
- **Screens** (pure Dart): one file per screen in `lib/screens/`, each
  declaring `final screen = Screen(...)`, and a `lib/catalog.dart` with the
  catalog the export checks against. It depends on `trama` and the
  contracts, never on Flutter: `trama export` runs it on the Dart VM.
- **App** (Flutter): registers a builder for each component, a handler for
  each action and an implementation for each service of the contracts, in
  one composition root (`lib/trama/host.dart`), and shows the screens.

```mermaid
flowchart TB
  subgraph project[Your project]
    contracts["contracts<br/>specs + DSL"]
    screens["screens<br/>lib/screens/*.dart"]
    app["app (Flutter)<br/>lib/trama/host.dart"]
  end
  subgraph trama_pkgs[trama]
    core[trama_core]
    trama[trama]
    flutter[trama_flutter]
    components[trama_components]
    cli["trama_cli<br/>(dev)"]
    lint["trama_lint<br/>(dev)"]
  end
  screens --> contracts
  app --> contracts
  contracts --> trama
  screens --> trama
  screens -.-> cli
  app --> flutter
  app --> components
  app -.-> cli
  project -.-> lint
  trama --> core
  flutter --> core
  components --> trama
  components --> flutter
  cli --> core
```

Dashed arrows are `dev_dependencies`.

| Package of your project | `dependencies` | `dev_dependencies` |
|---|---|---|
| contracts | `trama` | |
| screens | `trama`, your contracts | `trama_cli`, `test` |
| app | `trama_flutter`, `trama_components` (or your design system), `material_ui` (for Material), your contracts | `trama_cli` (for `trama capabilities`), `flutter_test` |
| root of a workspace | | `trama_cli` (for `trama dev`), `trama_lint` |

In the single-package layout, the Flutter app depends on `trama`,
`trama_flutter`, `trama_components` and `material_ui`, with `trama_cli`,
`trama_lint` and `test` as `dev_dependencies`.

## Libraries {#libraries}

| Library | For |
|---|---|
| `package:trama/widgets.dart` | screens and contracts: the DSL (`Screen`, `state`, `param`, `Do`, the widget classes, `Icons`) |
| `package:trama/trama.dart` | contracts, apps and servers: documents, specs, registry, session, loading, validation, manifest, the `basicCatalog` and the spec of each component (`textSpec`, `filledButtonSpec`...) |
| `package:trama/export.dart` | the export script and tools: `runExport`, `ExportPlanner`, schemas, summaries |
| `package:trama/testing.dart` | tests: `FakeService`, `FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource` |
| `package:trama_core/io.dart` | `dart:io` adapters: `FileStorage`, `HttpTramaSource`, `HttpTramaService` |
| `package:trama_core/authoring.dart` | packages of DSL classes: `failAuthoring`, `containsExpression` |
| `package:trama_core/renderer.dart` | custom renderers: `expandNodes`, `TramaStore`, `Tracker`, `Scope`, `CancelToken` |
| `package:trama_flutter/trama_flutter.dart` | the app: the renderer, re-exporting `package:trama_core/trama.dart` |
| `package:trama_components/material.dart` | the app on Material: `materialComponents`, `showTramaDialog`, `showTramaModalBottomSheet` |
| `package:trama_components/widgets.dart` | the app without Material: `widgetComponents` |

The core libraries of `trama_core` and `trama` compile to the Dart VM,
mobile, desktop and the web (JS and WASM); `io.dart` and `export.dart`
need `dart:io`.

## Versions {#versions}

All six packages always share one version, and depend on each other with
`^<version>`. What stays stable between versions and what counts as a
breaking change is in [Stability](./guides/stability.md).
