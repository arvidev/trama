<!-- Generated from https://trama.arvidev.com/tools/cli/export/; edit the site. -->

# trama export

Turns the screens of the package into JSON files and a manifest per namespace.

## Synopsis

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

From a dev dependency, without a global install:

```bash
dart run trama_cli:trama export --out assets/trama
```

## Description

Runs in the package of the screens (base_sdui). It finds the modules of the package (the modules of its `TramaScreens`, or else the classes of `lib/` that extend `TramaModule`), runs the `build()` of each screen on the Dart VM, checks each screen against the catalog of its module and writes, for each module:

```text
<dir>/<namespace>/manifest.json
<dir>/<namespace>/files/<path>.<hash>.json
<dir>/<namespace>/files/<path>.<hash>.map.json   (source map)
```

A screen file is named by the hash of its content, so a changed screen gets a new file and the old one is removed from `--out`. Nothing is written when a screen has an error.

## Options

| Option | What it does |
| --- | --- |
| `--out <dir>` | Output root. Default: `build/trama`. |
| `--previous <file>` | The manifest published before; keeps the older candidates of its namespace. |
| `--keep <n>` | Maximum candidates per screen. Default: 5. |
| `--keep-for <files>` | The `capabilities.json` of the app versions still served (comma separated or repeated): keeps the newest candidate and the newest one each version opens, nothing else. Needs `--previous`; cannot be combined with `--keep`. |
| `--check` | Compares with what is in `--out` and writes nothing; with `--previous`, compares the merged manifest. |
| `--dry-run` | Prints what it would write and remove in `--out`, writing nothing there; fails only on invalid screens. |
| `--watch` | Watches `lib/` and exports again on every save; cannot be combined with `--check` or `--dry-run`. |
| `--capabilities <files>` | The `capabilities.json` of released app versions: reports which candidate each version opens for every screen. |
| `--require-compatible` | Fails with exit code 3, writing nothing, when an app version of `--capabilities` or `--keep-for` opened a screen of the previous manifest and opens no candidate of it now. |
| `--summary <file>` | Writes the summary (new, changed and removed screens, new requirements, bytes) as Markdown. The summary is always printed. |
| `--schema <file>` | Writes a JSON Schema (Draft 2020-12) of the documents valid against the catalog of the package. |
| `--manifest-schema <file>` | Writes a JSON Schema of `manifest.json`, for servers that pick candidates in another language. |
| `--capabilities-schema <file>` | Writes a JSON Schema of the capabilities files. |
| `--report <file>` | Writes every problem found as JSON, for tools; `trama check --format json` reads it. |
| `--form-schemas <dir>` | Writes, for each form of each screen, a JSON Schema of its fields and the rules of their validators, so a backend checks the same payload: `<dir>/<screen id>/<form id>.schema.json`. |
| `--no-source-map` | Writes no source map. By default each screen has a `.map.json` that says where (file, line, column) each action step and each node with an id was written, without source code; the DevTools of trama read it. |
| `--describe <file>` | Writes the contracts of the catalog (components, props, variants, events, slots, methods, actions, functions, services) as JSON and exits, without exporting. |
| `--validate <file>` | Checks a screen JSON document against the catalog and the validators, prints its problems and exits, without exporting (exit code 2 when it is invalid). |

## Exit codes

|   |   |
| --- | --- |
| `0` | success |
| `1` | output out of date (`--check`) |
| `2` | invalid screen |
| `3` | an app version lost a screen (`--require-compatible`) |
| `64` | usage error |
| `70` | the generated script did not compile |

## Used in

[First screen: export the screen](https://trama.arvidev.com/docs/first-screen/export/)

Source: https://trama.arvidev.com/tools/cli/export/
