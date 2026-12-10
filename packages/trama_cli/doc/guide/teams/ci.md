<!-- Generated from https://trama.arvidev.com/docs/teams/ci/; edit the site. -->

# CI: export, check and publish

The CI of the screens has two jobs: check every change, and publish the screens of `main` without taking a screen from any released app.

## Check

| Command | What it guards |
| --- | --- |
| `dart pub upgrade bar_screens` | a multirepo: the export has the newest commit of each micro_sdui |
| `dart analyze`, `dart test` | the code and the [tests of the screens](https://trama.arvidev.com/docs/screens/testing/) |
| [`trama check --out ../app/assets/trama`](https://trama.arvidev.com/tools/cli/check/) | the copy in the assets of the app matches the screens; exit code 1 when it does not |

```text
trama: summary: 0 new, 1 changed, 0 removed, 0 unchanged; 100 bytes (-8)
  ~ foo/home (108 → 100 bytes)
run: trama export --out ../app/assets/trama
```

## Publish

The export runs over the published manifest, keeping the candidates each released app opens ([Versions of the app](https://trama.arvidev.com/docs/delivery/versions/)); `--require-compatible` stops it before anything is written. Then the folder goes to your storage, the files first and the manifest last ([What the server serves](https://trama.arvidev.com/docs/delivery/server/)).

## A GitHub Actions example

For the monorepo of this section. `published/` is the manifest currently live and `publish.sh` is the copy to your storage: both depend on your infrastructure.

`.github/workflows/screens.yml`:

```yaml
name: screens

on:
  push:
    branches: [main]
  pull_request:

jobs:
  check:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: screens
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      # A multirepo: the newest screens of every micro_sdui.
      - run: dart pub upgrade bar_screens
      - run: dart analyze --fatal-warnings
      - run: dart test
      # The copy in the assets of the app matches the screens.
      - run: dart run trama_cli:trama check --out ../app/assets/trama

  publish:
    needs: check
    if: github.event_name == 'push'
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: screens
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - run: dart pub upgrade bar_screens
      # Every released app keeps opening its screens, or nothing is written.
      - run: |
          dart run trama_cli:trama export --out build/publish \
            --previous published/foo/manifest.json \
            --keep-for "$(ls ../app/capabilities/*.json | paste -sd, -)" \
            --require-compatible
      # Your storage: the files first, the manifest last.
      - run: ./publish.sh build/publish
```

## The CI of the app

At each release, the app writes its capabilities ([`trama capabilities`](https://trama.arvidev.com/tools/cli/capabilities/)) and exports the screens into its assets before `flutter build ... --no-tree-shake-icons`.

Source: https://trama.arvidev.com/docs/teams/ci/
