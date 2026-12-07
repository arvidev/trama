---
title: 1. Create the project
description: Create the tasks app with trama create, pick a layout and run it.
---

# 1. Create the project

**Goal:** a Flutter app whose home screen is a trama screen, running on a
device.

## Create it {#create-it}

```bash
trama create tasks --layout three --ci github
```

```text
trama: creating tasks (three packages (app, contracts, screens), GitHub Actions)
trama: flutter create
trama: dart format
trama: flutter pub get
trama: exporting the screens

Created tasks. Run the app:
  cd tasks
  dart run trama_cli:trama dev
```

`tasks` is the name of the project. It is also the namespace of the
screens (`tasks/home`) and of the contracts (`tasks.api`, `tasks.toast`).
Without `--layout` and `--ci`, the command asks.

## Pick a layout {#pick-a-layout}

| | `--layout three` | `--layout single` |
|---|---|---|
| What it is | three packages in a pub workspace: `app/`, `contracts/`, `screens/` | one Flutter package |
| Contracts | `contracts/lib/contracts.dart`, `contracts/lib/widgets.dart` | `lib/trama/contracts/` |
| Screens | `screens/lib/screens/` | `lib/trama/screens/` |
| Screen tests | `screens/test/` | `test/` |
| Host and builders | `app/lib/trama/` | `lib/trama/` |
| Exported screens | `app/assets/trama/tasks/` | `assets/trama/tasks/` |
| Pick it when | the screens may one day ship from their own pipeline | you want to start small |

This tutorial uses three packages. With one package, the code is the same:
only the paths and the imports of the contracts change
(`package:tasks/trama/contracts/widgets.dart` in place of
`package:tasks_contracts/widgets.dart`).

The files that matter now:

```text
tasks/
  contracts/lib/contracts.dart   tasks.badge, tasks.toast, tasks.api and tasksCatalog
  contracts/lib/widgets.dart     TasksBadge(...) and toast(...) for the screens
  screens/lib/catalog.dart       the catalog the export checks the screens against
  screens/lib/screens/home.dart  the first screen
  screens/test/home_test.dart    its test
  app/lib/main.dart              the Flutter app
  app/lib/trama/host.dart        buildTrama(): what the screens may use
  app/assets/trama/tasks/        the exported screens, bundled in the app
```

## Run it {#run-it}

```bash
cd tasks
trama dev
```

`trama dev` exports the screens, serves them to the app and runs
`flutter run`. Pass a device after `--`: `trama dev -- -d macos`.
[Step 7](./dev-and-tests.md) says more about it.

## What you see {#what-you-see}

The app opens a page titled `tasks` with a field, a greeting, three steps
and a **Say hello** button. Type a name: the greeting follows it. Tap the
button: a snack bar says hello. That page is the screen
`screens/lib/screens/home.dart`, rendered with Material widgets.

## Go further {#go-further}

- Every option of the command: [CLI reference](../reference/cli.md#trama-create).
- The first screen line by line: [Getting started](../getting-started.md#5-the-first-screen-explained).
- Where each file goes when you add something by hand:
  [By hand, step by step](../by-hand/index.md#where-the-files-are).
