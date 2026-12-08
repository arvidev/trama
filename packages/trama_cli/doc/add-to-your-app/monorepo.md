---
title: Monorepo
description: Add trama to a monorepo with a pub workspace; the app, the contracts and one or more screens packages side by side, with clear boundaries and separate pipelines.
---

# Monorepo

One repository, several packages in a pub workspace: the base_app, the
contracts, the base_sdui and, when teams split the screens, one micro_sdui
per team ([Architecture](../architecture.md)). Each package has one job,
and the contracts are the only thing the app side and the screens side
share.

**Pick it when** a team or a pipeline should own the screens apart from
the app, when several teams write screens for one app (micro_sdui), or
when you want screen releases that never build the Flutter app.

```mermaid
flowchart TB
  subgraph repo["pub workspace"]
    direction LR
    contracts["contracts/"]
    screens["screens/<br/>base_sdui · shop"]
    wallet["wallet/<br/>micro_sdui · wallet, payments"]
    app["app/<br/>base_app · Flutter"]
  end
  contracts --> screens
  contracts --> wallet
  contracts --> app
  wallet -->|"path, no version"| screens
  screens -->|"trama export"| out["Exported files<br/>assets, CDN or server"]
  out --> app
```

## The layout {#the-layout}

```text
shop/
  pubspec.yaml                 workspace: app, contracts, screens (and more)
  analysis_options.yaml        trama_lint strict, for every member
  contracts/                   contracts: depends on trama only
    lib/contracts.dart
  screens/                     base_sdui: trama, the contracts (and the micro_sdui)
    lib/shop_module.dart       namespace shop, and the TramaScreens
    test/
  app/                         base_app: trama_flutter, trama_components, the contracts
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
| micro_sdui per team | one package per team, each with its modules and namespaces, aggregated by the base_sdui by path; the app opens the entry ids of the contracts | [`examples/micro_sdui`](https://github.com/arvidev/trama/tree/main/examples/micro_sdui) |
| Several apps, one design system | one contracts package, two apps (customer and back office) that register builders for it, screens per app | your own |
| Old and new screens | a package with the screens an older app version still opens, exported as the previous manifest | [`integration/`](https://github.com/arvidev/trama/tree/main/integration) |

Screens of different packages still navigate to each other by id
(`Do.push(const .id('wallet/balance'))`) with no dependency between the
packages.

## Boundaries {#boundaries}

- **contracts/** is the API between the teams. A new component or action
  lands here first, then in the app (the builder), and only then in the
  screens.
- **screens/** (the base_sdui) exports and publishes; each micro_sdui owns
  its namespaces, so two teams never write the same `manifest.json`.
- **app/** (the base_app) owns the composition root, the builders, the
  handlers, the sources and the capabilities files. It never imports
  `screens/` or a micro_sdui
  ([`app_imports_sdui`](../tools/lint.md#app_imports_sdui)).

Code owners per folder make the boundaries real in review.

## Pipelines {#pipelines}

Filter the CI jobs by path so each change runs what it affects:

| Changed | Run | Ships |
|---|---|---|
| `screens/**` or a micro_sdui | `dart test`, `trama check`, then in `screens/` `trama export --previous ... --keep-for app/capabilities/*.json --require-compatible` and publish | screens, no store release |
| `app/**` | `flutter test`, the store build, `trama capabilities` for the version | the app |
| `contracts/**` | both | first the app, then the screens that use what changed |

Because the capabilities files live in the same repository, the export of
the screens reads them directly: the compatibility gate fails a publish
that would take a screen away from an app version still in use. See
[Compatibility](../reference/compatibility.md).

## Local development {#local-development}

In `app/`, `trama link ../screens` and `flutter run -t lib/main_dev.dart`:
every save in the base_sdui, a micro_sdui or the contracts shows up after
the hot reload. Or `trama dev` at the root exports on each save and serves
the files to the running app. See [Live edits](../app/live-edits.md).

## Limits and when to move {#limits}

- One repository means one set of permissions and one history for every
  team.
- A large workspace resolves and tests more on each change; path filters
  keep CI fast.

Move to a [multirepo](./multirepo.md) when teams need their own
repositories, permissions or release cadence. The packages stay the same;
what changes is how the contracts and the capabilities travel.
