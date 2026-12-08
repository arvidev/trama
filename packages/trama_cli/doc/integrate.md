---
title: Integrating into an existing app
description: Add trama to a Flutter app you already have, step by step, then mix trama screens and Flutter pages in both directions.
---

# Integrating into an existing app

`trama create` starts a new project. For an app you already have, you add
a few files by hand. This page lists them in order. The result has the
same shape as a project of `trama create`.

This page is the **trama ↔ app** side: how the base_app starts trama and
shows screens. Where the exported files come from (assets, CDN, server)
is the other side: [Where screens come from](./delivery/where-screens-come-from.md).
The roles (base_app, base_sdui, contracts...) are in
[Architecture](./architecture.md); where each one lives, in
[Monolithic app](./add-to-your-app/monolith.md),
[Monorepo](./add-to-your-app/monorepo.md) and
[Multirepo](./add-to-your-app/multirepo.md).

The examples use the namespace `shop`.

## The plan {#the-plan}

You add three roles of the [Architecture](./architecture.md):

| Role | Inside the app (one package) | Separate packages |
|---|---|---|
| contracts | `lib/trama/contracts/contracts.dart` | `contracts/lib/contracts.dart` |
| base_sdui | `lib/trama/screens/` | `screens/lib/` |
| base_app | `lib/trama/host.dart`, builders and handlers | `app/lib/trama/` |
| exported files | `assets/trama/shop/` | `app/assets/trama/shop/` |

Start inside the app. Move the contracts and the screens to their own
packages when another team or pipeline should export the screens.

:::note
Screens and contracts never import Flutter, `dart:ui` or `dart:io`, even
inside the app: `trama export` runs them on the Dart VM. The lint rule
`screen_imports_flutter` catches it while you type.
:::

## 1. Dependencies {#1-dependencies}

```bash
flutter pub add trama trama_flutter trama_components material_ui
flutter pub add --dev trama_cli trama_lint test
```

With separate packages: the contracts depend on `trama`; the screens on
`trama` and the contracts, with `trama_cli` and `test` as dev
dependencies; the app on `trama_flutter`, `trama_components`,
`material_ui` and the contracts. See [Packages](./packages.md).

