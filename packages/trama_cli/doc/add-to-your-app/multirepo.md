---
title: Multirepo
description: The roles of trama across several repositories. Versioned contracts, the base_app, the base_sdui that publishes everything and one micro_sdui repository per team, and how capabilities and published files travel between them.
---

# Multirepo

Several repositories: the contracts, the base_app, the base_sdui and one
micro_sdui repository per team that writes screens. Each team owns its
repository; the base_sdui aggregates them and is the only one that
publishes ([Architecture](../architecture.md)).

**Pick it when** teams need their own repositories, permissions and
review flow, or when screens are written by teams that should not see the
app's code.

```mermaid
flowchart TB
  contracts["contracts repo<br/>versioned package"]
  app["base_app repo<br/>Flutter, builders, handlers"]
  teamA["micro_sdui repo · team A<br/>namespace shop"]
  teamB["micro_sdui repo · team B<br/>namespace wallet"]
  base["base_sdui repo<br/>TramaScreens"]
  caps[("capabilities<br/>of released app versions")]
  host[("CDN or trama_server<br/>trama/shop, trama/wallet")]
  contracts -->|"^1.4.0"| app
  contracts -->|"^1.4.0"| teamA
  contracts -->|"^1.4.0"| teamB
  teamA -->|"git, no tag"| base
  teamB -->|"git, no tag"| base
  app -->|"trama capabilities"| caps
  caps --> base
  base -->|"publish every namespace"| host
  host -->|"one source"| app
```

## The repositories {#the-repositories}

| Repository | Role | Depends on | Ships |
|---|---|---|---|
| contracts | contracts | `trama` | a package version |
| app | base_app (and its micro_module and micro_app) | `trama_flutter`, `trama_components`, the contracts | the store build and its capabilities file |
| one per team | micro_sdui | `trama`, the contracts | nothing: the base_sdui exports it |
| screens | base_sdui | `trama`, the contracts, every micro_sdui (git, no tag) | the exported files of every namespace |

The app repository never depends on the base_sdui or a micro_sdui; the
lint rule [`app_imports_sdui`](../tools/lint.md#app_imports_sdui) keeps
it that way.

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

## The micro_sdui without a version {#micro-sdui-without-a-version}

The base_sdui depends on each micro_sdui by git, **without** a tag, so
every export takes the newest code of every team:

```yaml title="base_sdui/pubspec.yaml"
dependencies:
  wallet_sdui:
    git:
      url: git@github.com:acme/wallet_sdui.git
      ref: main
```

Two habits keep it safe:

- **The lock still pins a commit.** `pubspec.lock` records the commit of
  each git dependency, so the CI of the base_sdui runs
  `dart pub upgrade` before the export; otherwise it exports the commit
  of the last lock.
- **`main` of a micro_sdui is always exportable.** Its CI runs `dart test`
  and `trama check` on every merge request: a broken `main` stops the
  publish of every team.

## Capabilities travel from the app to the screens {#capabilities}

An installed app opens only the screens it can draw. Each app release runs
`trama capabilities`, which writes `capabilities/<version>.json`. The
base_sdui needs these files to keep a candidate every app version still
in use can open:

1. the app CI publishes the file of each release somewhere the base_sdui
   can read: a folder of the contracts repository, a CI artifact or a
   bucket;
2. the CI of the base_sdui downloads them and exports with
   `--previous <the live manifest> --keep-for <the files> --require-compatible`.

The gate then fails a publish that would take a screen away from a
version still in use. Delete a file when that version is no longer
served. See [Compatibility](../reference/compatibility.md).

## One publisher {#publishing}

The CI of the base_sdui publishes every namespace under one prefix the
app reads:

```text
https://cdn.example.com/trama/shop/manifest.json      micro_sdui of team A
https://cdn.example.com/trama/wallet/manifest.json    micro_sdui of team B
```

The app has one remote source for all of them
(`HttpTramaSource(Uri.parse('https://cdn.example.com/trama/'))`). A
change of one team changes only the files of its namespaces: the others
keep their hashes. Run the CI of the base_sdui when a change merges into the `main` of a
micro_sdui
(a trigger or a schedule) so a fix reaches users without waiting. See
[Where screens come from](../delivery/where-screens-come-from.md#who-publishes).

## The bundled copy {#bundled-copy}

The app still ships a copy of the screens in `assets/trama/` for the first
launch offline. In a multirepo the app repository does not export them:
its CI downloads the live folder of each namespace (the `manifest.json`
and the files it lists) into `assets/trama/<namespace>/` before the store
build.

## Local development {#local-development}

To see the screens in the running app while you edit them:

1. clone the base_sdui next to the app, and in the app run
   `trama link ../base_sdui`;
2. to edit a micro_sdui too, clone it and add it to the
   `pubspec_overrides.yaml` of the app, the package that resolves the
   linked base_sdui (`trama link` already keeps that file out of git);
   overrides of the base_sdui itself only count when you run its own
   export or tests:

```yaml title="app/pubspec_overrides.yaml"
dependency_overrides:
  # trama link: begin
  base_sdui:
    path: ../base_sdui
  # trama link: end
  wallet_sdui:
    path: ../wallet_sdui
```

3. `flutter pub get` and `flutter run -t lib/main_dev.dart`: every save,
   in the base_sdui or in the micro_sdui, shows up after the hot reload.
   `trama unlink` removes the base_sdui; remove the micro_sdui line
   yourself.

See [Live edits](../app/live-edits.md).

## Trade-offs {#trade-offs}

- More moving parts: a contracts release, capabilities that travel and a
  base_sdui that follows every team. Automate each step in CI before the
  second team joins.
- A change that touches contracts, app and screens takes three releases,
  in that order.
- In exchange each team owns its repository and permissions, every
  publish has the newest code of every team, and an app update is never
  blocked by a screens change.

:::warning A starting point
The publish scripts, CI jobs and `trama_server` that trama ships are a
minimal starting point for usability tests. In a multirepo you will
adapt them most: identities, key rotation, where capabilities are stored.
Review them for your company before relying on them.
:::
