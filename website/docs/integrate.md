---
title: Integrate into an existing app
description: Add trama to a Flutter app you already have, by hand, step by step.
---

# Integrate into an existing Flutter app

`trama create` starts a new project. For an app you already have, there is
no command: you add a few files by hand. This page lists every one of them,
in order, so a developer (or an AI assistant) can follow it step by step.
The result is the same structure `trama create` writes.

## The plan {#the-plan}

You add three roles to the app (see [Packages](./packages.md)):

| Role | Single package (inside the app) | Separate packages |
|---|---|---|
| contracts | `lib/trama/contracts/contracts.dart` and `widgets.dart` | `contracts/lib/contracts.dart` and `widgets.dart` |
| screens | `lib/trama/screens/*.dart` and `lib/trama/catalog.dart` | `screens/lib/screens/*.dart` and `screens/lib/catalog.dart` |
| app | `lib/trama/host.dart` (+ builders and handlers in `lib/trama/`) | `app/lib/trama/host.dart` (the existing app) |
| exported screens | `assets/trama/<namespace>/` | `app/assets/trama/<namespace>/` |

Start with the single package: everything stays in your app. Move the
contracts and the screens to their own packages when another pipeline or
team should export the screens. The steps below show both; the namespace
of the examples is `shop`.

:::note
Screens and contracts never import Flutter, `dart:ui` or `dart:io`, even
when they live inside the app: `trama export` runs them on the Dart VM.
The lint rule `screen_imports_flutter` catches it while you type.
:::

## 1. Dependencies {#1-dependencies}

