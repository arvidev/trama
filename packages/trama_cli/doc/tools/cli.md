---
title: CLI
description: Every command and option of the trama executable, its exit codes and the codes of trama check.
---

# CLI reference

The `trama` executable comes from the `trama_cli` package. It creates
projects, exports and checks the screens of a screens package, serves
them to the running app while you edit, writes the capabilities of an app
and checks the setup. It sends no telemetry and uses the network only
through the tools it runs (`dart`, `flutter`).

## Install and run {#install-and-run}

Globally (`~/.pub-cache/bin` must be on the `PATH`):

```bash
dart pub global activate trama_cli
trama <command>
```

Or per project, as a dev dependency:

```yaml
dev_dependencies:
  trama_cli: ^0.0.6
```

```bash
dart run trama_cli:trama <command>
```

Inside a project whose `pubspec.lock` has `trama_cli` at another version,
the global `trama` runs `dart run trama_cli:trama` there instead, so the
commands always match the trama packages of the project.

| Command | What it does |
|---|---|
| [`trama create <name>`](#trama-create) | a new Flutter project whose screens are written with trama, ready to run |
| [`trama dev`](#trama-dev) | exports the screens on every save, serves them to the app and runs `flutter run` |
| [`trama link`](#trama-link) | links a base_sdui to the app in debug, out of git: every save shows up after the hot reload, with no server |
| [`trama unlink`](#trama-link) | undoes `trama link` |
| [`trama export`](#trama-export) | converts the screens to JSON files and a `manifest.json` |
| [`trama check`](#trama-check) | checks that the exported files are up to date and reports what the export finds, as text or JSON |
| [`trama capabilities`](#trama-capabilities) | writes what a build of the app opens to `capabilities/<version>.json` |
| [`trama doctor`](#trama-doctor) | checks Flutter and the pub cache on the `PATH`, the assets of the exported screens and the lint plugin |
| [`trama mcp`](#trama-mcp) | an MCP server over stdio with the tools of trama for AI agents |

`trama export` also answers questions about the contracts without
exporting: `--describe <file>` writes every component, action, function
and service the screens may use, `--schema <file>` writes the JSON Schema
of the documents, `--form-schemas <dir>` the schema of each form, and
`--validate <file>` checks one JSON document. See
[`trama export`](#trama-export).

`trama help <command>` and `trama <command> --help` print the usage.

## `trama create` {#trama-create}

:::warning A starting point, not a production setup

What `trama create` writes (the project template, the CI file, the
publish script of `--publish`) and the cache and authentication defaults
of trama are a **minimal, functional and secure starting point for
initial usability tests**. Review and adapt their security,
authentication, storage, keys and operations to your company before you
rely on them. The repository is public and you use it **at your own
risk**: the trama project takes **no responsibility** for protecting your
screens or data (for instance, keeping people outside your company from
downloading your screens to reuse them elsewhere is your job).

:::

```text
trama create <name> [--layout three|single] [--ci github|gitlab|none]
                    [--org <com.example>] [--platforms <ios,android,...>]
                    [--sample shop] [--skills]
                    [--publish s3|gcs|azure|firebase|bff]
```

| Option | What it does |
|---|---|
| `<name>` | the name of the project: a Dart package name (lowercase letters, digits and `_`, starting with a letter), not a reserved word nor a package the project depends on. It is the namespace of the screens |
| `--layout` | `three`: app, contracts and screens in a pub workspace, the screens and their module (`<name>_module.dart`) in `screens/lib/`. `single`: one Flutter package, with `lib/trama/contracts` and `lib/trama/screens` (the screens and the module); that folder is only the choice of the template, since the export finds the modules in any folder of `lib/`. Asked when missing |
| `--ci` | the CI file to write: `github` (`.github/workflows/trama.yml`), `gitlab` (`.gitlab-ci.yml`) or `none`. Asked when missing |
| `--org` | the organization of the app, as `flutter create --org` |
| `--platforms` | the platforms of the app, as `flutter create --platforms` (default: those of `flutter create`) |
| `--sample shop` | adds a mini store: a catalog over a fake API, a product screen, a form with an exit guard and trama fragments in a Flutter page |
| `--skills` | adds the [skills for AI agents](./ai-agents.md#skills) to `.claude/skills/` |
| `--publish` | adds `scripts/trama_publish.sh`, which publishes the exported screens and rolls them back: to `s3`, `gcs`, `azure` or `firebase` with the official CLI, or to `bff`, a [trama_server](./server.md), with `curl` and its publish key (`TRAMA_SERVER_URL`, `TRAMA_PUBLISH_KEY`). With `--ci github` or `gitlab`, it also adds a job that publishes on the main branch; see [Publish to a CDN](../guides/publishing.md) |

Without an interactive terminal, `--layout` and `--ci` are required; a
missing one exits with code 64. The command runs `flutter create --empty`,
writes the trama files over it, formats them with `dart format`, runs
`flutter pub get` and exports the screens into the assets of the app. It
also adds the macOS network client entitlement and the Android debug
cleartext permission that `trama dev` needs. The project passes
`flutter analyze --fatal-warnings` (with the strict preset of
`trama_lint`), `trama check` and its test. The files of each layout are
listed in [Getting started](../getting-started.md#2-create-a-project).

The generated CI runs `dart analyze --fatal-warnings`,
`flutter analyze --fatal-warnings`, `trama check`, the tests and, once
`capabilities/` has files, `trama export --check --capabilities ...
--require-compatible`.

## `trama dev` {#trama-dev}

```text
trama dev [--port <port>] [-- <flutter run arguments>]
```

| Option | What it does |
|---|---|
| `--port` | the port of the server of the screens, `7357` by default |
| `--no-run` | exports and serves without `flutter run`: your IDE runs the app in its debug session with `--dart-define=TRAMA_DEV_URL=http://localhost:<port>`, which the breakpoints of the [VS Code extension](./vscode.md) need; Ctrl+C stops it |
| `-- <args>` | everything after `--` goes to `flutter run` (`-- -d chrome`) |

At the root of a project made by `trama create` (or inside its `app/` or
`screens/`):

1. exports every screens package into `assets/trama` of the app, and again
   on each save, with a resident compiler (a save takes well under a
   second). Only the files that changed are written;
2. serves `assets/trama` on `http://localhost:<port>`, with the same paths
   as in production (`<namespace>/manifest.json`, `<namespace>/files/...`),
   and tells the app what changed with Server-Sent Events at `/events`;
3. runs `flutter run --dart-define=TRAMA_DEV_URL=http://<host>:<port>` in
   the app, sharing the terminal: `r`, `R` and `q` go to Flutter. When
   Flutter ends, `trama dev` stops the watchers, the server and the
   compilers, and exits with the exit code of `flutter run`. It also
   passes `--vmservice-out-file=.dart_tool/trama/vm_service_uri`, where the
   debugger tools of [`trama mcp`](#trama-mcp) find the app.

It finds the project from the folder it runs in: `app/` and `screens/`
(three packages, also from inside either one), one Flutter package whose
`lib/` declares a `TramaModule` (in any folder), or a Flutter app with
screens packages (a `pubspec.yaml` and a `lib/` that declares a
`TramaModule` or a `TramaScreens`) in its own folders; when some of those
declare a `TramaScreens` (a base_sdui), only they are exported, with
their micro_sdui. It exports again when any `.dart` file under the `lib/`
of a screens package changes, and also watches the packages it depends on
by path (the contracts) and the micro_sdui of a base_sdui.

The app reads the server through `TramaDev.sourceOr`, only in debug
builds (see [Live edits](../app/live-edits.md)).
A screen with a problem is not served: the terminal prints the problems,
and the app keeps the last good version under a thin warning.

How the app reaches the server depends on the device, the one `-d` names
or, without `-d`, the only one connected:

| Device | Address | How |
|---|---|---|
| web, macOS, Linux, Windows, iOS simulator | `localhost` | the same machine |
| Android emulator | `10.0.2.2` | the emulator's address of the computer |
| Android phone | `localhost` | `trama dev` runs `adb reverse tcp:<port> tcp:<port>` (the `adb` of `ANDROID_HOME`, `ANDROID_SDK_ROOT` or the `PATH`) and removes it at the end |
| iPhone, or an Android phone without `adb` | the IP of the computer on the local network | the server listens on the network and a warning says so: keep both on the same network |

With several devices and no `-d`, it uses `localhost` and says so: pass
`-d` so it picks the address. A macOS app needs
`com.apple.security.network.client` in
`macos/Runner/DebugProfile.entitlements`, and Android 9 and later need
`<application android:usesCleartextTraffic="true"/>` in
`android/app/src/debug/AndroidManifest.xml` (the debug build only).

The events of `/events`, each with a JSON `data`:

| Event | When | Data |
|---|---|---|
| `ready` | on connect | `{"namespaces": [...], "errors": [<error>...]}` |
| `change` | an export changed screens | `{"namespace": "shop", "screens": ["shop/home"], "removed": []}` |
| `error` | an export failed | `{"package", "namespace", "exitCode", "message", "problems": [...]}`, the problems as `trama check --format json` gives them |
| `fixed` | the next export of that package succeeded | `{"package", "namespace"}` |

## `trama link` {#trama-link}

```text
trama link [<base_sdui folder>]
trama unlink
```

In the folder of a Flutter app (a base_app or a micro_app), links the
base_sdui at the folder, in debug and out of git, so `flutter run` shows
every saved screen after the hot reload, with no server:

1. when the app cannot import the base_sdui yet (it is not a member of the
   same pub workspace), adds it to the `dependency_overrides` of the
   `pubspec_overrides.yaml` of the app (or of its workspace root), between
   `# trama link: begin` and `# trama link: end`, and runs
   `flutter pub get`. It refuses when that file is in git;
2. writes `lib/main_dev.dart`, which calls `TramaDev.link` with the
   `TramaScreens` of the base_sdui (and the `basicCatalog` when it depends
   on `trama`) and then the `main` of `lib/main.dart`;
3. adds both files to the `.gitignore`.

Run the app with `flutter run -t lib/main_dev.dart` (or a launch
configuration with that program). Without a folder, the app itself must
declare the `TramaScreens` (one package). The base_sdui needs a public
`TramaScreens` in a library of `lib/`. `trama unlink` removes
`lib/main_dev.dart` and the lines between the markers, and runs
`flutter pub get` when it removed any. See [Live edits](../app/live-edits.md).

## `trama export` {#trama-export}

```text
trama export [--out <dir>] [--previous <file>]
             [--keep <n> | --keep-for <file.json>[,...]]
             [--check | --dry-run] [--watch]
             [--capabilities <file.json>[,...]]
             [--require-compatible] [--summary <file.md>]
             [--schema <file.json>]
             [--manifest-schema <file.json>]
             [--capabilities-schema <file.json>]
             [--report <file.json>]
             [--form-schemas <dir>] [--no-source-map]
trama export --describe <file.json> | --validate <file.json>
```

At the root of a screens package, it scans the whole `lib/` (recursively,
any folder). When a non-abstract class extends `TramaScreens` (a
base_sdui), it exports exactly the `modules` of that class, those of the
micro_sdui it aggregates included, and also scans the `lib/` of every
package it depends on by path or git that declares screens, so a screen
of a micro_sdui that no module lists is an `unlisted-screen` error too
(their `source` is their `package:` URI). Without a `TramaScreens`, it
creates every non-abstract class that extends `TramaModule`. It converts
the screens each module lists to JSON and writes, per module:

```text
<dir>/<namespace>/manifest.json
<dir>/<namespace>/files/<path>.<hash>.json
<dir>/<namespace>/files/<path>.<hash>.map.json
```

| Option | What it does |
|---|---|
| `--out <dir>` | the output root, `build/trama` by default |
| `--previous <file>` | the manifest published before; keeps the older candidates for older apps. It applies to the module of the namespace of that manifest |
| `--keep <n>` | maximum candidates per screen, 5 by default |
| `--keep-for <files>` | capabilities of the app versions still served (comma separated or repeated): keeps the newest candidate and the newest one each version opens, nothing else. Needs `--previous`, not with `--keep` |
| `--check` | compares with what is in `--out` and writes nothing; fails when it is stale. With `--previous`, compares the merged manifest, and the files of the older candidates it keeps are not left over |
| `--dry-run` | plans the export and prints what it would write and remove in `--out`, writing nothing there; fails only on invalid screens (exit code 2). Not with `--check` or `--watch` |
| `--watch` | watches `lib/` and exports again on each save (200 ms debounce), without exiting on errors. Not with `--check` |
| `--capabilities <files>` | `capabilities.json` of released app versions (comma separated or repeated): reports which candidate each version opens for every screen |
| `--require-compatible` | exit code 3, writing nothing, when a version of `--capabilities` or `--keep-for` opened a screen of the previous manifest (`--previous`, or the one in `--out`) and opens no candidate of it now |
| `--summary <file>` | writes the summary (new, changed and removed screens, new requirements, bytes) as Markdown; it is always printed |
| `--schema <file>` | writes a JSON Schema (Draft 2020-12) of the documents of the catalog of the package (the catalogs of all modules merged with the basic one) |
| `--manifest-schema <file>` | writes a JSON Schema of `manifest.json` |
| `--capabilities-schema <file>` | writes a JSON Schema of the capabilities files |
| `--report <file>` | writes every problem found as JSON, the object `trama check --format json` prints |
| `--form-schemas <dir>` | writes the JSON Schema of each form, `<dir>/<screen id>/<form id>.schema.json`; see [The rules of a form for the backend](../reference/forms-and-lists.md#the-rules-of-a-form-for-the-backend) |
| `--no-source-map` | writes no source map (see below) |
| `--describe <file>` | writes the contracts of the catalog of the package (components with props, variants, events, slots and methods; actions, functions, services) as JSON and exits without exporting |
| `--validate <file>` | checks one screen JSON document against the catalog of the package and the validators of its modules, prints its problems (also to `--report`) and exits without exporting: 0 valid, 2 invalid, 64 when the file is missing |
| `--help` | shows the usage |

`--describe` and `--validate` do not export: they cannot be combined with
`--check`, `--dry-run` or `--watch`.

**Source maps.** Next to each screen, `<path>.<hash>.map.json` says where
each action step and each node with an id was written: the step by its
`location` (the JSON path the runtime gives it, as
`root.children[1].on.pressed[0]`), the node as `@node:<id>`, each with up
to three `[file, line, column]` places of the screens package, innermost
first (a helper, then the line that called it), plus the SHA-256 of each
of those files. It holds no source code, does not change the hash of the
screen and is not listed in the manifest: publish it with the screens and
the DevTools of trama read it on demand; the app never downloads it. A
node points to the first step of its events (the widgets of the DSL are
`const`, so their own line is not recorded). A screen with nothing to map
gets no file. `trama check` compares the maps like the screens, and a
screen file that goes away takes its map with it. `--no-source-map` turns
them off (for instance for the copy bundled in the app, about 40% of the
size of the screens); `TramaSourceMap` of `package:trama_core` reads them.

No folder is special: modules and screens may live anywhere in `lib/`. A
class counts as a module when it extends `TramaModule` directly or through
other classes of the package (a part file belongs to its library), and the
export creates it with its constructor without arguments: a private
module, or one whose constructor requires arguments, is a usage error
(exit code 64). Each module has its own namespace, and a package may have
several. Every screen id starts with `<namespace>/` of its module, no two
screens of a module share an id, and a module lists at least one screen.
A non-abstract class of `lib/` that extends `Screen` and that no module
lists in `screens` is an error (`unlisted-screen`), named with its file:
add `Name()` to the `screens` of a module, or make the class `abstract`.
For each screen the export generates it twice (the output must be
deterministic), parses it, validates it against `basicCatalog` merged with
the `catalog` of its module (and the module's `validators`), checks the
params of every navigation, computes the requirements and the SHA-256, and
warns about screens over 64 KiB and repeated subtrees. The manifest
`source` of each screen is the file of its class, and the `source` of
its source map is the line of its constructor (`super(id)`).

Files carry their hash in the name and never change; only the manifest is
rewritten. The export only deletes files a previous manifest of the same
namespace listed, and refuses a folder that is not an export. It writes
`.dart_tool/trama/export.dart`, which imports the files that declare the
modules and calls `runExport(args, [ShopModule(), ...], declared: [...],
package: '...')` of `package:trama/export.dart`; tools that wrap the
command line import the same library (`runExport`, `parseExportOptions`,
`ExportPlanner`, `planModule`, `generateCatalogSchema`).

| Exit code | Meaning |
|---|---|
| `0` | success |
| `1` | output out of date (`--check`) |
| `2` | invalid screen (DSL error, validation error, duplicate id, an id outside the namespace, a screen no module lists...) |
| `3` | an app version lost a screen it opened (`--require-compatible`) |
| `64` | usage error (unknown option, no module in `lib/`, a private module or one whose constructor requires arguments) |
| `70` | the generated script did not compile (the screens package has a compile error) |

## `trama check` {#trama-check}

```text
trama check [--format text|json] [export options]
```

`trama export --check` with the same options (except `--watch`): fails
when the exported files in `--out` are out of date, writes nothing, and
reports what the export finds in the screens. Errors fail; warnings are
only reported. The exit codes are those of `trama export`.

`--format text` (the default) prints what `trama export --check` prints;
`--format json` prints one object on stdout, for tools:

```json
{
  "version": 1,
  "exitCode": 2,
  "problems": [
    {
      "severity": "error",
      "code": "unknown-prop",
      "message": "...",
      "source": "lib/home.dart",
      "screen": "shop/home",
      "path": "root.children[1].on.pressed[0].screen"
    }
  ]
}
```

`source`, `screen` and `path` (the JSON path inside the screen) appear
only when known. The JSON comes from the `--report` file the export
writes to `.dart_tool/trama/check.json`.

## `trama capabilities` {#trama-capabilities}

```text
trama capabilities [--host <file:function>] [--app-version <version>] [--out <dir>]
```

| Option | What it does |
|---|---|
| `--host` | the function without arguments that builds the `TramaFlutter` of the app (or its registry), `lib/trama/host.dart:buildTrama` by default |
| `--app-version` | the name of the file, without `.json`; the `version` of `pubspec.yaml` by default |
| `--out` | the folder of the capabilities files, `capabilities` by default |

At the root of the app, it generates `.dart_tool/trama/capabilities_test.dart`,
which calls the host function, runs it with `flutter test` and writes
`<out>/<app version>.json`. When the packages are resolved (a
`.dart_tool/package_config.json` in the app or above it), it runs
`flutter test --no-pub --no-test-assets`, and a plain `flutter test` when
that fails. `trama export --capabilities` and `--keep-for`
read these files; see [Compatibility](../reference/compatibility.md).

## `trama doctor` {#trama-doctor}

Checks that Flutter and `~/.pub-cache/bin` are on the `PATH`, that every
folder of exported screens under `assets/` is declared in the
`pubspec.yaml` of the app, and whether the `trama_lint` plugin is enabled
in `analysis_options.yaml` (a preset in `include:`, the plugin in
`plugins:`, or either in a file it includes by path). Exits with 1 only on
errors. Its last line, `mcp` (always `info`), is the entry that registers
[`trama mcp`](#trama-mcp) for the current folder in an MCP client.

## `trama mcp` {#trama-mcp}

```text
trama mcp [--project <dir>] [--vm-service <uri>]
```

Runs an MCP server over stdio with the tools of
[AI agents](./ai-agents.md#the-mcp-server). `--project` is the
project (default: the current folder): the root of a project of
`trama create`, its `app/` or `screens/`, or a screens package.
`--vm-service` is the VM service of a running app for the
[debugger tools](./ai-agents.md#debugging-the-running-app) (the
URI `flutter run` prints); by default they use the app `trama dev` runs,
which writes its URI to `app/.dart_tool/trama/vm_service_uri`. It writes
nothing to the standard output besides the protocol and stops when the
client closes the connection.

## Check codes {#check-codes}

Each problem of `trama check --format json` has a stable `code`. The same
codes come from `tramaValidate` (in the app and in tests) and from the
export.

### Contracts and documents {#contracts-and-documents}

| Code | Severity | Meaning |
|---|---|---|
| `unknown-component` | error (warning with `fallback`) | `type` not in the catalog |
| `unknown-variant` | error | a `variant` the component does not declare |
| `unknown-prop` | warning | a prop the component does not declare |
| `variant-prop` | warning | a prop that belongs to another constructor of the component |
| `missing-prop` | error | a required prop is missing |
| `prop-type` | error | a constant prop of the wrong type |
| `unknown-event` | error | an event the component does not declare |
| `unknown-slot` | error | a slot the component does not declare |
| `slot-shape` | error | a list where the slot takes one node, or the opposite |
| `children` | error | more children than the component accepts, or a `for` child where it takes one |
| `child-type` | error | a child of a type the component does not accept (a `tab` outside a `tabBar`) |
| `bind-unsupported` | error | `bind` on a component without `bind` |
| `unknown-action` | error | a `do` that is not registered |
| `missing-arg` | error | a required argument is missing |
| `unknown-arg` | warning | an argument the action does not declare |
| `arg-type` | error | a constant argument of the wrong type |
| `node-arg` | error | an argument that should be a node (`child` of a dialog) and is not a valid one |
| `method-unknown` | error | a method step the target component does not have |
| `target-unknown` | error | a `target` that is not the id of a node of the document |
| `unknown-function` | error | a function in neither the catalog nor `functions` |
| `function-arity` | error | a wrong number of arguments |
| `shadowed-function` | warning | a document function hides a built-in one |
| `unknown-identifier` | error | a name that is neither state, a root nor a local |
| `unknown-param` | error | `params.x` not declared |
| `read-only` | error | writing `env` or `params` |
| `undeclared-state` | warning | `set` or `bind` on a state key the document does not declare |
| `shared-unknown` | error | a key in `shared` that `state` does not declare |
| `sensitive-unknown` | error | a key in `sensitive` that `state` does not declare |
| `feed-unknown` | error | a name that is not a feed of the document |
| `feed-readonly` | error | writing the state of a feed, which only its pages write |
| `recursive-action` | error or warning | an action that runs itself through `run`: error when it always does, warning when only a branch does |
| `return-outside-action` | error | `return` outside `actions` and `popRequest` |
| `reserved-key` | warning | a `$...` key, which readers ignore |
| `service-not-constant` | error | `fetch.service` is an expression |
| `unknown-service` | error | the service is not in the catalog |
| `fetch-path` | error | a path that leaves the base of the service: absolute, with a host, `.` or `..` segments (also `%2e%2e`), `\`, `?` or `#` |
| `navigation-target` | error | a navigation without exactly one of `screen`, `route` (or `child`, in dialogs), or with the arguments of another target |
| `invalid-screen` | error | the `screen` of a navigation is not a screen id |
| `route-match` | error | an empty constant `until` |
| `screen-missing-param` | error | the target screen requires a param that is not passed |
| `screen-param-type` | error | a constant param of the wrong type |
| `screen-unknown-param` | warning | the target screen does not declare the param |

### The whole package {#the-whole-package}

| Code | Severity | What triggers it |
|---|---|---|
| `duplicate-node-id` | error | two nodes of the generated JSON with the same id: the same `Key` twice, or a `StatelessWidget` with a `Key` used twice |
| `duplicate-node-id` | warning | an id the runtime repeats: a `Key` on or inside the node of a `ForEach`, or inside a template used more than once. A `target` step on it fails while it is shown more than once |
| `duplicate-item-key` | warning; error when the list is a constant of 2+ items | a `ForEach` `key:` that reads neither the item nor the index |
| `unknown-screen` | error | a constant `screen` of a navigation (or of a dialog that opens a screen) of the namespace of the module that the export does not produce |
| `unknown-screen` | warning | a constant `until` with the same problem; the app may name one of its own routes like that |
| `requires-grew` | warning | with `--capabilities` or `--keep-for`: a listed version opened the screen and opens no candidate of it now (without `--require-compatible`). Without app versions: a screen whose newest candidate needs more than the newest one of the published manifest, and no kept candidate covers it |
| `lost-screen` | error | with `--require-compatible`, an app version opens no candidate of a screen it opened (exit code 3) |
| `out-of-date` | error | a file in `--out` is missing, different or left over; run `trama export` |

Navigation is checked against the screens of the same namespace only:
screens of another namespace belong to another module or package, and
`route` targets are routes of the app.

### The export itself {#the-export-itself}

| Code | What it means |
|---|---|
| `dsl` | the DSL threw while generating the screen, or a screen constructor threw while the module created it (an `AuthorException`) |
| `load` | the `namespace` or the `screens` getter of a module threw |
| `format` | the generated JSON does not follow the protocol (an invalid expression, for instance) |
| `id` | an invalid screen id |
| `duplicate-id` | two screens of a module have the same id |
| `namespace` | an invalid module namespace, or a screen id that does not start with the namespace of its module |
| `duplicate-namespace` | two modules of the package have the same namespace |
| `no-screens` | a module lists no screen |
| `unlisted-screen` | a non-abstract class of `lib/` extends `Screen` and no module lists it in `screens` |
| `non-deterministic` | two generations of the same screen differ |
| `validator` | a `TramaValidator` of the `validators` of a module threw |
| `size` | a screen over 64 KiB (warning) |
| `repeated-subtree` | a JSON subtree of 300 bytes or more repeated twice or more (warning; use `ForEach`, a `NamedAction` or a `DocFunction`) |
| `usage`, `compile-error`, `export-failed` | exit codes 64 and 70, or a failure nothing else explains |
