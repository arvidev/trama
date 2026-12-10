<!-- Generated from https://trama.arvidev.com/docs/first-screen/export/; edit the site. -->

# Export the screen

The export turns the screens into the files the app reads. For now the files go into the assets of the app, so the first screen needs no server.

## Run the export

**Quick:**

At the root of the app:

```bash
dart run trama_cli:trama export --out assets/trama
```

**Good practices:**

From `foo/`: the export runs in the package of the screens and writes into the assets of the app.

```bash
cd screens
dart run trama_cli:trama export --out ../app/assets/trama
cd ..
```

[`trama export`](https://trama.arvidev.com/tools/cli/export/) finds the classes of `lib/` that extend `TramaModule` and writes one folder per namespace. `dart run trama_cli:trama` runs the command from the dev dependency, with no global install.

```text
trama: 1 screen exported to assets/trama/foo (3 files written, 0 removed)
trama: summary: 1 new, 0 changed, 0 removed, 0 unchanged; 612 bytes
  + foo/home (612 bytes)
  new requirements: component column@1, component filledButton@1, component text@1, expr@1, sdui@1
```

## Declare the assets

In the `pubspec.yaml` of the app, list both folders of the namespace:

`pubspec.yaml`:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/trama/foo/
    - assets/trama/foo/files/
```

**Check:** `assets/trama/foo/manifest.json` exists, and `assets/trama/foo/files/` has a `home.<hash>.json`.

Run the export again after every change to a screen: the app only sees what was exported.

## Next

[Configure the app](https://trama.arvidev.com/docs/first-screen/app/)

Source: https://trama.arvidev.com/docs/first-screen/export/
