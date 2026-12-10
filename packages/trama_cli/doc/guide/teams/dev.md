<!-- Generated from https://trama.arvidev.com/docs/teams/dev/; edit the site. -->

# Develop app and screens together

While you write a screen, exporting by hand at every save is slow. In debug, the app can link the base_sdui and plan the screens from their Dart code at every hot reload, without the app depending on the screens in git.

## 1. The app reads the screens through TramaDev

`app/lib/main.dart`:

```dart
// In debug, the screens of trama link or trama dev; in release, the assets.
remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
```

Without `TramaDev.sourceOr`, the link has no effect: the app keeps showing what was exported. In a release build it is the source you passed.

## 2. Link the screens

With `trama_cli` as a dev dependency of the app (`flutter pub add --dev trama_cli`):

```bash
cd app
dart run trama_cli:trama link ../screens
flutter run -t lib/main_dev.dart
```

```text
trama: linked foo_screens (FooScreens) to app.
trama: run flutter run -t lib/main_dev.dart; each saved screen shows up after the hot reload. trama unlink undoes it.
```

[`trama link`](https://trama.arvidev.com/tools/cli/link/) writes two files, both added to `.gitignore`: `pubspec_overrides.yaml`, which lets the app import the base_sdui, and `lib/main_dev.dart`:

`app/pubspec_overrides.yaml`:

```yaml
dependency_overrides:
  # trama link: begin
  foo_screens:
    path: ../screens
  # trama link: end
```

`app/lib/main_dev.dart`:

```dart
// Written by `trama link`; out of git. `trama unlink` removes it.
//
// Links the base_sdui foo_screens to the app in debug: run
// `flutter run -t lib/main_dev.dart` (or the launch configuration of your
// IDE with this target), and every saved screen shows up after the hot
// reload. Release builds start from lib/main.dart, which never imports it.
// ignore_for_file: trama_lint/app_imports_sdui, depend_on_referenced_packages
import 'package:foo_screens/foo_screens.dart';
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama_flutter/trama_flutter.dart';

import 'main.dart' as app;

Future<void> main() async {
  TramaDev.link(FooScreens.new, base: basicCatalog);
  await Future<void>.sync(app.main);
}
```

`lib/main.dart` stays as it is: the release build never imports the screens. A saved screen shows up after the hot reload, without exporting.

## 3. Undo it

```bash
dart run trama_cli:trama unlink
```

[`trama unlink`](https://trama.arvidev.com/tools/cli/unlink/) removes `lib/main_dev.dart` and the override; the `pubspec.yaml` of the app never had the screens.

## Next

[CI: export, check and publish](https://trama.arvidev.com/docs/teams/ci/)

Source: https://trama.arvidev.com/docs/teams/dev/