Single package (your app's `pubspec.yaml`):

```bash
flutter pub add trama trama_flutter trama_components material_ui
flutter pub add --dev trama_cli trama_lint test
```

```yaml
dependencies:
  material_ui: ^1.11.1
  trama: ^0.0.1
  trama_components: ^0.0.1
  trama_flutter: ^0.0.1

dev_dependencies:
  test: ^1.25.0
  trama_cli: ^0.0.1
  trama_lint: ^0.0.1
```

Separate packages: the app gets `trama_flutter`, `trama_components`,
`material_ui` and the contracts package (`trama_cli` as a dev dependency,
for `trama capabilities`); the contracts get `trama`; the screens get
`trama` and the contracts, with `trama_cli` and `test` as dev
dependencies. With a pub workspace at the root, put `trama_cli` and
`trama_lint` in the root `dev_dependencies` too, for `trama dev` and the
lint.

```yaml
# contracts/pubspec.yaml
name: shop_contracts
environment:
  sdk: ^3.14.0
dependencies:
  trama: ^0.0.1
```

```yaml
# screens/pubspec.yaml
name: shop_screens
environment:
  sdk: ^3.14.0
dependencies:
  shop_contracts:
    path: ../contracts
  trama: ^0.0.1
dev_dependencies:
  test: ^1.25.0
  trama_cli: ^0.0.1
```

If your app does not use Material, leave `material_ui` out and use
`widgetComponents` of `package:trama_components/widgets.dart` with builders
of your design system (see [Components](./guides/components.md#without-material)).

## 2. Turn on the lint {#2-turn-on-the-lint}

```yaml
# analysis_options.yaml, at the root of the project
include: package:trama_lint/strict.yaml
```

A nested `analysis_options.yaml` replaces the one above it, so each
package of a workspace includes the root file
(`include: ../analysis_options.yaml`). Restart the analysis server once.
Details in [Lint](./reference/lint.md).

## 3. The contracts {#3-the-contracts}

What screens may use from the app besides the components of trama. Start
with what you need; an empty catalog is fine.

```dart
// lib/trama/contracts/contracts.dart  (or contracts/lib/contracts.dart)
import 'package:trama/trama.dart';

const shopBadge = ComponentSpec(
  'shop.badge',
  props: {'label': Prop(PropType.string, required: true)},
);

const showToast = ActionSpec(
  'shop.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

const shopApi = ServiceSpec('shop.api');

final shopCatalog = TramaCatalog(
  components: const [shopBadge],
  actions: const [showToast],
  services: const [shopApi],
);
```

```dart
// lib/trama/contracts/widgets.dart  (or contracts/lib/widgets.dart)
import 'package:trama/widgets.dart';

import 'contracts.dart';

export 'contracts.dart';

final class ShopBadge extends StatelessWidget {
  const ShopBadge({super.key, required this.label});

  final Object label;

  @override
  Widget build(BuildContext context) =>
      Node(shopBadge, key: key, props: {'label': label});
}

Action toast(Object message) => Do.call(showToast, {'message': message});
```

Names of the app carry a namespace (`shop.badge`); names without a dot
belong to trama.

## 4. The catalog and the first screen {#4-the-catalog-and-the-first-screen}

The export checks the screens against `basicCatalog` merged with the
`catalog` of the screens package:

```dart
// lib/trama/catalog.dart  (or screens/lib/catalog.dart)
import 'package:shop/trama/contracts/contracts.dart';
// separate packages: import 'package:shop_contracts/contracts.dart';

final catalog = shopCatalog;
```

```dart
// lib/trama/screens/home.dart  (or screens/lib/screens/home.dart)
import 'package:shop/trama/contracts/widgets.dart';
import 'package:trama/widgets.dart';

final screen = Screen(
  id: 'shop/home',
  build: () => Column(children: [
    const Text('Hello from trama'),
    const ShopBadge(label: 'New'),
    FilledButton(onPressed: toast('Hi!'), child: const Text('Say hi')),
  ]),
);
```

Each file in the screens folder declares a top-level `final screen`; files
whose names start with `_` are helpers. The id is
`<namespace>/<path of the file without .dart>`. More in
[Create a screen](./by-hand/screen.md).

## 5. The composition root: `lib/trama/host.dart` {#5-the-composition-root-libtramahostdart}

Every wiring of trama in the app lives in one function without arguments,
`buildTrama()`, in `lib/trama/host.dart`. `trama capabilities` calls it to
write what a build of the app opens, and your tests call it to pump the
real setup.

```dart
// lib/trama/host.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'badge.dart';
import 'toast.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..component(const ComponentDefinition(shopBadge, badge))
        ..action(const ActionDefinition(showToast, toast))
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

The builder of the component and the handler of the action:

```dart
// lib/trama/badge.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

Widget badge(TramaContext c) => Chip(label: Text(c.string('label') ?? ''));
```

```dart
// lib/trama/toast.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

Object? toast(ActionCall call) {
  final context = call.buildContext;
  if (context != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(call.string('message') ?? '')));
  }
  return null;
}
```

### What the registry takes {#what-the-registry-takes}

`TramaWidgets` lists everything a screen may use. Every entry pairs a
contract (shared with the screens) with an implementation (only in the
app):

| Registration | Contract | Implementation | Used in a screen as |
|---|---|---|---|
| `component(ComponentDefinition(spec, builder))` | `ComponentSpec` | `Widget Function(TramaContext)` | a widget of the DSL, a node `{"type": "shop.badge"}` |
| `action(ActionDefinition(spec, handler))` | `ActionSpec` | `FutureOr<Object?> Function(ActionCall)` | `Do.call(spec, {...})`, a step `{"do": "shop.toast"}` |
| `function(FunctionDefinition(spec, impl))` | `FunctionSpec` | `Object? Function(List<Object?>)` | an expression `shop.money(price)` |
| `service(spec, service)` | `ServiceSpec` | `TramaService` | `Do.get(shopApi, '/path')` |
| `use(module)` | | `void Function(TramaWidgets)` | a bundle of the above |

Use exactly one base module: `materialComponents` (every component on
Material, the Material actions and icons), `widgetComponents` (without
Material) or `coreWidgets` (no component at all). Middlewares for
analytics, auth headers, persisted state and logs are registered here too;
see [The Flutter app](./guides/flutter-app.md#middlewares-and-observers).

### `env` that changes: the signed-in user {#env-that-changes}

`env` is what every screen reads as `env.<key>`. What the app knows at
start goes in `TramaFlutter(env: {...})`; what comes later (the user of a
sign-in, a feature flag fetched at run time) goes in a `ValueListenable`
given as `envListenable`:

```dart
final session = ValueNotifier<Map<String, Object?>>({'user': null});

TramaFlutter buildTrama() => TramaFlutter(
  registry: registry,
  env: {'locale': 'en'},
  envListenable: session,
  ...
);

// after the sign-in, from an action of the app or a native page:
session.value = {'user': {'name': 'Ada', 'address': '12 Elm Street'}};
```

- `trama.env` is the `env` of the constructor with the value of
  `envListenable` over it.
- Every open `TramaScreen` (and so `TramaPage`, the screens in dialogs and
  sheets, and the `defer` parts) gets the keys that changed without
  loading again, and only the nodes that read them rebuild, as with a
  state.
- A screen opened by another screen (`Do.push`, `pushReplacement`, a
  dialog or a sheet with `screen:`) starts with the `env` of the screen
  that opened it: `TramaScreen('shop/home', env: {'tab': 'offers'})`
  hands `env.tab` to the product it pushes. Root keys that change later
  still reach it. A screen opened from Flutter (`openTramaScreen`,
  `TramaPage.route`) starts with the root `env` (pass `env:` to
  `TramaPage.route` for more).
- A key a screen sets itself (`TramaScreen(env:)`, inherited, or
  `controller.setEnv`) keeps its value when the root changes.

## 6. Put `TramaScope` above the app {#6-put-tramascope-above-the-app}

```dart
// lib/main.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama/host.dart';

void main() {
  final trama = buildTrama();
  runApp(TramaScope(
    trama: trama,
    child: MaterialApp(
      onGenerateRoute: trama.onGenerateRoute, // optional: screens by route name
      home: const HomePage(),
    ),
  ));
}
```

`TramaFlutter` is immutable and there is no global: build it once and put
it above `MaterialApp` (or `MaterialApp.router`) so every route finds it
with `TramaScope.of(context)`.

## 7. Export into the assets {#7-export-into-the-assets}

```bash
# single package, at the root of the app
trama export --out assets/trama

# separate packages, in screens/
trama export --out ../app/assets/trama
```

List both folders of each namespace in the `pubspec.yaml` of the app:

```yaml
flutter:
  assets:
    - assets/trama/shop/
    - assets/trama/shop/files/
```

`trama doctor` checks that every exported folder under `assets/` is
declared, that Flutter and `~/.pub-cache/bin` are on the `PATH` and that
the lint plugin is enabled.

## Where screens come from {#where-screens-come-from}

`TramaFlutter` reads files by path (`shop/manifest.json`,
`shop/files/home.<hash>.json`) through `TramaSource`s:

- **`remote`**: where the export output is published (a CDN, a blob
  storage). trama has no HTTP client in its core, so the app gives it a
  source.
- **`bundled`**: a copy shipped with the app, usually
  `AssetSource('assets/trama')`. It opens when the remote side fails, has
  no such screen, or has no version this app can open.
- **`cache`**: keeps manifests and files between runs, usually
  `StorageCache(storage)`. Files of older exports are deleted on their own
  when a new manifest arrives (`pruneCache: false` turns it off).

On Android, iOS and desktop, `package:trama_core/io.dart` has ready
adapters: `HttpTramaSource` (with `If-None-Match` and `304`) and
`FileStorage`:

```dart
import 'dart:io';

import 'package:trama_core/io.dart';

TramaFlutter buildTrama(Directory cacheDir) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: TramaDev.sourceOr(
    HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  ),
  bundled: const AssetSource('assets/trama'),
  cache: StorageCache(FileStorage(Directory('${cacheDir.path}/trama'))),
);
```

On the web, write a `TramaSource` over `package:http` (or any client):

```dart
final class CdnSource implements TramaSource {
  CdnSource(this.client, this.base);

