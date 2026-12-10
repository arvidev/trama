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
| `package:trama/widgets.dart` | screens and contracts: the DSL (`Screen`, `TramaModule`, `Do`...), the DSL class of each component, `Icons` |
| `package:trama/trama.dart` | contracts, apps and servers: `package:trama_core/trama.dart` plus the `basicCatalog` with the spec of each component (`basicCatalog.components['text']!`, or `specOf(Text.fromJson)`) |
| `package:trama/export.dart` | the export script and tools, validating against the `basicCatalog`; `planModule` plans the export of a module in memory, for tests |
| `package:trama/testing.dart` | tests: `FakeService`, `FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource`, `TestModule` |

## Writing a screen

A screen is a class that extends `Screen`; a module lists the screens of
one namespace. Both may live in any folder of `lib/`.

```dart
// lib/counter/counter_screen.dart
import 'package:trama/widgets.dart';

final class CounterScreen extends Screen {
  CounterScreen() : super('demo/counter');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    spacing: 12,
    children: [
      Text('Count: $count'),
      FilledButton(
        onPressed: Do.set(count, count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

```dart
// lib/demo_module.dart
import 'package:trama/widgets.dart';

import 'counter/counter_screen.dart';

final class DemoModule extends TramaModule {
  @override
  String get namespace => 'demo';

  @override
  List<Screen> get screens => [CounterScreen()];
}
```

```bash
dart run trama_cli:trama export --out build/trama
```

The export scans the whole `lib/` for the classes that extend
`TramaModule` (or exports the `modules` of its `TramaScreens`, the list
of every module of a base_sdui, micro_sdui included), validates every screen they list against the
`basicCatalog` merged with the `catalog` of the module, and writes
`<out>/<namespace>/manifest.json` plus one file per screen, named by its
hash. A class that extends `Screen` and that no module lists fails the
export (`unlisted-screen`).

In tests, `planModule(DemoModule())` (`package:trama/export.dart`) plans
the same export in memory:

```dart
final plan = planModule(DemoModule());
expect(plan.diagnostics, isEmpty);
```

## Learn more

- [Write the screen and the module](https://trama.arvidev.com/docs/first-screen/screen/): the
  first screen, step by step
- [State and expressions](https://trama.arvidev.com/docs/screens/state/),
  [Actions and events](https://trama.arvidev.com/docs/screens/actions/),
  [Lists](https://trama.arvidev.com/docs/screens/lists/),
  [Forms and validation](https://trama.arvidev.com/docs/screens/forms/)
- [Contracts](https://trama.arvidev.com/docs/app/contracts/): how a class of the screens becomes
  a widget of the app
- [Built-in components and actions](https://trama.arvidev.com/docs/screens/built-in/)
- [API reference](https://pub.dev/documentation/trama/latest/)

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
