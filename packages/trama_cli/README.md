# trama_cli

The `trama` executable of [trama](https://github.com/arvidev/trama), a
Server-Driven UI SDK for Flutter: it creates projects, exports and checks
the screens of a screens package, serves them to the running app while you
edit them, writes the capabilities of an app and checks the setup.

**Documentation: [trama.arvidev.com](https://trama.arvidev.com)**

## Install

```bash
dart pub global activate trama_cli
```

Or, in a project, as a dev dependency run with `dart run trama_cli:trama`:

```yaml
dev_dependencies:
  trama_cli: ^0.0.7
```

Inside a project whose `pubspec.lock` has `trama_cli` at another version,
the global `trama` runs that version instead.

## Commands

| Command | What it does |
|---|---|
| `trama create <name>` | a new Flutter project whose screens are written with trama, ready to run |
| `trama dev` | exports the screens on every save, serves them to the app and runs `flutter run`: a saved screen shows up in the running app, keeping its state |
| `trama link` | links a base_sdui to the app in debug, out of git: `flutter run -t lib/main_dev.dart` shows every saved screen after the hot reload, with no server (`trama unlink` undoes it) |
| `trama export` | finds the modules (classes that extend `TramaModule`) anywhere in `lib/` and converts the screens they list to JSON files and a `manifest.json` per namespace |
| `trama check` | checks that the exported files are up to date and reports what the export finds, as text or JSON, including the screen classes that no module lists (`unlisted-screen`) |
| `trama capabilities` | writes what a build of the app opens to `capabilities/<version>.json` |
| `trama doctor` | checks Flutter and the pub cache on the `PATH`, the assets of the exported screens and the lint plugin, and says how to register `trama mcp` |
| `trama mcp` | an MCP server over stdio for AI agents (MCP 2026-07-28, stateless, and the earlier versions): screens, catalog, check, validate, export, problem codes, docs and the debugger of the running app |
| `trama server` | a local server of screens for tests, in Docker (storage, trama server and gateway), with keys made for this machine: `up`, `down`, `status`, `logs`, `reset`, `token`. Never for production |
| `trama deploy --local <url>` | publishes the exported screens to that local server: the files first, the manifest last |

```bash
trama create shop
cd shop
trama dev
```

Every option, the exit codes and the codes of `trama check` are in the
[tools part of the site](https://trama.arvidev.com/tools/), one page per command.

`trama create --publish s3|gcs|azure|firebase|bff` adds a script that
publishes the exported screens (the files first, the manifest last) and
rolls them back, with the official CLI of the provider or, for `bff`,
with `curl` to the publish API of
[trama_server](https://trama.arvidev.com/tools/server/), and a CI
job that runs it; see
[CI: export, check and publish](https://trama.arvidev.com/docs/teams/ci/).

> **A starting point, not a production setup.** The project template, the
> CI files and the publish script that `trama create` writes are a
> minimal, functional and secure starting point for initial usability
> tests. Review and adapt their security, authentication, storage, keys
> and operations to your company. The repository is public and you use it
> at your own risk: the trama project takes no responsibility for
> protecting your screens or data (keeping people outside your company
> from downloading your screens to reuse them elsewhere is your job).

## AI agents

`trama mcp` gives an agent the tools of trama, to write screens and to
debug the running app (state, breakpoints, eval); register it in the MCP
client with `{"command": "trama", "args": ["mcp", "--project",
"<project>"]}` (`trama doctor` prints the entry). The folder
[`skills/`](skills) has skills that teach an agent to write screens;
`trama create --skills` copies them into a new project.

The CLI sends no telemetry and uses the network only through the tools it
runs (`dart`, `flutter`).
