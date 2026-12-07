---
title: Build an app from zero
description: A step by step tutorial that builds a small task app with trama, from trama create to publishing the screens.
---

# Build an app from zero

In eight short steps you build **tasks**, a small Flutter app whose
screens are written with trama: a home screen with a summary from the
server, a form that the server can refuse, a list loaded page by page, a
sheet and a dialog, a Flutter page that holds a trama screen, tests, and
the publishing of the screens.

Each step has a goal, the code, what you see in the app, and a link to the
guide that goes further. Every snippet comes from a project built with
these steps, which passes `flutter analyze --fatal-warnings` with the
strict lint preset, its tests and `trama check`.

## What you need {#what-you-need}

- Flutter 3.50 or newer, with a device or a simulator.
- The trama CLI: `dart pub global activate trama_cli` (see
  [Getting started](../getting-started.md#1-install-the-cli)).
- About an hour.

## The steps {#the-steps}

| Step | You learn |
|---|---|
| [1. Create the project](./create-the-project.md) | `trama create`, the two layouts, where each file goes |
| [2. The first screen](./first-screen.md) | layout, text, state and an action |
| [3. Services and requests](./services.md) | a service of the app, a request, loading and errors |
| [4. A form](./forms.md) | validators on the device and errors from the server |
| [5. A list in pages](./lists.md) | a feed, the next page near the end, pull to refresh |
| [6. Navigation, dialogs and sheets](./navigation.md) | results that come back, a dialog, a sheet, a trama screen inside a Flutter page |
| [7. Fast edits and tests](./dev-and-tests.md) | `trama dev`, a screen test without Flutter, a widget test |
| [8. Publish the screens](./publish.md) | `trama export`, the CDN, the cache, compatibility and `trama check` |

## The app you build {#the-app-you-build}

```mermaid
flowchart LR
  page["HomePage<br/>(Flutter)"] --> home["tasks/home"]
  home -->|push| form["tasks/new_task"]
  home -->|push| list["tasks/list"]
  list -->|sheet| sheet["tasks/task_sheet"]
  sheet -->|dialog| confirm["Delete the task?"]
```

The screens call one service, `tasks.api`. Until you have a server, the
app answers it with a fake backend in memory, so every step runs on a
device without any network.