If the app does not use Material, leave `material_ui` out and use
`widgetComponents` with builders of your design system (see
[Without Material](./reference/components.md#without-material)).

## 2. The lint {#2-the-lint}

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Restart the analysis server once. See [Lint](./tools/lint.md).

## 3. The contracts {#3-the-contracts}

Start with what the screens need from the app. An empty catalog is fine.

```dart
// lib/trama/contracts/contracts.dart
import 'package:trama/widgets.dart';

/// Shows a short message; the app does it.
final class ShowToast extends TramaAction {
  ShowToast({required this.message});

  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  final String message;

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

const shopApi = ServiceSpec('shop.api');

final shopCatalog = TramaCatalog(
  actions: [actionSpecOf(ShowToast.fromJson)],
  services: const [shopApi],
);
```

[Contracts](./reference/contracts.md) explains each part and adds a component.

## 4. A screen and its module {#4-a-screen-and-its-module}

```dart
// lib/trama/screens/home.dart
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => Column(
    children: [
      const Text('Hello from trama'),
      FilledButton(
        onPressed: ShowToast(message: 'Hi!'),
        child: const Text('Say hi'),
      ),
    ],
  );
}
```

```dart
// lib/trama/screens/shop_module.dart
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'home.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen()];
}

/// Every module the export publishes; `trama link` links it in debug.
final class ShopScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [ShopModule()];
}
```

`ShopScreens` is the entry of the base_sdui: `trama export` exports its
modules, and later the modules of each micro_sdui it aggregates
([Architecture](./architecture.md#screens-side)).

## 5. The composition root {#5-the-composition-root}

Every piece of trama wiring lives in one function without arguments,
`buildTrama()`, in `lib/trama/host.dart`. `trama capabilities` calls it,
and your tests can too.

```dart
// lib/trama/host.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'toast.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..handler(ShowToast.fromJson, const ShowToastHandler())
        ..service(shopApi, api ?? const NoBackend()))
      .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
);

/// `shop.api` until the app has a backend: every request answers 503.
final class NoBackend implements TramaService {
  const NoBackend();

  @override
  Future<TramaResponse> send(TramaRequest request) async =>
      const TramaResponse(503, body: {'message': 'shop.api has no backend'});
}
```

The handler of `ShowToast` is in [Contracts](./reference/contracts.md#4-the-app-renders-them).

### What the registry takes {#what-the-registry-takes}

| Registration | Contract | Implementation | In a screen |
|---|---|---|---|
| `node(X.fromJson, builder)` | a `TramaWidget` class | a `TramaBuilder<X>` | the class as a widget |
| `handler(Y.fromJson, handler)` | a `TramaAction` class | a `TramaActionHandler<Y>` | the class as a step |
| `function(FunctionDefinition(spec, impl))` | a `FunctionSpec` | a Dart function | `invoke(spec.name, [...])` |
| `service(spec, service)` | a `ServiceSpec` | a `TramaService` | `Do.get(spec, '/path')` |
| `use(set)` | | `void Function(TramaWidgets)` | a bundle of the above |

Use exactly one base set: `materialComponents`, `widgetComponents` or
`coreWidgets` (no components at all). Middlewares for analytics, auth
headers, persisted state and logs go here too; see
[The Flutter app](./reference/flutter-app.md#middlewares-and-observers).

## 6. `TramaScope` above the app {#6-tramascope-above-the-app}

```dart
// lib/main.dart
void main() {
  final trama = buildTrama();
  runApp(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        onGenerateRoute: trama.onGenerateRoute, // optional: screens by route name
        home: const HomePage(),
      ),
    ),
  );
}
```

`TramaFlutter` is immutable and there is no global. Build it once and put
it above `MaterialApp` (or `MaterialApp.router`), so every route finds it.

## 7. Export into the assets {#7-export-into-the-assets}

```bash
trama export --out assets/trama          # one package, at the root
trama export --out ../app/assets/trama   # separate packages, in screens/
```

Declare both folders of each namespace in the `pubspec.yaml` of the app:

```yaml
flutter:
  assets:
    - assets/trama/shop/
    - assets/trama/shop/files/
```

`trama doctor` checks the assets, the `PATH` and the lint.

## 8. Live edits in debug {#8-live-edits-in-debug}

`TramaDev.sourceOr(source)` in `buildTrama()` returns `source` in release
and profile builds. In a debug build, it shows every saved screen in the
running app: from the base_sdui linked with `trama link` (the hot reload
of Flutter exports the screens again in memory, no server) or from the server of
`trama dev`. The app never imports the base_sdui in git. See
[Live edits](./app/live-edits.md).

## 9. Build with `--no-tree-shake-icons` {#9-build-with-no-tree-shake-icons}

Screens send icons as code points, so every `flutter build` of the app
needs `--no-tree-shake-icons`. A web build without it does not fail: the
icons of the screens show as empty boxes. See
[Building the app](./reference/flutter-app.md#building-the-app).

## `env` that changes {#env-that-changes}

`env` is what every screen reads as `env.<key>`. What the app knows at
start goes in `TramaFlutter(env: {...})`. What comes later (the user after
a sign-in, a flag) goes in a `ValueListenable`:

```dart
final session = ValueNotifier<Map<String, Object?>>({'user': null});

TramaFlutter(
  registry: registry,
  env: {'locale': 'en'},
  envListenable: session,
);

// after the sign-in
session.value = {'user': {'name': 'Ada'}};
```

Open screens get the new keys without loading again, and only the nodes
that read them rebuild.

## Next {#next}

- Mix trama screens and Flutter pages both ways, and share state:
  [Flutter and trama together](./app/flutter-and-trama.md).
- Split the app side by team: [micro_module and micro_app](./app/modules.md).
- Serve the screens from a CDN or a server, with a cache:
  [Where screens come from](./delivery/where-screens-come-from.md).

## Checklist {#checklist}

- [ ] `trama`, `trama_flutter`, `trama_components` and `material_ui` in
      the app; `trama_cli` and `trama_lint` as dev dependencies.
- [ ] `include: package:trama_lint/strict.yaml`.
- [ ] contracts with a `TramaCatalog`.
- [ ] a screen class and a `TramaModule` that lists it.
- [ ] `buildTrama()` in `lib/trama/host.dart`, registering every contract.
- [ ] `TramaScope` above `MaterialApp`.
- [ ] the export in `assets/trama/<namespace>/`, both folders in the
      assets.
- [ ] with `trama dev`: the macOS entitlement and the Android debug manifest
      ([Live edits](./app/live-edits.md#trama-dev)).
- [ ] `trama doctor` passes; `trama link` (or `trama dev`) shows the screen.
- [ ] `flutter build` with `--no-tree-shake-icons`.
