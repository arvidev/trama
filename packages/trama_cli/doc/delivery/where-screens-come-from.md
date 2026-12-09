---
title: Where screens come from
description: How the files of trama export reach the app (bundled in the assets, from a CDN or from trama_server), who publishes them and what stays in the app.
---

# Where screens come from

Until here the app read the screens from its own assets, so a new screen
still needed a new build of the app. This section moves the files out of
the app: you publish them, and installed apps load the new version.
**At the end of this page** you know the three places an app reads
screens from and which setup fits you; the next pages set each one up.

The app never compiles a screen. The base_sdui exports its screens to one
manifest and a few JSON files per namespace, and the app reads those
files while it runs.

```mermaid
flowchart LR
  base["base_sdui<br/>TramaScreens"] -->|"trama export<br/>(CI)"| files["manifest.json + files/<br/>per namespace"]
  files -->|"store build"| bundled[("bundled<br/>app assets")]
  files -->|"publish"| remote[("remote<br/>CDN or trama_server")]
  remote --> app["base_app<br/>TramaFlutter"]
  bundled --> app
  app <--> cache[("cache<br/>between runs")]
```

## The three sources {#the-three-sources}

`TramaFlutter` reads files by path (`shop/manifest.json`,
`shop/files/home.<hash>.json`) through three sources:

- **`remote`**: where the export is published (a CDN, a server);
- **`bundled`**: the copy in the app assets, opened when the remote fails
  or has no version this app can open;
- **`cache`**: manifests and files kept between runs.

On Android, iOS and desktop, `package:trama_core/io.dart` has ready
adapters:

```dart
import 'dart:io';

import 'package:trama_core/io.dart';

TramaFlutter buildTrama(Directory cacheDir, List<int> cacheKey) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: TramaDev.sourceOr(
    HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  ),
  bundled: const AssetSource('assets/trama'),
  // The key comes from the platform keystore: see
  // delivery/loading-and-cache.md#encrypted-cache.
  cache: StorageCache(
    FileStorage(Directory('${cacheDir.path}/trama')),
    key: cacheKey,
  ),
);
```

On the web, write a `TramaSource` over `package:http`. The loading order
and the hash check are in
[Loading, cache and fallback](./loading-and-cache.md).

## Three setups {#setups}

The same app grows through three setups without changing the screens:

| Setup | The app reads | A new screen reaches users | Fits |
|---|---|---|---|
| Bundled only | `assets/trama/` | with the next store release | trying trama, screens that change with the app |
| Bundled + CDN | a bucket or CDN, then the cache, then the assets | after a publish, no store release | public screens, marketing, flows you tune often |
| Bundled + [trama_server](../tools/server.md) | the server with a token (`BearerAuthSource`), then the cache, then the assets | after a publish to the server | screens only signed-in users should download |

The bundled copy stays in every setup: it is what a fresh install opens
offline, and the fallback when the remote source fails.

## Who publishes {#who-publishes}

The screens package (the **base_sdui**) exports and publishes, usually
in CI. When several teams write screens, each in its own package, it is
still the only publisher: it aggregates the packages of the teams and
one CI run sends every namespace ([Architecture](../architecture.md),
in section 5).

- Every namespace has its own `manifest.json`; file names carry their
  hash, so a screen that did not change keeps its file, and a publish
  that changed one team's screens changes nothing for the others.
- Two modules can never share a namespace: the export fails.
- The export keeps older candidates of each screen for app versions that
  cannot open the newest one ([Compatibility](../reference/compatibility.md)).

How to publish: [Publish to a CDN](../guides/publishing.md) and
[trama_server](../tools/server.md).

## The bundled copy {#bundled-copy}

The app ships a copy of the screens in `assets/trama/` for the first
launch offline. When the base_sdui lives in the same repository, its
export writes there. When it lives in another repository, the CI of the
app downloads the live folder of each namespace (the `manifest.json` and
the files it lists) into `assets/trama/<namespace>/` before the store
build.

## While you develop {#while-you-develop}

In a debug build, `TramaDev.sourceOr` takes the place of the remote
source: the screens come from the base_sdui linked to the app, exported
again in memory on every hot reload, or from the server of `trama dev`.
Nothing of it is left in release builds. See
[Live edits](../app/live-edits.md).

## Next {#next}

[Loading, cache and fallback](./loading-and-cache.md): the order in
which the app tries the three sources, and the cache between runs.
