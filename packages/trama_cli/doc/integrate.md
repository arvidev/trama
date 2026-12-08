---
title: Integrating into an existing app
description: Add trama to a Flutter app you already have, step by step, then mix trama screens and Flutter pages in both directions.
---

# Integrating into an existing app

`trama create` starts a new project. For an app you already have, you add
a few files by hand. This page lists them in order. The result has the
same shape as a project of `trama create`.

Where the packages live depends on your architecture: see
[Monolithic app](./add-to-your-app/monolith.md),
[Monorepo](./add-to-your-app/monorepo.md) and
[Multirepo](./add-to-your-app/multirepo.md).

The examples use the namespace `shop`. To see a finished app that mixes
both worlds, look at
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways).

## The plan {#the-plan}

You add the three parts of [What trama is](./intro.md#how-the-pieces-fit):

| Part | Inside the app (one package) | Separate packages |
|---|---|---|
| contracts | `lib/trama/contracts/contracts.dart` | `contracts/lib/contracts.dart` |
| screens | `lib/trama/screens/` | `screens/lib/` |
| app side | `lib/trama/host.dart`, builders and handlers | `app/lib/trama/` |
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
```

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
and profile builds. In a debug build run by `trama dev`, it reads from the
dev server, so saved screens show up in the running app.

The app reaches the dev server over plain HTTP, which needs two lines an
existing app may not have:

- **macOS**, in `macos/Runner/DebugProfile.entitlements`:

  ```xml
  <key>com.apple.security.network.client</key>
  <true/>
  ```

- **Android**, in `android/app/src/debug/AndroidManifest.xml`:

  ```xml
  <manifest xmlns:android="http://schemas.android.com/apk/res/android">
      <application android:usesCleartextTraffic="true"/>
  </manifest>
  ```

How an emulator or a phone reaches the computer is in the
[CLI reference](./tools/cli.md#trama-dev).

## 9. Build with `--no-tree-shake-icons` {#9-build-with-no-tree-shake-icons}

Screens send icons as code points, so every `flutter build` of the app
needs `--no-tree-shake-icons`. A web build without it does not fail: the
icons of the screens show as empty boxes. See
[Building the app](./reference/flutter-app.md#building-the-app).

## Where screens come from {#where-screens-come-from}

`TramaFlutter` reads files by path (`shop/manifest.json`,
`shop/files/home.<hash>.json`) through three sources:

- **`remote`**: where the export is published (a CDN, a server);
- **`bundled`**: the copy in the app assets, opened when the remote fails
  or has no version this app can open;
- **`cache`**: manifests and files kept between runs.

On Android, iOS and desktop, `package:trama_core/io.dart` has ready
adapters:

```dart
import 'dart:io';

import 'package:trama_core/io.dart';

TramaFlutter buildTrama(Directory cacheDir, List<int> cacheKey) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: TramaDev.sourceOr(
    HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  ),
  bundled: const AssetSource('assets/trama'),
  // The key comes from the platform keystore: see
  // reference/flutter-app.md#encrypted-cache.
  cache: StorageCache(
    FileStorage(Directory('${cacheDir.path}/trama')),
    key: cacheKey,
  ),
);
```

On the web, write a `TramaSource` over `package:http`. The loading order
and the hash check are in
[The Flutter app](./reference/flutter-app.md#loading-cache-and-fallback).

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

## Open trama from Flutter {#open-trama-from-flutter}

| You want | API |
|---|---|
| a screen inside a page (a tab, a section) | `TramaScreen('shop/home', params: {...})` |
| a document you already have | `TramaScreen.document(doc)` or `TramaScreen.json(json)` |
| a screen as a route, awaiting its `pop` | `await openTramaScreen(context, 'shop/size_picker', params: {...})` |
| a screen by route name (deep links) | `MaterialApp(onGenerateRoute: trama.onGenerateRoute)` |
| a screen in a dialog or sheet | `showTramaGeneralDialog`, `showTramaDialog`, `showTramaModalBottomSheet` |

```dart
final size = await openTramaScreen(
  context,
  'shop/size_picker',
  params: {'sku': 'p1'},
);
```

Each one completes with the value the screen passes to `Do.pop(value)`,
or `null` when the user goes back.

## Open Flutter from trama {#open-flutter-from-trama}

A screen opens a route of the app with `Do.pushNamed('/profile',
arguments: ..., into: result)`. The app builds that route with, in order:

1. `TramaFlutter(onRoute: (settings) => ...)`: the whole route, or `null`;
2. `TramaFlutter(pages: {'/profile': (context, arguments) => ProfilePage()})`:
   a page, wrapped in `pageRoute`;
3. `Navigator.pushNamed`: the routes of your `MaterialApp`, for the names
   `TramaFlutter(allowNamedRoute: ...)` allows (all of them when it is
   not given; see [Named routes](./reference/flutter-app.md#named-routes)).

The page answers with `Navigator.pop(context, value)`; the value lands in
the `into:` of the screen.

## trama inside a Flutter page {#trama-inside-flutter}

A `TramaScreen` is a widget: put it anywhere. To talk to it, take its
controller with `onController`:

```dart
TramaScreen(
  'shop/catalog',
  onController: (controller) => setState(() => catalog = controller),
)
```

| From the page | Reaches the screen as |
|---|---|
| `controller.dispatch('refresh', data)` | the `'refresh'` entry of its `on` getter, with `event` = data |
| `controller.setEnv('user', {...})` | the nodes that read `env.user` rebuild |
| `controller.write('filters.q', 'mug')` | the nodes that read `filters.q` rebuild |
| `controller.read('cart.total')`, `controller.watch('cart.total')` | the current value, or a `ValueListenable` |
| `controller.run('reload', args: {...})` | a named action; returns its value |
| `controller.events`, `TramaScreen(onEvent:)` | `Do.emit(...)` of the screen |

## Flutter inside a trama screen {#flutter-inside-trama}

The screen marks a place with `HostSlot`, with a child for when the page
gives nothing:

```dart
const HostSlot(name: 'promo', child: Text('No offers today'))
```

The page fills it by name:

```dart
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

