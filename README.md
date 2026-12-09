# trama

[![CI](https://github.com/arvidev/trama/actions/workflows/ci.yml/badge.svg)](https://github.com/arvidev/trama/actions/workflows/ci.yml)
[![pub trama_core](https://img.shields.io/pub/v/trama_core.svg?label=trama_core)](https://pub.dev/packages/trama_core)
[![pub trama](https://img.shields.io/pub/v/trama.svg?label=trama)](https://pub.dev/packages/trama)
[![pub trama_flutter](https://img.shields.io/pub/v/trama_flutter.svg?label=trama_flutter)](https://pub.dev/packages/trama_flutter)
[![pub trama_components](https://img.shields.io/pub/v/trama_components.svg?label=trama_components)](https://pub.dev/packages/trama_components)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](LICENSE)

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**
([português](https://trama.arvidev.com/pt-BR/))

A Server-Driven UI SDK for Flutter.

You write a screen in Dart, with the Flutter widget names you already
know. `trama export` turns it into versioned JSON. Your app downloads it,
checks that it can open it and draws it with **its own widgets**.
Shipping a new version of a screen is a deploy of files, not a store
release.

## A screen

```dart
final class CounterScreen extends Screen {
  CounterScreen() : super('demo/counter');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

`Column`, `Text` and `FilledButton` are classes of trama with the names
of Flutter: they build a document, not widgets. The Dart code never runs
on the phone; the phone receives the JSON and the app draws each node
with a real widget.

## Try it

```bash
dart pub global activate trama_cli
trama create shop            # press Enter on the two questions
cd shop
trama dev                    # then edit screens/lib/home.dart and save
```

`trama dev` exports the screens on every save, serves them to the app and
runs `flutter run`: a saved screen shows up in the running app, keeping
its state.

## How the pieces fit

```text
contracts (Dart)       what the screens may use from the app: components, actions, services
    │             │
screens (Dart) ──trama export──► manifest.json + files/*.json ──► app (Flutter)
  Screen classes                   assets, CDN or server            draws them with
  TramaModule                                                       its own widgets
```

- The **contracts** are one Dart class per component (`TramaWidget`) or
  action (`TramaAction`) your app adds. Screens write the class; the app
  pairs it with a Flutter builder or handler
  (`registry.node(Rating.fromJson, const RatingBuilder())`).
- The **screens** never import Flutter, and the **app** never imports the
  screens: it reads the exported files.
- Each exported screen lists what it requires, so an older app opens an
  older version or its bundled copy, never a screen it cannot draw.

## Learn it in order

The documentation is a path; each step needs only the ones before it.

| Step | Read |
|---|---|
| 1. What it is and a project running | [What trama is](https://trama.arvidev.com/docs/intro/), [Getting started](https://trama.arvidev.com/docs/getting-started/), [How it works](https://trama.arvidev.com/docs/concepts/) |
| 2. Write screens | [Screens and modules](https://trama.arvidev.com/docs/reference/screens-and-modules/), [State](https://trama.arvidev.com/docs/reference/state-and-expressions/), [Actions](https://trama.arvidev.com/docs/reference/actions/), [Contracts](https://trama.arvidev.com/docs/reference/contracts/) |
| 3. Put it in an app you already have | [Add trama to an existing app](https://trama.arvidev.com/docs/integrate/), [Routes and routers](https://trama.arvidev.com/docs/app/routing/) (Navigator, go_router, flutter_modular) |
| 4. Deliver screens without a store release | [Where screens come from](https://trama.arvidev.com/docs/delivery/where-screens-come-from/), [Publish to a CDN](https://trama.arvidev.com/docs/guides/publishing/) |
| 5. Grow with teams | [Architecture](https://trama.arvidev.com/docs/architecture/) |

To look things up: [recipes](https://trama.arvidev.com/docs/guides/add-a-screen/),
the [CLI](https://trama.arvidev.com/docs/tools/cli/), the
[lint](https://trama.arvidev.com/docs/tools/lint/) and the
[Dart API](https://trama.arvidev.com/api/).

## Packages

| Package | What it is | Depends on |
|---|---|---|
| [`trama_core`](packages/trama_core) | Pure Dart core: protocol, expressions, contracts, registry, validation, manifest, loading, session, middlewares, the base of the DSL and the export runner | Dart SDK |
| [`trama`](packages/trama) | The DSL of the built-in components (`Text`, `Column`, `FilledButton`...), their contracts (`basicCatalog`) and the export | `trama_core` |
| [`trama_flutter`](packages/trama_flutter) | The Flutter renderer: `TramaFlutter`, `TramaScope`, `TramaScreen`, `TramaPage`, navigation both ways. No Material | `trama_core`, `flutter/widgets.dart` |
| [`trama_components`](packages/trama_components) | The Flutter builders of the components: `widgetComponents` (without Material) and `materialComponents` | `trama`, `trama_flutter`, `material_ui` |
| [`trama_cli`](packages/trama_cli) | The `trama` executable: `create`, `dev`, `link`, `export`, `check`, `capabilities`, `doctor` and `mcp` | `trama_core` |
| [`trama_lint`](packages/trama_lint) | Analyzer plugin with lint rules and quick fixes for the DSL | `analysis_server_plugin` |

All packages share one version. What stays stable between versions:
[STABILITY.md](STABILITY.md). [Packages](https://trama.arvidev.com/docs/packages/)
on the site says when you depend on each one. Release builds of an app
that uses trama need `flutter build ... --no-tree-shake-icons`.

## Infrastructure tools are a starting point

To get to market fast, trama ships infrastructure tools: the templates of
`trama create`, the publish script and CI jobs it generates
(`--publish s3|gcs|azure|firebase|bff`), the back end in
[`packages/trama_server`](packages/trama_server) with its Docker and Caddy
setup, and the defaults of the app (the encrypted cache,
`BearerAuthSource`). Each one is a **minimal, functional and secure
starting point for initial usability tests** of the package as a whole,
not a production setup.

- **Your company's job**: review and adapt security, authentication,
  storage, keys and operations to its own needs, threat model and rules
  before relying on them. That includes deciding who may download your
  screens: keeping people outside your company from downloading them to
  reuse them elsewhere is up to you, not to trama.
- **The project's position**: the repository is public and you use it at
  your own risk. The trama project gives no warranty and takes no
  responsibility for protecting your screens or your data.

See [SECURITY.md](SECURITY.md) for how to report a vulnerability.

## Examples

| Example | Shows |
|---|---|
| [`examples/trama_only`](examples/trama_only) | an app whose screens are all written with trama |
| [`examples/counter_four_ways`](examples/counter_four_ways) | one shared counter on four identical screens: Flutter only, trama only, Flutter with trama inside, trama with Flutter inside |
| [`examples/micro_sdui`](examples/micro_sdui) | an app whose screens are written by two teams (`wallet_sdui`, `profile_sdui`) and exported together; the app only knows their entry ids, from `contracts/` |

## Development

Flutter 3.50.0 and Dart 3.14, pinned in `.fvmrc`. Use `fvm flutter` / `fvm
dart`: an older default Flutter fails `pub get` with "requires SDK version
^3.14.0".

The repository is a [pub workspace](https://dart.dev/tools/pub/workspaces):
the root `pubspec.yaml` (`trama_workspace`, never published) lists the
six packages, the examples and the integration app, and each member has
`resolution: workspace`. A single `pub get` at the root resolves everything
into one `pubspec.lock`.

```bash
flutter pub get
flutter analyze
(cd packages/trama_core && dart test)
(cd packages/trama && dart test)
(cd packages/trama_flutter && flutter test)
(cd packages/trama_components && flutter test)
(cd examples/trama_only/app && flutter test)
(cd examples/counter_four_ways/app && flutter test)
```

The documentation site lives in [`website/`](website) (Docusaurus, English
and Brazilian Portuguese). `npm ci && npm run build:all` there builds the
API reference with `dart doc` and the site into `website/build`, the folder
that is published; see [CONTRIBUTING.md](CONTRIBUTING.md).
