# Tramarket: the integration test bed and reference app of trama

Tramarket is an invented grocery delivery marketplace. Its screens are
written with the trama DSL, exported to JSON, published to trama_server
through its publish API, kept in an S3 bucket, served behind the token of
the sign-in and rendered by a Flutter app: the way a real team would ship
them, on this machine. It is the most complete example of the repository
and the place where the SDK is tested end to end, on a simulator.

```text
                 ┌─ Docker ──────────────────────────────────────────────────────┐
app (iOS) ──HTTP──► gateway :8790 ─┬─ /trama, /publish ──► trama   (trama_server) │
                 │                 │                          └──► storage (S3)   │
                 │                 └─ /api ──────────────────► market (JSON API)  │
                 └────────────────────────────────────────────────────────────────┘
screens/ ──trama export──► build/cdn/market ──scripts/trama_publish.sh──► /publish
screens_legacy/ ─────────► build/legacy/market (the release before app 2.0)
                           app/assets/trama (the copy bundled in the app)
```

- **storage**: SeaweedFS, an S3-compatible object storage, with the bucket
  `tramarket-screens` (any S3 service would do: Amazon S3, R2, MinIO).
  Its admin UI is on http://localhost:8792.
- **trama**: trama_server with `TRAMA_STORAGE=s3`. It checks the HS256
  token of the sign-in, lists only `market/login` before it
  (`trama/access.yaml`), negotiates by app version with
  `app/capabilities/` and takes the publications of `./run.sh deploy`.
- **market**: the JSON API. Its sign-in issues the token both services
  accept.
- **gateway**: the only port the app knows. A request without `x-test-*`
  headers just goes through; the tests add them to inject faults.

## Folders

| Folder | What it is |
|---|---|
| `contracts/` | `market_contracts`: the specs the screens may use besides the basic catalog (`market.productCard`, `market.deliveryEta`, `market.mapPreview`, `market.toast`, `market.signIn`, `market.signOut`, `market.money`, the service `market.api`) and their DSL |
| `screens/` | `market_screens`, namespace `market`. Each screen is a class in the folder of its feature (`lib/account/`, `lib/cart/`, `lib/catalog/`, `lib/home/`, `lib/orders/`, `lib/feedback/`, as `lib/catalog/product_screen.dart`), and `lib/market_module.dart` (`MarketModule`) lists them with the catalog of the contracts. The screens: login, home (with two `Defer` parts), catalog (search, filters, sort, a cursor `feed`, pull to refresh), product, cart (shared state and a `HostSlot`), checkout (form, date picker, native map picker, exit guard), orders (`feed` and a bottom sheet with another screen), order detail (dialog), profile card (a fragment of a native page) and feedback |
| `screens_legacy/` | `market/product` as app 1.0 shipped it, before `market.deliveryEta` (`lib/product_screen.dart`, listed by its own `MarketModule`). Its export plays the manifest published before, so the export keeps a candidate app 1.0 still opens |
| `server/` | `market_server`: the rules of the API (`MarketBackend`, pure Dart, which signs users in with HS256 tokens), the API over `dart:io` (`MarketApiServer`, `bin/api.dart`), the gateway with the `x-test-*` faults (`Gateway`, `bin/gateway.dart`), the screens in memory for the tests without Docker (`ScreenStore`), and the `Dockerfile` of both executables |
| `trama/access.yaml` | the access rules of trama_server: before sign-in only `market/login`, with a token the whole namespace |
| `scripts/trama_publish.sh` | the publish script `trama create --publish bff` writes for CI, for the namespace `market`: `./run.sh deploy` uses it |
| `docker-compose.yml` | the four services: `storage` (SeaweedFS), `trama` (trama_server, built from `packages/trama_server`), `market` and `gateway` |
| `app/` | `market_app`, the Flutter app (iOS). `lib/src/host.dart` is the composition root (the signed-in user reaches every screen as `env.user` through `TramaFlutter(envListenable:)`, the cart is a `TramaSharedState` above the `MaterialApp`), `lib/src/pages/` the native pages |
| `app/capabilities/` | what app 1.0 and app 2.0 open, written by `test/capabilities_test.dart` (or `trama capabilities`) |
| `app/test/` | widget tests with the API and the screens in memory: no simulator, no Docker |
| `app/integration_test/` | the integration tests, on a simulator against the Docker services |

