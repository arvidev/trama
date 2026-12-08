# Tramarket: the integration test bed and reference app of trama

Tramarket is an invented grocery delivery marketplace. Its screens are
written with the trama DSL, exported to JSON, published by a server in
Docker and rendered by a Flutter app, the way a real team would ship them.
It is the most complete example of the repository and the place where the
SDK is tested end to end, on a simulator, against a real HTTP server.

```text
screens/ ──trama export──► build/cdn/market ──► server (Docker, :8790) ──HTTP──► app (iOS)
screens_legacy/ ─────────► (the manifest published before app 2.0)          ▲
                           app/assets/trama (bundled copy) ─────────────────┘
```

## Folders

| Folder | What it is |
|---|---|
| `contracts/` | `market_contracts`: the specs the screens may use besides the basic catalog (`market.productCard`, `market.deliveryEta`, `market.mapPreview`, `market.toast`, `market.signIn`, `market.signOut`, `market.money`, the service `market.api`) and their DSL |
| `screens/` | `market_screens`, namespace `market`. Each screen is a class in the folder of its feature (`lib/account/`, `lib/cart/`, `lib/catalog/`, `lib/home/`, `lib/orders/`, `lib/feedback/`, as `lib/catalog/product_screen.dart`), and `lib/market_module.dart` (`MarketModule`) lists them with the catalog of the contracts. The screens: login, home (with two `Defer` parts), catalog (search, filters, sort, a cursor `feed`, pull to refresh), product, cart (shared state and a `HostSlot`), checkout (form, date picker, native map picker, exit guard), orders (`feed` and a bottom sheet with another screen), order detail (dialog), profile card (a fragment of a native page) and feedback |
| `screens_legacy/` | `market/product` as app 1.0 shipped it, before `market.deliveryEta` (`lib/product_screen.dart`, listed by its own `MarketModule`). Its export plays the manifest published before, so the export keeps a candidate app 1.0 still opens |
| `server/` | `market_server`: the in-memory back end (`MarketBackend`), the published screens with two releases (`ScreenStore`) and the `dart:io` server with its controls (`MarketServer`), plus the `Dockerfile` |
| `app/` | `market_app`, the Flutter app (iOS). `lib/src/host.dart` is the composition root (the signed-in user reaches every screen as `env.user` through `TramaFlutter(envListenable:)`, the cart is a `TramaSharedState` above the `MaterialApp`), `lib/src/pages/` the native pages |
| `app/capabilities/` | what app 1.0 and app 2.0 open, written by `test/capabilities_test.dart` (or `trama capabilities`) |
| `app/test/` | widget tests with the server in memory: no simulator, no Docker |
| `app/integration_test/` | the integration tests, on a simulator against the Docker server |

## Run everything

Requirements: Flutter 3.50 through fvm, Docker, Xcode with the iPhone 17
simulator.

```bash
./run.sh            # export, server up, unit tests, integration tests, server down
```

Or step by step:

```bash
./run.sh export     # build/cdn (what the server publishes) and app/assets/trama
./run.sh up         # export and start the server on http://localhost:8790
./run.sh unit       # dart test in server/ and screens/, flutter test in app/
./run.sh device     # the integration tests (server up); DEVICE=<udid> picks the simulator
./run.sh down
```

`run.sh` boots the simulator if it is off and shuts it down at the end only
in that case. Run the app by hand with the server up:

```bash
cd app && fvm flutter run --dart-define=MARKET_SERVER=http://localhost:8790
```

Sign in with `ada@tramarket.test` / `correct-horse-42` (or
`grace@tramarket.test` / `battery-staple-7`).

## The export

`run.sh export` does what a release pipeline does:

1. `screens_legacy/` exports into `build/legacy`: the manifest published
   while app 1.0 was the newest version;
2. `screens/` exports into `build/cdn` with
   `--previous build/legacy/market/manifest.json --keep-for
   app/capabilities/app-1.0.json,app/capabilities/app-2.0.json
   --require-compatible`: `market/product` keeps two candidates, the newest
   one (with `market.deliveryEta`) and the one app 1.0 opens;
3. `screens/` exports into `app/assets/trama`, the bundled copy. `dart test`
   in `screens/` fails when it is out of date (`trama check`).

## The server

`docker compose up` builds `server/Dockerfile` and mounts `build/cdn` and
`app/capabilities`.

| Path | What it does |
|---|---|
| `GET /trama/<path>` | the exported files, with an `ETag` and `304` for `If-None-Match`. A manifest asked with `x-trama-capabilities` (the app wraps its source in `CapabilitiesHeader`, `MarketHost(negotiate: true)`) keeps, for each screen, the candidate that app version opens, from the files of `app/capabilities` |
| `POST /api/auth/login` | `{email, password}`: `200 {token, user}` or `422 {message, errors}` |
| `GET /api/products?q=&category=&sort=&cursor=&limit=` | `{items, next, total}`, the cursor is `c<offset>` |
| `GET /api/products/<id>`, `/api/categories`, `/api/home/recommendations`, `/api/me` | the catalog and the profile |
| `GET /api/cart`, `POST /api/cart/items`, `PATCH /api/cart/items/<id>`, `DELETE /api/cart` | the cart of the user |
| `GET /api/orders`, `POST /api/orders`, `GET /api/orders/<id>`, `POST /api/orders/<id>/cancel` | the orders (`422` with field errors, `409` for a delivered one) |
| `POST /__control` | `{"latencyMs": 1500}`, `{"apiStatus": 500, "apiPath": "/products"}`, `{"tramaStatus": 503}`, `{"offline": true}` (the connection closes without an answer), `{"release": 2}` (a new `market/home`), `{"corrupt": ["market/login"]}` (bytes that do not match the SHA-256) |
| `POST /__control/reset`, `GET /__control/log`, `GET /__control/health` | put everything back, the requests since the reset, health |

Every `/api` path but the login needs `authorization: Bearer <token>`; the
app adds it with a service middleware, and screens never see it.

## What the tests cover

| Test | Where |
|---|---|
| first load from the server, a manifest read again is a `304` (also on the next start, with the ETag kept in the cache), the cache when the server is down, the bundled copy on a fresh install offline, a file with a wrong SHA-256 refused, the candidate of each app version, server negotiation by capabilities hash, the cache pruned after a new release | `integration_test/scenarios/loading.dart` |
| login with client validators and `422` under the fields, deferred parts and a sheet, catalog paging with a cursor, filters, search and pull to refresh, product to shared cart to checkout (date picker, dropdown, radio group) to orders and an order sheet with a dialog, a `422` of the checkout and the exit guard, trama to native and back (map picker, map component, `HostSlot`), native to trama and back (fragment with `dispatch`, `write`, `emit`, a trama bottom sheet), `500`s handled by the screens, an unhandled one in `onError`, latency | `integration_test/scenarios/flows.dart` |
| no observer, log line or error sees the password or the token | `integration_test/scenarios/redaction.dart` |
| the same flows with the server in memory, the capabilities files | `app/test/` |
| the screens export without diagnostics, run in a `TramaSession`, the bundled copy is up to date | `screens/test/` |
| the API rules, the releases of the screens, the negotiation and the HTTP server | `server/test/` |
