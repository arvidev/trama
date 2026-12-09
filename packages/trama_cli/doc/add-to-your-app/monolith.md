---
title: Monolithic app
description: Add trama to a single Flutter app package in one repository; where the contracts, screens and exported files live, and how screens can reach the app.
---

# Monolithic app

One repository, one Flutter package. The contracts, the screens and the
app side of trama live inside the `lib/` of the app, and one pipeline
builds, tests and ships everything.

**Pick it when** one team owns the app and the screens, you want to try
trama on a few screens first, or the app is small enough that more
packages would only add ceremony.

```mermaid
flowchart LR
  subgraph repo["The Flutter app"]
    direction TB
    contracts["lib/trama/contracts/<br/>the components and actions screens may use"]
    screens["lib/trama/screens/<br/>Screen and TramaModule classes"]
    host["lib/trama/host.dart<br/>registry, builders, handlers, sources"]
    assets["assets/trama/shop/<br/>the exported copy"]
  end
  screens -->|"trama export"| assets
  contracts --> screens
  contracts --> host
  assets -->|"bundled"| host
```

## The layout {#the-layout}

```text
shop/
  pubspec.yaml                     the app: trama, trama_flutter, trama_components
  analysis_options.yaml            include: package:trama_lint/strict.yaml
  lib/main.dart
  lib/trama/host.dart              buildTrama(): the composition root
  lib/trama/contracts/             what screens may use beyond the basic catalog
  lib/trama/screens/               the screens and their module (namespace shop)
  test/                            screen tests without Flutter
  assets/trama/shop/               manifest.json and files/, written by trama export
```

Start it with `trama create shop --layout single`, or add the same files
to the app you have by following
[Add trama to an existing app](../integrate.md). No
folder is special: `trama export` finds the modules anywhere in `lib/`.

:::note
Screens and contracts never import Flutter, `dart:ui` or `dart:io`, even
inside the app, because `trama export` runs them on the Dart VM. The lint
rule `screen_imports_flutter` reports it as you type.
:::

## The roles in one package {#the-roles}

The roles of the [Architecture](../architecture.md) are folders here:

| Role | Folder |
|---|---|
| contracts | `lib/trama/contracts/` |
| base_sdui | `lib/trama/screens/`, with its `TramaScreens` |
| base_app | `lib/main.dart` and `lib/trama/host.dart` |

The rules still hold inside the package: the screens and the contracts
never import Flutter, and the app code reads the screens as exported
files, never as code. To see the screens while you edit them,
`trama link` with no folder links the package to itself in debug
([Live edits](../app/live-edits.md)).

## Where the screens come from {#where-the-screens-come-from}

The export in `assets/trama/` ships with the app. To change screens
without a store release, publish the same export to a CDN or to
`trama_server` and keep the assets as the offline copy; the three setups
are in [Where screens come from](../delivery/where-screens-come-from.md#setups).

## Mixing with Flutter pages {#mixing-with-flutter-pages}

A monolith rarely moves every page to trama, and it does not need to:

- open a trama screen from a Flutter page or from your router, and a
  Flutter page from a screen ([Routes and routers](../app/routing.md));
- put a trama screen inside a Flutter page, or a Flutter widget inside a
  screen ([fragments and slots](../app/flutter-and-trama.md#trama-inside-flutter));
- share state between both sides ([shared state](../app/flutter-and-trama.md#shared-state)).

Start with one screen that changes often (a home, an offer, a form), keep
the rest in Flutter and move more when it pays off.

## The pipeline {#the-pipeline}

One CI job does it all, in this order:

1. `flutter analyze` and `flutter test` (the screen tests run on the Dart VM);
2. `trama check`: the exported copy in `assets/trama` is current and every
   screen fits the contracts;
3. with a remote source, `trama export` into a build folder and
   `scripts/trama_publish.sh publish` (written by
   `trama create --publish ...`);
4. the store build, with `--no-tree-shake-icons`.

A screen fix can ship with steps 1 to 3 only, without a store release.

## Limits and when to move {#limits}

- Screens and the app share one `pubspec.yaml`, one review flow and one
  release train.
- Anyone who edits screens can edit the app, and the other way round.
- Exporting needs the app's whole dependency graph resolved.

Move to a [monorepo](./monorepo.md) when another team or pipeline should
own the screens, or when you want a release of screens to build without
the app. The contracts and the screens move to their own packages as
they are; nothing in them depends on the app.
