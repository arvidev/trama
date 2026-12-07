---
title: Introduction
description: What Server-Driven UI is, what trama is and when to use it.
---

# Introduction

trama is a lightweight **Server-Driven UI** SDK for Flutter. A screen of
your app becomes **data**: a JSON document with its components, state,
actions and navigation. You write it in Dart, with the Flutter widget names
you already know; an export step turns it into versioned JSON on your CDN;
the app downloads it, checks that it can open it and renders it with **its
own widgets**. Shipping a new version of a screen is a deploy of files, not
a store release.

```dart
import 'package:trama/widgets.dart';

final count = state('count', 0);

final screen = Screen(
  id: 'demo/counter',
  build: () => Column(children: [
    Text('$count taps'),
    FilledButton(onPressed: Do.set(count, count + 1), child: const Text('+')),
  ]),
);
```

## What Server-Driven UI is {#what-server-driven-ui-is}

In a regular Flutter app, every screen is compiled into the binary. To
change a text, reorder a section or try a new flow, you build a new
version, send it to the stores and wait for people to update.

With Server-Driven UI (SDUI), part of the interface is described by data
the app fetches at run time. The app ships a vocabulary (the components it
knows how to draw, the actions it knows how to run) and the server sends
documents written in that vocabulary. The app stays native: it draws real
widgets, keeps its navigation, its HTTP client and its secrets; only the
description of the screen travels.

## What trama is {#what-trama-is}

trama is that idea with Flutter names and Dart tooling end to end:

- **Screens are written in Dart.** `package:trama/widgets.dart` has classes
  named after Flutter (`Column`, `Text`, `FilledButton`, `ListView`...) with
  the same parameters. State, params and expressions are typed Dart values,
  and events take actions written like code (`Do.set`, `Do.get`, `Do.push`).
  The analyzer, your IDE and the `trama_lint` rules work on them.
- **Screens are exported to JSON.** `trama export` runs the screens on the
  Dart VM, checks every one of them against the contracts of the app and
  writes a `manifest.json` plus one immutable file per screen, named by its
  hash.
- **The app renders them.** `trama_flutter` loads a screen (memory, CDN,
  cache, then the copy bundled in the app), picks the newest version the
  app can open and builds it with the builders the app registered. Each
  node rebuilds only when the state it reads changes.
- **Contracts keep both sides honest.** Every component, action, function
  and service has a spec (`ComponentSpec`, `ActionSpec`, `FunctionSpec`,
  `ServiceSpec`) shared by the screens and the app. Each exported screen
  lists what it requires, so an older app never opens a screen it cannot
  draw.

```mermaid
flowchart LR
  A["screens package<br/>(Dart DSL)"] -->|trama export| B["manifest.json<br/>files/*.json"]
  B -->|upload| C[CDN]
  C -->|download, check, cache| D["Flutter app<br/>(your widgets)"]
  E["contracts package<br/>(specs)"] --> A
  E --> D
```

## Writing trama compared to writing Flutter {#writing-trama-compared-to-writing-flutter}

A trama screen reads like a Flutter `build` method, and most of what you
know carries over. The differences come from one fact: the screen runs on
the device as data, not as compiled Dart.

| | Flutter | trama |
|---|---|---|
| Widgets | any widget, any constructor | the components of the catalog plus the ones your app registers, with the names and parameters of Flutter |
| State | `StatefulWidget`, `setState`, your state library | `state('name', initial)`, written with `Do.set` or bound to an input with `bind:` |
| Logic | any Dart code | expressions: a small, side-effect-free language (`count + 1`, `items.where(...)`, `when(a, b, c)`), plus functions and actions the app provides |
| Events | callbacks | an `Action`: `Do.set`, `Do.get`, `Do.push`, chained with `then`, `onError`, `whenComplete` |
| HTTP | any client | `Do.get(api, '/path')` on a service the app registers; the screen never sees a host or a token |
| Navigation | `Navigator.push`, routes | the same names (`Do.push`, `Do.pop`, `Do.pushNamed`), to trama screens or to routes of the app |
| Release | build, store review, update | `trama export`, upload the files |

Anything the expression language cannot do (formatting money, reading a
sensor, a heavy custom widget) stays in Flutter and is exposed to the
screens through a contract: a component, an action, a function or a
service.

## When to use it {#when-to-use-it}

Use trama when part of your app must change **without a store release**:
onboarding, home sections, campaigns, forms, order and account pages,
checkout steps, help flows. The server (or a CDN) decides what each user
sees, while the app keeps the components, navigation, HTTP client and every
secret.

Most apps mix both worlds. trama screens open Flutter pages and Flutter
pages open trama screens, with results coming back both ways; a Flutter
page can hold trama fragments and a trama screen can hold Flutter widgets.
See [Integrate into an existing app](./integrate.md).

It is not meant for games, heavy custom canvas animations or logic that
needs the full Dart language: expressions are a small language, and
anything bigger belongs in a component or an action of the app.

## Design principles {#design-principles}

- **Release without a release.** Change texts, layouts, flows and offers
  on the server; every installed app picks them up on the next load.
- **Your design system, not a generic one.** Screens name components
  (`shop.card`, `filledButton`); the app decides which widgets they become.
- **Safe by contract.** The export checks screens against the contracts,
  and each exported screen lists what it requires; an older app opens an
  older compatible version or the copy bundled with it.
- **Native where it matters.** HTTP goes through services the app
  registers; navigation goes through the `Navigator` of the app.
- **Small and explicit.** No code generation at run time, no `eval`, no
  global state. Middlewares and ports at every step (loading, decoding,
  actions, state, HTTP, navigation) let the app plug in what it needs.

## Where to go next {#where-to-go-next}

| I want to | Read |
|---|---|
| know which package does what | [Packages](./packages.md) |
| run a first project in five minutes | [Getting started](./getting-started.md) |
| build a whole app, step by step | [Build an app from zero](./tutorials/index.md) |
| add trama to an app I already have | [Integrate into an existing app](./integrate.md) |
| add a screen, component, action or service by hand | [By hand, step by step](./by-hand/index.md) |
| learn the DSL | [Writing screens](./guides/dsl.md) and [Actions](./guides/actions.md) |
| know every command and lint rule | [CLI](./reference/cli.md) and [Lint](./reference/lint.md) |