## Run it

Requirements: Flutter 3.50 through fvm, Docker, Xcode with the iPhone 17
simulator.

To test the app yourself:

```bash
./run.sh project              # Docker up, screens deployed, the app on the simulator (trama dev)
./run.sh project --deployed   # the same, the screens from trama_server
./run.sh project-stop         # takes it all down
```

The login opens filled with `ada@tramarket.test` / `correct-horse-42`
(`--dart-define=MARKET_EMAIL` and `MARKET_PASSWORD`, read only by debug
builds; `grace@tramarket.test` / `battery-staple-7` also works). A saved
screen shows up in the app. `r`, `R` and `q` go to Flutter; quitting the
app leaves the back end up for the next run.

To stop on the breakpoints of the screens (`screens/lib`), use VS Code:
the trama extension stops on them only inside the debug session of VS
Code, never in a `flutter run` of a terminal.

1. Install the trama extension (`packages/trama_vscode`, see the
   [VS Code page](../packages/trama_cli/doc/tools/vscode.md)) and open
   the root of the repository in VS Code.
2. Run and Debug, **Tramarket**, F5. Its pre-launch task
   (`./run.sh project --vscode`, in `.vscode/tasks.json`) brings the back
   end up, deploys, boots the simulator and runs `trama dev --no-run`;
   then VS Code runs the app with `TRAMA_DEV_URL`.
3. Put a breakpoint on a line with a step, as
   `screens/lib/catalog/catalog_screen.dart:132`
   (`onChanged: products.refresh()`), and type in the search of the
   catalog. Lines that are not steps (a `state(...)`, the layout) never
   stop.
4. Edit and save the screen: trama dev exports it again with its source
   map, the app shows it, and the breakpoints follow the new lines.

**Tramarket: screens from trama_server** runs the app against the
published screens instead (after an edit: the task **Tramarket: deploy**,
then a hot restart). **Tramarket: stop** takes the back end down. The
`deviceId` of `.vscode/launch.json` is the simulator of `run.sh`
(`DEVICE`): change both for another one.

The tests:

```bash
./run.sh            # up, deploy, unit tests, integration tests, down
```

Or step by step:

```bash
./run.sh up         # builds and starts the four services, then deploys
./run.sh deploy     # exports the screens and publishes them to trama_server
./run.sh unit       # dart test in server/ and screens/, flutter test in app/
./run.sh device     # the integration tests (up and deployed); DEVICE=<udid> picks the simulator
./run.sh down       # takes the services down, with the data of the bucket
```

`run.sh` boots the simulator if it is off and shuts it down at the end only
in that case. Every key in `docker-compose.yml` and `run.sh` is a local
test value: never reuse them.

## The deploy

`./run.sh deploy` does what a release pipeline does:

1. `screens_legacy/` exports into `build/legacy`: the release published
   while app 1.0 was the newest version;
2. `screens/` exports into `build/cdn` with
   `--previous build/legacy/market/manifest.json --keep-for
   app/capabilities/app-1.0.json,app/capabilities/app-2.0.json
   --require-compatible`: `market/product` keeps two candidates, the newest
   one (with `market.deliveryEta`) and the one app 1.0 opens;
3. `screens/` exports into `app/assets/trama`, the bundled copy. `dart test`
   in `screens/` fails when it is out of date (`trama check`);
4. `scripts/trama_publish.sh publish` uploads the files of `build/legacy`
   and commits its manifest, then does the same with `build/cdn`, through
   the publish API of trama_server (`/publish/market/...`, with the publish
   key). trama_server keeps the history: `sh scripts/trama_publish.sh
   history`, `rollback`, `current` work too, with `TRAMA_SERVER_URL` and
   `TRAMA_PUBLISH_KEY` set as in `run.sh`.

