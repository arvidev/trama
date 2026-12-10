# Contributing to trama

Thank you for your interest in contributing to **trama**!

## Repository layout

This repository is a [Dart pub workspace](https://dart.dev/tools/pub/workspaces)
containing six publishable packages, always with the same version, and
their examples:

| Path | Description |
|---|---|
| `packages/trama_core` | Pure Dart core (protocol, evaluator, session, contracts, base of the DSL, export runner, `dart:io` adapters) |
| `packages/trama` | Pure Dart contracts (`basicCatalog`) and DSL classes of the components; depends on `trama_core` |
| `packages/trama_flutter` | Flutter renderer without Material (`flutter/widgets.dart` only); depends on `trama_core` |
| `packages/trama_components` | Builders of the components: `widgets.dart` without Material, `material.dart` with Material 3 (`material_ui`) |
| `packages/trama_cli` | The `trama` executable: `create`, `dev`, `link`, `unlink`, `export`, `check`, `capabilities`, `server`, `deploy`, `doctor`, `mcp`; ships the docs (`doc/`), the skills and the local test server (`server/`); depends on `trama_core` |
| `packages/trama_lint` | Analyzer plugin (`analysis_server_plugin`): lint rules and quick fixes for the DSL |
| `packages/trama_server` | Not published: a small back end (Docker, Caddy) that serves the exported screens behind JWT authentication and lets CI publish them. An example back end to reproduce an environment in tests, never for production; `trama_cli/server/` keeps a copy (`dart run tool/sync_server.dart` in `trama_cli`) |
| `examples/trama_only` | An app whose screens are all trama (`screens/`, `app/`) |
| `examples/counter_four_ways` | One shared counter on four screens: Flutter only, trama only, Flutter with trama, trama with Flutter (`contracts/`, `screens/`, `app/`) |
| `examples/micro_sdui` | A base_app (the root), a base_sdui (`base_sdui/`) that aggregates and exports the `wallet/` and `profile/` micro_sdui packages, and the `contracts/` they share with the app |
| `integration` | The reference app of the end-to-end tests (Tramarket) |
| `website` | The documentation site (plain HTML), published at https://trama.arvidev.com |

## Prerequisites

Flutter `3.50.0` / Dart `3.14.0` (pinned in `.fvmrc`). Install via
[FVM](https://fvm.app) or use the matching Flutter SDK directly:

```bash
fvm install
fvm flutter pub get
```

## Architectural invariants

Pull requests must preserve the core boundaries enforced by automated tests:

1. **One third-party dependency in `packages/trama_core`**: `pointycastle`
   (pure Dart, AES-256-GCM), imported only by
   `lib/src/adapters/encrypted_storage.dart`; nothing else goes in
   `dependencies`. `packages/trama` depends only on `trama_core`.
2. **Web/WASM purity of core libraries**: `lib/trama.dart`, `lib/renderer.dart`,
   `lib/widgets.dart` and `lib/testing.dart` must never import `dart:io`
   (enforced by `packages/trama_core/test/layering_test.dart` and CI Web compilation).
   `dart:io` code belongs strictly in `lib/export.dart`, `lib/io.dart` or
   `packages/trama_cli`.
3. **No Material dependency in `packages/trama_flutter`**: `lib/` imports only
   `flutter/widgets.dart` (and Flutter core foundations), and neither does
   `lib/widgets.dart` of `packages/trama_components` (enforced by its
   `test/widgets_test.dart`).
4. **Public API documentation**: all six publishable packages enable
   `public_member_api_docs`. All published dartdoc, error messages and READMEs
   must be in English and pass `dart doc --validate-links`.
5. **Self-contained package configs**: each publishable package's
   `analysis_options.yaml` must not `include:` files outside its package root.
   It includes `package:trama_lint/strict.yaml` (with `trama_lint` in its
   `dev_dependencies`) and points the plugin at the local folder with
   `plugins: dependency_overrides:`; the unpublished members include the
   root `analysis_options.yaml`. A nested options file replaces the root
   one, so every file of the repository enables the plugin this way.

## Running checks locally

```bash
# Format check
dart format --output=none --set-exit-if-changed .

# Static analysis
flutter analyze

# Tests across all packages
(cd packages/trama_core && dart test)
(cd packages/trama && dart test)
(cd packages/trama_flutter && flutter test)
(cd packages/trama_components && flutter test)
(cd packages/trama_cli && dart test)
(cd packages/trama_cli && dart test -P create)   # trama create, end to end
(cd packages/trama_cli && dart test -P dev)      # trama dev, end to end (Chrome)
(cd packages/trama_lint && dart test)
(cd packages/trama_server && dart test)
(cd examples/trama_only/screens && dart test)
(cd examples/trama_only/app && flutter test)
(cd examples/counter_four_ways/screens && dart test)
(cd examples/counter_four_ways/app && flutter test)
(cd examples/micro_sdui/wallet && dart test)
(cd examples/micro_sdui/profile && dart test)
(cd examples/micro_sdui/base_sdui && dart test)
(cd examples/micro_sdui && flutter test)

# Documentation links
(cd packages/trama_core && dart doc --validate-links)
(cd packages/trama && dart doc --validate-links)
(cd packages/trama_flutter && dart doc --validate-links)
(cd packages/trama_components && dart doc --validate-links)

# Pre-publish dry-run (in dependency order)
(cd packages/trama_core && dart pub publish --dry-run)
(cd packages/trama && dart pub publish --dry-run)
(cd packages/trama_flutter && dart pub publish --dry-run)
(cd packages/trama_components && dart pub publish --dry-run)
(cd packages/trama_cli && dart pub publish --dry-run)
(cd packages/trama_lint && dart pub publish --dry-run)
```

## Working on `trama create`

What `trama create` writes are plain files of the `trama_cli` package,
read while it runs: the templates in `packages/trama_cli/templates/` and
the skills in `packages/trama_cli/skills/`. Edit them there; nothing is
generated. Each template ends in `.tmpl` (the analyzer and the formatter
skip it) and takes:

- `{{name}}`, `{{namespace}}`, `{{prefix}}` (`myShop`), `{{Prefix}}`
  (`MyShop`), `{{contracts}}` (`package:my_shop_contracts`) and the other
  values of `templateValues` in `lib/src/create/templates.dart`;
- `{{#flag}}...{{/flag}}`, kept when the flag is true, and
  `{{^flag}}...{{/flag}}`, kept when it is false (`three`, `sample`, `ci`,
  `publish`, `s3`, ...). A line with only a section tag goes away.

`projectTemplates` in the same file says which template writes which
file; every template under `templates/sample/` goes into the project with
`--sample shop` (a new screen of the sample also goes into the
`{{#sample}}` part of `templates/screens/module.dart.tmpl`).
`test/package_files_test.dart` renders every combination
of the options and fails on a tag left unfilled or a template never used.

The CLI finds these folders, and `doc/` for `trama mcp`, from
`package:trama_cli/` (`lib/src/package_files.dart`), so they work under
`dart run`, `dart pub global activate` and a path dependency. A binary of
`dart compile exe` has no package config: `trama create` and the docs tool
of `trama mcp` then say how to run `trama` instead.

The trama packages are not on pub.dev yet, so a generated project cannot
resolve them. The hidden option `--local-packages <folder>` takes them
from a clone instead: it writes a `pubspec_overrides.yaml` with a path for
each package and points the `trama_lint` plugin at the local folder in
`analysis_options.yaml`.

```bash
dart run packages/trama_cli/bin/trama.dart create /tmp/shop \
  --layout three --ci none --sample shop --local-packages packages
```

The end-to-end test (`test/create_e2e_test.dart`, tag `create`) does that
for both layouts (one with a long name), then runs `flutter analyze
--fatal-warnings`, the test of the project, `trama check` and `dart format
--set-exit-if-changed` in each one. It is skipped by a plain `dart
test`; `dart test -P create` runs it (a few minutes), as the
`trama create` job of CI does.

## Working on `trama dev`

`packages/trama_cli/lib/src/dev/` holds the server, the discovery of the
project and the address of each device; `lib/src/commands/dev.dart` wires
them with the watchers and `flutter run`. The app side is
`packages/trama_flutter/lib/src/dev/`. The end-to-end test
(`test/dev_e2e_test.dart`, tag `dev`) creates a project with
`--local-packages`, adds a probe that prints the texts on screen after
every frame, and runs the real `trama dev` with the app in headless Chrome
(`-d web-server`, Chrome from `CHROME_EXECUTABLE` or the usual places) and
on the headless Flutter test device (`-d flutter-tester`). It checks that a
save shows up in under 2 seconds keeping the state, that a broken screen
keeps the last good version under the warning, that `q` ends it, and that a
release build of the web app carries nothing of `trama dev`. `dart test -P
dev` runs it (a few minutes), as the `trama dev` job of CI does.

The versions the templates write for the trama packages come from
`packageVersion` (`lib/src/version.dart`), which `tool/version_sync` keeps
on the version of the packages.

## Working on the documentation

The guides live in the documentation site, not in the READMEs: the README
of each package stays short (what it is, install, a minimal example, links
to the site).

The site is [`website/`](website), plain HTML with no build step: the
folder is what is published at `trama.arvidev.com`.

- English pages are at the root (`docs/`, `tools/`), Brazilian Portuguese
  pages at the same paths under `pt-BR/`. Every page has its twin in the
  other language; change both in the same commit.
- Every page is a folder with an `index.html`, and every link ends with
  `/`, so a plain static server serves it with no rewrite.
- `assets/nav.js` is the sidebar of `docs/` and `tools/`, in reading
  order. `assets/site.js` adds what repeats on every page: the header, the
  sidebar, the table of contents, previous/next, the footer, code
  highlighting and copy buttons. `assets/site.css` is the theme.
- Code goes in `<pre><code class="language-dart">` (also `json`, `yaml`,
  `bash`), HTML-escaped; `data-file="lib/foo.dart"` on the `<pre>` shows the
  file name. The JSON an example generates goes below it, in a
  `<details class="generated">` that starts closed.
- Every example is checked before it goes in: it compiles, and its JSON is
  the output of `trama export`.
- Install snippets on the site (`trama: ^0.1.0`) follow the version of the
  packages: `tool/version_sync` checks and rewrites them with the READMEs.
- `packages/trama_cli/doc/` is the documentation `trama mcp` searches
  (`trama_docs`), written for agents and generated, never edited by hand:
  every English page of the site as Markdown and the whole public API from
  the doc comments. Regenerate it after changing the site or the API:
  `dart run api_inventory mcp-docs`.
- `dart run api_inventory coverage` lists the public names no page of the
  site mentions yet.

```bash
python3 -m http.server 4310 --directory website   # http://localhost:4310
node website/scripts/check.mjs                     # links and languages
```

## Versions and deprecations

The six packages always share one version (see [STABILITY.md](STABILITY.md)).
Never edit a `version:` or a dependency on a trama package by hand:

```bash
# Moves every published package to 1.2.0, and every dependency on one of
# them (and the README snippets and the trama_lint presets) to ^1.2.0
dart run tool/version_sync/bin/version_sync.dart set 1.2.0

# What CI runs: fails when two packages differ
dart run tool/version_sync/bin/version_sync.dart check
(cd tool/version_sync && dart test)
```

To remove or rename a public symbol, mark it with `@Deprecated` in a minor
version and add a rule to `packages/<package>/lib/fix_data/*.yaml`, with a
case in `packages/<package>/test_fixes/` (the old code in `<name>.dart`, the
code after `dart fix` in `<name>.dart.expect`). The next major removes the
symbol; the rule and its case stay.

```bash
(cd packages/trama_core/test_fixes && dart fix --compare-to-golden .)
```

`test_fixes/` is excluded from `dart analyze`: its files use the old API on
purpose.

## Working on trama_lint

The rules run in an isolate of the analysis server, so `print` shows
nothing. To see what a rule does, write to a file and read it with
`tail -f`:

```dart
import 'dart:io';

void log(Object? message) => File('/tmp/trama_lint.log')
    .writeAsStringSync('$message\n', mode: FileMode.append);
```

Remove the calls before committing. The server builds the plugin when it
starts: after changing `packages/trama_lint/lib/` or an
`analysis_options.yaml`, restart it ("Dart: Restart Analysis Server" in VS
Code; `dart analyze` and `flutter analyze` start a new one each run). A
plugin that fails to build or throws is not shown as a diagnostic: open the
analyzer diagnostics pages ("Dart: Open Analyzer Diagnostics" in VS Code)
and look at "Plugins". The tests (`cd packages/trama_lint && dart test`)
run the rules and fixes without the server, against stubs of the DSL in
`test/support.dart`; keep those stubs in step with `trama_core` when a
rule starts looking at a new name. Assists never show in `dart analyze`,
only in the code actions of the IDE: their tests (`assertAssist` of
`TramaAssistTest`) also resolve the result, which must compile against
the stubs.

## Benchmarks

Core performance benchmarks live in `packages/trama_core/benchmark/`:

```bash
cd packages/trama_core
dart run benchmark/expression.dart
dart run benchmark/list.dart
dart run benchmark/actions.dart
```

Compare against `packages/trama_core/benchmark/baseline.md` when touching the
evaluator, store, node expander or action interpreter.
