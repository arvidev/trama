# trama_flutter example

Most apps that adopt server-driven UI keep their native Flutter pages and
add server screens next to them. This example shows that mix in one
journey of four pages, with a value handed back at each step:

```text
 ┌──────────────────────────┐  openTramaScreen('journey/offer',
 │ 1. Start                 │      params: {customer, pricePerSeat})
 │    native Flutter        │ ─────────────────────────────────────┐
 └──────────────────────────┘                                      ▼
              ▲                              ┌──────────────────────────────┐
              │ Do.pop('offer ← …')          │ 2. journey/offer             │
              └───────────────────────────── │    SDUI from the server      │
                                             │    (JSON from a fake CDN)    │
                                             └──────────────────────────────┘
                    Do.pushNamed('/flutter-details', │      ▲ Navigator.pop(
                     arguments: {...}, into: ...)    │      │   'details ← …')
                                                     ▼      │
                                             ┌──────────────────────────────┐
                                             │ 3. /flutter-details          │
                                             │    native Flutter            │
                                             └──────────────────────────────┘
                     push(TramaScreen.document(      │      ▲ Do.pop(
                       TramaDocument.parse(          │      │   'local form: …')
                         Screen(...).toJson())))     ▼      │
                                             ┌──────────────────────────────┐
                                             │ 4. local/receipt_email       │
                                             │    SDUI built on the device  │
                                             └──────────────────────────────┘
```

At the end, the Start page shows the way back:
`Start ← offer ← details ← local form: ada@example.com`.

## Run it

