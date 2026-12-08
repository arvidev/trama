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