For a widget every screen may use, write a component with a
[contract](./reference/contracts.md) instead.

## Shared state {#shared-state}

Screens list the state keys they accept from outside in `shared`:

```dart
final class CartSummaryScreen extends Screen {
  CartSummaryScreen() : super('cart/summary');

  late final cart = state<Map<String, Object?>>('cart', {
    'items': [],
    'total': 0,
  });

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Widget build() => Text('Total: ${cart['total']}');
}
```

The page puts a `TramaSharedState` above them:

```dart
final checkout = TramaSharedState();

TramaSharedScope(
  state: checkout,
  child: Column(
    children: [
      const TramaScreen('cart/summary'),
      ValueListenableBuilder(
        valueListenable: checkout.watch('cart.total'),
        builder: (context, total, _) => Text('Total: $total'),
      ),
      const Expanded(child: TramaScreen('cart/items')),
    ],
  ),
)
```

A write in one fragment rebuilds the nodes that read the same path in
every fragment. Without the scope, the keys are local, so each fragment
works alone and in tests.

To share the state with every route of the app, put the scope in
`MaterialApp.builder`, above the navigator:
`builder: (context, navigator) => TramaSharedScope(state: counter, child: navigator!)`.
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways)
does this: its screens list `count` in `shared` through a mixin, and its
Flutter pages read the same `TramaSharedState` with a `ListenableBuilder`.

## Your own navigator {#your-own-navigator}

Each `TramaScreen` navigates with the `Navigator` of its route by
default. To route through `go_router` or another router, give trama a
`TramaNavigator` (`push` and `pop` are required):
`TramaFlutter(navigator: (context) => AppNavigator(context))`, or per
namespace with `navigators:`. Every navigation also goes through the
`NavigationMiddleware`s of the registry.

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
- [ ] the macOS entitlement and the Android debug manifest.
- [ ] `trama doctor` passes; `trama dev` shows the screen.
- [ ] `flutter build` with `--no-tree-shake-icons`.
