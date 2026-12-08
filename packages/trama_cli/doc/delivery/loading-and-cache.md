---
title: Loading, cache and fallback
description: How the app picks the version of a screen it can open, keeps manifests and files between runs, encrypts the cache and sends a token to a back end that requires one.
---

# Loading, cache and fallback

What happens between `TramaScreen('shop/home')` and the document on the
screen: which source is read, what is kept, which version is chosen and
what happens when the network fails. The three sources are introduced in
[Where screens come from](./where-screens-come-from.md).

## How a screen is loaded {#loading-cache-and-fallback}

```mermaid
flowchart TD
  start["TramaScreen('shop/home')<br/>repository.load(shop/home)"] --> mem{"manifest of shop in memory,<br/>younger than manifestMaxAge?"}
  mem -->|yes| cand
  mem -->|no| remote{"remote<br/>shop/manifest.json"}
  remote -->|read| saved["saved in the cache"] --> cand
  remote -->|fails| cached["the cache<br/>last manifest seen"] --> cand
  cand["candidate: the newest one whose<br/>requires fit registry.capabilities"] --> hit{"file in the cache?<br/>shop/files/home.#lt;hash#gt;.json"}
  hit -->|yes| doc["the screen"]
  hit -->|no| fetch["remote file<br/>SHA-256 checked, saved in the cache"] --> doc
  cand -.->|"nothing usable"| bundled["the same over bundled<br/>manifest and files"]
  bundled -.->|"still nothing"| err["TramaLoadError<br/>kind load, or version with missing"]
```

- The cache is encrypted (AES-256-GCM) with a key the app keeps in the
  platform keystore; see [The encrypted cache](#encrypted-cache).
- Files are named by their hash and never change, so the cache never
  serves a stale screen; only the manifest is read again
  (`manifestMaxAge`, 5 minutes by default). `StorageCache` keeps the
  `ETag` of each manifest, so the first read of a new run of the app sends
  `If-None-Match` and a `304` keeps the cached manifest without
  downloading it (`HttpTramaSource` answers it with
  `SourceResponse.notModified` and no bytes).
- A screen that needs a component, action, function or service version
  the app lacks is skipped for an older candidate (the export keeps them),
  then for the bundled copy.
- `repository.expire()` forgets the manifests in memory (pull to refresh,
  after a deploy); `repository.load(id)` preloads a screen.
- The cache is pruned: right after a new manifest is saved in the cache,
  the repository deletes the cached files this app no longer needs. It
  keeps, for each screen of each cached manifest, the candidate this app
  selects with its capabilities, plus the files of the screens loaded
  since the app started. There is no size limit, and the bundled copy is
  never touched. Pruning never deletes a file a load is about to read and
  never fails a load: a failure reaches the observers as an
  `ErrorReported` of kind `load`. Turn it off with
  `TramaFlutter(pruneCache: false)` (or `TramaRepository(pruneCache:
  false)`) and call `repository.prune()` yourself, which returns the
  deleted hashes.
- Concurrent loads of the same screen share one read.
- Observers see `ScreenLoaded` (with its `origin`: remote, cache or
  bundled) and `ScreenLoadFailed`.
- `capabilities:` of `TramaFlutter` pretends to be an older app (tests);
  `repository:` replaces `remote`, `bundled` and `cache` with a ready
  `TramaRepository`.

To ask for an update when nothing opens, look for the `version` kind:

```dart
errorBuilder: (context, error) =>
    error is TramaLoadError && error.kind == ErrorKind.version
        ? const UpdateAppView()
        : const RetryView(),
```

How long old app versions are served is a choice of each company; see
[Compatibility and versions](../reference/compatibility.md).

### The encrypted cache {#encrypted-cache}

:::warning A starting point, not a production setup

The encrypted cache and `BearerAuthSource` are secure defaults for
initial usability tests, not a complete security design. Review and
adapt key storage, authentication and logout to your company; you use
them at your own risk, and the trama project takes no responsibility for
protecting your screens or data.

:::

`StorageCache` encrypts every manifest, screen file and `ETag` before it
reaches the `TramaStorage`, with AES-256-GCM: a random nonce on every
write, and the storage key bound to the value, so an entry copied under
another key does not open. Only the values are encrypted; the keys
(`trama.cache/file/<sha256>`) are not. The repository checks the SHA-256
of each file on the decrypted bytes, as before.

It needs a 32-byte key, passed as an argument. Generate it once, on the
first run, and keep it in the platform keystore (Keychain on iOS and
macOS, Keystore on Android), for instance with
[`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage),
which your app adds itself:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

Future<List<int>> cacheKey() async {
  const keystore = FlutterSecureStorage();
  final stored = await keystore.read(key: 'trama.cache.key');
  if (stored != null) return base64Decode(stored);
  final key = EncryptedStorage.newKey();
  await keystore.write(key: 'trama.cache.key', value: base64Encode(key));
  return key;
}

final dir = await getApplicationCacheDirectory();
final trama = TramaFlutter(
  registry: registry,
  remote: HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  cache: StorageCache(
    FileStorage(Directory('${dir.path}/trama')),
    key: await cacheKey(),
  ),
);
```

- **Never put the key in the source code**, in `--dart-define`, in an
  asset or next to the cache: anyone with the app binary or the disk
  would read it.
- **No key** throws an `ArgumentError` at once, saying how to pass one.
  `StorageCache(storage, encrypt: false)` keeps the bytes in plain text
  (tests, a storage that already encrypts); a key with `encrypt: false`
  is refused, so the choice is never ambiguous.
- **Wrong key, tampered bytes, a plain text cache of 0.0.2**: the value is
  a miss. It is deleted and the repository reads the remote source (then
  the bundled copy) as if the cache were empty. It never throws and never
  hands back the stored bytes, so an app upgraded from 0.0.2, or one whose
  keystore was wiped, just downloads the screens again.
- **Rotation**: pass the new key as `key:` and the old ones as
  `previousKeys:`. Writes use the new key; a value only an old key opens
  is returned and written again with the new key. Drop an old key once
  the cache had time to move (a release later): what is still under it is
  a miss, and is downloaded again.
- **Logout**: `await cache.clear()` deletes every manifest, `ETag` and
  file of the cache; `trama.repository?.expire()` forgets the manifests
  kept in memory; and `HttpTramaSource.clearEtags()` (keep a reference to
  the source) forgets the `ETag`s and bytes it keeps in memory, so a
  `304` of the next user never gets the bytes read for the last one.

`EncryptedStorage` is the decorator `StorageCache` uses, and it takes the
same `key:` and `previousKeys:`. Wrap the storage of `PersistedState`
with it to encrypt the persisted state too:
`PersistedState(EncryptedStorage(storage, key: key), keys: ['cart'])`.

### A back end that requires a token {#authenticated-source}

When the manifests come from a back end that only answers signed-in
users, wrap the source in a `BearerAuthSource`. Before every read it asks
`token` for the current token and sends `authorization: Bearer <token>`
(`header:` and `scheme:` change both); without a token it sends no
header. On a `401` (`SourceUnauthorized`) it runs `onUnauthorized` once,
asks for the token again and retries the read once; a second `401` is a
failed read, and the cache and the bundled copy answer instead.

```dart
final trama = TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
    token: () => auth.accessToken,
    onUnauthorized: auth.refresh,
  ),
  cache: StorageCache(storage, key: await cacheKey()),
);
```

The token stays in the request: it never reaches the observers, the
logs, the errors or the cache. See
[Server negotiation](../reference/compatibility.md#back-end-with-a-token) to combine
it with `CapabilitiesHeader`.
