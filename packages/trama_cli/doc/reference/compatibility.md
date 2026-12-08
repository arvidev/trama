---
title: Compatibility and versions
description: Requirements, capabilities, candidates and the export flags that keep older app versions opening screens.
---

# Compatibility and versions

Screens change every day; apps update when their users want. trama keeps
both working together: each exported screen says what it requires, each
app knows what it can open, and the manifest keeps older versions of a
screen for older apps.

## What has a version {#what-has-a-version}

| What | Format | Where it shows |
|---|---|---|
| packages | SemVer, the six always on the same version | `pubspec.yaml` |
| document protocol | integer `sdui`: the protocol of the SDK that exported the screen | every exported screen |
| expression grammar | integer `expr`: the smallest grammar the screen needs | `requires.expr` |
| manifest format | integer `manifest` | `manifest.json` |
| components, actions, functions and services | integer `version` per spec, `1` by default | `requires` and `capabilities.json` |

Raise the `version` of a spec (the `int get version` of the class of a
component or an action) when new screens depend on a change (a new
prop, a new event, a new argument). Prefer adding optional props over
changing the meaning of existing ones.

## The manifest {#the-manifest}

The export writes one manifest per module (each module has its own
namespace); the `source` of a screen is the file of its class:

```json
{
  "manifest": 1,
  "namespace": "shop",
  "package": "shop_screens",
  "screens": [
    {
      "id": "shop/order_details",
      "source": "lib/orders/order_details_screen.dart",
      "params": {"orderId": {"required": true, "type": "string"}},
      "candidates": [
        {
          "file": "files/order_details.fca6291f0326.json",
          "hash": "fca6291f032687e35c2e169c66f0aae1ed897094098bfca35479526b221608ee",
          "bytes": 9390,
          "requires": {
            "sdui": 1, "expr": 1,
            "components": {"column": 1, "shop.orderLine": 1, "text": 1},
            "actions": {"fetch": 1, "push": 1, "shop.toast": 1},
            "functions": {"isEmpty": 1, "shop.money": 1},
            "services": {"shop.orders": 1}
          }
        }
      ]
    }
  ]
}
```

- **Requirements** list the protocol, the grammar and the version of each
  component, action, function and service the screen uses (a node with a
  `fallback` does not require its component). The export writes the
  smallest `expr` the screen needs, so a screen that uses nothing new
  keeps opening in older apps.
- **Capabilities** (`registry.capabilities`) say what an app version
  supports. Their JSON is the `capabilities.json` the export reads.
- **Candidates** are the versions of a screen, newest first. The app opens
  the first one whose `requires` it satisfies
  (`entry.select(capabilities)`); `requires.missingFrom(capabilities)`
  says what is missing (`component shop.orderLine v2`). A `requires`
  category the app does not know fails closed: the candidate is not
  opened.

Files carry their hash in the name and never change; only the manifest is
rewritten. Publishing is copying the folder: the new files first, the
manifest last.

## Compatibility strategies {#compatibility-strategies}

trama does not promise a lifetime for old app versions. Each company picks
how long it serves them and when it asks for an update; these pieces are
all optional and combine:

| Strategy | What it solves | How to turn it on |
|---|---|---|
| Candidates by capabilities (default) | an old app opens the newest version of a screen it supports | `--previous` with `--keep <n>`; nothing in the app |
| Versioned storage | the manifest keeps, for each app version still served, the newest candidate it opens, and nothing else | `--previous` with `--keep-for caps/app-3.1.json,caps/app-4.0.json`; deleting a file frees that version's candidates on the next export |
| Compatibility gate | CI fails before publishing a manifest that takes from a served version a screen it opened | `--require-compatible` (exit code `3`, nothing written) with `--capabilities` or `--keep-for` |
| Server negotiation | a back end of your own chooses the candidate of each app | the app reads through `CapabilitiesHeader`; the server answers with `manifest.select(capabilities)` |
| Node fallback | a screen uses a new component and still opens, with the same candidate, in apps without it | `Fallback(child:, fallback:)` in the DSL, `"fallback"` in the JSON |
| Bundled copy | no network, or no compatible candidate remotely | `bundled:` (assets shipped in the binary) |
| Forced update | nothing the app opens is left | `errorBuilder` and `onError` receive a `TramaLoadError` of kind `version` with `missing`; the app shows its update screen |