  final http.Client client;
  final Uri base; // must end with "/"

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final response = await client.get(
      base.resolve(request.path),
      headers: request.metadata,
    );
    if (response.statusCode == 404) throw SourceNotFound(request.path);
    if (response.statusCode != 200) {
      throw StateError('CDN answered ${response.statusCode}');
    }
    return SourceResponse(response.bodyBytes);
  }
}
```

The full loading order (memory, remote, cache, bundled), the SHA-256 check
and how older app versions pick older candidates are in
[The Flutter app](./guides/flutter-app.md#loading-cache-and-fallback).

## 8. `TramaDev.sourceOr`: live edits in debug {#8-tramadevsourceor-live-edits-in-debug}

Wrap the `remote` source in `TramaDev.sourceOr`, as above. `trama dev`
runs the app with `--dart-define=TRAMA_DEV_URL=...`:

- in release and profile builds, and without `TRAMA_DEV_URL`, it returns
  the source it was given: nothing of `trama dev` stays in those builds;
- in a debug build run by `trama dev`, it reads from the server of
  `trama dev`, and from the source it was given for what the server does
  not serve (another namespace) or when it cannot be reached;
- the app listens to the server: when a save changes screens, the open
  `TramaScreen`s (and so `TramaPage`, `openTramaScreen`, fragments and
  `defer` parts) load again and keep each state key whose value still fits
  the new version; a controller the app built itself does not reload.

`trama dev` finds the project from the folder it runs in: `app/` and
`screens/` side by side, one Flutter package with `lib/trama/screens/`,
or a Flutter app with screens packages (a `pubspec.yaml` and
`lib/screens/`) in its own folders.

### Debug network on macOS and Android {#debug-network-on-macos-and-android}

The app in debug reaches the server of `trama dev` over plain HTTP:

- **macOS**: add the client entitlement to
  `macos/Runner/DebugProfile.entitlements`:

  ```xml
  <key>com.apple.security.network.client</key>
  <true/>
  ```

- **Android 9 and later** block plain HTTP. Allow it in the debug build
  only, in `android/app/src/debug/AndroidManifest.xml`:

  ```xml
  <manifest xmlns:android="http://schemas.android.com/apk/res/android">
      <application android:usesCleartextTraffic="true"/>
  </manifest>
  ```

`trama create` writes both; an existing app needs them by hand. How each
device reaches the computer (an emulator through `10.0.2.2`, a phone
through `adb reverse` or the local network) is in the
[CLI reference](./reference/cli.md#trama-dev).

## 9. Open trama screens from Flutter {#9-open-trama-screens-from-flutter}

| You want | API |
|---|---|
| a screen inside a page (a tab, a section, a body) | `TramaScreen('shop/home', params: {...})` |
| a screen built in the app with the DSL | `TramaScreen.document(doc)` or `TramaScreen.json(json)` |
| a screen as a route of its own, awaiting its `pop` | `await openTramaScreen(context, 'shop/size_picker', params: {...})` |
| the same, building the route yourself | `Navigator.of(context).push(TramaPage.route(id, trama: TramaScope.of(context)))` |
| a screen by route name (deep links) | `MaterialApp(onGenerateRoute: trama.onGenerateRoute)` and `Navigator.pushNamed(context, 'shop/order', arguments: {...})` |
| a screen in a general dialog | `await showTramaGeneralDialog(context, id, barrierDismissible: true)` |
| a screen in a Material dialog or bottom sheet | `showTramaDialog`, `showTramaModalBottomSheet` (`package:trama_components/material.dart`) |
| a screen with any presenter of the registry | `await presentTramaScreen(context, 'cupertinoSheet', id)` |

```dart
final size = await openTramaScreen(context, 'shop/size_picker', params: {'sku': 'p1'});

