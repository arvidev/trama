---
title: Multirepo
description: Add trama across several repositories; a versioned contracts package, the app repository and one repository per team of screens, and how capabilities and published files travel between them.
---

# Multirepo

Several repositories: the app, a contracts package, and one repository per
team that writes screens. Each team publishes its own namespaces on its
own schedule; the app reads all of them from one source.

**Pick it when** teams need their own repositories, permissions and
release cadence, or when screens are written by teams that should not see
the app's code.

```mermaid
flowchart TB
  contracts["contracts repo<br/>versioned package"]
  app["app repo<br/>Flutter, builders, handlers"]
  teamA["screens repo · team A<br/>namespace shop"]
  teamB["screens repo · team B<br/>namespace wallet"]
  caps[("capabilities<br/>of released app versions")]
  host[("CDN or trama_server<br/>trama/shop, trama/wallet")]
  contracts -->|"^1.4.0"| app
  contracts -->|"^1.4.0"| teamA
  contracts -->|"^1.4.0"| teamB
  app -->|"trama capabilities"| caps
  caps --> teamA
  caps --> teamB
  teamA -->|"publish shop"| host
  teamB -->|"publish wallet"| host
  host -->|"one source"| app
```

## The repositories {#the-repositories}

| Repository | Holds | Depends on | Publishes |
|---|---|---|---|
| contracts | components, actions, services and their catalog | `trama` | a package version |
| app | the Flutter app, builders, handlers, sources | `trama_flutter`, `trama_components`, the contracts | the store build and its capabilities file |
| screens (one per team) | screens and modules of the team's namespaces | `trama`, the contracts | the exported files of its namespaces |

## The contracts as a versioned package {#versioned-contracts}

Every repository depends on the same contracts version. Host it where
your packages already live:

- a private package repository (a hosted pub server), as
  `hosted: https://pub.example.com` in `dependencies`;
- or a git dependency pinned to a tag:

```yaml
dependencies:
  shop_contracts:
    git:
      url: git@github.com:acme/shop_contracts.git
      ref: v1.4.0
```

Version it like an API. A new component or action is a minor version:
the app ships its builder first, then the screens may use it. Removing or
changing one is a major version. The export refuses a screen that uses
something the contracts do not declare.

## Capabilities travel from the app to the screens {#capabilities}

An installed app opens only the screens it can draw. Each app release runs
`trama capabilities`, which writes `capabilities/<version>.json`. The
screens repositories need these files to keep a candidate every app
version still in use can open:

1. the app CI publishes the file of each release somewhere every team can
   read: a folder of the contracts repository, a CI artifact or a bucket;
2. each screens CI downloads them and exports with
   `--previous <the live manifest> --keep-for <the files> --require-compatible`.

The gate then fails a publish that would take a screen away from a
version still in use. Delete a file when that version is no longer
served. See [Compatibility](../reference/compatibility.md).

## Publishing per team {#publishing}

Each team publishes only its namespaces, under one prefix the app reads:

```text
https://cdn.example.com/trama/shop/manifest.json      team A
https://cdn.example.com/trama/wallet/manifest.json    team B
```

The app has one remote source for all of them
(`HttpTramaSource(Uri.parse('https://cdn.example.com/trama/'))`).

| Where | Per-team control |
|---|---|
| A bucket or CDN | one prefix per namespace, and a CI identity per team that can write only its prefix |
| [trama_server](../tools/server.md) | read rules per namespace (`TRAMA_ACCESS_FILE`). It has one publish key for every namespace: per-team publish keys are one of the adaptations to make for your company, or run one server per team |

Two teams must never publish the same namespace: the last one would
replace the other's manifest.

## The bundled copy {#bundled-copy}

The app still ships a copy of the screens in `assets/trama/` for the first
launch offline. In a multirepo the app repository does not export them:
its CI downloads the live folder of each namespace (the `manifest.json`
and the files it lists) into `assets/trama/<namespace>/` before the store
build.

## Local development {#local-development}

`trama dev` works on a Flutter app with screens packages in its own
folders. To work on screens against the app:

1. clone the screens repository into a folder of the app checkout, kept
   out of git (`.gitignore`);
2. point the contracts at your local clone with a `pubspec_overrides.yaml`
   when you are changing them too:

```yaml title="pubspec_overrides.yaml"
dependency_overrides:
  shop_contracts:
    path: ../shop_contracts
```

3. run `trama dev` in the app: it exports the cloned screens on each save
   and serves them to the running app.

## Trade-offs {#trade-offs}

- More moving parts: a contracts release, capabilities that travel, and a
  publish per team. Automate each step in CI before the second team
  joins.
- A change that touches contracts, app and screens takes three releases,
  in that order.
- In exchange each team owns its repository, permissions and release
  cadence, and an app update is never blocked by a screens change.

:::warning A starting point
The publish scripts, CI jobs and `trama_server` that trama ships are a
minimal starting point for usability tests. In a multirepo you will
adapt them most: identities per team, key rotation, where capabilities
are stored. Review them for your company before relying on them.
:::
