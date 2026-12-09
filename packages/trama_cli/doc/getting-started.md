---
title: Getting started
description: Install the trama CLI, create a project, run it, change a screen while the app runs and read that first screen line by line.
---

# Getting started

**At the end of this page** you have a Flutter app whose home screen is
written with trama, running on a device and changing every time you
save. It takes about five minutes.

## Requirements {#requirements}

- Flutter 3.50 or newer (Dart 3.14 or newer).
- `~/.pub-cache/bin` on your `PATH`, for the global `trama` command.

## 1. Install the CLI {#1-install-the-cli}

```bash
dart pub global activate trama_cli
trama --help
```

## 2. Create a project {#2-create-a-project}

```bash
trama create shop
```

It asks two questions. Press Enter on both to take the first answer;
this page follows the layout with three packages.

| Question | First answer | The other choices |
|---|---|---|
| Project layout | three packages: the app, the contracts and the screens | one package: everything inside one Flutter app |
| CI | a GitHub Actions file | GitLab CI, or none |

To skip the questions: `trama create shop --layout three --ci github`.

`trama create` makes a Flutter app, adds the trama files, runs
`flutter pub get` and exports the screens into the assets of the app.
The project name is also the namespace of its screens (`shop/home`).

Later, `trama create shop --sample shop` adds a small store to read: a
list over a fake API, a product screen, a form and trama parts inside a
Flutter page. Every option is in the
[CLI reference](./tools/cli.md#trama-create).

:::warning A starting point, not a production setup

The project, the CI file and the publish script that `trama create`
writes, like the cache and authentication defaults of trama, are a
minimal, functional and secure starting point for initial usability
tests. Review and adapt them to your company before you rely on them; you
use them at your own risk, and the trama project takes no responsibility
for protecting your screens or data.

:::

## 3. Run it {#3-run-it}

```bash
cd shop
trama dev
```

`trama dev` exports the screens, serves them to the app and runs
`flutter run` in the same terminal (`r`, `R` and `q` go to Flutter). To
pick a device, pass arguments after `--`:

```bash
trama dev -- -d chrome
```

The app opens on a page with a text field, a greeting and a button.

## 4. Change the screen {#4-edit-and-save}

Open `screens/lib/home.dart`, change the text `'Hello!'` and save.

The app shows the change in about a second and keeps what you typed in
the field. You did not rebuild the app: `trama dev` exported the screen
again and the app loaded the new JSON.

Now break it on purpose: delete a closing parenthesis and save. The
terminal shows the error and the app keeps the last good version. Fix it
and save again.

## 5. Read the first screen {#5-the-first-screen-line-by-line}

This is `screens/lib/home.dart`:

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
| `late final name = state('name', '')` | a key of the screen state, with its initial value |
| `TextField(bind: name)` | typing writes `name`; every part that reads `name` rebuilds |
| `when(name.isEmpty, ..., ...).asText` | an expression, evaluated on the device. `$name` inside a string follows the state |
| `Visibility(visible: name.isNotEmpty, ...)` | the child exists only while the condition is true |
| `ShopBadge(label: ...)` | a component of **your app**, not of trama |
| `ForEach(steps, ..., key: ...)` | one node per item of a list; the key keeps each row's identity |
| `onPressed: ShowToast(...)` | an action of **your app**: Flutter code runs it |

Two lines point outside the screen: `ShopBadge` and `ShowToast` are not
part of trama. The screen only names them; the app draws the badge and
shows the toast. [How it works](./concepts.md) follows that link from end
to end.

The screen is listed in a **module**, in `screens/lib/shop_module.dart`:

```dart
final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen()];
}
```

A new screen goes in `screens`. The export fails with `unlisted-screen`
when a screen class is in no module, so a screen is never forgotten.

## 6. What you have {#what-you-have}

```text
shop/
  contracts/      what the screens may use from the app: ShopBadge, ShowToast
  screens/        the screens: home.dart and its module
  app/            the Flutter app
    lib/trama/    where the app draws ShopBadge and runs ShowToast
    assets/trama/ the exported screens, as JSON
```

Three packages, one job each. The next page explains them.

## Other ways to run {#other-ways-to-run}

You do not need these now; come back when you do.

**Without `trama dev`.** `flutter run` in `app/` shows the screens of the
last export. To export by hand:

```bash
cd screens
trama export --out ../app/assets/trama
```

**With the hot reload of your IDE, and no server.** Link the screens to
the app once, then run the app from the entry the link wrote:

```bash
cd app
trama link ../screens
flutter run -t lib/main_dev.dart
```

Each save then shows up after a hot reload. See
[Live edits](./app/live-edits.md).

**Before a commit.** Check that the export is up to date and run the
tests:

```bash
cd screens
trama check --out ../app/assets/trama
dart test
```

**A release build** needs `--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
```

Screens send icons as code points, so Flutter cannot trim the icon font.
See [Building the app](./reference/flutter-app.md#building-the-app).

**Inside a project,** the global `trama` runs the `trama_cli` version of
the project's `pubspec.lock`, so the commands always match the packages
of the project. Every command and option is in the
[CLI reference](./tools/cli.md).

## Next {#next-steps}

[How it works](./concepts.md): what the three packages are, and how the
screen you just edited became widgets on the device.
