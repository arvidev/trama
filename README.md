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

With trama, a screen of your app is **data**: a JSON document with its
components, state, actions and navigation. Developers write it in Dart,
with the Flutter widget names they already know; an export step turns it
into versioned JSON on your CDN; the app downloads it, checks that it can
open it and renders it with **its own widgets**. Shipping a new version of
a screen is a deploy of files, not a store release.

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

A module lists the screens of a namespace; `trama export` finds it
anywhere in `lib/` and exports its screens:

```dart
final class DemoModule extends TramaModule {
  @override
  String get namespace => 'demo';

  @override
  List<Screen> get screens => [CounterScreen()];
}
```

Actions are written like code and become the same JSON: one `Action` per
event, composed with `then`, `onError`, `whenComplete` and `into`:

```dart
final order = local<HttpResult>('order');

FilledButton(
  child: const Text('Load'),
  onPressed: loading.set(const .literal(true))
      .then(Do.get(ordersApi, '/orders/$id', into: order))
      .onError((e) => failure.set(
          when(e.isHttp, .literal('HTTP ${e.status}'), e.message)))
      .whenComplete(loading.set(const .literal(false)))
      .then(Do.when(order.ok, then: details.set(order.body))),
)
```

Values are typed: a value written to a `Ref<int>` is a `Value<int>`, an
expression or a constant as `.literal(x)`; the compiler rejects a text.
See [Actions](https://trama.arvidev.com/docs/reference/actions/) for every
`Do.*` and the JSON it writes.

## How the pieces fit

```text
screens package (Dart)  ──trama export──►  manifest.json + files/*.json  ──►  Flutter app
  Screen classes                             (assets, CDN or server)          draws them with
  TramaModule                                                                 its own widgets
```

The link between both sides is the **contracts**: one Dart class per
component (`TramaWidget`) or action (`TramaAction`) your app adds. Screens
write the class; the app pairs it with a Flutter builder or handler
(`registry.node(Rating.fromJson, const RatingBuilder())`). The export
checks every screen against the contracts, and each exported screen lists
what it requires, so an older app opens an older version or its bundled
copy, never a screen it cannot draw. See
[Contracts](https://trama.arvidev.com/docs/reference/contracts/).

## Packages

| Package | What it is | Depends on |
|---|---|---|
| [`trama_core`](packages/trama_core) | Pure Dart core: protocol, expressions, contracts, registry, validation, manifest, loading, session, middlewares, the base of the DSL and the export runner | Dart SDK |
| [`trama`](packages/trama) | The DSL of the built-in components (`Text`, `Column`, `FilledButton`...), their contracts (`basicCatalog`) and the export | `trama_core` |
| [`trama_flutter`](packages/trama_flutter) | The Flutter renderer: `TramaFlutter`, `TramaScope`, `TramaScreen`, `TramaView`, navigation both ways. No Material | `trama_core`, `flutter/widgets.dart` |
| [`trama_components`](packages/trama_components) | The Flutter builders of the components: `widgetComponents` (without Material) and `materialComponents` | `trama`, `trama_flutter`, `material_ui` |
| [`trama_cli`](packages/trama_cli) | The `trama` executable: `create`, `dev`, `export`, `check`, `capabilities`, `doctor` and `mcp` | `trama_core` |
| [`trama_lint`](packages/trama_lint) | Analyzer plugin with lint rules and quick fixes for the DSL | `analysis_server_plugin` |

All packages share one version. What stays stable between versions:
[STABILITY.md](STABILITY.md). [Packages](https://trama.arvidev.com/docs/packages/)
on the site says when you depend on each one.

## Quick start

```bash
dart pub global activate trama_cli
trama create shop            # asks the layout and the CI; --sample shop adds a small store
cd shop
trama dev                    # then edit screens/lib/home.dart and save
```

`trama dev` exports the screens on every save, serves them to the app and
runs `flutter run`: a saved screen shows up in the running app, keeping its
state. Release builds of the app need `flutter build ... --no-tree-shake-icons`.

| I want to | Read |
|---|---|
| understand what trama is | [What trama is](https://trama.arvidev.com/docs/intro/) |
| run a first project | [Getting started](https://trama.arvidev.com/docs/getting-started/) |
| see how a screen becomes a widget | [Contracts](https://trama.arvidev.com/docs/reference/contracts/) |
| add trama to an app I already have | [Integrating into an existing app](https://trama.arvidev.com/docs/integrate/) |
| follow a short recipe | [Guides](https://trama.arvidev.com/docs/guides/add-a-screen/) |
| know every command and lint rule | [CLI](https://trama.arvidev.com/docs/tools/cli/) and [Lint](https://trama.arvidev.com/docs/tools/lint/) |
| read the Dart API | [API reference](https://trama.arvidev.com/api/) |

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
| [`examples/micro_sdui`](examples/micro_sdui) | a base_app that shows the screens of the `wallet_sdui` and `profile_sdui` micro_sdui packages, exported by one base_sdui; the app only knows their entry ids, from `contracts/` |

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
