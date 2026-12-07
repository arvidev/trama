---
title: Getting started
description: Install the trama CLI, create a project with trama create, run it with trama dev and understand the first screen.
---

# Getting started

In five minutes you will have a Flutter app whose home screen is written
with trama, running on a device, and changing while you save.

## Requirements {#requirements}

- Flutter 3.50 or newer (Dart 3.14 or newer).
- `~/.pub-cache/bin` on your `PATH`, for the globally activated `trama`
  command (`dart pub global activate` prints a warning when it is not).

## 1. Install the CLI {#1-install-the-cli}

```bash
dart pub global activate trama_cli
trama --help
```

Inside a project, the global `trama` runs the `trama_cli` version of the
project's `pubspec.lock` when it differs from its own, so the commands
always match the trama packages of the project. Without the global
activation, every command also runs as `dart run trama_cli:trama <command>`
from a package that has `trama_cli` in its `dev_dependencies`.

## 2. Create a project {#2-create-a-project}

```bash
trama create shop
```

It asks two questions, which options answer instead:

| Question | Option | Values |
|---|---|---|
| The layout | `--layout` | `three`: three packages (app, contracts, screens) in a pub workspace. `single`: one Flutter package |
| The CI file | `--ci` | `github` (`.github/workflows/trama.yml`), `gitlab` (`.gitlab-ci.yml`) or `none` |

Without an interactive terminal (a CI, a script), both options are
required. `--org` and `--platforms` go to `flutter create`, and
`--sample shop` adds a mini store: a list over a fake API, a product
screen, a form with an exit guard and trama fragments inside a Flutter
page.

```bash
trama create shop --layout three --ci github --sample shop
```

`trama create` runs `flutter create --empty`, writes the trama files over
it, formats them, runs `flutter pub get` and exports the screens into the
assets of the app, so the first `flutter run` opens them even offline.

The name of the project is a Dart package name (lowercase letters, digits
and `_`). It is also the namespace of the screens (`shop/home`), and in
lowerCamelCase the namespace of the components, actions and services of
the contracts (`myShop.badge` for `my_shop`).

### Three packages (`--layout three`) {#three-packages---layout-three}

```text
shop/
  pubspec.yaml                  workspace: app, contracts, screens
  analysis_options.yaml         trama_lint strict; each package includes it
  README.md
  .github/workflows/trama.yml   or .gitlab-ci.yml, or nothing
  contracts/
    lib/contracts.dart          shop.badge, shop.toast, shop.api and shopCatalog
    lib/widgets.dart            ShopBadge(...) and toast(...) for the DSL
  screens/
    lib/catalog.dart            the catalog the export checks against
    lib/screens/home.dart       the first screen
    test/home_test.dart         the screen in a TramaSession, without Flutter
  app/
    lib/main.dart
    lib/trama/host.dart         buildTrama(), the composition root
    lib/trama/badge.dart        the builder of shop.badge
    lib/trama/toast.dart        the action shop.toast, done by the app
    assets/trama/shop/          the first export
```

### One package (`--layout single`) {#one-package---layout-single}

```text
shop/
  pubspec.yaml                  the Flutter app
  analysis_options.yaml
  lib/main.dart
  lib/trama/host.dart           buildTrama()
  lib/trama/badge.dart
  lib/trama/toast.dart
  lib/trama/contracts/contracts.dart
  lib/trama/contracts/widgets.dart
  lib/trama/catalog.dart        the catalog the export checks against
  lib/trama/screens/home.dart   the first screen
  test/home_test.dart
  assets/trama/shop/            the first export
```

`trama export` reads `lib/trama/screens/` when the package has no
`lib/screens/`. The contracts and the screens live inside the app but
still never import Flutter: the export runs them on the Dart VM.

Pick three packages when the screens may one day be published by a
separate pipeline (or another team), and one package to start small. Both
layouts pass `flutter analyze --fatal-warnings` with the strict preset of
`trama_lint`, `trama check` and their test.

## 3. Run it with `trama dev` {#3-run-it-with-trama-dev}

At the root of the project (or inside `app/` or `screens/`):

```bash
cd shop
trama dev
```

`trama dev`:

1. exports every screens package into `assets/trama` of the app, and again
   on every save (with a resident compiler, so a save takes well under a
   second);
2. serves `assets/trama` on `http://localhost:7357`, with the same paths as
   in production, and tells the app what changed;
3. runs `flutter run --dart-define=TRAMA_DEV_URL=http://<host>:<port>` in
   the app, sharing the terminal: `r`, `R` and `q` go to Flutter.

Arguments after `--` go to `flutter run`, and `--port` changes the port:

