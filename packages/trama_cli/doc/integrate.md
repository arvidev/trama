---
title: Add trama to an existing app
description: Add trama to a Flutter app you already have, one step at a time, from the packages to a trama screen running inside the app and opened from your navigation.
---

# Add trama to an existing app

`trama create` starts a new project. This page is for an app you already
have. **At the end** your app shows a trama screen, opens it from a
button, and shows each change as you save. Everything goes inside the
app package; nothing else in the app changes.

**Before this page:** read [How it works](./concepts.md). This page uses
its three parts (contracts, screens, app) without explaining them again.

The examples use an app whose package is `shop`, and the namespace
`shop`. Use your own names.

## What you will add {#the-plan}

| Step | File | Part |
|---|---|---|
| 3 | `lib/trama/contracts/contracts.dart` | contracts |
| 4 | `lib/trama/screens/home.dart`, `lib/trama/screens/shop_module.dart` | the screens (base_sdui) |
| 5 | `assets/trama/shop/` | the exported files |
| 6 | `lib/trama/host.dart`, `lib/trama/toast.dart` | the app (base_app) |
| 7 and 8 | two changes in `lib/main.dart` and in one page | the app |

The folder names are a convention: `trama export` finds the modules
anywhere in `lib/`. When another team or pipeline should own the screens,
the contracts and the screens move to their own packages without
changes ([Monorepo](./add-to-your-app/monorepo.md)).

## 1. Add the packages {#1-dependencies}

```bash
flutter pub add trama trama_flutter trama_components material_ui
flutter pub add --dev trama_cli trama_lint test
```

If your app does not use Material, leave `material_ui` out; step 6 says
what changes.

## 2. Turn on the lint {#2-the-lint}

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Restart the analysis server once. The lint catches, while you type, the
mistakes the export would catch later ([Lint](./tools/lint.md)).

## 3. Write the contracts {#3-the-contracts}

The contracts say what the screens may use from your app. Start with one
action, a toast, and the name of your API:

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

:::note
Contracts and screens never import Flutter, `dart:ui` or `dart:io`, even
inside the app package: `trama export` runs them on the Dart VM.
:::

## 4. Write a screen and its module {#4-a-screen-and-its-module}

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

/// Every module the export publishes.
final class ShopScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [ShopModule()];
}
```

## 5. Export the screen {#5-export}

At the root of the app:

```bash
dart run trama_cli:trama export --out assets/trama
```

(With the CLI activated globally, `trama export --out assets/trama`.)

Declare both folders of the namespace in `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/trama/shop/
    - assets/trama/shop/files/
```

**Check:** `assets/trama/shop/manifest.json` exists, and `files/` has one
JSON file for `home`.

## 6. Tell the app what the screens may use {#6-the-composition-root}

First the Flutter code of the toast:

```dart
// lib/trama/toast.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_flutter/trama_flutter.dart';

final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(action.message)));
    }
    return null;
  }
}
```

Then one function, `buildTrama()`, with every piece of trama wiring of
the app:

```dart
// lib/trama/host.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'toast.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  // What the screens may use.
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..handler(ShowToast.fromJson, const ShowToastHandler())
        ..service(shopApi, api ?? const NoBackend()))
      .freeze(),
  // Where the screens come from.
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
  // The page around a screen that trama pushes as a route.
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

| Argument | What it decides |
|---|---|
| `registry` | each contract paired with the Flutter code that draws or runs it. `materialComponents` brings the built-in components drawn with Material |
| `remote` and `bundled` | where the files are read from. For now both are the assets; [section 4](./delivery/where-screens-come-from.md) puts a CDN in `remote` |
| `TramaDev.sourceOr(...)` | in a debug build, lets step 10 show your saves; in release it is the source you passed |
| `pageRoute` | the route trama builds when a screen is pushed: your transition, your `Scaffold` |

