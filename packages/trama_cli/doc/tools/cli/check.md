<!-- Generated from https://trama.arvidev.com/tools/cli/check/; edit the site. -->

# trama check

Checks that the exported screens in `--out` match the screens, and writes nothing.

## Synopsis

```text
trama check [--format text|json] [export options]
```

```bash
dart run trama_cli:trama check --out ../app/assets/trama
```

```text
trama: output up to date in ../app/assets/trama/foo (1 screen)
trama: output up to date in ../app/assets/trama/bar (1 screen)
```

## Description

The same as `trama export --check`, and it takes the options of the export except `--watch`. Besides the files, it reports what the export finds in the screens: the contracts of the catalog, repeated ids, navigation to a screen of the namespace that is not exported, requirements that grew since the published manifest and classes that extend `Screen` but no module lists. Errors fail; warnings are only reported.

## Options

| Option | What it does |
| --- | --- |
| `--format text\|json` | `text` (default) prints what `trama export --check` prints; `json` prints one object: `{"version": 1, "exitCode": ..., "problems": [...]}`. |

## Exit codes

|   |   |
| --- | --- |
| `0` | up to date |
| `1` | out of date |
| `2` | invalid screen |
| `3` | an app version lost a screen (`--require-compatible`) |
| `64` | usage error |
| `70` | the generated script did not compile |

## Used in

[CI: export, check and publish](https://trama.arvidev.com/docs/teams/ci/)

Source: https://trama.arvidev.com/tools/cli/check/
