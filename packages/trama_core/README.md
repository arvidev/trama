# trama_core

[![pub package](https://img.shields.io/pub/v/trama_core.svg)](https://pub.dev/packages/trama_core)
[![CI](https://github.com/arvidev/trama/actions/workflows/ci.yml/badge.svg)](https://github.com/arvidev/trama/actions/workflows/ci.yml)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/arvidev/trama/blob/main/packages/trama_core/LICENSE)

The pure Dart core of **trama**, a lightweight Server-Driven UI (SDUI) SDK
for Flutter. You write screens in Dart with the widget names you already
know; an export step turns them into versioned JSON; the app downloads the
screens, checks that it can open them and renders them with **its own
widgets**.

This package holds the JSON protocol, the expression language, the
contracts (`ComponentSpec`, `ActionSpec`, `FunctionSpec`, `ServiceSpec`),
the registry, validation, the manifest, loading with cache and fallback,
the session that runs a screen, middlewares and ports, the base of the
authoring DSL and the export runner. It has **no Flutter dependency** and
a single third-party one, the pure Dart `pointycastle` (AES-256-GCM of the
encrypted screen cache); its core libraries compile to the Dart VM,
mobile, desktop and the web. `dart:io` adapters live in
`package:trama_core/io.dart`.

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**

## Installation

Screens packages depend on [`trama`](https://pub.dev/packages/trama), which
brings this package; Flutter apps depend on
[`trama_flutter`](https://pub.dev/packages/trama_flutter). Depend on
`trama_core` alone for tools and servers that read screens without the
components of trama:

```bash
dart pub add trama_core
```

## Libraries

| Library | For |
|---|---|
| `package:trama_core/trama.dart` | apps and servers: documents, contracts, registry, session, loading, validation, manifest, ports, middlewares |
| `package:trama_core/widgets.dart` | the base of the DSL (`Screen`, `TramaModule`, `Node`, `StatelessWidget`, `ForEach`, `Defer`, `Do`...); screens import `package:trama/widgets.dart` |
| `package:trama_core/authoring.dart` | packages of DSL classes: `failAuthoring`, `containsExpression` |
| `package:trama_core/testing.dart` | tests: `FakeService`, `FakeNavigator`, `RecordingObserver`, `TestModule` |
| `package:trama_core/renderer.dart` | custom renderers: `expandNodes`, `TramaStore`, `Tracker`, `Scope`, `CancelToken` |
| `package:trama_core/io.dart` | `dart:io` adapters: `FileStorage`, `HttpTramaSource`, `HttpTramaService` |
| `package:trama_core/export.dart` | what `trama export` runs: `runExport`, `ExportPlanner`, schemas, summaries |

## A screen in pure Dart

```dart
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as dsl;

final class CounterScreen extends dsl.Screen {
  CounterScreen() : super('demo/counter');

  late final count = dsl.state('count', 0);

  @override
  dsl.Widget build() => dsl.FilledButton(
    onPressed: dsl.Do.set(count, count + const .literal(1)),
    child: dsl.Text('Tapped $count times'),
  );
}

Future<void> main() async {
  final snapshot = (TramaRegistry<void>()
        ..use(coreFunctions)
        ..use(sdkActions))
      .freeze();
  final session = TramaSession(
    document: TramaDocument.parse(CounterScreen().toJson()),
    functions: snapshot.functions,
    actions: snapshot.actions,
    extensions: snapshot.extensions,
  );
  await session.start();
  session.write('count', 1);
  print(session.read('count')); // 1
  session.dispose();
}
```

## Learn more

- [How it works](https://trama.arvidev.com/docs/how-it-works/)
- [State and expressions](https://trama.arvidev.com/docs/screens/state/)
- [Actions and events](https://trama.arvidev.com/docs/screens/actions/)
- [What the server serves](https://trama.arvidev.com/docs/delivery/server/): the manifest and the
  files
- [Versions of the app](https://trama.arvidev.com/docs/delivery/versions/): capabilities and
  compatibility
- [API reference](https://pub.dev/documentation/trama_core/latest/)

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

BSD-3-Clause. See [LICENSE](https://github.com/arvidev/trama/blob/main/packages/trama_core/LICENSE).
