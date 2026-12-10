<!-- Generated from https://trama.arvidev.com/docs/teams/sdui/; edit the site. -->

# Splitting the screens

Each team writes its screens in a micro_sdui; the base_sdui aggregates them and exports everything.

## 1. A micro_sdui

A pure Dart package, like the screens of section 2, with its own namespace (`bar`). It lists its modules in a `TramaScreens`:

`bar_screens/lib/bar_screens.dart`:

```dart
import 'package:foo_contracts/foo_contracts.dart';
import 'package:trama/widgets.dart';

import 'bar_home_screen.dart';

final class BarModule extends TramaModule {
  @override
  String get namespace => 'bar';

  @override
  TramaCatalog get catalog => fooCatalog;

  @override
  List<Screen> get screens => [BarHomeScreen()];
}

/// Every module of the bar team: the base_sdui aggregates them.
final class BarScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [BarModule()];
}
```

## 2. The base_sdui aggregates it

`screens/lib/foo_screens.dart`:

```dart
import 'package:bar_screens/bar_screens.dart';
import 'package:foo_contracts/foo_contracts.dart';
import 'package:trama/widgets.dart';

import 'foo_screen.dart';

final class FooModule extends TramaModule {
  @override
  String get namespace => 'foo';

  @override
  TramaCatalog get catalog => fooCatalog;

  @override
  List<Screen> get screens => [FooScreen()];
}

/// Every module the export publishes: this package's and those of the
/// micro_sdui it aggregates.
final class FooScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [FooModule(), ...BarScreens().modules];
}
```

With a `TramaScreens`, the export takes the modules it lists, those of the base_sdui and those of every micro_sdui, and writes one folder per namespace:

```text
assets/trama/
  foo/manifest.json
  bar/manifest.json
```

## 3. How the base_sdui depends on it

**Monorepo:**

Path dependencies: the base_sdui always sees the code on disk.

```bash
cd screens
dart pub add 'bar_screens:{"path":"../bar_screens"}'
cd ..
```

**Multirepo:**

Git dependencies: the contracts with a tag, the micro_sdui with a branch.

`screens/pubspec.yaml`:

```yaml
name: foo_screens
publish_to: none

environment:
  sdk: ^3.14.0

dependencies:
  # The contracts: a version, the same the app uses.
  foo_contracts:
    git:
      url: git@github.com:acme/foo_contracts.git
      ref: v1.0.0
  # A micro_sdui: no version, so every export takes its newest screens.
  bar_screens:
    git:
      url: git@github.com:acme/bar_screens.git
      ref: main
  trama: ^0.0.7

dev_dependencies:
  trama_cli: ^0.0.7
```

> **A branch is pinned by the lock file:** `pubspec.lock` keeps the commit of `main` it resolved. A new commit of the bar team reaches the export only after an upgrade, so run it before every export:

```bash
dart pub upgrade bar_screens
```

```text
~ bar_screens 0.0.0 from git ... at add61d (was 0.0.0 from git ... at 06f66c)
```

In a monolith, the "teams" are modules in one package: several `TramaModule`s in `lib/`, each with its own namespace.

## Next

[Splitting the app](https://trama.arvidev.com/docs/teams/app/)

Source: https://trama.arvidev.com/docs/teams/sdui/
