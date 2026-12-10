<!-- Generated from https://trama.arvidev.com/docs/how-it-works/; edit the site. -->

# How it works

A screen goes through four steps: you write it, the export turns it into files, the app loads the files and draws them. This page follows `FooScreen`, from the [Introduction](https://trama.arvidev.com/docs/), through each step.

## The two parts

| Part | What it is | Rule |
| --- | --- | --- |
| **base_sdui**: the screens | Dart code with the screens and the module that lists them. | Never imports Flutter: the export runs it on the Dart VM. It is the only part that exports. |
| **base_app**: the app | Your Flutter app. It loads the exported files and draws them. | Never imports base_sdui in production: it reads the files, not the Dart code. |

The files are the only link between the two parts. In the smallest project both parts are folders of one package; later they become packages, repositories and teams of their own ([First screen](https://trama.arvidev.com/docs/first-screen/projects/) shows both ways).

## 1. You write the screen

A screen is a class that extends `Screen`. Its `build()` returns objects that describe the screen: `Column`, `Text`, `FilledButton`. A module, a class that extends `TramaModule`, gives the screens a namespace (`foo`) and lists them.

`lib/foo_module.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_screen.dart';

final class FooModule extends TramaModule {
  @override
  String get namespace => 'foo';

  @override
  List<Screen> get screens => [FooScreen()];
}
```

## 2. The export turns it into files

[`trama export`](https://trama.arvidev.com/tools/cli/export/) runs the `build()` of each screen on the Dart VM, on your machine or in CI, never on the device. For each module it:

- checks that every component, action, function and service the screen uses is one the catalog of the module knows;
- writes the screen as a JSON file named by the hash of its content;
- writes a `manifest.json` that lists the screens of the namespace, the file of each one and what that file **requires** from an app;
- writes next to each screen a source map ( `.map.json` ): where each node and action was written, for the debugging tools.

```text
lib/
  foo_screen.dart        FooScreen
  foo_module.dart        FooModule

assets/trama/foo/        what trama export writes
  manifest.json
  files/home.453627cdf633.json
  files/home.453627cdf633.map.json
```

`manifest.json`:

```json
{
  "manifest": 1,
  "namespace": "foo",
  "package": "foo_app",
  "screens": [
    {
      "candidates": [
        {
          "bytes": 613,
          "file": "files/home.8f10e805a8f5.json",
          "hash": "8f10e805a8f5226a569c7c6dc22a04c5b2af5679591c0e387964d76b6dd3f0e3",
          "requires": {
            "actions": {},
            "components": {
              "column": 1,
              "filledButton": 1,
              "text": 1
            },
            "expr": 1,
            "functions": {},
            "sdui": 1,
            "services": {}
          }
        }
      ],
      "id": "foo/home",
      "source": "lib/screens/foo_screen.dart"
    }
  ]
}
```

## 3. The app loads the screen

The app asks for a screen by its id: `TramaScreen('foo/home')`. trama then:

1. reads `foo/manifest.json` from the source of the app (the assets, or a server);
2. picks the newest candidate of the screen whose `requires` the app can meet;
3. reads that file and checks its SHA-256 against the hash in the manifest;
4. when any of this fails, does the same over the copy bundled with the app.

## 4. The app draws it

Each node of the JSON has a `type` (`column`, `text`, `filledButton`). The app draws it with the Flutter builder registered for that type. The state of the screen lives in the app, and a tap runs the actions of the JSON: here, `set` on `count`, which redraws the text.

## What lives where

| In base_sdui | In base_app |
| --- | --- |
| The layout of each screen, its state and the actions it runs | The widget that draws each component |
| The id and the namespace of each screen | The code of the actions and services the screens call by name |
| The export | Where the files come from, the cache and the navigation |

## Words used in this documentation

|   |   |
| --- | --- |
| **screen id** | `namespace/name`, such as `foo/home`. |
| **namespace** | The group of screens of one module, exported to one folder with one manifest. |
| **module** | The class that extends `TramaModule`: the namespace, the screens and the catalog. |
| **catalog** | What the screens of a module may use. The built-in components are in it from the start. |
| **candidate** | One exported version of a screen in the manifest, with what it requires. |
| **registry** | What the app can draw and run: each component, action and service paired with its Flutter code. |
| **source** | Where the app reads the files from: the assets, or a server. |

## Next

[Packages](https://trama.arvidev.com/docs/packages/): which package goes in each part, and when.

Source: https://trama.arvidev.com/docs/how-it-works/
