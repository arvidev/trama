---
title: Live edits
description: See every saved screen in the running app. trama link links the base_sdui to the base_app in debug, out of git, and the hot reload of Flutter does the rest; trama dev serves the exports from a local server instead.
---

# Live edits

While you write a screen, the running app can show every save. There are
two ways; both only exist in debug builds, through
`TramaDev.sourceOr`, which the base_app already passes its source to:

```dart
remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
```

| | `trama link` | `trama dev` |
|---|---|---|
| What runs | `flutter run` (your IDE) | a server, the exports and `flutter run` |
| A save shows up | after the hot reload of the IDE (`r` in a terminal) | after the export, in about a second |
| Needs | the base_sdui on disk, next to the app | the screens package of the project |
| Breakpoints on the DSL ([VS Code](../tools/vscode.md)) | no (no source maps) | yes |

## `trama link` {#trama-link}

The base_app never imports the base_sdui ([Architecture](../architecture.md#rules)).
`trama link` adds it for debug only, in two files out of git:

```bash
cd app
trama link ../base_sdui
flutter run -t lib/main_dev.dart
```

- **`lib/main_dev.dart`** links the `TramaScreens` of the base_sdui and
  then runs the `main` of `lib/main.dart`:

  ```dart
  // Written by `trama link`; out of git. `trama unlink` removes it.
  // ignore_for_file: trama_lint/app_imports_sdui, depend_on_referenced_packages
  import 'package:base_sdui/acme_screens.dart';
  import 'package:trama/trama.dart' show basicCatalog;
  import 'package:trama_flutter/trama_flutter.dart';

  import 'main.dart' as app;

  Future<void> main() async {
    TramaDev.link(AcmeScreens.new, base: basicCatalog);
    await Future<void>.sync(app.main);
  }
  ```

- **`pubspec_overrides.yaml`**, only when the app cannot import the
  base_sdui yet (it is not a member of the same pub workspace): a
  `dependency_overrides` entry with its `path`. `trama link` refuses when
  that file is already in git, so the link is never committed.

Both go to the `.gitignore`. In your IDE, add a launch configuration with
`lib/main_dev.dart` as the program, and the hot reload on save does the
rest. `trama unlink` removes both.

With the link, `TramaDev.sourceOr` exports the screens in memory, as
`trama export` would without writing files, and every hot reload exports
them again:

- the open screens that changed load again and keep their state when it
  still fits (the same rules as `trama dev`);
- a module that fails keeps its last good version under a thin warning,
  and its errors go to the console;
- the micro_sdui come along: the base_sdui depends on them by path, so a
  save in a micro_sdui shows up too. For a micro_sdui in another
  repository, clone it and add its `path` to the `pubspec_overrides.yaml`
  of the app ([Multirepo](../add-to-your-app/multirepo.md#local-development)).

Release builds start from `lib/main.dart`, which never imports the
base_sdui, and `TramaDev.link` does nothing outside debug. The lint rule
[`app_imports_sdui`](../tools/lint.md#app_imports_sdui) reports any other
file of the app that imports it.

What a hot reload does not run again stays as it was: a top-level
`final` the screens read (use a hot restart, `R`). A one-package app (the
screens in the `lib/` of the app) links itself: `trama link` with no
folder.

## `trama dev` {#trama-dev}

`trama dev` exports the screens packages on each save, serves the result
on `localhost` and runs `flutter run` with `TRAMA_DEV_URL`, so the app
reads the screens from the computer. It needs no link and keeps the
source maps the [VS Code extension](../tools/vscode.md) uses for
breakpoints. See [`trama dev`](../tools/cli.md#trama-dev).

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
[CLI reference](../tools/cli.md#trama-dev).