### 1. Write the capabilities of each release {#1-write-the-capabilities-of-each-release}

Each app release writes what it opens. At the root of the app:

```bash
trama capabilities                       # capabilities/<version of pubspec.yaml>.json
trama capabilities --app-version app-4.0 --out ../caps
```

`trama capabilities` generates `.dart_tool/trama/capabilities_test.dart`,
which calls `buildTrama()` of `lib/trama/host.dart` (or `--host
<file.dart>:<function>`, a function without arguments that returns the
`TramaFlutter` or its registry), and runs it with `flutter test` (without
`pub get` and the test assets when the packages are resolved). A test
of your own can do the same with
`jsonEncode(registry.capabilities.toJson())`. Commit the files: the folder
of capabilities is the list of app versions you still serve.

### 2. Export against them in CI {#2-export-against-them-in-ci}

```bash
trama export --out build/trama \
  --previous published/shop/manifest.json \
  --keep-for caps/app-3.1.json,caps/app-4.0.json \
  --require-compatible \
  --summary summary.md
```

- `--previous` is the manifest published before (download it from the
  CDN). The export keeps its older candidates whose requirements differ,
  even one with the same file: raising the `version` of a spec without
  changing a screen gives the same file with more requirements, and the
  apps that opened it keep opening the older entry.
- `--keep <n>` keeps up to `n` candidates per screen (5 by default);
  `--keep-for` instead keeps the newest candidate and the newest one each
  listed version opens, and nothing else.
- `--capabilities` only reports, per screen, which candidate each listed
  version opens.
- `--require-compatible` fails with exit code `3`, writing nothing, when a
  listed version opened a screen of the previous manifest and would open
  no candidate of it now (`lost-screen`).
- Without it, the warning `requires-grew` names each listed version that
  opened a screen and would open no candidate of it now.
- Without any app version listed, `requires-grew` guesses: it warns when
  the newest candidate needs more than the published one and no kept
  candidate covers it, as if the apps had exactly what the published
  candidate asked for. List the released versions with `--capabilities` to
  hear only about real losses.

The compatibility report looks like:

```text
trama: compatibility with 2 app versions:
  shop/order_details
    app 2.0: newest, fca6291f0326
    app 1.0: no candidate; missing component shop.orderLine v1, service shop.orders v1
```

A GitHub Actions job for the screens package:

```yaml
jobs:
  screens:
    runs-on: ubuntu-latest
    defaults: {run: {working-directory: screens}}
    steps:
      - uses: actions/checkout@v4
      - uses: dart-lang/setup-dart@v1
      - run: dart pub get
      - run: dart analyze --fatal-warnings
      - run: dart test
      - run: curl -fsSL https://cdn.example.com/trama/shop/manifest.json -o published.json
      - run: >
          dart run trama_cli:trama export --out build/trama --previous published.json
          --keep-for caps/app-1.0.json,caps/app-2.0.json --require-compatible
          --summary summary.md
      - if: github.event_name == 'pull_request'
        run: gh pr comment ${{ github.event.number }} --body-file summary.md
      - if: github.ref == 'refs/heads/main'
        run: aws s3 sync build/trama/shop s3://my-cdn/trama/shop
```

If you commit the export instead (bundled screens), run
`trama check --out <assets>` in CI.

### 3. Fall back inside a screen {#3-fall-back-inside-a-screen}

```dart
Fallback(
  child: Rating(stars: const .literal(4)),
  fallback: const Text('4 / 5'),
)
```

