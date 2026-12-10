<!-- Generated from https://trama.arvidev.com/docs/delivery/versions/; edit the site. -->

# Versions of the app

Apps in the hands of users are of many versions, and an older one may lack a component a new screen uses. trama keeps each of them opening the newest version of each screen it can draw.

## How it works

- Each exported screen says what it **requires** : components, actions, functions and services, each with a version.
- Each app knows its **capabilities** : what its registry has.
- A screen in the manifest can have several **candidates** ; each app opens the newest one it can.

## 1. Write the capabilities of each release

[`trama capabilities`](https://trama.arvidev.com/tools/cli/capabilities/) calls a function of the app, **without arguments**, that returns its `TramaFlutter` or its registry, and writes what the registry has. A function for the registry alone, used by `buildTrama()` too, keeps it simple:

`app_registry.dart`:

```dart
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'contracts/foo_contracts.dart';
import 'foo_badge_builder.dart';
import 'show_foo_toast_handler.dart';

/// What the app can draw and run; buildTrama() uses it too.
TramaWidgets appRegistry() => TramaWidgets()
  ..use(materialComponents)
  ..node(FooBadge.fromJson, const FooBadgeBuilder())
  ..handler(ShowFooToast.fromJson, const ShowFooToastHandler());
```

Run it at each release and keep the files (by default it calls `lib/trama/host.dart:buildTrama`):

```bash
dart run trama_cli:trama capabilities --host lib/app_registry.dart:appRegistry --app-version app-2.0
```

```text
trama: wrote capabilities/app-2.0.json
```

## 2. Export keeping what older apps open

The screen `foo/news` was published as a plain text. Now it uses `FooBadge`, which app 1.0 does not have:

`foo_news_screen.dart`:

```dart
import 'package:trama/widgets.dart';

import '../contracts/foo_contracts.dart';

final class FooNewsScreen extends Screen {
  FooNewsScreen() : super('foo/news');

  late final unread = state('unread', 2);

  @override
  Widget build() => Column(
    children: [
      const Text('News, now with a badge'),
      FooBadge(count: unread, label: 'unread'),
    ],
  );
}
```

Exporting over the published manifest (`--previous`) with the capabilities of the versions still in use (`--keep-for`) keeps, for each version, the newest candidate it opens:

```bash
dart run trama_cli:trama export --out build/trama \
  --previous published/foo/manifest.json \
  --keep-for capabilities/app-1.0.json,capabilities/app-2.0.json \
  --require-compatible
```

```text
foo/news
    app-1.0: older #1, ed1b811f347c (newest needs component foo.badge v1)
    app-2.0: newest, a2b5f3e78238
```

App 1.0 keeps opening the text; app 2.0 opens the badge. Both candidates are in the manifest.

## 3. A gate in CI

`--require-compatible` stops the export, with exit code 3 and nothing written, when a version would lose a screen it opened:

```text
trama: 1 screen was lost by app versions that opened them; nothing was written:
  app-1.0: foo/news has no candidate it opens; missing component foo.badge v1
keep the older candidates with --previous and --keep-for, keep the screen in the package, or stop serving that version (remove its capabilities file)
```

## 4. When nothing is left

An app that opens no candidate of a screen, and has none in the assets, gets an error of kind `version`: show your update screen with `errorBuilder` ([A component of your own](https://trama.arvidev.com/docs/app/components/)). Inside one screen, `Fallback` keeps one candidate opening in apps without a component.

## Next

[A secure remote infrastructure](https://trama.arvidev.com/docs/delivery/secure-infra/)

Source: https://trama.arvidev.com/docs/delivery/versions/