Requires Flutter 3.50 (Dart 3.14). The repository pins it in `.fvmrc`, so
with [fvm](https://fvm.app):

```bash
fvm flutter run
```

Runs on iOS, Android, macOS and web (`-d chrome`). Every app bar says which
step you are on and whether it is native or SDUI.

## The journey, file by file

Read them in this order.

| File | Step | What it shows |
|---|---|---|
| `lib/main.dart` | | `runApp(JourneyApp(trama: createJourneyTrama()))` |
| `lib/journey/journey_trama.dart` | setup | The composition root: `TramaFlutter` with `materialComponents`, the fake CDN as `remote`, `StorageCache(MemoryStorage())`, a `LoggingObserver`, `onRoute` for `/flutter-details` and `pageRoute` with a loading placeholder |
| `lib/journey/journey_app.dart` | setup | `TramaScope` above the `MaterialApp` |
| `lib/journey/start_page.dart` | 1 | Native page. `openTramaScreen(context, 'journey/offer', params: ...)` and shows what comes back |
| `screens_journey/lib/screens/offer.dart` | 2 | The server screen, written with the DSL: `param`, `state`, a `DocFunction`, a `NamedAction`, `Do.pushNamed(route, arguments:, into:)` and `Do.pop(value)` |
| `assets/trama/journey/` | 2 | What `trama export` made of it: a manifest and one JSON file. This is what a server would host |
| `lib/journey/fake_cdn.dart` | 2 | `FakeCdn`, a `TramaSource` that serves `assets/trama` with a delay, so you see the placeholder while the screen "downloads" |
| `lib/journey/details_page.dart` | 3 | Native page opened by the server screen. Shows the `args`, opens the local form and pops back with its value |
| `lib/journey/local_form_screen.dart` | 4 | A screen written with the same DSL inside the app: an input with `bind`, a validation expression and `Do.pop(value)`. `TramaDocument.parse(screen.toJson())` turns it into a document on the spot |
| `lib/journey/step_frame.dart` | all | The shared `Scaffold` and the step titles |
| `test/journey_test.dart` | all | The whole journey there and back, going back without a value, the cache on the second open, and the shop opened from Start |

The server screen lives in a package of its own (`screens_journey/`)
because each screen package publishes one namespace (`journey`). The app
never imports it: it only reads the exported JSON.

## Change the server screen

While you edit, run the app with `trama dev` in this folder:

```bash
fvm dart run trama_cli:trama dev -- -d chrome
```

It exports `screens/`, `screens_promo/` and `screens_journey/` into
`assets/trama` on every save, serves that folder to the app and runs
`flutter run` (the arguments after `--` go to it). Save
`screens_journey/lib/screens/offer.dart` and the open offer shows the
change, keeping its state; a screen with a problem keeps the last good
version under a yellow warning. `lib/journey/fake_cdn.dart` and
`lib/shop/host.dart` read through `TramaDev.sourceOr`, which is the
`assets/trama` folder itself without `trama dev` and in release.

Without `trama dev`, edit the screen and export it again:

```bash
cd screens_journey
dart run trama_cli:trama export --out ../assets/trama
```

The CLI checks the screen and writes `assets/trama/journey/manifest.json`
and `assets/trama/journey/files/offer.<hash>.json`. `dart test` in
`screens_journey/` fails when `assets/trama` is out of date (it runs
`trama check`).

## Use a real CDN

Upload the contents of `assets/trama/` to any static host, then swap
`FakeCdn` for a `TramaSource` over your HTTP client. With
[`package:http`](https://pub.dev/packages/http):

```dart
import 'package:http/http.dart' as http;
import 'package:trama_flutter/trama_flutter.dart';

final class HttpSource implements TramaSource {
  HttpSource(this.baseUrl, {http.Client? client})
    : client = client ?? http.Client();

  final Uri baseUrl;
  final http.Client client;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final response = await client.get(
      baseUrl.resolve(request.path),
      headers: request.metadata,
    );
    if (response.statusCode == 404) throw SourceNotFound(request.path);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'HTTP ${response.statusCode}',
        baseUrl.resolve(request.path),
      );
    }
    return SourceResponse(
      response.bodyBytes,
      metadata: {
        if (response.headers['etag'] case final etag?) 'etag': etag,
      },
    );
  }
}

final trama = TramaFlutter(
  registry: registry,
  remote: HttpSource(Uri.parse('https://cdn.example.com/trama/')),
  bundled: const AssetSource('assets/trama'),
  cache: StorageCache(myDiskStorage),
);
```

The repository checks every file against the SHA-256 in the manifest, so
a CDN that serves a stale or broken file is caught. `bundled` is the
fallback shipped inside the app when there is no network and nothing
cached; `cache` needs a `TramaStorage` on disk to survive restarts.

When older app versions stay in use, publish with
`trama export --previous <published manifest> --keep-for
caps/app-1.0.json,caps/app-1.1.json --require-compatible`: each version
keeps the newest screens it opens, and the export fails before a version
loses one. If your back end picks the screens instead, wrap the source in
`CapabilitiesHeader(HttpSource(...), registry.capabilities)` and answer
each manifest request with `manifest.select(...)` for the capabilities of
that hash.

## The advanced example: trama shop

"More examples (advanced shop)" on the Start page opens a small shop that
uses most of the SDK. It has its own `TramaFlutter`, so it shows how two
roots live in one app. It lives in `lib/shop/`:

| Path | What it is |
|---|---|
| `lib/shop/host.dart` | `ShopHost`: the shop's composition root. A design system module (`shop.card`), a host function (`shop.money`), a host action (`shop.toast`), the `shop.api` service with an auth `ServiceMiddleware`, an analytics `ActionMiddleware`, `PersistedState` for the checkout draft, a `LoggingObserver`, remote + bundled + cache, `onEvent`, `onRoute` and `pageRoute` |
| `lib/shop/shop_app.dart` | `ShopApp` (the shop as an app, used by its tests) and `shopRoute` (the shop opened from the journey) |
| `lib/shop/shop_api.dart` | A fake REST `TramaService` with latency, errors and cancellation, and `GET /orders` in pages of a cursor |
| `lib/shop/simulated_remote.dart` | A CDN that can go offline, to see the cache and bundled fallback |
| `lib/shop/pages/` | Native pages and dialogs; the catalog page takes the controller of its screen with `TramaScreen(onController:)` and sends it `dispatch('refresh')` from the app bar |
| `contracts/` | The contracts the screens may use besides the basic catalog, with their DSL |
| `screens/` | The `shop` screens: home, counter, catalog (`fetch`, debounce), product, checkout (`form` with validators, exit guard), tasks, orders (two `feed`s in tabs, pull to refresh, search that refreshes them) |
| `screens_promo/` | `promo/banner`, from "another team", loaded by `defer` |
| `assets/bundled/` | The snapshot shipped with the app, for offline use: `shop/home` and `promo/banner` as the last export wrote them. After exporting, copy their manifest entries and files from `assets/trama`; `test/host_test.dart` fails while the snapshot is behind |
| `test/flows_test.dart`, `test/host_test.dart` | Twelve flows: loading and fallback, trama ↔ native in every direction, form validation, exit guard, `fetch`, event policies, `dispatch`/`emit`/`env`, incompatible screens, middlewares, a feed paged near the end of the list with search and tabs |

To export the shop screens, run
`dart run trama_cli:trama export --out ../assets/trama` in `screens/` and in
`screens_promo/`.

## The hybrid cart

"Hybrid page" on the Start page opens a native page with two trama
fragments in it, the way most apps mix both. It lives in `lib/hybrid/`:

| Path | What it shows |
|---|---|
| `lib/hybrid/cart_fragments.dart` | Two screens written with the DSL in the app: `Screen(shared: [cart])` in both, a `HostSlot` in the summary, a list with an id and a checkout that `emit`s |
| `lib/hybrid/cart_page.dart` | The native page: `TramaSharedScope` with a `TramaSharedState`, a badge in the app bar with `watch`, a native coupon field that `write`s the cart, `hostSlots` with a native `Chip`, `TramaScreen(onEvent:)` for the checkout and `controller.call` to scroll the list back to the top |
| `test/hybrid_test.dart` | Each direction: fragment to fragment, fragment to page, page to fragment, the slot with and without the page |

## Tests

```bash
fvm flutter test                    # journey, shop and hybrid cart, headless
cd screens_journey && dart test     # the server screen and --check
cd screens && dart test             # the shop screens and --check
cd screens_promo && dart test
fvm flutter test integration_test -d <device>   # iOS, Android or macOS
```

The widget tests (`test/`) run headless on the fake clock of
`flutter_test`: `settle` pumps until nothing moves (no transition, no
request of the `FakeService` behind `ShopApi` in flight), so they do not
depend on latencies. `screens/test/session_test.dart` runs the shop screens
without Flutter, and `test/capabilities_test.dart` writes
`capabilities/app.json`, what this app opens (`trama capabilities
--app-version app` writes the same file from the `buildTrama()` of
`lib/trama/host.dart`). The
[testing guide](https://trama.arvidev.com/docs/guides/testing/) walks through them as recipes.
`integration_test/` runs the same journeys on a simulator, an emulator or
macOS, reading the real assets with real time; Flutter does not run
integration tests on the web.

## Outside this repository

The pubspecs here use `resolution: workspace`: they resolve inside the
trama repository, against the packages next to them. To run the example
from the downloaded package, remove the `resolution: workspace` line from
`pubspec.yaml`, `contracts/pubspec.yaml` and the three `screens*/`
pubspecs; `example_contracts` is a path dependency (`contracts/`), and
`trama`, `trama_flutter` and `trama_components` then come from pub.dev.
