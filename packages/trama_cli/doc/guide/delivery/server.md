<!-- Generated from https://trama.arvidev.com/docs/delivery/server/; edit the site. -->

# What the server serves

The app reads two kinds of files, by plain HTTP `GET`. Any server that returns the files of `trama export` works: a bucket, a CDN, a static host or a server of your own.

## The requests

With `HttpTramaSource(Uri.parse('https://screens.example.com/trama/'))`, to open `foo/details`:

```text
GET https://screens.example.com/trama/foo/manifest.json
GET https://screens.example.com/trama/foo/files/details.d06f12b838c1.json
```

The folder is the `--out` of the export, as it is: publishing is copying it.

## The answers

| Answer | What the app does |
| --- | --- |
| `200` | uses the body; a manifest with an `ETag` is asked again with `If-None-Match` |
| `304` | keeps the manifest it has |
| `401` | not authorized: see [Authentication](https://trama.arvidev.com/docs/delivery/auth/) |
| `404` | not found; the next place (cache, assets) is tried |

Publish the files first and the manifest last: a manifest never points to a file that is not there yet. The files are named by their hash, so they never change and old ones can stay for older apps.

## A server that chooses for each app

A server of your own can answer each app with only the candidates it opens. The app tells which app it is with `CapabilitiesHeader`, which sends the header `x-trama-capabilities` (the hash of the capabilities of that app) with every manifest request:

```dart
final registry = (TramaWidgets()..use(materialComponents)).freeze();

TramaFlutter(
  registry: registry,
  remote: CapabilitiesHeader(
    HttpTramaSource(Uri.parse('https://screens.example.com/trama/')),
    registry.capabilities,
  ),
)
```

On a Dart server, the capabilities files of the released apps ([Versions of the app](https://trama.arvidev.com/docs/delivery/versions/)) and `Manifest.select` give the answer; a header it does not know gets the whole manifest:

`negotiation.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:trama_flutter/trama_flutter.dart';

/// The capabilities of every released app, by the hash the app sends.
Map<String, Capabilities> releasedApps(Directory folder) => {
  for (final file in folder.listSync().whereType<File>())
    if (Capabilities.fromJson(
          jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
        )
        case final app)
      app.hash: app,
};

/// The manifest an app gets: only the candidates it opens.
Manifest manifestFor(
  Manifest published,
  Map<String, Capabilities> released,
  String? header,
) => switch (released[header]) {
  final app? => published.select(app),
  null => published,
};
```

In another language, [`trama export --manifest-schema`](https://trama.arvidev.com/tools/cli/export/) writes the JSON Schema of the manifest.

## Next

[Authentication](https://trama.arvidev.com/docs/delivery/auth/)

Source: https://trama.arvidev.com/docs/delivery/server/
