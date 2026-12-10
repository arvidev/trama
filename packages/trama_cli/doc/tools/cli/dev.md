<!-- Generated from https://trama.arvidev.com/tools/cli/dev/; edit the site. -->

# trama dev

Exports the screens on every save, serves them to the app in debug and runs `flutter run`.

## Synopsis

```text
trama dev [--port 7357] [--no-run] [-- <flutter run args>]
```

```bash
dart run trama_cli:trama dev
```

```text
trama: serving app/assets/trama at http://localhost:7357 (the app reads http://localhost:7357); save a screen to see it in the app
trama: demo/home (0.4 s)
```

## Description

Runs at the root of the project. Each save exports the screen again (into the assets of the app) and serves it; the app reads it when it reads its screens through `TramaDev.sourceOr(...)`. `--no-run` only exports and serves, for an IDE that runs the app itself with `--dart-define=TRAMA_DEV_URL=http://localhost:7357` (the breakpoints of the VS Code extension need its debug session). In a release build `TramaDev.sourceOr` is the source you passed.

## Options

| Option | What it does |
| --- | --- |
| `--port` | the port of the server of the screens; default 7357 |
| `--[no-]run` | runs `flutter run` in the app; default on |

## Used in

[Develop app and screens together](https://trama.arvidev.com/docs/teams/dev/)

Source: https://trama.arvidev.com/tools/cli/dev/
