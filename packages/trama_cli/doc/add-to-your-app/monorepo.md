---
title: Monorepo
description: Add trama to a monorepo with a pub workspace; the app, the contracts and one or more screens packages side by side, with clear boundaries and separate pipelines.
---

# Monorepo

One repository, several packages in a pub workspace: the app, the
contracts and one or more screens packages. Each package has one job, and
the contracts are the only thing the app and the screens share.

**Pick it when** a team or a pipeline should own the screens apart from
the app, when several products share one app (micro-apps), or when you
want screen releases that never build the Flutter app.

```mermaid
flowchart TB
  subgraph repo["pub workspace"]
    direction LR
    contracts["contracts/"]
    screens["screens/<br/>shop"]
    wallet["wallet/<br/>wallet, payments"]
    app["app/<br/>Flutter"]
  end
  contracts --> screens
  contracts --> wallet
  contracts --> app
  screens -->|"trama export"| out["Exported files<br/>assets, CDN or server"]
  wallet -->|"trama export"| out
  out --> app
```

## The layout {#the-layout}

```text
shop/
  pubspec.yaml                 workspace: app, contracts, screens (and more)
  analysis_options.yaml        trama_lint strict, for every member
  contracts/                   depends on trama only
    lib/contracts.dart
  screens/                     depends on trama and the contracts
    lib/shop_module.dart       namespace shop
    test/
  app/                         depends on trama_flutter, trama_components, the contracts
    lib/trama/host.dart
    capabilities/              what each released app version opens
    assets/trama/shop/
```

`trama create shop --layout three` writes this, with `app/`, `contracts/`
and `screens/`. The arrows only point one way: screens never depend on
the app, and the app never depends on the screens. It loads them as
files.

## Shapes it can take {#shapes}

| Shape | Packages | Example |
|---|---|---|
| App + contracts + screens | one screens package, one namespace | `trama create --layout three` |
| Micro-apps | one package per product, each with its modules and namespaces; the app lists the entry screens | [`examples/micro_apps`](https://github.com/arvidev/trama/tree/main/examples/micro_apps) |
| Several apps, one design system | one contracts package, two apps (customer and back office) that register builders for it, screens per app | your own |
| Old and new screens | a package with the screens an older app version still opens, exported as the previous manifest | [`integration/`](https://github.com/arvidev/trama/tree/main/integration) |

Screens of different packages still navigate to each other by id
(`Do.push(const .id('wallet/balance'))`) with no dependency between the
packages.

## Boundaries {#boundaries}

- **contracts/** is the API between the teams. A new component or action
  lands here first, then in the app (the builder), and only then in the
  screens.
- **screens/** owns its namespaces. Give each package its own namespaces so
  two teams never publish the same `manifest.json`.
- **app/** owns the composition root, the builders, the handlers, the
  sources and the capabilities files.

Code owners per folder make the boundaries real in review.

## Pipelines {#pipelines}

Filter the CI jobs by path so each change runs what it affects:

| Changed | Run | Ships |
|---|---|---|
| `screens/**` | `dart test`, `trama check`, `trama export --previous ... --keep-for app/capabilities/*.json --require-compatible`, publish | screens, no store release |
| `app/**` | `flutter test`, the store build, `trama capabilities` for the version | the app |
| `contracts/**` | both | first the app, then the screens that use what changed |

Because the capabilities files live in the same repository, the export of
the screens reads them directly: the compatibility gate fails a publish
that would take a screen away from an app version still in use. See
[Compatibility](../reference/compatibility.md).

## Local development {#local-development}

`trama dev` at the root (or inside `app/` or a screens package) exports
every screens package on each save and serves them to the running app.
One command, every package, with the contracts watched too.

## Limits and when to move {#limits}

- One repository means one set of permissions and one history for every
  team.
- A large workspace resolves and tests more on each change; path filters
  keep CI fast.

Move to a [multirepo](./multirepo.md) when teams need their own
repositories, permissions or release cadence. The packages stay the same;
what changes is how the contracts and the capabilities travel.