final address = await showTramaModalBottomSheet(
  context,
  'address/picker',
  params: {'zip': zip},
  isScrollControlled: true,
);
```

`openTramaScreen` and `TramaPage.route(trama:)` build the route with
`TramaFlutter.pageRoute`. The `show*` functions use the same presenters as
the `show*` actions of a screen, so a dialog looks the same opened from
either side. Each completes with the value the screen gives to
`Do.pop(value)`, or `null` when the user just goes back.

## 10. Open Flutter routes from trama screens {#10-open-flutter-routes-from-trama-screens}

A screen opens a route of the app with `Do.pushNamed('/profile',
arguments: {...}, into: result)`. The app builds that route with, in
order:

1. `TramaFlutter(onRoute: (settings) => ...)`: the whole route, or `null`
   to fall through;
2. `TramaFlutter(pages: {'/profile': (context, arguments) => ProfilePage(...)})`:
   a page, wrapped in `pageRoute` (also usable as a dialog with
   `showGeneralDialog` and `route`);
3. `Navigator.pushNamed(name, arguments: arguments)`: the routes of your
   `MaterialApp`.

```dart
TramaFlutter(
  registry: registry,
  onRoute: (settings) => switch (settings.name) {
    '/profile' => MaterialPageRoute(
      settings: settings,
      builder: (_) => ProfilePage(args: settings.arguments),
    ),
    _ => null,
  },
  pages: {'/payment': (context, arguments) => PaymentPage(order: arguments)},
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
)
```

The page answers with `Navigator.pop(context, value)`; the value lands in
the `into:` of the screen, normalized to JSON. In a hybrid app, open
Flutter pages with a route name, never with a screen id.

## 11. trama fragments inside Flutter pages {#11-trama-fragments-inside-flutter-pages}

A `TramaScreen` is a widget: put it anywhere in a page. To talk to it,
take its controller with `onController`. It arrives after the frame and
only while the screen is mounted (so `setState` is fine, even when the
page goes away); `null` arrives when the screen opens again with another
id or params. The screen owns it, so do not dispose it.

```dart
class _CatalogPageState extends State<CatalogPage> {
  TramaController? catalog;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(actions: [
      IconButton(
        icon: const Icon(Icons.refresh),
        onPressed: catalog == null ? null : () => catalog!.dispatch('refresh'),
      ),
    ]),
    body: TramaScreen(
      'shop/catalog',
      onController: (controller) => setState(() => catalog = controller),
    ),
  );
}
```

| From the page | Reaches the screen as |
|---|---|
| `controller.dispatch('refresh', data)` | `Screen(on: {'refresh': ...})` runs, with `event` = data |
| `controller.setEnv('user', {...})` or `TramaScreen(env: {...})` | the nodes that read `env.user` rebuild |
| `controller.write('filters.q', 'mug')` | the nodes that read `filters.q` rebuild |
| `controller.read('cart.total')`, `controller.watch('cart.total')` | the current value, or a `ValueListenable` |
| `controller.run('reload', args: {...})` | a named action of the screen; returns its `return` |
| `controller.call('list', 'jumpTo', {...})` | a method of the node with the id `list` |
| `controller.events`, `TramaScreen(onEvent:)` | `Do.emit('order.placed', data)` of this screen |

## 12. Flutter widgets inside trama screens {#12-flutter-widgets-inside-trama-screens}

The screen marks a place with `HostSlot`, with a child to show when the
page gives nothing (so the screen still works alone and in tests):

```dart
HostSlot(name: 'promo', child: const Text('No offers today'))
```

The page fills it by name:

```dart
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