```bash
trama dev -- -d chrome
trama dev --port 8080
```

The app reads the server through `TramaDev.sourceOr` in
`lib/trama/host.dart`, only in debug builds. How it reaches the computer
from an emulator or a phone is in the [CLI reference](./reference/cli.md#trama-dev).

## 4. Edit and save {#4-edit-and-save}

Open `screens/lib/screens/home.dart` (or `lib/trama/screens/home.dart`),
change a text and save. The app shows the change in about a second and
keeps what you typed in the field: open screens load again and keep their
state when the new version is compatible.

A screen with a problem is not served. The terminal lists the problem, and
the app keeps the last good version under a thin yellow warning until the
next save fixes it.

## 5. The first screen, explained {#5-the-first-screen-explained}

```dart
import 'package:shop_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// What the field holds; the text and the button read it.
final name = state('name', '');

/// The steps listed below, each with the `id` that keys it.
final steps = state('steps', [
  {'id': 'run', 'text': 'Run trama dev at the root of the project'},
  {'id': 'edit', 'text': 'Edit screens/lib/screens/home.dart'},
  {'id': 'save', 'text': 'Save it: the app shows the change'},
]);

final screen = Screen(
  id: 'shop/home',
  build: () => SingleChildScrollView(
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
          when(name.isEmpty, 'Hello!', 'Hello, $name!'),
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
          onPressed: toast('Hello, $name!'),
          child: const Text('Say hello'),
        ),
      ],
    ),
  ),
);
```

- **`import 'package:trama/widgets.dart'`** is the DSL. Its classes have
  the names and parameters of Flutter, but they build a document, not
  widgets. The file never imports Flutter.
- **`state('name', '')`** declares a key of the screen state with its
  initial value. `name` is a typed reference (`StateRef<String>`): reading
  it in a widget creates an expression that the app evaluates on the
  device.
- **`Screen(id: 'shop/home', build: ...)`** is the screen. The id is
  `<namespace>/<path of the file>`; the top-level `final screen` is what
  `trama export` looks for in each file of `lib/screens/`.
- **`TextField(bind: name)`** reads and writes the state: typing changes
  `name`, and every node that reads `name` rebuilds.
- **`when(name.isEmpty, 'Hello!', 'Hello, $name!')`** is an expression.
  `$name` inside a Dart string interpolates the expression, so the text
  follows the field. `==` on an expression is not allowed; use `.eq()`.
- **`Visibility(visible: name.isNotEmpty, ...)`** shows a node only while
  the condition is true.
- **`ShopBadge`** is a component of your app: its spec is in the
  contracts, its builder in `app/lib/trama/badge.dart`.
- **`ForEach(steps, ..., key: ...)`** repeats a node for each item of a
  list in the state; the key keeps each row's identity when the list
  changes.
- **`onPressed: toast(...)`** runs an action of your app, `shop.toast`,
  declared in the contracts and done by `app/lib/trama/toast.dart`.

The exported JSON is in `app/assets/trama/shop/files/home.<hash>.json`;
the [protocol guide](./guides/protocol.md) explains every key.

## 6. Without `trama dev` {#6-without-trama-dev}

`flutter run` alone shows the screens of the last export. Export them into
the app and run it again:

```bash
cd screens
trama export --out ../app/assets/trama
```

In the single-package layout, run `trama export --out assets/trama` at the
root. Before a commit, check that the export is up to date and run the
tests:

```bash
trama check --out ../app/assets/trama
dart test
```

The generated CI file runs `dart analyze --fatal-warnings`,
`flutter analyze --fatal-warnings`, `trama check`, the tests and, once the
app has files in `capabilities/`, `trama export --check --capabilities ...
--require-compatible`.

## 7. Publish the screens {#7-publish-the-screens}

The app opens the screens of `assets/trama`. To change them without a new
app version, upload that folder to a CDN, and in `buildTrama()` pass a
`TramaSource` that reads it to `TramaDev.sourceOr` in place of the
`AssetSource`; the assets stay as `bundled`, the copy that opens offline.
See [Integrate into an existing app](./integrate.md#where-screens-come-from)
for a source over HTTP and the cache, and
[Compatibility and versions](./guides/compatibility.md) for keeping older
app versions working.

## Next steps {#next-steps}

- Build a whole app, from a form to publishing:
  [Build an app from zero](./tutorials/index.md).
- Add a screen, a component, an action or a service:
  [By hand, step by step](./by-hand/index.md).
- Learn the DSL: [Writing screens](./guides/dsl.md),
  [Actions](./guides/actions.md),
  [Navigation and dialogs](./guides/navigation.md).
- Turn on the lint rules in your editor: [Lint](./reference/lint.md).
