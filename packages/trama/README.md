# trama

[![pub package](https://img.shields.io/pub/v/trama.svg)](https://pub.dev/packages/trama)
[![CI](https://github.com/arvidev/trama/actions/workflows/ci.yml/badge.svg)](https://github.com/arvidev/trama/actions/workflows/ci.yml)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/arvidev/trama/blob/main/packages/trama/LICENSE)

The component contracts and the authoring DSL of **trama**, a lightweight
Server-Driven UI (SDUI) SDK for Flutter, in pure Dart.

Every component of trama has a contract (a `ComponentSpec` in the
`basicCatalog`) and a DSL class (`Text`, `Column`, `FilledButton`...) with
the names of Flutter: the `type` is the class name in lower camel case
(`filledButton`), the props are the parameters of the constructor, the
events are the callbacks without `on` (`onPressed` is `pressed`) and a
named constructor is a `variant`. It also declares the Material actions
(`Do.showDialog`, `Do.showSnackBar`...) and the names of every Material
icon. It re-exports [`trama_core`](https://pub.dev/packages/trama_core),
so a screens package depends only on `trama`.

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**

## Installation

```bash
dart pub add trama
dart pub add --dev trama_cli
```

## Libraries

| Library | For |
|---|---|
| `package:trama/widgets.dart` | screens and contracts: the DSL, the DSL class of each component, `Icons` |
| `package:trama/trama.dart` | contracts, apps and servers: `package:trama_core/trama.dart` plus the `basicCatalog` and the spec of each component (`textSpec`, `filledButtonSpec`...) |
| `package:trama/export.dart` | the export script and tools, validating against the `basicCatalog` |
| `package:trama/testing.dart` | tests: `FakeService`, `FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource` |

## Writing a screen

```dart
// lib/screens/counter.dart
import 'package:trama/widgets.dart';

final count = state('count', 0);

final screen = Screen(
  id: 'demo/counter',
  build: () => Column(
    spacing: 12,
    children: [
      Text('Count: $count'),
      FilledButton(
        onPressed: Do.set(count, count + 1),
        child: const Text('+'),
      ),
    ],
  ),
);
```

```bash
dart run trama_cli:trama export --out build/trama
```

The export validates every screen against the `basicCatalog` merged with
the `lib/catalog.dart` of the package, and writes a `manifest.json` plus
one file per screen, named by its hash.

## Learn more

- [Getting started](https://trama.arvidev.com/docs/getting-started/)
- [Writing screens](https://trama.arvidev.com/docs/guides/dsl/),
  [Actions](https://trama.arvidev.com/docs/guides/actions/),
  [Navigation and dialogs](https://trama.arvidev.com/docs/guides/navigation/),
  [Forms and lists](https://trama.arvidev.com/docs/guides/forms-and-lists/)
- [Components reference](https://trama.arvidev.com/docs/reference/components/)
- [API reference](https://trama.arvidev.com/api/trama/)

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

BSD-3-Clause. See [LICENSE](https://github.com/arvidev/trama/blob/main/packages/trama/LICENSE).