The `defer` parts of the screen and a node shown in a dialog see the same
slots; another screen inside the slot does not. For a widget every screen
of the app may use, register a component with a contract instead.

## 13. Shared state between fragments {#13-shared-state-between-fragments}

Screens list the state keys they accept from outside in `shared`, and
declare them in `state` as usual:

```dart
final cart = state<Map<String, Object?>>('cart', {'items': [], 'total': 0});

final screen = Screen(id: 'cart/summary', shared: [cart], build: ...);
```

The page puts a `TramaSharedState` above them with `TramaSharedScope`,
and reads, writes and watches it like a controller:

```dart
final checkout = TramaSharedState();

TramaSharedScope(
  state: checkout,
  child: Column(children: [
    const TramaScreen('cart/summary'),
    ValueListenableBuilder(
      valueListenable: checkout.watch('cart.total'),
      builder: (context, total, _) => Text('Total: $total'),
    ),
    TextButton(
      onPressed: () => checkout.write('cart.coupon', 'WELCOME'),
      child: const Text('Apply coupon'),
    ),
    const Expanded(child: TramaScreen('cart/items')),
  ]),
)
```

- A write in one fragment rebuilds the nodes that read the same path, in
  every fragment, and nothing else.
- A key the shared state does not have takes the initial value of the
  first screen that opens with it; a value given to
  `TramaSharedState({...})` wins.
