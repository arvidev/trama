<!-- Generated from https://trama.arvidev.com/tools/cli/link/; edit the site. -->

# trama link

Links a base_sdui to the Flutter app of this folder, in debug and out of git.

## Synopsis

```text
trama link [<base_sdui folder>]
```

```bash
dart run trama_cli:trama link ../screens
flutter run -t lib/main_dev.dart
```

```text
trama: linked foo_screens (FooScreens) to app.
trama: run flutter run -t lib/main_dev.dart; each saved screen shows up after the hot reload. trama unlink undoes it.
```

## Description

Runs at the root of the app. It writes `lib/main_dev.dart`, which links the `TramaScreens` of the base_sdui with `TramaDev.link` and starts `lib/main.dart`, and, when the app cannot import the base_sdui yet, a `pubspec_overrides.yaml` with a path override. Both files go to `.gitignore`. The app must read its screens through `TramaDev.sourceOr(...)`.

## Used in

[Develop app and screens together](https://trama.arvidev.com/docs/teams/dev/)

Source: https://trama.arvidev.com/tools/cli/link/
