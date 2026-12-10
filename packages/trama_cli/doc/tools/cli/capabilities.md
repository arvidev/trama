<!-- Generated from https://trama.arvidev.com/tools/cli/capabilities/; edit the site. -->

# trama capabilities

Writes what the registry of the app has: `capabilities/<version>.json`.

## Synopsis

```text
trama capabilities [--host <file:function>] [--app-version <version>] [--out <dir>]
```

```bash
dart run trama_cli:trama capabilities --host lib/app_registry.dart:appRegistry --app-version app-2.0
```

```text
trama: wrote capabilities/app-2.0.json
```

## Description

Runs at the root of the app. It generates `.dart_tool/trama/capabilities_test.dart`, which calls the function of `--host`, and runs it with `flutter test`. The file lists the protocol, the expression grammar and the version of each component, action, function and service of the registry; the export reads it with `--capabilities` and `--keep-for`.

## Options

| Option | What it does |
| --- | --- |
| `--host=<file:function>` | The function that builds the `TramaFlutter` of the app, or its registry, without arguments. Default: `lib/trama/host.dart:buildTrama`. |
| `--app-version=<version>` | The name of the file, without `.json`. Default: the version in `pubspec.yaml`. |
| `--out=<dir>` | The folder of the capabilities files. Default: `capabilities`. |

## Used in

[Versions of the app](https://trama.arvidev.com/docs/delivery/versions/)

Source: https://trama.arvidev.com/tools/cli/capabilities/
