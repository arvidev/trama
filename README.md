# trama

[![CI](https://github.com/arvidev/trama/actions/workflows/ci.yml/badge.svg)](https://github.com/arvidev/trama/actions/workflows/ci.yml)
[![pub trama_core](https://img.shields.io/pub/v/trama_core.svg?label=trama_core)](https://pub.dev/packages/trama_core)
[![pub trama](https://img.shields.io/pub/v/trama.svg?label=trama)](https://pub.dev/packages/trama)
[![pub trama_flutter](https://img.shields.io/pub/v/trama_flutter.svg?label=trama_flutter)](https://pub.dev/packages/trama_flutter)
[![pub trama_components](https://img.shields.io/pub/v/trama_components.svg?label=trama_components)](https://pub.dev/packages/trama_components)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](LICENSE)

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**
([português](https://trama.arvidev.com/pt-BR/))

A lightweight Server-Driven UI (SDUI) SDK for Flutter.

With trama, a screen of your app is **data**: a JSON document with its
components, state, actions and navigation. Developers write it in Dart,
with the Flutter widget names they already know; an export step turns it
into versioned JSON on your CDN; the app downloads it, checks that it can
open it and renders it with **its own widgets**. Shipping a new version of
a screen is a deploy of files, not a store release.

```dart
final count = state('count', 0);

final screen = Screen(
  id: 'demo/counter',
  build: () => Column(children: [
    Text('$count taps'),
    FilledButton(onPressed: Do.set(count, count + 1), child: const Text('+')),
  ]),
);
```

Actions are written like code and become the same JSON: one `Action` per
event, composed with `then`, `onError`, `whenComplete` and `into`:

```dart
final order = local<HttpResult>('order');

FilledButton(
  child: const Text('Load'),
  onPressed: Do.set(loading, true)
      .then(Do.get(ordersApi, '/orders/$id', into: order))
      .onError((e) => Do.set(failure, when(e.isHttp, 'HTTP ${e.status}', e.message)))
      .whenComplete(Do.set(loading, false))
      .then(Do.set(details, order.body)),
)
```

See [Actions](https://trama.arvidev.com/docs/guides/actions/) for every
`Do.*` and the JSON it writes.

## Why

- **Release without a release.** Change texts, layouts, flows and offers
  on the server; every installed app picks them up on the next load.
- **Your design system, not a generic one.** Screens name components
  (`shop.card`, `button`); the app decides which widgets they become.
- **Safe by contract.** Every component, action, function and service has
  a spec. The export checks screens against them, and each exported screen
  lists what it requires; an older app opens an older compatible version or
  the copy bundled with it, never a screen it cannot render.
- **Native where it matters.** Screens open native pages and native pages
  open screens, with results coming back both ways. HTTP goes through
  services the app registers: a screen never sees a host or a token.
- **Small and explicit.** No code generation at runtime, no `eval`, no
  global state. Middlewares and ports at every step (loading, decoding,
  actions, state, HTTP, navigation) let the app plug in what it needs.

## Packages

| Package | Folder | What it is | Depends on |
|---|---|---|---|
| [`trama_core`](packages/trama_core) | `packages/trama_core` | Pure Dart core: protocol, expressions, contracts, registry, validation, manifest, loading, session, middlewares and ports, the base of the authoring DSL and the export runner | Dart SDK |
| [`trama`](packages/trama) | `packages/trama` | Pure Dart contracts of the components (`basicCatalog`) and their DSL classes (`Text`, `Column`, `FilledButton`...) and the export over them | `trama_core` |
| [`trama_flutter`](packages/trama_flutter) | `packages/trama_flutter` | The Flutter renderer: `TramaFlutter`, `TramaScope`, `TramaScreen`, `TramaPage`, `TramaView`, navigation both ways, `AssetSource`. No Material | `trama_core`, `flutter/widgets.dart` |
| [`trama_cli`](packages/trama_cli) | `packages/trama_cli` | The `trama` executable: `create`, `export`, `check`, `capabilities` and `doctor` | `trama_core` |
| [`trama_lint`](packages/trama_lint) | `packages/trama_lint` | Analyzer plugin with lint rules and quick fixes for the DSL, in the IDE, `dart analyze` and `flutter analyze` | `analysis_server_plugin` |
| [`trama_components`](packages/trama_components) | `packages/trama_components` | The builders of the components: `widgetComponents` (`widgets.dart`, without Material) and `materialComponents` (`material.dart`, the 19 basic components on Material) | `trama`, `trama_flutter`, `material_ui` |

All packages always share the same version. What stays stable between
versions, what counts as a breaking change and how old apps keep opening
screens: [STABILITY.md](STABILITY.md).
[Packages](https://trama.arvidev.com/docs/packages/) on the site explains who
depends on what.

```text
            screens package (pure Dart)          app (Flutter)
                     │                                 │
                     ▼                                 ▼
contracts ──►  trama (DSL + export)  ◄──────────────────  trama_components
(your specs)         │                                 ▲        (or your design system)
                     ▼                                 │
                trama_core  ◄────────────────────  trama_flutter
```

## Quick start

`trama create` writes a project ready to run: the app, the contracts and
the screens, a first screen with its test, the lint and a CI file.
`trama dev` exports the screens on every save, serves them to the app and
runs `flutter run`: a saved screen shows up in the running app, keeping
its state.

```bash
dart pub global activate trama_cli
trama create shop            # asks the layout and the CI; --sample shop adds a mini store
cd shop
trama dev                    # then edit screens/lib/screens/home.dart and save
```

Next steps on the site:

| I want to | Read |
|---|---|
| understand what trama is and when to use it | [Introduction](https://trama.arvidev.com/docs/intro/) |
| run a first project | [Getting started](https://trama.arvidev.com/docs/getting-started/) |
| add trama to an app I already have | [Integrate into an existing app](https://trama.arvidev.com/docs/integrate/) |
| add a screen, component, action or service | [By hand, step by step](https://trama.arvidev.com/docs/by-hand/) |
| learn the DSL, the protocol and the expressions | [Guides](https://trama.arvidev.com/docs/guides/dsl/) |
| test screens and hybrid pages | [Testing](https://trama.arvidev.com/docs/guides/testing/) |
| keep older app versions opening screens | [Compatibility and versions](https://trama.arvidev.com/docs/guides/compatibility/) |
| know every command and lint rule | [CLI](https://trama.arvidev.com/docs/reference/cli/) and [Lint](https://trama.arvidev.com/docs/reference/lint/) |
| read the API | [API reference](https://trama.arvidev.com/api/) |

## Example

[packages/trama_flutter/example](packages/trama_flutter/example) starts with
the shortest round trip that mixes both worlds: a native **Start** page
opens the trama screen `journey/offer`, which opens the native page
`/flutter-details`, which opens a **local** trama screen built with the DSL
in the app; the value of its `pop` comes back through each step to Start.
The same app holds the **trama shop**, the advanced example. Its
[README](packages/trama_flutter/example/README.md) lists the folders and
how to export and run.

## Development

Flutter 3.50.0 and Dart 3.14, pinned in `.fvmrc`. Use `fvm flutter` / `fvm
dart`: an older default Flutter fails `pub get` with "requires SDK version
^3.14.0".

The repository is a [pub workspace](https://dart.dev/tools/pub/workspaces):
the root `pubspec.yaml` (`trama_workspace`, never published) lists the
six packages and the example packages, and each member has
`resolution: workspace`. The packages depend on each other by version
(`trama: ^0.0.1`), exactly as they are published; inside the workspace pub
resolves those dependencies to the local folders. A single `pub get` at the
root resolves everything into one `pubspec.lock`.

```bash
flutter pub get
flutter analyze
(cd packages/trama_core && dart test)
(cd packages/trama && dart test)
(cd packages/trama_flutter && flutter test)
(cd packages/trama_components && flutter test)
(cd packages/trama_flutter/example && flutter test)
(cd packages/trama_components/example && flutter test)
```

The documentation site lives in [`website/`](website) (Docusaurus, English
and Brazilian Portuguese). `npm ci && npm run build:all` there builds the
API reference with `dart doc` and the site into `website/build`, the folder
that is published; see [CONTRIBUTING.md](CONTRIBUTING.md).

To move every package to a new version, with their dependencies on each
other, run `dart run tool/version_sync/bin/version_sync.dart set <version>`;
CI runs `... check` and fails when two packages differ. Rules of `dart fix`
for renamed API live in `lib/fix_data/` of each package, with their cases in
`test_fixes/` (see [CONTRIBUTING.md](CONTRIBUTING.md)).

## License & Community

- License: BSD-3-Clause. See [LICENSE](LICENSE).
- Contributing: see [CONTRIBUTING.md](CONTRIBUTING.md).
- Security policy & SDUI threat model: see [SECURITY.md](SECURITY.md).
- Stability, versions and compatibility: see [STABILITY.md](STABILITY.md)
  ([português](STABILITY.pt-BR.md)).