The component of `child` is not required by the manifest, and the export
reports `unknown-component` as a warning instead of an error. One
candidate serves both old and new apps.

### 4. Ask for an update {#4-ask-for-an-update}

When no candidate opens and there is no bundled copy, loading fails with a
`TramaLoadError` of kind `ErrorKind.version`, whose `missing` lists what
the app lacks:

```dart
TramaScreen(
  'shop/home',
  errorBuilder: (context, error) =>
      error is TramaLoadError && error.kind == ErrorKind.version
          ? const UpdateAppView()
          : const RetryView(),
)
```

## Server negotiation {#server-negotiation}

When a back end of your own serves the manifests, it can answer each app
with the candidate it opens. The app sends the hash of its capabilities:

```dart
final registry = (TramaWidgets()..use(materialComponents)).freeze();
final trama = TramaFlutter(
  registry: registry,
  remote: CapabilitiesHeader(
    HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
    registry.capabilities,
  ),
);
```

Every manifest request carries `x-trama-capabilities: <hash>`, the
`Capabilities.hash` (SHA-256 of the capabilities JSON with sorted keys and
no spaces). A Dart server indexes the capabilities files of its released
versions by that hash:

```dart
final released = [
  for (final file in Directory('caps').listSync().whereType<File>())
    Capabilities.fromJson(jsonDecode(file.readAsStringSync()) as Map<String, Object?>),
];
final byHash = {for (final app in released) app.hash: app};

Manifest manifestFor(Manifest published, String? hash) {
  final app = byHash[hash];
  return app == null ? published : published.select(app);
}
```

`select` leaves each screen with the candidate that app opens, or only the
newest one when it opens none (so the app reports what it lacks). A server
in another language validates the files with the JSON Schemas of
`trama export --manifest-schema` and `--capabilities-schema`, and applies
the same rule: the first candidate whose `requires` the app satisfies,
where a `requires` key it does not know means the candidate does not open.

### A back end that requires a token {#back-end-with-a-token}

When `bff.example.com` only answers signed-in users, wrap the source in a
`BearerAuthSource`. It asks the app for the current token before every
read and sends it as `authorization: Bearer <token>`; it composes with
`CapabilitiesHeader` in either order:

```dart
final registry = (TramaWidgets()..use(materialComponents)).freeze();
final trama = TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    CapabilitiesHeader(
      HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
      registry.capabilities,
    ),
    token: () => auth.accessToken,  // null when signed out: no header
    onUnauthorized: auth.refresh,   // runs once on a 401
  ),
);
```

The server checks the token and answers `401 Unauthorized` when it is
missing, expired or invalid. `HttpTramaSource` turns the `401` into a
`SourceUnauthorized`; `BearerAuthSource` then calls `onUnauthorized` once
(concurrent reads share that call), asks for the token again and retries
the read once. A second `401` is a failed read like any other: the app
opens the cached manifest, then the bundled copy, and the
`SourceUnauthorized` is in the `attempts` of `ScreenLoaded` or
`TramaLoadError`. A source of your own (over `package:http` on the web)
throws `SourceUnauthorized` on a `401`, or passes `isUnauthorized:` to
recognize its own error. `header:` and `scheme:` change the header name
and the `Bearer` prefix.

The token only travels in the request: it is not in `SourceUnauthorized`,
in the observations, in the logs or in the cache. The token goes with the
screen files too; when they are served by a public CDN, have the back end
redirect those reads instead of caching them per user.

## When the protocol changes {#when-the-protocol-changes}

The SDK reads only the protocol it was built with; there are no converters
from older formats. When trama moves to a new protocol, update the screens,
export them with the new SDK and keep publishing the older manifest folder
(or the older candidates, with `--keep-for`) for the app versions you
still serve, or ask those users to update. New features come through
`requires`, not through a new `sdui`.

What trama itself promises between versions is in
[Stability](./stability.md).
