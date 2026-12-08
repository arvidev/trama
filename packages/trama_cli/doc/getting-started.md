---
title: Getting started
description: Install the trama CLI, create a project with trama create, run it with trama dev and read the first screen line by line.
---

# Getting started

In five minutes you will have a Flutter app whose home screen is written
with trama, running on a device and changing every time you save.

## Requirements {#requirements}

- Flutter 3.50 or newer (Dart 3.14 or newer).
- `~/.pub-cache/bin` on your `PATH`, for the global `trama` command.

## 1. Install the CLI {#1-install-the-cli}

```bash
dart pub global activate trama_cli
trama --help
```

Inside a project, the global `trama` runs the `trama_cli` version of the
project's `pubspec.lock`, so the commands always match the packages of
the project. Without the global command, run
`dart run trama_cli:trama <command>` from a package that has `trama_cli`
in its `dev_dependencies`.

## 2. Create a project {#2-create-a-project}

```bash
trama create shop
```

It asks two questions. Options answer them instead:

| Question | Option | Values |
|---|---|---|
| The layout | `--layout` | `three`: app, contracts and screens as three packages of a pub workspace. `single`: one Flutter package |
| The CI file | `--ci` | `github`, `gitlab` or `none` |

```bash
trama create shop --layout three --ci github
```

