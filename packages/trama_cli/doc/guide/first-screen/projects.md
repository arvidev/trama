<!-- Generated from https://trama.arvidev.com/docs/first-screen/projects/; edit the site. -->

# Create the projects

A trama project has two parts: the screens (base_sdui) and the app (base_app). There are two ways to start. Pick one: the choice holds on every page of this section.

**Quick:**

The screens live in a folder of the app, `lib/screens/`. There is one package, so it is the fastest way to see a screen running.

1. Create the app, or open the one you already have:
   ```bash
   flutter create --empty foo_app
   cd foo_app
   ```

2. Add the packages. `trama_cli` is a dev dependency: it runs on your machine, never in the app.
   ```bash
   flutter pub add trama trama_flutter trama_components
   flutter pub add --dev trama_cli
   ```

3. Create the folder of the screens:
   ```bash
   mkdir lib/screens
   ```

```text
foo_app/
  lib/
    main.dart
    screens/          base_sdui: the screens
  pubspec.yaml
```

> **Two rules, even in one package:** The files of `lib/screens/` never import Flutter, and the rest of the app never imports `lib/screens/`. The app reads the exported files, not the Dart code of the screens.

**Good practices:**

The screens live in a package of their own, next to the app, in the same repository. The app does not depend on that package, so it cannot import a screen by mistake, and the screens can later move to a repository and a team of their own without changes.

1. Create a folder for the project and the app inside it:
   ```bash
   mkdir foo && cd foo
   flutter create --empty app
   ```

2. Add the packages of the app:
   ```bash
   cd app
   flutter pub add trama_flutter trama_components
   cd ..
   ```

3. Create the package of the screens. It is a pure Dart package: its `pubspec.yaml` has no Flutter.
   `screens/pubspec.yaml`:

   ```yaml
   name: foo_screens
   publish_to: none

   environment:
     sdk: ^3.14.0
   ```

4. Add its packages. `trama_cli` is a dev dependency: it runs on your machine, never in the app.
   ```bash
   cd screens
   dart pub add trama
   dart pub add --dev trama_cli
   cd ..
   ```

```text
foo/
  app/                base_app: the Flutter app
    lib/main.dart
    pubspec.yaml
  screens/            base_sdui: the screens
    lib/
    pubspec.yaml
```

The packages are explained in [Packages](https://trama.arvidev.com/docs/packages/).

## Next

[Write the screen and the module](https://trama.arvidev.com/docs/first-screen/screen/)

Source: https://trama.arvidev.com/docs/first-screen/projects/
