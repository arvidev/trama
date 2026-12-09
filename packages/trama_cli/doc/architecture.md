---
title: Architecture
description: How a trama project grows from three parts to several teams. The roles (base_app, micro_module, micro_app, base_sdui, micro_sdui and the contracts), what each one imports and the rules between them.
---

# Architecture

Until here a project had three parts: the **contracts**, the screens
(**base_sdui**) and the app (**base_app**), as in
[How it works](./concepts.md). That is enough for one team.

This section is for when more teams arrive. The screens split into one
package per team, and so does the app. Three more roles appear, and
nothing you learned changes: a screen is written, exported and opened
the same way.

**At the end of this page** you know the six roles, who imports whom and
which page to read for your repository layout.

## The roles {#roles}

Each package has one **role**. The documentation uses these names; your
packages can be called anything (`acme_screens`, `wallet_ui`...).

| Role | What it is | Runs |
|---|---|---|
| **contracts** | the components, actions, functions and services screens may use, as pure Dart classes | in both sides |
| **base_sdui** | the screens package: its own screens and modules, and the micro_sdui it aggregates. The only one that exports and publishes | `trama export` (Dart VM, CI) |
| **micro_sdui** | the screens of one team, aggregated by the base_sdui; it does not publish | inside the export of the base_sdui |
| **base_app** | the Flutter app that starts trama: registry, builders, handlers, sources and the `TramaScope` of the whole app. An aggregator of micro_app and micro_module packages, or a single app | on the device |
| **micro_module** | a part of the base_app that does not run alone (a feature of a team); it opens screens and may register builders or handlers | inside the base_app |
| **micro_app** | a part of the base_app that usually also runs as an app of its own, with its own start (and, when it needs, its own scope) | inside the base_app, or alone |

```mermaid
flowchart TB
  contracts["contracts<br/>pure Dart"]
  subgraph sdui["screens side · pure Dart"]
    direction TB
    microA["micro_sdui<br/>team A"]
    microB["micro_sdui<br/>team B"]
    base["base_sdui<br/>TramaScreens"]
    microA -->|"path or git, no version"| base
    microB -->|"path or git, no version"| base
  end
  subgraph app["app side · Flutter"]
    direction TB
    baseApp["base_app<br/>TramaFlutter + TramaScope"]
    microApp["micro_app"]
    microModule["micro_module"]
    microApp --> baseApp
    microModule --> baseApp
  end
  files[("exported files<br/>assets, CDN or trama_server")]
  contracts --> sdui
  contracts --> app
  base -->|"trama export"| files
  files -->|"read at run time"| baseApp
  base -.->|"debug only: trama link"| baseApp
```

## The screens side {#screens-side}

The **base_sdui** declares one `TramaScreens`: the list of every module the
export publishes. It lists its own modules and the modules of each
micro_sdui, which may group its own in a `TramaScreens` of its own:

```dart
// micro_sdui of the wallet team (package wallet_sdui)
final class WalletScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [WalletModule(), PaymentsModule()];
}

// base_sdui
final class AcmeScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [
    ShopModule(),
    ...WalletScreens().modules,
  ];
}
```

The base_sdui depends on each micro_sdui **without a version**: by `path`
in one repository, by `git` without a tag across repositories. Every
export then has the newest code of every team, and one CI publishes every
namespace. A small project has only a base_sdui; micro_sdui come when
teams split the screens. See [Screens and modules](./reference/screens-and-modules.md).

## The app side {#app-side}

The **base_app** makes the one `TramaFlutter` of the app: the registry
with the builders of the components and the handlers of the actions, the
sources the screens come from, and the `TramaScope` above everything
([Add trama to an existing app](./integrate.md)). micro_module and micro_app packages plug
into it; they open screens by id and may register their own builders and
handlers ([micro_module and micro_app](./app/modules.md)).

## The contracts {#contracts}

A contract has two halves. The **class** lives in the contracts package,
in pure Dart: the screens write it (`Rating(stars: stars)`) and the export
checks it. The **builder** (or the handler, for an action) lives on the
app side, in the base_app or in the micro_module or micro_app that owns
the feature: it turns the node into a Flutter widget. Both sides import
the same class, so they cannot disagree. See [Contracts](./reference/contracts.md).

## The rules {#rules}

1. **The app side never imports the screens side.** A base_app, a
   micro_module or a micro_app reads the screens as exported files, never
   as code: in production, the app does not know the base_sdui. The lint
   rule [`app_imports_sdui`](./tools/lint.md#app_imports_sdui) reports such
   an import. The one exception is for debug, out of git:
   [`trama link`](./app/live-edits.md).
2. **The screens side never imports Flutter.** Screens, modules and
   contracts run on the Dart VM during the export
   ([`screen_imports_flutter`](./tools/lint.md#screen_imports_flutter)).
3. **Only the base_sdui exports and publishes.** A micro_sdui reaches users
   through it; two modules never share a namespace.
4. **Screens of different packages meet by id.** A screen of one micro_sdui
   opens another with `Do.push(const .id('wallet/balance'))`, with no
   dependency between them. The ids the app opens (the entry of each
   micro_app or micro_module) live in the contracts, not in the screens.

## Simple or split {#simple-or-split}

| Project | Packages |
|---|---|
| Simple | contracts, one base_sdui, one base_app (`trama create --layout three`) |
| One package | the three roles as folders of one Flutter app (`trama create --layout single`) |
| Split by team | micro_sdui per team aggregated by the base_sdui; micro_module and micro_app packages aggregated by the base_app |

The code of a screen does not change from one to the other: only where
the packages live and who depends on whom.

## Next {#next}

Read the page of the layout you have, or the one you are moving to:

| Layout | Read |
|---|---|
| one Flutter package, one repository | [Monolithic app](./add-to-your-app/monolith.md) |
| several packages, one repository | [Monorepo](./add-to-your-app/monorepo.md) |
| several repositories | [Multirepo](./add-to-your-app/multirepo.md) |

Then [micro_module and micro_app](./app/modules.md) splits the app side
by team.
