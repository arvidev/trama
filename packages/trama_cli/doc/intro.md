---
title: What trama is
description: What trama is, the problem it solves, one whole screen from Dart to JSON, when to use it and the order in which to read this documentation.
---

# What trama is

trama is a Server-Driven UI SDK for Flutter. You write a screen in Dart,
with the names of Flutter widgets. A command turns it into a JSON file.
Your app downloads that file and draws it with its own widgets.

To change the screen, you export it again and upload the file. Installed
apps show the new version the next time they open it, with no store
release.

## The problem {#the-problem}

In a Flutter app, every screen is compiled into the binary. To change a
text, reorder a section or try a new checkout step, you build a new
version, wait for the store review and wait for people to update. Some
users stay on old versions for months.

trama moves part of the interface out of the binary. The app ships what
it knows how to **draw** (its components) and **do** (its actions). The
screens travel as data and use only that vocabulary. The app stays a
normal Flutter app: it keeps its navigation, its HTTP client, its tokens
and its design system.

## The idea in one picture {#the-flow}

```mermaid
flowchart LR
  write["1 · You write<br/>a screen in Dart"] --> export["2 · trama export<br/>checks it, writes JSON"]
  export --> files["3 · The files<br/>assets, CDN or server"]
  files --> app["4 · Your app<br/>draws it with its widgets"]
```

1. **You write** a screen as a Dart class, in a package without Flutter.
2. **`trama export`** runs it on your computer (or in CI), checks that it
   uses only what your app supports, and writes JSON.
3. **The files** go where the app can read them: its assets, a CDN or
   your own server.
4. **Your app** reads the JSON and draws each part with a real Flutter
   widget.

## One screen, start to finish {#one-screen}

Here is a whole screen:

```dart
import 'package:trama/widgets.dart';

final class CounterScreen extends Screen {
  CounterScreen() : super('demo/counter');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

It reads like a `build` method, but `Column`, `Text` and `FilledButton`
here are not Flutter widgets: they are classes of trama with the same
names, and they build a document. This is what the export writes for it:

```json
{"sdui": 1, "id": "demo/counter", "state": {"count": 0},
 "root": {"type": "column", "children": [
   {"type": "text", "data": {"$": "'${count} taps'"}},
   {"type": "filledButton",
    "on": {"pressed": [{"do": "set", "path": "count", "value": {"$": "count + 1"}}]},
    "children": [{"type": "text", "data": "+"}]}]}}
```

The Dart code never runs on the phone. The phone receives the JSON: the
nodes, the state, expressions such as `count + 1` and the steps of each
event. The app draws `column` with its `Column`, `text` with its `Text`,
and runs `set` when the button is pressed.

## What changes from plain Flutter {#what-changes-from-plain-flutter}

Every difference comes from one fact: the screen reaches the device as
data, not as compiled Dart.

| | Flutter | trama |
|---|---|---|
| Widgets | any widget | the built-in components plus the ones your app registers, with the names and parameters of Flutter |
| State | `StatefulWidget`, `setState`, a state library | `state('name', initial)`, written by actions or bound to an input with `bind:` |
| Logic | any Dart code | expressions (`count + 1`, `items.where(...)`, `when(c, a, b)`) plus functions and actions of the app |
| Events | callbacks | an `Action`: `count.set(...)`, `Do.get(...)`, `Do.push(...)`, chained with `then` and `onError` |
| HTTP | any client | `Do.get(api, '/path')` on a service the app registers; the screen never sees a host or a token |
| Release | build, review, update | `trama export`, upload the files |

What expressions cannot do (format money, read a sensor, draw a chart)
stays in Flutter, and the screens reach it by name.

## When to use it {#when-to-use-it}

Use trama for the parts of an app that change often: onboarding, home
sections, campaigns, forms, account pages, checkout steps, help flows.

You do not move the whole app. Most apps mix both: trama screens open
Flutter pages, Flutter pages open trama screens, and either one can hold
parts of the other.

Do not use it for games, heavy custom animations or logic that needs the
whole Dart language. Expressions are a small language; anything bigger
belongs in a component or an action of the app.

## How to read this documentation {#the-path}

The sidebar is a path. Each section needs only the ones before it:

| Section | You learn | Start at |
|---|---|---|
| **1. Start here** | what trama is, a project running on your machine, and what each part of it does | [Getting started](./getting-started.md) |
| **2. Write screens** | the DSL: state, actions, navigation, requests, forms, your own components | [Screens and modules](./reference/screens-and-modules.md) |
| **3. Put it in your app** | add trama to an app you already have and open screens from your routes | [Add trama to an existing app](./integrate.md) |
| **4. Deliver the screens** | publish screens to a CDN or a server, with a cache and old app versions in mind | [Where screens come from](./delivery/where-screens-come-from.md) |
| **5. Grow with teams** | split screens and app between teams and repositories | [Architecture](./architecture.md) |

After that, **Recipes** are short how-tos, and **Tools** and
**Reference** are for looking things up.

In a hurry? Read [Getting started](./getting-started.md) and
[How it works](./concepts.md); with those two you can follow any other
page.

## Examples {#examples}

The repository has three example projects:

| Example | Shows |
|---|---|
| [`examples/trama_only`](https://github.com/arvidev/trama/tree/main/examples/trama_only) | an app whose screens are all written with trama |
| [`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways) | one shared counter on four identical screens: Flutter only, trama only, Flutter with trama inside, and trama with Flutter inside |
| [`examples/micro_sdui`](https://github.com/arvidev/trama/tree/main/examples/micro_sdui) | an app whose screens are written by two teams and published together |

## Next {#next}

[Getting started](./getting-started.md): create a project and see a
screen change while the app runs.