Other options: `--org` and `--platforms` go to `flutter create`;
`--sample shop` adds a small store (a list over a fake API, a product
screen, a form and trama parts inside a Flutter page); `--publish`
adds a script that uploads the screens; `--skills` adds the
[skills for AI agents](./tools/ai-agents.md). All of them are in the
[CLI reference](./tools/cli.md#trama-create).

:::warning A starting point, not a production setup

The project, the CI file and the publish script that `trama create`
writes, like the cache and authentication defaults of trama, are a
minimal, functional and secure starting point for initial usability
tests. Review and adapt them to your company before you rely on them; you
use them at your own risk, and the trama project takes no responsibility
for protecting your screens or data.

:::

`trama create` runs `flutter create --empty`, writes the trama files,
runs `flutter pub get` and exports the screens into the assets of the
app, so the first `flutter run` opens them even offline.

The project name is a Dart package name. It is also the namespace of the
screens (`shop/home`) and, in lowerCamelCase, the prefix of the names of
your components and actions (`shop.badge`, `shop.toast`).

### Three packages {#three-packages}

```text
shop/
  pubspec.yaml                  workspace: app, contracts, screens
  analysis_options.yaml         trama_lint strict
  contracts/
    lib/contracts.dart          ShopBadge, ShowToast, shop.api and shopCatalog
    lib/widgets.dart            what the screens import
  screens/
    lib/home.dart               HomeScreen
    lib/shop_module.dart        ShopModule: namespace, catalog, screens
    test/home_test.dart         tests without Flutter
  app/
    lib/main.dart
    lib/trama/host.dart         buildTrama(): the registry and the sources
    lib/trama/badge.dart        ShopBadgeBuilder
    lib/trama/toast.dart        ShowToastHandler
    assets/trama/shop/          the first export
```

### One package {#one-package}

```text
shop/
  pubspec.yaml                  the Flutter app
  lib/main.dart
  lib/trama/host.dart
  lib/trama/badge.dart
  lib/trama/toast.dart
  lib/trama/contracts/contracts.dart
  lib/trama/contracts/widgets.dart
  lib/trama/screens/home.dart
  lib/trama/screens/shop_module.dart
  test/home_test.dart
  assets/trama/shop/
```

No folder is special: `trama export` scans the whole `lib/` for modules.
The contracts and the screens never import Flutter, even inside the app,
because the export runs them on the Dart VM.

Pick three packages when another team or pipeline may publish the
screens one day. Pick one package to start small.

## 3. Run it {#3-run-it}

At the root of the project:

```bash
cd shop
trama dev
```

`trama dev` does three things:

1. exports the screens into `assets/trama` of the app, and again on every
   save;
2. serves that folder on `http://localhost:7357` and tells the app what
   changed;
3. runs `flutter run` in the app, in the same terminal (`r`, `R` and `q`
   go to Flutter).

Arguments after `--` go to `flutter run`:

```bash
trama dev -- -d chrome
```

## 4. Edit and save {#4-edit-and-save}

Open `screens/lib/home.dart` (or `lib/trama/screens/home.dart`), change
a text and save. The app shows the change in about a second and keeps
what you typed in the field.

A screen with an error is not served. The terminal shows the error, and
the app keeps the last good version until the next save fixes it.

Without a server, link the screens to the app once and let the hot reload
of your IDE show each save:

```bash
cd app
trama link ../screens
flutter run -t lib/main_dev.dart
```

In a single package, `trama link` with no folder, at the root.
`trama link` writes `lib/main_dev.dart` out of git; `trama unlink`
removes it. See [Live edits](./app/live-edits.md).

## 5. The first screen, line by line {#5-the-first-screen-line-by-line}

```dart
import 'package:shop_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final name = state('name', '');

  late final steps = state('steps', [
    {'id': 'run', 'text': 'Run trama dev at the root of the project'},
    {'id': 'edit', 'text': 'Edit screens/lib/home.dart'},
    {'id': 'save', 'text': 'Save it: the app shows the change'},
  ]);

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        TextField(
          key: const Key('name'),
          bind: name,
          decoration: const InputDecoration(labelText: 'Your name'),
        ),
        Text(
          when(
            name.isEmpty,
            const .literal('Hello!'),
            .literal('Hello, $name!'),
          ).asText,
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Visibility(
          visible: name.isNotEmpty,
          child: const ShopBadge(label: 'New here'),
        ),
        ForEach(
          steps,
          (step) => Text('${step['text']}'),
          key: (step) => step['id'],
        ),
        FilledButton(
          key: const Key('greet'),
          onPressed: ShowToast(message: 'Hello, $name!'),
          child: const Text('Say hello'),
        ),
      ],
    ),
  );
}
```

| Line | What it does |
|---|---|
| `import 'package:trama/widgets.dart'` | the DSL. Its classes have Flutter names, but they build a document, not widgets |
| `class HomeScreen extends Screen` | the screen. `super('shop/home')` is its id: `<namespace>/<name>` |
| `late final name = state('name', '')` | a key of the screen state, with its initial value. `name` is a `StateRef<String>` |
| `TextField(bind: name)` | typing writes `name`; every node that reads `name` rebuilds |
| `when(name.isEmpty, ..., ...).asText` | an expression, evaluated on the device. `$name` inside a string follows the state |
| `Visibility(visible: name.isNotEmpty, ...)` | the child exists only while the condition is true |
| `ShopBadge(label: ...)` | a component of your app, declared in the contracts and drawn by `ShopBadgeBuilder` |
| `ForEach(steps, ..., key: ...)` | one node per item of a list; the key keeps each row's identity |
| `onPressed: ShowToast(...)` | an action of your app, done by `ShowToastHandler` |

The module lists the screen:

```dart
import 'package:shop_contracts/contracts.dart';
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

A new screen goes in `screens`. A `Screen` class that no module lists
fails the export with `unlisted-screen`. More in
[Screens and modules](./reference/screens-and-modules.md).

## 6. Without `trama dev` {#6-without-trama-dev}

`flutter run` alone (without `trama link`) shows the screens of the last
export. To export by hand:

```bash
cd screens
trama export --out ../app/assets/trama
```

Before a commit, check that the export is up to date and run the tests:

```bash
trama check --out ../app/assets/trama
dart test
```

The generated CI file runs the analyzer, `trama check` and the tests.

To build the app for release, pass `--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
```

Screens send icons as code points, so Flutter cannot trim the icon font.
Without the flag, Android, iOS and macOS builds stop with an error. A web
build does not stop: it trims the font silently, and the icons of the
screens show as empty boxes. See
[Building the app](./reference/flutter-app.md#building-the-app).

## Next steps {#next-steps}

- See how a screen becomes a widget: [Contracts](./reference/contracts.md).
- Learn the DSL: [Screens and modules](./reference/screens-and-modules.md).
- Add trama to an app you already have:
  [Integrating into an existing app](./integrate.md).
- Publish the screens on a CDN: [Publish the screens](./guides/publishing.md).
