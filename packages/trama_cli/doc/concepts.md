---
title: How it works
description: The three parts of a trama project (contracts, screens and app), the trip of a screen from a Dart class to widgets on the device, the two rules that keep them apart and the words the rest of the documentation uses.
---

# How it works

In [Getting started](./getting-started.md) you ran a project and changed
a screen while the app was open. This page explains what happened, with
that same project. **At the end** you know the three parts of a trama
project, what each one does and the words the other pages use.

## The three parts {#three-parts}

`trama create` wrote three packages. Each one has a name in this
documentation:

| Part | In your project | Language | What it holds |
|---|---|---|---|
| **contracts** | `contracts/` | pure Dart | what the screens may use from the app: one class per component (`ShopBadge`) and per action (`ShowToast`), the services, and the catalog that lists them |
| **base_sdui** (the screens) | `screens/` | pure Dart | the `Screen` classes and the `TramaModule` that lists them |
| **base_app** (the app) | `app/` | Flutter | the Flutter widget that draws each component, the code that runs each action, and the pages where screens are shown |

```mermaid
flowchart LR
  contracts["contracts<br/>ShopBadge, ShowToast"]
  screens["base_sdui · the screens<br/>HomeScreen, ShopModule"]
  files[("exported files<br/>JSON")]
  app["base_app · the app<br/>ShopBadgeBuilder, ShowToastHandler"]
  contracts --> screens
  contracts --> app
  screens -->|"trama export"| files
  files -->|"read while the app runs"| app
```

Look at the arrows. The screens and the app both import the contracts,
and **nothing else links them**: the app never imports the screens. It
reads the files the export wrote.

In a project of one package (`--layout single`) the three parts are
three folders of the app (`lib/trama/contracts/`, `lib/trama/screens/`
and the rest of `lib/`), and everything on this page still holds.

## From a Dart class to widgets {#from-dart-to-widgets}

Follow `HomeScreen` from the file you edited to the device.

### 1. You write the screen {#you-write}

`screens/lib/home.dart` is a Dart class. Its `build()` returns objects
that describe the screen: a `Column`, a `TextField` bound to the state
`name`, a `ShopBadge`, a button whose `onPressed` is `ShowToast(...)`.
None of it imports Flutter.

### 2. `trama export` turns it into files {#export}

The export runs every `build()` on the Dart VM, on your computer or in
CI, never on the device. For each screen it:

- checks that every component, action, function and service the screen
  uses is in the catalog of its module (`ShopBadge` is there; a component
  the catalog does not list fails with `unknown-component`);
- writes the screen as one JSON file, named with the hash of its content;
- writes a `manifest.json` that lists every screen of the namespace, the
  file of each one and what that file **requires** from an app.

```text
app/assets/trama/shop/
  manifest.json                 the screens of the namespace shop
  files/home.6eb339862e38.json  the screen shop/home
```

(Next to each screen there is a `.map.json`: the source map the tools
use to point from a node back to your Dart line.)

`trama dev` did this on every save.

### 3. The app loads the screen {#load}

The app asks for a screen by id: `TramaScreen('shop/home')`. trama then:

1. reads `shop/manifest.json` from the **source** the app was given (the
   assets, a CDN, a server);
2. finds `shop/home` and picks the newest version whose requirements
   this build of the app meets;
3. reads that file and checks its hash.

A screen that needs a component this app version does not have is never
opened: the app takes an older version of the screen, or the copy in its
assets.

### 4. The app draws it {#draw}

The app made a **registry** when it started: a list that pairs each name
a screen may use with Flutter code. This is `buildTrama()` in
`app/lib/trama/host.dart`:

```dart
TramaWidgets()
  ..use(materialComponents)                              // column, text, textField...
  ..node(ShopBadge.fromJson, const ShopBadgeBuilder())   // shop.badge
  ..handler(ShowToast.fromJson, const ShowToastHandler()) // shop.toast
```

For each node of the JSON, trama looks up its `type` in the registry and
calls the builder. `column` becomes a Flutter `Column`. `shop.badge`
becomes whatever `ShopBadgeBuilder` returns:

