<!-- Generated from https://trama.arvidev.com/docs/delivery/remote/; edit the site. -->

# From the assets to a server

In section 2 the screens came from the assets, so a new screen needed a new app release. Here they come from a server: publishing new files changes the screen for every user, and the assets stay as the copy for when the server cannot answer.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## Three places, in order

|  | Where | When it is used |
| --- | --- | --- |
| 1 | `remote`: the server | always first; the manifest is kept in memory for `manifestMaxAge` (5 minutes by default) |
| 2 | `cache`: what was downloaded | when the server does not answer; files are read by hash, so a file already in the cache is never downloaded again |
| 3 | `bundled`: the assets | when neither has the screen, or has no version of it this app can open |

Every file is checked against the SHA-256 in the manifest; a file that does not match is dropped and the next place is tried.

## The setup

`HttpTramaSource` and `FileStorage` come from `package:trama_core/io.dart`: `flutter pub add trama_core`.

`trama_setup.dart`:

```dart
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

TramaFlutter buildTrama({
  required Uri server,
  required Directory cacheDir,
  required List<int> cacheKey,
}) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  // Where the screens are published.
  remote: HttpTramaSource(server),
  // The copy shipped with the app: no network, no compatible screen.
  bundled: const AssetSource('assets/trama'),
  // What was already downloaded, encrypted, kept between runs.
  cache: StorageCache(FileStorage(cacheDir), key: cacheKey),
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
);
```

## The key of the cache

`StorageCache` encrypts what it keeps, and needs a key of 32 bytes. Create it once with `EncryptedStorage.newKey()` and keep it in the keystore of the platform, never in the source code. Without a key it stops with an error; `encrypt: false` keeps the cache in plain text.

```bash
flutter pub add flutter_secure_storage path_provider
```

`cache_key.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The key of the cache: created once, kept in the keystore of the platform.
Future<List<int>> cacheKey() async {
  const keystore = FlutterSecureStorage();
  final stored = await keystore.read(key: 'trama.cache.key');
  if (stored != null) return base64Decode(stored);
  final key = EncryptedStorage.newKey();
  await keystore.write(key: 'trama.cache.key', value: base64Encode(key));
  return key;
}

/// The folder of the cache.
Future<Directory> cacheDir() async =>
    Directory('${(await getApplicationCacheDirectory()).path}/trama');
```

`main.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'cache_key.dart';
import 'trama_remote.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final trama = buildTrama(
    server: Uri.parse('https://screens.example.com/trama/'),
    cacheDir: await cacheDir(),
    cacheKey: await cacheKey(),
  );
  runApp(
    TramaScope(
      trama: trama,
      child: const MaterialApp(
        home: Scaffold(body: SafeArea(child: TramaScreen('foo/home'))),
      ),
    ),
  );
}
```

## The copy in the assets

Export into the assets before each release, as in section 2: it is what the app shows with no network on its first run. [`trama export --check`](https://trama.arvidev.com/tools/cli/export/) fails in CI when the assets are older than the screens.

## Next

[A local server for tests](https://trama.arvidev.com/docs/delivery/local/)

Source: https://trama.arvidev.com/docs/delivery/remote/
