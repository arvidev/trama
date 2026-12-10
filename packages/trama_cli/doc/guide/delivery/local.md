<!-- Generated from https://trama.arvidev.com/docs/delivery/local/; edit the site. -->

# A local server for tests

A server on your machine that behaves like a remote one: it asks for a token, takes a publication and serves the screens. For tests, with your app or in CI, before any real infrastructure exists.

> **Only for tests:** It runs with keys made for your machine and listens only on `127.0.0.1`. In production the screens come from your own server.

It needs Docker with Compose. It comes inside `trama_cli`: there is nothing else to download.

## 1. Start it

At the root of the project (the app, or `foo/` with good practices):

```bash
dart run trama_cli:trama server up
```

```text
trama: wrote local_server/ (keys in local_server/.env)
 Container trama-local-trama-1 Healthy
 Container trama-local-storage-1 Healthy
 Container trama-local-gateway-1 Healthy
trama: the local server is up at http://127.0.0.1:7370
  screens:  http://127.0.0.1:7370/trama/<namespace>/manifest.json
  publish:  trama deploy --local http://127.0.0.1:7370
  a token:  trama server token
```

The first [`trama server up`](https://trama.arvidev.com/tools/cli/server/) copies the server into the project. The files are yours to change; the next runs keep them:

```text
local_server/
  .env                 the port and the keys of this machine (out of git)
  .gitignore
  README.md
  docker-compose.yml   storage, trama, gateway
  gateway/             the gateway: one port, faults for tests
  trama_server/        the trama server, built into an image
```

`local_server/.env`:

```text
# The port of the gateway on this machine.
TRAMA_LOCAL_PORT=7370

# The tokens the app sends (HS256): `trama server token` signs one.
TRAMA_JWT_HS256_SECRET=…
TRAMA_JWT_ISSUER=trama-local
TRAMA_JWT_AUDIENCE=trama-local-app

# The key of the publish API: `trama deploy --local` reads it from here.
TRAMA_PUBLISH_KEY=…

# The keys of the storage.
TRAMA_S3_ACCESS_KEY_ID=trama-local
TRAMA_S3_SECRET_ACCESS_KEY=…
```

## 2. Publish the screens

```bash
dart run trama_cli:trama export --out build/trama
dart run trama_cli:trama deploy --local http://127.0.0.1:7370
```

```text
trama: published foo (12 files, 12 new) to http://127.0.0.1:7370/trama/foo/manifest.json
```

[`trama deploy`](https://trama.arvidev.com/tools/cli/deploy/) sends the files first and the manifest last, with the publish key of `local_server/.env`. Running it again sends only what changed (`0 new`).

## 3. Point the app at it

```bash
dart run trama_cli:trama server token
```

The token lasts 24 hours (`--hours`). The app sends it as in a real server:

```dart
TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    HttpTramaSource(Uri.parse('http://127.0.0.1:7370/trama/')),
    token: () => localToken, // printed by trama server token
  ),
  bundled: const AssetSource('assets/trama'),
)
```

Without the token the server answers `401`; with it, `200`. On the Android emulator, this machine is `10.0.2.2`, not `127.0.0.1`.

## 4. Make it fail on purpose

Headers of a request ask the gateway for a fault, to test the cache, the copy in the assets and the error screens:

|   |   |
| --- | --- |
| `x-test-latency-ms: 1500` | waits before answering |
| `x-test-status: 503` | answers that status without asking the server |
| `x-test-offline: 1` | closes the connection without an answer |
| `x-test-corrupt: 1` | adds a byte to a screen file: its SHA-256 no longer matches |
| `x-test-path: /trama/foo/` | applies the others only under this path |

`GET /__test/log` lists the requests the app made (method, path, status, `If-None-Match`, capabilities); `POST /__test/reset` clears the list.

## 5. Stop and clean

|   |   |
| --- | --- |
| `trama server status` | the services and their health |
| `trama server logs` | the last lines of the logs (`-f` to follow) |
| `trama server down` | stops it; the next `up` still has the screens |
| `trama server reset` | stops it and deletes the published screens |

## Next

[What the server serves](https://trama.arvidev.com/docs/delivery/server/)

Source: https://trama.arvidev.com/docs/delivery/local/