```dart
final class ShopBadgeBuilder extends TramaBuilder<ShopBadge> {
  const ShopBadgeBuilder();

  @override
  Widget build(BuildContext context, ShopBadge node, TramaBuildScope s) =>
      Chip(label: Text(s.text(node.label) ?? ''));
}
```

So the screens use **your** widgets. A design system becomes a set of
builders.

### 5. The user does something {#events}

Typing in the field writes the state `name`. trama knows which nodes
read `name` and rebuilds only those.

Pressing the button runs the steps of its event. Steps of trama
(`set`, `push`, `fetch`...) run inside trama. `shop.toast` is yours: the
registry hands it to `ShowToastHandler`, plain Flutter code that shows a
`SnackBar`.

## The contracts are the link {#contracts}

One class of the contracts is used on both sides:

| | In the screens | In the app |
|---|---|---|
| A component, `ShopBadge` | written as a widget: `ShopBadge(label: 'New here')` | drawn by `ShopBadgeBuilder` |
| An action, `ShowToast` | written as a step: `onPressed: ShowToast(message: ...)` | run by `ShowToastHandler` |
| A service, `shopApi` | named in a request: `Do.get(shopApi, '/products')` | answered by the HTTP client the app registers |

Because both sides compile against the same class, they cannot disagree
about a name or a parameter. To give the screens something new, you add
it in this order: the class in the contracts, the builder or handler in
the app, then the screens use it. [Contracts](./reference/contracts.md)
shows a complete one.

## Two rules {#two-rules}

1. **Screens and contracts never import Flutter**, `dart:ui` or
   `dart:io`. The export runs them on the Dart VM, where Flutter does not
   exist.
2. **The app never imports the screens.** It reads them as files. That
   is what lets a screen change without a new build of the app.

The lint of trama reports both while you type
([`screen_imports_flutter`](./tools/lint.md#screen_imports_flutter) and
[`app_imports_sdui`](./tools/lint.md#app_imports_sdui)).

## Words you will meet {#vocabulary}

| Word | Meaning |
|---|---|
| **screen** | a class that extends `Screen`; on the device, one JSON document |
| **screen id** | `<namespace>/<name>`, as `shop/home`. The app and other screens open a screen by its id |
| **namespace** | the first part of the id. Each namespace has its own manifest, so it is published on its own |
| **module** | a `TramaModule`: the screens of one namespace and the catalog they are checked against |
| **contract** | a class both sides share: a component (`TramaWidget`), an action (`TramaAction`), a service or a function |
| **catalog** | a `TramaCatalog`: the list of contracts the screens of a module may use |
| **registry** | `TramaWidgets`, in the app: each contract paired with the Flutter code that draws or runs it |
| **capabilities** | what one build of the app can open, derived from its registry |
| **export** | `trama export`: runs the screens, checks them, writes the manifest and the files |
| **manifest** | `manifest.json`: the screens of a namespace, their files and what each file requires |
| **source** | where the app reads the files from: `AssetSource` (the assets), an HTTP source, your own |
| **state**, **params**, **env** | the three kinds of data a screen reads: its own state, what its opener passed, and what the app gives every screen |

## The packages of trama {#packages}

Each part depends on a different package:

| Package | Who depends on it | What it is |
|---|---|---|
| `trama` | contracts and screens | the DSL (`Screen`, `Text`, `Column`, `Do`...) and the export |
| `trama_flutter` | the app | the renderer: `TramaFlutter`, `TramaScope`, `TramaScreen` |
| `trama_components` | the app | the Flutter builders of the built-in components |
| `trama_cli` | dev dependency | the `trama` command |
| `trama_lint` | dev dependency | the lint rules |
| `trama_core` | rarely, directly | the pure Dart core the others are built on |

[Packages](./packages.md) has the details.

## Next {#next}

Pick what you need now:

- **Write more screens**: [Screens and modules](./reference/screens-and-modules.md),
  the first page of section 2.
- **Use trama in an app you already have**:
  [Add trama to an existing app](./integrate.md), the first page of
  section 3.