Without Material: use `widgetComponents`
(`package:trama_components/widgets.dart`) in place of
`materialComponents`, with builders of your design system
([Without Material](./reference/components.md#without-material)).
Everything the registry takes is in
[The Flutter app](./reference/flutter-app.md#the-registry).

## 7. Put `TramaScope` above the app {#7-tramascope-above-the-app}

Build trama once and put it above `MaterialApp` (or
`MaterialApp.router`), so every route finds it:

```dart
// lib/main.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama/host.dart';

void main() {
  final trama = buildTrama();
  runApp(
    TramaScope(
      trama: trama,
      child: const MyApp(), // your app, unchanged
    ),
  );
}
```

There is no global: `TramaFlutter` is an immutable object, and widgets
find it with `TramaScope.of(context)`.

## 8. Show the screen {#8-show-the-screen}

A trama screen is a widget. Put `TramaScreen` wherever a widget fits, for
example as the body of a page you already have:

```dart
Scaffold(
  appBar: AppBar(title: const Text('Shop')),
  body: const SafeArea(child: TramaScreen('shop/home')),
)
```

Run the app (`flutter run`).

**Check:** the page shows "Hello from trama", and the button shows the
toast. The text came from the JSON in the assets; the toast is your
Flutter code.

## 9. Open it from your navigation {#9-open-it}

To open the screen as a page of its own, push it:

```dart
FilledButton(
  onPressed: () => openTramaScreen(context, 'shop/home'),
  child: const Text('Open the shop'),
)
```

`openTramaScreen` pushes the screen on the `Navigator`, inside the
`pageRoute` of step 6.

If your app has named routes, `go_router`, `flutter_modular` or another
router, do not stop here: [Routes and routers](./app/routing.md) shows
how to register a trama screen in each of them, how to pass parameters
and how to get a result back.

## 10. See each save in the running app {#10-live-edits}

Link the screens to the app for debug, once:

```bash
dart run trama_cli:trama link
flutter run -t lib/main_dev.dart
```

`trama link` writes `lib/main_dev.dart`, out of git. Running the app from
it, a hot reload after each save exports the screens again in memory and
the open screens show the change.

**Check:** change `'Hello from trama'`, save and hot reload: the app shows
the new text.

`trama dev` does the same through a local server, without the hot reload.
Both are in [Live edits](./app/live-edits.md).

## 11. Build for release {#11-build-with-no-tree-shake-icons}

Every `flutter build` of an app that uses trama needs
`--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
```

Screens send icons as code points, so Flutter cannot trim the icon font.
Without the flag the build stops with an error; a web build does not
stop, and the icons of the screens show as empty boxes
([Building the app](./reference/flutter-app.md#building-the-app)).

Before each release, export again (`trama export --out assets/trama`) so
the assets have the newest screens. `trama check --out assets/trama`
fails in CI when you forget.

## Checklist {#checklist}

- [ ] `trama`, `trama_flutter`, `trama_components` and `material_ui` in
      the app; `trama_cli`, `trama_lint` and `test` as dev dependencies.
- [ ] `include: package:trama_lint/strict.yaml`.
- [ ] Contracts with a `TramaCatalog`.
- [ ] A screen class, a `TramaModule` that lists it and a `TramaScreens`.
- [ ] The export in `assets/trama/<namespace>/`, both folders in the
      assets of `pubspec.yaml`.
- [ ] `buildTrama()` in `lib/trama/host.dart`, registering every contract.
- [ ] `TramaScope` above `MaterialApp`.
- [ ] A `TramaScreen` on a page, or a route that opens the screen.
- [ ] `trama doctor` passes.
- [ ] `flutter build` with `--no-tree-shake-icons`.

## Next {#next}

1. [Routes and routers](./app/routing.md): register screens in your
   router and move between trama screens and Flutter pages.
2. [Flutter and trama on the same page](./app/flutter-and-trama.md): put
   a trama part inside a Flutter page, a Flutter widget inside a screen,
   and share state.
3. [Where screens come from](./delivery/where-screens-come-from.md):
   serve the screens from a CDN, so they change without a store release.
