## 0.0.7

- `trama server`: brings up, in Docker, a local server for tests: storage (SeaweedFS), `trama_server` and a gateway that can inject failures (`x-test-*` headers). Subcommands `up`, `down`, `status`, `logs`, `reset` and `token`. Everything it needs ships in the package (`server/`) and is copied, preconfigured and editable, to `local_server/` (`--dir`). Never for production.
- `trama deploy --local <url>`: publishes the exported screens (`build/trama` by default) to that local server, the files first and the manifest last, sending only what changed.
- `trama mcp` follows the stateless MCP protocol (2026-07-28): no `initialize`, `server/discover`, and the protocol version and capabilities in `_meta` of each request. Older clients that send `initialize` keep working. It is built on `mcp_dart` (replaces `dart_mcp`).
- The debugger tools of `trama mcp` take an `app` handle (returned by `trama_connect`), so one agent can work with more than one running app.
- `doc/`, the documentation `trama_docs` searches, is new: every page of the new site as Markdown, plus the public API from the doc comments. The search ranks the guide above the API pages.
- The links of the README point to the new documentation site.

## 0.0.6

- No changes of its own; released with trama 0.0.6.

## 0.0.5

- `trama dev --no-run`: exports and serves the screens without running `flutter run`, so an IDE runs the app in its own debug session with `TRAMA_DEV_URL` (the VS Code extension stops on the breakpoints of the screens only in that session).

## 0.0.4

- New `trama link [<base_sdui>]` and `trama unlink`: in the folder of a Flutter app, link a base_sdui in debug and out of git. It writes `lib/main_dev.dart` (`TramaDev.link` with the `TramaScreens`, then the `main` of the app) and, when the app cannot import the base_sdui yet, a marked `dependency_overrides` entry in `pubspec_overrides.yaml` (refused when that file is in git), adds both to `.gitignore` and runs `flutter pub get`. `flutter run -t lib/main_dev.dart` shows every saved screen after the hot reload, with no server.
- `trama export` (and `check`, `dev`, `create`) starts from the `TramaScreens` of the package when it declares one: it exports exactly its modules, those of the micro_sdui it depends on by path or git included, and scans their `lib/` so a screen of a micro_sdui that no module lists is an `unlisted-screen` error (its `source` is its `package:` URI); the source maps point into their files, relative to the base_sdui. A second `TramaScreens`, or one that cannot be created with `Name()`, is reported. Without one, nothing changes.
- `trama dev`: an app with screens packages in its folders exports only the ones that declare a `TramaScreens` when any does, and watches the `lib/` of their micro_sdui.
- `trama create` declares `<Prefix>Screens` next to the module; the README of the project shows `trama link`, and the `.gitignore` of three packages ignores `app/lib/main_dev.dart` and `pubspec_overrides.yaml`.
- Docs restructured around the roles of a project (base_app, micro_module, micro_app, base_sdui, micro_sdui and the contracts): new pages `architecture.md`, `app/modules.md`, `app/flutter-and-trama.md`, `app/live-edits.md`, `delivery/where-screens-come-from.md` and `delivery/loading-and-cache.md`; the sidebar separates the trama ↔ app side from the trama ↔ API/CDN side; `integrate.md` and `reference/flutter-app.md` keep only the app side; monolith, monorepo and multirepo say where each role lives. Same in pt-BR.

## 0.0.3

- New `example/README.md`: `create`, `dev`, `export`, `check`, `capabilities` and `--publish bff`.
- New `trama create --publish bff`: `scripts/trama_publish.sh` publishes to `trama_server` through its publish API with `curl`: every file but the source maps with an idempotent `PUT --data-binary`, then the manifest; and `rollback [<id>]`, `history` and `current`. Settings: `TRAMA_SERVER_URL`, `TRAMA_PUBLISH_KEY` (handed to curl on stdin, never printed nor on a command line) and `TRAMA_NAMESPACE`. Plain `http://` is refused beyond localhost unless `TRAMA_ALLOW_HTTP=true`; a failure prints the `error`, `message` and `details` of the server.
- The GitHub and GitLab publish jobs for `bff`: the secret `TRAMA_PUBLISH_KEY` and the variable `TRAMA_SERVER_URL`, with no cloud CLI (curl; `alpine:3` on GitLab).
- The files `trama create` writes (CI files, publish script, README) and its output say they are a minimal starting point for usability tests, to review and adapt, used at your own risk.
- Docs: new page `tools/server.md` (trama_server); the publishing guide has the `bff` provider; `reference/flutter-app.md` has "The encrypted cache", "A back end that requires a token" and "Named routes"; `reference/compatibility.md`, `reference/services.md` and `integrate.md` follow the 0.0.3 security changes; every infrastructure tool says it is a starting point. The pt-BR site has the server page and the updated pages.