## The gateway

| Path | Goes to |
|---|---|
| `/trama/<namespace>/manifest.json`, `/trama/<namespace>/files/<file>` | trama_server: the screens, with `authorization: Bearer <token>`; without a token only `market/login` |
| `/publish/<namespace>/...` | trama_server: the publish API, with the publish key |
| `POST /api/auth/login` | the API: `{email, password}`, `200 {token, user}` or `422 {message, errors}` |
| `GET /api/products?q=&category=&sort=&cursor=&limit=` | the API: `{items, next, total}`, the cursor is `c<offset>` |
| `GET /api/products/<id>`, `/api/categories`, `/api/home/recommendations`, `/api/me` | the API: the catalog and the profile |
| `GET /api/cart`, `POST /api/cart/items`, `PATCH /api/cart/items/<id>`, `DELETE /api/cart` | the API: the cart of the user |
| `GET /api/orders`, `POST /api/orders`, `GET /api/orders/<id>`, `POST /api/orders/<id>/cancel` | the API: the orders (`422` with field errors, `409` for a delivered one) |
| `GET /__test/log`, `POST /__test/reset` | the gateway: the `/trama` and `/api` requests since the reset; the reset also puts sessions, carts and orders back |
| `GET /healthz` | the gateway |

Every `/api` path but the login needs `authorization: Bearer <token>`; the
app adds it with a service middleware for the API and `BearerAuthSource`
for the screens, and screens never see it.

Faults are headers of the request they apply to, so a test says what it
wants in the request itself and nothing is left on the server:

| Header | Effect |
|---|---|
| `x-test-latency-ms: 1500` | waits before answering |
| `x-test-status: 503` | answers this status without asking the service |
| `x-test-offline: 1` | closes the connection without an answer |
| `x-test-corrupt: 1` | appends a byte to a screen file: its SHA-256 no longer matches |
| `x-test-path: /trama/market/files/login.` | applies the others only to paths that start with it |

```bash
curl -i -H 'x-test-status: 503' http://localhost:8790/trama/market/manifest.json
```

In the integration tests `server.faults = TestFaults(...)` makes every
request of the app carry them (`MarketHost(requestHeaders:)`), and
`server.publishRelease2()` publishes a new `market/home` through the
publish API; the next `server.reset()` rolls it back.

## What the tests cover

| Test | Where |
|---|---|
| first load from trama_server (only the login screen before sign-in), a manifest read again is a `304` (also on the next start, with the ETag kept in the cache), the cache when the server is down, the bundled copy on a fresh install offline, a file with a wrong SHA-256 refused, the candidate of each app version, negotiation by capabilities hash in trama_server, the cache pruned after a release published through the publish API | `integration_test/scenarios/loading.dart` |
| login with client validators and `422` under the fields, deferred parts and a sheet, catalog paging with a cursor, filters, search and pull to refresh, product to shared cart to checkout (date picker, dropdown, radio group) to orders and an order sheet with a dialog, a `422` of the checkout and the exit guard, trama to native and back (map picker, map component, `HostSlot`), native to trama and back (fragment with `dispatch`, `write`, `emit`, a trama bottom sheet), `500`s handled by the screens, an unhandled one in `onError`, latency | `integration_test/scenarios/flows.dart` |
| no observer, log line or error sees the password or the token | `integration_test/scenarios/redaction.dart` |
| the same flows with the API and the screens in memory, the capabilities files trama_server negotiates with | `app/test/` |
| the screens export without diagnostics, run in a `TramaSession`, the bundled copy is up to date | `screens/test/` |
| the API rules, the tokens (trama_server accepts them; expired, signed out and forged ones are refused), the releases in memory and the gateway with its faults | `server/test/` |
| the S3 storage of trama_server: the signature, a fake S3 server and, with `TRAMA_S3_TEST_ENDPOINT`, a real one | `packages/trama_server/test/s3_storage_test.dart` |
