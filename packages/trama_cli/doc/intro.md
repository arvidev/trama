---
title: What trama is
description: What trama is, the problem it solves and how its pieces fit, from the screens package to the app that renders them.
---

# What trama is

trama is a Server-Driven UI SDK for Flutter. You write a screen in Dart,
with the names of Flutter widgets. `trama export` turns it into a JSON
file. Your app downloads that file and draws it with its own widgets.

To change the screen, you export it again and upload the file. The app
picks up the new version on the next load, with no store release.

## The problem {#the-problem}

In a Flutter app, every screen is compiled into the binary. To change a
text, reorder a section or try a new checkout step, you build a new
version, wait for the store review and wait for people to update. Some
users stay on old versions for months.

trama moves part of the interface out of the binary. The app ships what
it knows how to draw (its components) and do (its actions). The screens
travel as data and use only that vocabulary. The app stays a normal
Flutter app: it keeps its navigation, its HTTP client, its tokens and
its design system.

## The flow {#the-flow}

```text
 screens package (Dart)       trama export            files                      Flutter app
┌───────────────────────┐   ┌───────────────┐   ┌─────────────────────────┐   ┌───────────────────────┐
│ class HomeScreen      │   │ runs build()  │   │ shop/manifest.json      │   │ reads the manifest    │
│   extends Screen      │──►│ on the Dart VM│──►│ shop/files/             │──►│ picks a version it    │
│ class ShopModule      │   │ checks every  │   │   home.3f9a1c.json      │   │ can open              │
│   extends TramaModule │   │ screen        │   │   cart.b2e04d.json      │   │ draws it with its own │
└───────────────────────┘   └───────────────┘   └─────────────────────────┘   │ widgets               │
                                                  (assets, CDN or server)     └───────────────────────┘
```

1. **The screens package** holds Dart classes. Each screen extends
   `Screen` and returns its widgets from `build()`. A `TramaModule` lists
   the screens of one namespace.
2. **`trama export`** runs every `build()` on the Dart VM, checks each
   screen against what the app supports, and writes JSON.
3. **The files** are a `manifest.json` per namespace plus one file per
   screen, named by its hash. They go in the app assets, on a CDN or
   behind your own server.
4. **The app** reads the manifest, picks the newest version of the
   screen it can open and draws it. When the state changes, only the
   nodes that read it rebuild.

Here is a whole screen, and what the export writes for it:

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

final class DemoModule extends TramaModule {
  @override
  String get namespace => 'demo';

  @override
  List<Screen> get screens => [CounterScreen()];
}
```

```json
{"sdui": 1, "id": "demo/counter", "state": {"count": 0},
 "root": {"type": "column", "children": [
   {"type": "text", "data": {"$": "'${count} taps'"}},
   {"type": "filledButton",
    "on": {"pressed": [{"do": "set", "path": "count", "value": {"$": "count + 1"}}]},
    "children": [{"type": "text", "data": "+"}]}]}}
```

The Dart code never runs on the phone. The phone receives the JSON:
nodes, the state, expressions such as `count + 1` and the steps of each
event.

## How the pieces fit {#how-the-pieces-fit}

A project that uses trama has three parts. They can be three packages or
folders of one Flutter app.

| Part | Language | What it holds | Who uses it |
|---|---|---|---|
| **Contracts** | pure Dart | one class per component or action your app adds (`Rating`, `ShowToast`), the services and functions, and a `TramaCatalog` that lists them | the screens and the app |
| **Screens** | pure Dart | the `Screen` classes and their `TramaModule` | `trama export` |
| **App** | Flutter | one builder per component, one handler per action, the services, and the place where screens are shown | your users |

The contracts are the link. A screen writes `Rating(stars: stars)`. The
export checks that `Rating` is in the catalog. The app registers
`registry.node(Rating.fromJson, const RatingBuilder())`, so a node of
type `shop.rating` becomes the widget `RatingBuilder` returns. The
[Contracts](./reference/contracts.md) page shows the whole path.

The six packages of trama split the same way:

| Package | Side |
|---|---|
| `trama_core` | pure Dart core: protocol, expressions, validation, loading, the session that runs a screen |
| `trama` | the DSL (`Text`, `Column`, `FilledButton`...) and the export |
| `trama_flutter` | the renderer of the app |
| `trama_components` | the Flutter builders of the built-in components |
| `trama_cli` | the `trama` command |
| `trama_lint` | lint rules for the analyzer |

[Packages](./packages.md) says what each one does and when you depend on
it.

## What changes from plain Flutter {#what-changes-from-plain-flutter}

A trama screen reads like a `build` method. The differences come from one
fact: the screen runs on the device as data, not as compiled Dart.

| | Flutter | trama |
|---|---|---|
| Widgets | any widget | the built-in components plus the ones your app registers, with the names and parameters of Flutter |
| State | `StatefulWidget`, `setState`, a state library | `state('name', initial)`, written by actions or bound to an input with `bind:` |
| Logic | any Dart code | expressions (`count + 1`, `items.where(...)`, `when(c, a, b)`) plus functions and actions of the app |
| Events | callbacks | an `Action`: `count.set(...)`, `Do.get(...)`, `Do.push(...)`, chained with `then` and `onError` |
| HTTP | any client | `Do.get(api, '/path')` on a service the app registers; the screen never sees a host or a token |
| Release | build, review, update | `trama export`, upload the files |

What expressions cannot do (format money, read a sensor, draw a chart)
stays in Flutter and reaches the screens through a contract.

## When to use it {#when-to-use-it}

Use trama for the parts of an app that change often: onboarding, home
sections, campaigns, forms, account pages, checkout steps, help flows.
Most apps mix both: trama screens open Flutter pages, Flutter pages open
trama screens, and either one can hold parts of the other. See
[Integrating into an existing app](./integrate.md).

Do not use it for games, heavy custom animations or logic that needs the
whole Dart language. Expressions are a small language; anything bigger
belongs in a component or an action of the app.

## Examples {#examples}

The repository has three example projects:

| Example | Shows |
|---|---|
| [`examples/trama_only`](https://github.com/arvidev/trama/tree/main/examples/trama_only) | an app whose screens are all written with trama |
| [`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways) | one shared counter on four identical screens: Flutter only, trama only, Flutter with trama inside, and trama with Flutter inside |
| [`examples/micro_apps`](https://github.com/arvidev/trama/tree/main/examples/micro_apps) | a base app that hosts micro-apps, each one with its own modules |

## Where to go next {#where-to-go-next}

| I want to | Read |
|---|---|
| run a project in five minutes | [Getting started](./getting-started.md) |
| know which package to depend on | [Packages](./packages.md) |
| understand how a screen reaches a real widget | [Contracts](./reference/contracts.md) |
| add trama to an app I already have | [Integrating into an existing app](./integrate.md) |
| learn the DSL | [Screens and modules](./reference/screens-and-modules.md) |
| follow a short recipe | [Add a screen](./guides/add-a-screen.md) |