## 0.0.2

- Docs restructured. The pages in `doc/` (the site, and what `trama mcp` searches) follow one order: `intro.md` and `getting-started.md`, `packages.md`, `tools/` (CLI, lint, DevTools, VS Code, AI agents), `reference/` (screens and modules, state and expressions, the three kinds of props, actions, components, contracts, navigation, services, forms and lists, the Flutter app, the expression language, the protocol, compatibility, testing, stability, Dart API), `integrate.md` and short recipes in `guides/`. Contracts have a page of their own with a complete example on both sides and what happens when the app lacks a component. Every sample uses the typed DSL. The tutorials and the "by hand" pages are folded into the guides; `trama_docs` pages moved (`docs/reference/forms-and-lists.md`, `docs/tools/cli.md`). The skills write the typed DSL.
- The example of `trama-forms` (`references/fields.md`) writes the typed DSL: `DropdownMenuItem(value: .literal('S'), ...)`, validators with `.literal` texts and `isNull`.
- The CI of `trama create` (GitHub and GitLab) only analyzes and tests: the `flutter build web --no-tree-shake-icons` step is gone, to save CI minutes. The README of the project still documents `--no-tree-shake-icons` for the builds of the app.
- The templates and the sample write the typed DSL: constants as `.literal(x)`, `isNotNull`, typed validators and `money(Value<num?>)`.

Breaking: `trama create` writes typed contracts.

- The contracts template and the sample write the badge, the card and `ShowToast` with text props (`String`, read with `r.requireText`/`r.text`, written with `w.text`, built with `s.text`); the handler reads `action.message` as the final text. Screens pass an expression as the whole text with `.asText`. The docs (component, action, DSL, integration) and the skills describe the three kinds of props.

Breaking: no folder convention; modules are found anywhere in `lib/`.

- `trama export`, `trama check`, `trama dev` and the `trama mcp` tools scan the whole `lib/` of the package (recursively) for the classes that extend `TramaModule` and `Screen`, directly or through other classes of the package, part files included. The generated `.dart_tool/trama/export.dart` creates every module with its constructor without arguments and calls `runExport` with the classes and their files. `lib/screens/`, `lib/trama/screens/`, `final screen`, the `_` helper files and `lib/catalog.dart` are no longer special.
- A class that extends `Screen` and that no module lists fails `trama export` and `trama check` with `unlisted-screen` (exit code 2). A private module, or one whose constructor needs arguments, is a usage error (exit code 64). Several modules per package export to one folder per namespace.
- `trama dev` and `trama mcp` take as a screens package a package whose `lib/` declares a `TramaModule`; `trama dev` watches the whole `lib/`.
- `trama_screens` (MCP) lists the `modules` and the screen classes of each package; `screensFolder` is gone.
- `trama create` writes the module (`<namespace>_module.dart`) next to `home.dart` (`HomeScreen`); the three-package layout keeps the screens in `screens/lib/`. The template test also plans the module with `planModule`.

Breaking: `trama create` writes the component and the action of the contracts as class pairs.

- The contracts template declares `<Prefix>Badge` (a `TramaWidget`) and `ShowToast` (a `TramaAction`) and lists them with `specOf`/`actionSpecOf`; the app gets `<Prefix>BadgeBuilder` and `ShowToastHandler` (`registry.node`, `registry.handler`); the sample card is `<Prefix>Card` with its builder. Screens write `ShowToast(message: ...)`.
- The generated README documents `flutter build ... --no-tree-shake-icons` and the error without it; the GitHub and GitLab CI templates build the app for the web with the flag.
- `trama_catalog` (MCP) explains that icons are code points instead of counting icon names.

## 0.0.1

First public release.

- The `trama` command: `create`, `dev`, `export`, `check` and `mcp`.
- `trama create --publish` generates publish scripts and pipelines for S3, GCS, Azure and Firebase.
- `trama mcp` serves tools for AI agents to write screens and to debug a running app; `trama create --skills` adds skills for them.
