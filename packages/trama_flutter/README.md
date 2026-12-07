# trama_flutter

[![pub package](https://img.shields.io/pub/v/trama_flutter.svg)](https://pub.dev/packages/trama_flutter)
[![CI](https://github.com/arvidev/trama/actions/workflows/ci.yml/badge.svg)](https://github.com/arvidev/trama/actions/workflows/ci.yml)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/LICENSE)

The Flutter renderer of **trama**, a lightweight Server-Driven UI (SDUI) SDK.

![trama_flutter screen and TramaInspectorOverlay](doc/screenshots/inspector_overlay.png)

A trama screen is a JSON document: a tree of components, its state, its
actions and its navigation, usually written in Dart with
[`package:trama/widgets.dart`](https://pub.dev/packages/trama) and
exported to a CDN. This package is the app side: it loads the screen
(memory, CDN, cache, then the copy bundled in the app), checks that the app
can open it, and builds it with the widgets **your app** registers.
Screens open Flutter pages, Flutter pages open screens, and values come
back both ways.

`lib/` uses `flutter/widgets.dart` only: there is no Material dependency.
The builders of the components are in
[`trama_components`](https://pub.dev/packages/trama_components) (or your
design system).

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**

## Installation

```bash
flutter pub add trama_flutter trama_components material_ui
```

## Quick start

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

void main() {
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
    remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
    bundled: const AssetSource('assets/trama'),
  );

  runApp(TramaScope(
    trama: trama,
    child: const MaterialApp(
      home: Scaffold(body: SafeArea(child: TramaScreen('demo/home'))),
    ),
  ));
}
```

`assets/trama` is the output of `trama export`, listed in `pubspec.yaml`
(`assets/trama/demo/` and `assets/trama/demo/files/`). In production,
`remote` is your CDN and the assets are the offline fallback.

## Learn more

- [Integrate into an existing app](https://trama.arvidev.com/docs/integrate/): the composition
  root, opening screens from Flutter, fragments, `hostSlot`, shared state,
  navigation
- [The Flutter app](https://trama.arvidev.com/docs/guides/flutter-app/): how the renderer
  works, loading and cache, middlewares, errors, performance
- [Components](https://trama.arvidev.com/docs/guides/components/): `TramaContext`, builders,
  theme tokens
- [Testing](https://trama.arvidev.com/docs/guides/testing/)
- [API reference](https://trama.arvidev.com/api/trama_flutter/)

## The packages of trama

| Package | Role |
|---|---|
| [`trama_core`](https://pub.dev/packages/trama_core) | Pure Dart core: protocol, expressions, contracts, registry, loading, session, base of the DSL, export runner, `dart:io` adapters |
| [`trama`](https://pub.dev/packages/trama) | Contracts (`basicCatalog`) and DSL classes of the components, the export over them |
| [`trama_flutter`](https://pub.dev/packages/trama_flutter) | The Flutter renderer, without Material |
| [`trama_components`](https://pub.dev/packages/trama_components) | Builders of the components: `widgets.dart` without Material, `material.dart` with Material |
| [`trama_cli`](https://pub.dev/packages/trama_cli) | The `trama` executable: `create`, `dev`, `export`, `check`, `capabilities`, `doctor` |
| [`trama_lint`](https://pub.dev/packages/trama_lint) | Lint rules, quick fixes and assists for the DSL (analyzer plugin) |

All six always share the same version. Who depends on what:
[Packages](https://trama.arvidev.com/docs/packages/).

## License

BSD-3-Clause. See [LICENSE](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/LICENSE).
