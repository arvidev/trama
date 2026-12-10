<!-- Generated from https://trama.arvidev.com/tools/cli/create/; edit the site. -->

# trama create

Creates a Flutter project whose screens are written with trama, ready to run.

## Synopsis

```text
trama create <name> [--layout three|single] [--ci github|gitlab|none]
             [--org <com.example>] [--platforms <ios,android,...>]
             [--sample shop] [--publish s3|gcs|azure|firebase|bff] [--skills]
```

```bash
dart pub global activate trama_cli
trama create demo --layout three --ci none
```

```text
trama: creating demo (three packages (app, contracts, screens), None)
trama: flutter create
trama: dart format
trama: flutter pub get
trama: exporting the screens

Created demo. Run the app:
  cd demo
  dart run trama_cli:trama dev
```

## Description

A shortcut for what section 2 of the docs does by hand. `--layout three` writes a pub workspace with `app/`, `contracts/` and `screens/`; `--layout single` writes one package with `lib/trama/contracts` and `lib/trama/screens`. Both come with a first screen, a component and an action of the app, the lint on and the screens already exported. Without a terminal, `--layout` and `--ci` are required.

## Options

| Option | What it does |
| --- | --- |
| `--layout three\|single` | three packages in a workspace, or one package |
| `--ci github\|gitlab\|none` | a CI file that checks the screens |
| `--org, --platforms` | as in `flutter create` |
| `--sample shop` | adds a sample with a fake API, a form and fragments |
| `--publish <provider>` | adds `scripts/trama_publish.sh` (files first, the manifest last, rollback) and, with `--ci`, a publish job: a starting point to review |
| `--skills` | adds the skills for AI agents to `.claude/skills` |

## Used in

[First screen: create the projects](https://trama.arvidev.com/docs/first-screen/projects/)

Source: https://trama.arvidev.com/tools/cli/create/
