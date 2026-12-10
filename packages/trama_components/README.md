# trama_components

[![pub package](https://img.shields.io/pub/v/trama_components.svg)](https://pub.dev/packages/trama_components)
[![CI](https://github.com/arvidev/trama/actions/workflows/ci.yml/badge.svg)](https://github.com/arvidev/trama/actions/workflows/ci.yml)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/arvidev/trama/blob/main/packages/trama_components/LICENSE)

The Flutter builders of the components of **trama**, a lightweight
Server-Driven UI (SDUI) SDK for Flutter. The components have the names of
Flutter: `Container` is `container`, `FilledButton.tonal` is the
`filledButton` with `"variant": "tonal"`, `onPressed` is the event
`pressed`.

| Library | Module | What it draws |
|---|---|---|
| `package:trama_components/widgets.dart` | `widgetComponents` | the components that need no Material, with `flutter/widgets.dart` only |
| `package:trama_components/material.dart` | `materialComponents` | every component on Material (`material_ui`), the Material actions (`showDialog`, `showModalBottomSheet`, `showSnackBar`...) and every Material icon |

| Light mode | Dark mode |
|---|---|
| ![trama_components light mode](doc/screenshots/material_catalog_light.png) | ![trama_components dark mode](doc/screenshots/material_catalog_dark.png) |

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**

## Installation

```bash
flutter pub add trama_flutter trama_components material_ui
```

Add `trama` too (`flutter pub add trama`) to swap the builder of a
component of the catalog: it has the specs (`basicCatalog`, or
`specOf(FilledButton.fromJson)`...).

## Quick start

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

void main() {
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
    remote: const AssetSource('assets/trama'),
  );
  runApp(TramaScope(
    trama: trama,
    child: const MaterialApp(home: Scaffold(body: TramaScreen('demo/home'))),
  ));
}
```

## Learn more

- [Built-in components and actions](https://trama.arvidev.com/docs/screens/built-in/): the
  ready-made components, by category
- [A component of your own](https://trama.arvidev.com/docs/app/components/): swapping a builder for
  your design system
- [Theme](https://trama.arvidev.com/docs/app/theme/)
- [Lists](https://trama.arvidev.com/docs/screens/lists/) and
  [Forms and validation](https://trama.arvidev.com/docs/screens/forms/)
- [API reference](https://pub.dev/documentation/trama_components/latest/)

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

BSD-3-Clause. See [LICENSE](https://github.com/arvidev/trama/blob/main/packages/trama_components/LICENSE).