- Without the scope the keys are local: the fragment works alone and in
  tests.
- Dialogs and sheets opened from below the scope see it; pages pushed on
  the navigator do not.

## 14. Navigation integration {#14-navigation-integration}

Each `TramaScreen` navigates with a `FlutterNavigator` over the
`Navigator` of its own route: `Do.push` pushes, `Do.pop` pops the route
of the node that fired, and the value travels back to whoever awaited it.
To route through what the app already uses, give trama a `TramaNavigator`
(only `push` and `pop` are required; the other methods have defaults built
on them). From the most specific to the most general:

1. `TramaScreen(navigator:)` and `TramaView(navigator:)`;
2. `TramaFlutter(navigators: {'checkout': (context) => CheckoutNavigator(context)})`,
   by the namespace of the screen id;
3. `TramaFlutter(navigator: (context) => AppNavigator(context))`, for the
   whole app;
4. nothing: a `FlutterNavigator`.

With `go_router`, put `TramaScope` above `MaterialApp.router`, give screens
a route, and send their navigation to the router:

```dart
final router = GoRouter(routes: [
  GoRoute(
    path: '/sdui/:namespace/:screen',
    builder: (context, state) => Scaffold(
      body: TramaScreen(
        '${state.pathParameters['namespace']}/${state.pathParameters['screen']}',
        params: (state.extra as Map<String, Object?>?) ?? const {},
      ),
    ),
  ),
]);

final class GoRouterTramaNavigator extends TramaNavigator {
  GoRouterTramaNavigator(this.context);

  final BuildContext context;

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) => switch (target) {
    ScreenTarget(:final id, :final params) =>
      GoRouter.of(this.context).push<Object?>('/sdui/${id.value}', extra: params),
    RouteTarget(:final name, :final arguments) =>
      GoRouter.of(this.context).push<Object?>(name, extra: arguments),
    NodeTarget() => throw ActionException('a node opens in a dialog'),
  };

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) =>
      GoRouter.of(this.context).pop(result);

  @override
  bool canPop({ActionContext context = ActionContext.none}) =>
      GoRouter.of(this.context).canPop();
}

// in buildTrama():
// TramaFlutter(..., navigator: (context) => GoRouterTramaNavigator(context))
```

Dialogs keep working through the default `present` of `TramaNavigator`.
Every navigation also goes through the `NavigationMiddleware`s of the
registry, so a middleware can guard, rewrite or log it.

## Checklist {#checklist}

- [ ] `trama`, `trama_flutter`, `trama_components` (or your design
      system) and `material_ui` in the app; `trama_cli` and `trama_lint` as
      dev dependencies.
- [ ] `include: package:trama_lint/strict.yaml` in `analysis_options.yaml`.
- [ ] contracts with a `TramaCatalog`, and a `catalog.dart` next to the
      screens.
- [ ] a screen in `lib/trama/screens/` (or `screens/lib/screens/`).
- [ ] `buildTrama()` in `lib/trama/host.dart`, registering every contract.
- [ ] `TramaScope` above `MaterialApp`.
- [ ] the export in `assets/trama/<namespace>/` and both folders in the
      `pubspec.yaml` assets.
- [ ] `TramaDev.sourceOr` around `remote`, the macOS entitlement and the
      Android debug manifest.
- [ ] `trama doctor` passes; `trama dev` shows the screen.
