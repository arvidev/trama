---
title: 8. Publish the screens
description: Export the screens to a CDN, read them in the app with a cache, keep older app versions working and check everything in CI.
---

# 8. Publish the screens

**Goal:** change the screens of the installed app without a new store
release, without breaking the app versions people still have.

## Read the screens from a CDN {#read-the-screens-from-a-cdn}

So far the app reads the screens bundled in its assets. Point it to the
folder you will publish, and keep a copy on disk. In `app/`:

```bash
flutter pub add trama_core path_provider
```

Then `app/lib/trama/host.dart`:

```dart title="app/lib/trama/host.dart"
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:tasks_contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../backend.dart';
import 'badge.dart';
import 'toast.dart';

/// Where the published screens live: the folder `trama export` writes.
final cdn = Uri.parse('https://cdn.example.com/trama/');

/// The composition root of the app: what the screens may use and where
/// they come from. The screens come from [cdn], are kept in [cacheDir]
/// and fall back to the copy in `assets/trama`. Under `trama dev`,
/// `TramaDev.sourceOr` reads them from the computer instead.
TramaFlutter buildTrama({TramaService? api, Directory? cacheDir}) =>
    TramaFlutter(
      registry:
          (TramaWidgets()
                ..use(materialComponents)
                ..component(const ComponentDefinition(tasksBadge, badge))
                ..action(const ActionDefinition(showToast, toast))
                ..service(tasksApi, api ?? FakeBackend()))
              .freeze(),
      remote: TramaDev.sourceOr(
        HttpTramaSource(cdn, timeout: const Duration(seconds: 10)),
      ),
      bundled: const AssetSource('assets/trama'),
      cache: cacheDir == null
          ? null
          : StorageCache(FileStorage(Directory('${cacheDir.path}/trama'))),
      pageRoute: (page, settings) => MaterialPageRoute(
        settings: settings,
        builder: (_) => Scaffold(
          appBar: AppBar(),
          body: SafeArea(child: page),
        ),
      ),
    );
```

And `main` in `app/lib/main.dart`:

```dart
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await getApplicationSupportDirectory();
  runApp(App(trama: buildTrama(cacheDir: support)));
}
```

- **`remote`** is where the published screens live. `HttpTramaSource`
  sends `If-None-Match` and reuses what did not change.
- **`cache`** keeps manifests and files between runs, and deletes the
  files that no manifest lists any more.
- **`bundled`** is the copy inside the app: it opens offline on the first
  run, and when no remote version fits this app.
- **`TramaDev.sourceOr`** still swaps the CDN for `trama dev` in debug
  builds.

`HttpTramaSource` and `FileStorage` use `dart:io`: Android, iOS and
desktop. On the web, write a `TramaSource` over `package:http`.

## Export and upload {#export-and-upload}

```bash
cd screens
trama export --out build/trama
```

```text
trama: 4 screens exported to build/trama/tasks (9 files written, 0 removed)
trama: summary: 4 new, 0 changed, 0 removed, 0 unchanged; 14770 bytes
  + tasks/home (4264 bytes)
  + tasks/list (3039 bytes)
  + tasks/new_task (3256 bytes)
  + tasks/task_sheet (4211 bytes)
```

Upload `build/trama/tasks/` to `https://cdn.example.com/trama/tasks/`:
the files first (each screen with its `.map.json`, the source map the
DevTools read), `manifest.json` last. Each file has its hash in its name
and never changes; only the manifest is rewritten. Use a copy that does
not delete: older files stay for older apps.
[Publish to a CDN](../guides/publishing.md) has ready-made scripts for S3,
Google Cloud Storage, Azure Blob Storage and Firebase Hosting, with
rollback (`trama create --publish`).

## Write what each release opens {#write-what-each-release-opens}

Before each store release, write what that build of the app can open. In
`app/`:

```bash
trama capabilities
```

```text
trama: wrote capabilities/0.1.0+1.json
```

The name is the `version` of `app/pubspec.yaml`. Commit the file: the
folder `app/capabilities/` is the list of app versions you still serve.

## The next export {#the-next-export}

Say app 0.2.0 raises `tasks.toast` to `version: 2`, with a new optional
argument, and the home uses it. App 0.1.0 is still on many phones. Export
against the published manifest and both releases:

```bash
curl -fsSL https://cdn.example.com/trama/tasks/manifest.json -o published.json
trama export --out build/trama --previous published.json \
  --keep-for ../app/capabilities/0.1.0+1.json,../app/capabilities/0.2.0+2.json \
  --require-compatible
```

```text
trama: compatibility with 2 app versions:
  tasks/home
    0.1.0+1: older #1, 5713e4190c7c (newest needs action tasks.toast v2)
    0.2.0+2: newest, cfea18369527
```

- **`--previous`** reads the published manifest, so its older candidates
  can stay.
- **`--keep-for`** keeps the newest candidate of each screen and the
  newest one each listed version opens, nothing else. App 0.1.0 keeps
  opening the older home; app 0.2.0 opens the new one.
- **`--require-compatible`** fails, writing nothing, when a listed version
  would lose a screen it opened. With `--keep 1` in place of `--keep-for`,
  the same export stops:

```text
trama: 1 screen was lost by app versions that opened them; nothing was written:
  0.1.0+1: tasks/home has no candidate it opens; missing action tasks.toast v2
```

Its exit code is `3`, so a CI job stops before the upload.

## Check before each commit {#check-before-each-commit}

The bundled copy must match the screens. In `screens/`:

```bash
trama check --out ../app/assets/trama
```

```text
trama: output up to date in ../app/assets/trama/tasks (4 screens)
```

When it is stale, it lists each file (`files/home.cfea18369527.json is
missing`) and exits with `1`; `--format json` prints the same problems
for tools. The `.github/workflows/trama.yml` that `trama create` wrote
runs the analyzer, `trama check`, the tests and, once
`app/capabilities/` has files, the compatibility gate.

## What you see {#what-you-see}

A release build reads the manifest from the CDN and keeps what it
downloads in its cache. Without network, it opens the cached copy; on a
first run offline, the bundled one. Publish a change of a screen: the app
reads the manifest again after `manifestMaxAge` (5 minutes by default)
and shows the new version the next time the screen loads, with no store
release. App 0.1.0 keeps opening the older home. An app that opens no
candidate of a screen shows its bundled copy, or else the `errorBuilder`
of `TramaScreen`, where you can ask the user to update.

## Go further {#go-further}

- Candidates, capabilities and every strategy: [Compatibility and versions](../guides/compatibility.md).
- The loading order, the hash check and the cache: [The Flutter app](../guides/flutter-app.md#loading-cache-and-fallback).
- Every option and exit code: [CLI reference](../reference/cli.md#trama-export).
