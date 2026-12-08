---
title: The Flutter app
description: How the renderer works, the registry, middlewares and observers, loading with cache and fallback, persisted state, the inspector, errors and performance.
---

# The Flutter app

How to wire trama into an app step by step is in
[Integrate into an existing app](../integrate.md). This page explains what
happens at run time and every option of the app side.

## How the renderer works {#how-the-renderer-works}

```text
main()
 └─ TramaFlutter ─────────── built once: registry, repository, env, onRoute, pageRoute
     └─ TramaScope ────────── InheritedWidget: puts the root above MaterialApp
         └─ TramaScreen('shop/home', params: {...})
             │  1. TramaRepository.load(id)
             │       manifest (memory → remote → cache) → newest compatible candidate
             │       → file by SHA-256 (cache → remote) → bundled fallback
             │  2. TramaController(document, params, env)
             │       └─ TramaSession: state, env, params, actions, handlers
             │  3. FlutterNavigator(context of the screen) for push/pop
             └─ TramaView(controller, navigator)
                 │  runs on.init once, right after the first frame; wraps in PopScope
                 └─ TramaNodeView per node ───── expands templates, `for`, `if`
                     └─ TramaBuilder<X>.build(context, node, TramaBuildScope)
                          reads props/children/slots/bind  → the reads become dependencies
                          fires events                      → TramaSession runs the steps

 a `set` on `count` ──► the session notifies only the nodes that read `count` ──► they rebuild
```

1. **`TramaFlutter`** is the composition root: the frozen registry (what
   screens may use), the repository (where screens come from) and what
   every screen shares (`env`, error and event sinks, route builders). It
   is immutable and there is no global.
2. **`TramaScope`** puts it in the tree; everything below finds it with
   `TramaScope.of(context)`.
3. **`TramaScreen(id)`** asks the repository for the screen, opens a
   `TramaController` (which owns a `TramaSession`, the pure Dart runtime of
   one screen) and shows it.
4. **`TramaView`** renders the root node. Each node is decoded into its
   class (the `fromJson` registered for its `type`) and built by the
   `TramaBuilder` registered with it, through a `TramaBuildScope`.
5. Every prop, child, slot or `bind` a builder reads is tracked. When a
   `set` changes a state path, only the nodes that read that path rebuild.
6. When the user taps, the builder fires the event; the session runs the
   steps with the policy of the handler.

## The registry {#the-registry}

`TramaWidgets` (the `TramaRegistry` of a Flutter app) lists everything a
screen may use; see the table in
[Integrate](../integrate.md#what-the-registry-takes). Rules:

- Names of the app carry a namespace (`shop.card`, `app.toast`). Names
  without a dot belong to trama. Service names may be plain (`cards`) or
  namespaced.
- Registering a name twice throws `StateError`; `override: true` replaces
  it on purpose, once per name.
- `freeze()` returns the immutable `RegistrySnapshot` the renderer uses,
  with its catalog, its **capabilities** (what this app version can open)
  and its pipelines. The repository opens only screens whose requirements
  fit these capabilities.
- `coreWidgets` is the base without design: built-in functions, `fetch`,
  the navigation actions and the `generalDialog` presenter, `defer` and
  `builderChild`. `widgetComponents` and `materialComponents` include it.
  Use exactly one of the three, once.

## Middlewares and observers {#middlewares-and-observers}

Every middleware has the same shape, `Future<O> handle(I input, Next<I, O>
next)`: it can change the input, change the output, skip `next`, retry or
throw. The first registered is the outermost, and `Middleware.of(fn)`
builds one from a function.

| Registration | Input → output | Typical use |
|---|---|---|
| `actionMiddleware` | `ActionInvocation` → result, around every registered action (`fetch`, `push`, yours) | analytics, timing, permission, confirmation |
| `stateMiddleware` | `StateWrite` → value to store, or `StateWrite.veto` (synchronous, writes only) | masks, normalization, persistence, audit |
| `serviceMiddleware(m, service:)` | `TramaRequest` → `TramaResponse`, for one service or all | auth header, token refresh, retry, HTTP cache |
| `navigationMiddleware` | `NavigationRequest` → result | route guards, deep link rewrites, screen analytics |
| `sourceMiddleware` | `SourceRequest` → `SourceResponse`, every read of a manifest or file | CDN headers, mirrors, latency |
| `documentMiddleware` | `DocumentRequest` → `TramaDocument` | signatures, decryption, migrations |
| `observer` | everything, without changing it | logs (`LoggingObserver`), metrics |
| `validator` | `controller.validate()` and `registry.validate(document)` | rules of your team |
| `sessionHook` | runs when a session opens | `PersistedState` |

```dart
final registry = TramaWidgets()
  ..use(materialComponents)
  ..actionMiddleware(ActionMiddleware.of((call, next) async {
    final watch = Stopwatch()..start();
    try {
      return await next(call);
    } finally {
      metrics.record(call.name, watch.elapsed);
    }
  }))
  ..stateMiddleware(StateMiddleware.of((write, next) =>
      write.key == 'phone' ? next(write.withValue(digitsOnly(write.value))) : next(write)))
  ..navigationMiddleware(NavigationMiddleware.of((request, next) {
    if (request case Push(target: RouteTarget(name: '/admin')) when !user.isAdmin) {
      return Future.value(null);
    }
    return next(request);
  }))
  ..observer(LoggingObserver(debugPrint));
```

**Observers** receive a `TramaObservation`: `ScreenOpened`,
`ScreenClosed`, `ScreenLoaded`, `ScreenLoadFailed`, `ActionStarted`,
`ActionCompleted`, `ActionFailed`, `ActionCancelled`, `StateChanged`,
`EventEmitted`, `Navigated`, `ServiceRequested`, `ServiceResponded` and
`ErrorReported`. They are called synchronously and in order; an exception
of an observer becomes a `TramaError` of kind `extension` and the others
go on. New observations may arrive in a minor version: switch with a
default case.

`ServiceRequested` and `ServiceResponded` show the request as the screen
made it, before the `serviceMiddleware`s: a header a middleware adds (the
auth token) is not in them. To log what goes on the wire, log in a
service middleware, after the others.

```dart
final class Analytics implements TramaObserver {
  @override
  void observe(TramaObservation event) {
    switch (event) {
      case ScreenOpened(:final screen):
        tracker.screen(screen);
      case ActionFailed(:final name, :final errorType):
        tracker.error('$name:$errorType');
      default:
    }
  }
}
```

### Keeping personal data out of observations {#redaction}

Observations carry state, parameters, action arguments, request bodies and
error texts, and observers send them to logs, crash reporters and
analytics. trama redacts every observation once, before the first
observer gets it, and every observer gets the same copy: no observer ever
sees the raw value. A hidden value becomes `[REDACTED]`.

```text
[trama] shop/login state user = {name: Ada, password: [REDACTED]}
[trama] shop/login auth.session POST /login
[trama] shop/login error TramaError(action): refused [REDACTED]
```

What is hidden:

- **Values of picked keys**, at any depth of maps and lists: in state
  writes (also by path, as `user.password`), parameters, action arguments
  and results, event data, navigation parameters and results, request and
  response bodies, headers and query parameters. Without configuration the
  keys are `RedactKey.defaults`: password, passwd, secret, token,
  authorization, cookie, session, pin, cvv, cvc, card number, cpf, cnpj
  and otp, each with the rule that avoids the obvious false positives
  (`pin` picks `pinCode` and `userPin`, not `shipping`, `spinner` or
  `pinned`; `otp` does not pick `footprint`).
- **What the document marks**: `state(..., sensitive: true)`,
  `param(..., sensitive: true)`, the components whose spec is `sensitive`
  ([fields that take personal data](./components.md#sensitive-components))
  and `Emit.sensitive`. The marks travel in the exported document.
- **Secrets in any text**, under any key: values shaped like a JWT or a
  JWE (`eyJ...` with three or five parts) and `Bearer <value>`, in values,
  messages and error texts.

Set the keys on the registry. They replace the defaults; spread the
defaults to add to them:

```dart
registry.redactKeys([
  ...RedactKey.defaults,
  RedactKey('cpf'),                // `cpf`, `CPF`
  RedactKey.contains('email'),     // `email`, `userEmail`, `emails`
  RedactKey.startsWith('card'),    // `card`, `cardNumber`
  RedactKey.endsWith('token'),     // `token`, `accessToken`
  RedactKey.regex(r'^(cpf|cnpj)$'),
  RedactKey.where((key) => key.length == 11),
]);
```

Rules ignore case; pass `ignoreCase: false` to tell `Email` from `email`.
`RedactKey.word('card number')` picks whole words in any naming style
(`cardNumber`, `card_number`, `CARD-NUMBER`), as the defaults do.

Or set them at build time, where a `*` stands for any text. The list
replaces the defaults:

```bash
flutter build apk --no-tree-shake-icons --dart-define=trama.redactKeys=cpf,*email*,card*,*token
```

Redaction never throws: a value it cannot read, a map or list deeper than
32 levels and a map or list that contains itself become `[REDACTED]`. It
costs nothing when no observer is registered.

What it covers:

- every observation, for every observer (`LoggingObserver` and yours) and
  for the [DevTools tab](../tools/devtools.md#redaction);
- the errors given to `TramaFlutter.onError` (and `TramaSession.onError`);
- the live `state`, `env` and `params` of the [inspector](#debug-inspector)
  (`TramaSession.redactedState`, `redactedEnv`, `redactedParams`).

What it does not cover:

- the code of the app: an action handler, a `TramaService`, a builder or a
  middleware gets the real values, and what it logs is up to it;
- network layers outside trama, such as the logging interceptor of your
  HTTP client;
- crash reporters fed outside the observers and `onError`, such as a
  global `FlutterError.onError`;
- a value copied to an ordinary key: `{"value": password}` in an action
  argument is not recognized by its key. Mark the action `sensitive` or
  name the key so a rule picks it.

`onEvent` still gets the data of a sensitive `emit`, and the screen reads
its sensitive state as usual.

### Ports {#ports}

| Port | Role | Ready adapters |
|---|---|---|
| `TramaService` | the HTTP client of a named service | `HttpTramaService` (`io.dart`), `FakeService` |
| `TramaNavigator` | the methods of the `Navigator` and `present` for dialogs | `FlutterNavigator`, `FakeNavigator` |
| `TramaSource` | reads manifests and screen files | `AssetSource`, `HttpTramaSource` (`io.dart`), `MapSource`; decorators `CapabilitiesHeader`, `BearerAuthSource` |
| `TramaCache` | manifests by namespace, files by hash | `StorageCache` (encrypted by default) |
| `TramaStorage` | async key-value bytes | `FileStorage` (`io.dart`), `MemoryStorage`; decorator `EncryptedStorage` |
| `TramaCodec` | bytes to JSON of documents, manifests, cache, persisted state | `JsonTramaCodec` (default) |
| `TramaObserver` | listens to everything | `LoggingObserver`, `RecordingObserver` |
| `DeferResolver` | answers the `defer` parts of a screen | `RepositoryDeferResolver`, `TramaDeferLoader` |

`package:trama_core/io.dart` (`dart:io`, so Android, iOS, desktop and Dart
servers) has `FileStorage`, `HttpTramaSource` (sends `If-None-Match`,
handles `304`, maps `404` to `SourceNotFound` and `401` to
`SourceUnauthorized`) and `HttpTramaService`
(JSON in and out, aborts on cancellation). Call `close()` on them when
shutting down if you did not give them an `HttpClient`. On the web,
implement `TramaSource` and `TramaService` over `package:http`.

Both distrust what they read:

- `HttpTramaSource` refuses a path that leaves its base (`..`, `%2e%2e`,
  `\`, `?`, `#`, a host), fails a body over `maxResponseBytes` (4 MiB),
  and follows at most `maxRedirects` (3) redirects, only inside the
  origin of its base (`allowCrossOriginRedirects: true` lets them leave
  it, without `authorization` and `cookie`).
- `HttpTramaService` keeps the `authorization`, `cookie` and
  `proxy-authorization` of its `headers`: a `fetch` cannot replace them,
  but may send them when the app set none (`protectedHeaders: const {}`
  turns this off). It fails a body over `maxResponseBytes` (8 MiB) and
  leaves `set-cookie` out of the headers the screen gets
  (`forwardSetCookie: true` lets it through).

### Named routes {#named-routes}

A `route` the app does not resolve in `onRoute` or `pages` falls back to
`Navigator.pushNamed`, so by default a screen can open any named route of
the app. When screens come from a server you do not fully control, list
the names they may open:

```dart
final trama = TramaFlutter(
  registry: registry,
  remote: cdn,
  allowNamedRoute: const {'/help', '/settings'}.contains,
);
```

A name it refuses fails the action with an `ActionException` (the
`onError` of the step, or `TramaFlutter.onError`) and opens nothing.
`onRoute` and `pages` are the app's own choice and do not go through it.

## `env`, placeholders and timing {#env-placeholders-and-timing}

`env` is read-only data every screen reads as `env.<key>`:

```dart
TramaFlutter(env: {'user': {'name': 'Ada'}, 'flags': {'newCheckout': true}}, ...)
TramaScreen('shop/home', env: {'tab': 'offers'})   // adds to the root env
controller.setEnv('user', {'name': 'Grace'})        // changes an open screen
```

- `placeholder` and `errorBuilder` are what every `TramaScreen` and
  `TramaPage` shows while a screen loads and when it cannot be opened,
  unless the widget has its own.
- `unknownBuilder` (a component the app does not have, in a node without
  `fallback`) and `nodeErrorBuilder` (a builder that threw) replace the
  debug note and the empty box in every screen.
- `on.init` runs right after the first frame in which the screen is shown,
  never inside `build` (with `PersistedState` it also waits for the
  restored values). So it may `push` a route, `emit` or run an action of
  the app that uses `call.buildContext`.
- `onError` and `onEvent` are never called while Flutter builds the tree:
  what a build finds arrives right after the frame, so showing a
  `SnackBar` or calling `setState` there is safe.

## Four ways to show a screen {#four-ways-to-show-a-screen}

| | `TramaScreen(id)` | `TramaScreen.document(doc)` / `.json(json)` | `TramaPage.route` / `.documentRoute` / `openTramaScreen` | `TramaView` + own controller |
|---|---|---|---|---|
| Where it comes from | repository (CDN, cache, bundled) | a document in memory | repository, or a document in memory | anything you load |
| What it is | a widget inside your page | a widget inside your page | a route of its own | a widget inside your page |
| Gets the `pop` value | the route that holds it | the route that holds it | yes, the `Future` of the push | the route that holds it |
| Native code talks to it | with `onController` | with `onController` | no | `dispatch`, `setEnv`, `read`, `write`, `run` |
| Who disposes | the widget | the widget | the widget | you |

`TramaScreen.document` opens the screen again (with fresh state) when it
gets another `TramaDocument` instance, so parse the document once (a
top-level `final`, a `late final` field, `initState`).
`TramaScreen.json` compares the JSON by content, so it can be built inside
`build`:

```dart
// lib/confirm_screen.dart: pure Dart, no Flutter import
import 'package:trama/widgets.dart';

final class ConfirmScreen extends Screen {
  ConfirmScreen() : super('local/confirm');

  late final accepted = state('accepted', false);

  @override
  Widget build() => Column(
    children: [
      Checkbox(bind: accepted),
      FilledButton(
        onPressed: Do.pop(.literal({'accepted': accepted})),
        child: const Text('Confirm'),
      ),
    ],
  );
}
```

```dart
// a file of the app
import 'confirm_screen.dart';

final confirm = TramaDocument.parse(ConfirmScreen().toJson());

// a widget: TramaScreen.document(confirm)
// a route:  Navigator.of(context).push(TramaPage.documentRoute(confirm, trama: TramaScope.of(context)))
```

The class lives in a file without Flutter imports, as every screen (the
lint rule `screen_imports_flutter`); the page imports it and parses
`ConfirmScreen().toJson()`. When the `lib/` of the app also declares a
`TramaModule` (one package), `trama export` requires every screen class
of `lib/` to be listed by a module (`unlisted-screen`): keep the screens
built on the device in a package without a module, or list them.

`TramaView` with a controller you build with
`TramaScope.of(context).controller(document)` is for a page that loads the
document itself and must talk to it; you dispose that controller. For a
screen loaded by id, prefer `TramaScreen(onController:)`.

## Deferred parts {#deferred-parts}

A `Defer` node is resolved by default as a screen id through the
repository (`RepositoryDeferResolver`). Pass `defer:` to `TramaFlutter`
with a resolver of your own (`TramaDeferLoader((request) async => ...)`)
to answer another way. A failure shows the `error` slot (or the
placeholder) and is reported as kind `defer`;
`controller.retryDeferred()` loads the failed parts again (after the
network comes back, for instance). New `source` or `params` reload the
part.

## Loading, cache and fallback {#loading-cache-and-fallback}

```text
TramaScreen('shop/home')
  └─ repository.load(shop/home)
       manifest of "shop":
         memory (younger than manifestMaxAge)
           └─ else remote  shop/manifest.json ──► saved in cache
                └─ else cache (last manifest seen)
       candidate: the newest one whose `requires` fit registry.capabilities
       file by hash:
         cache  shop/files/home.<hash>.json
           └─ else remote ──► SHA-256 checked ──► saved in cache
       nothing usable? the same over `bundled` (manifest + files)
       still nothing? TramaLoadError (kind load, or version with `missing`)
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
[Compatibility and versions](./compatibility.md).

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
[Server negotiation](./compatibility.md#back-end-with-a-token) to combine
it with `CapabilitiesHeader`.

## Persisted state {#persisted-state}

```dart
registry.stateMiddleware(
  PersistedState(storage, keys: ['cart', 'checkoutDraft'], prefix: 'shop/'),
);
```

`PersistedState` is a `StateMiddleware` plus a `SessionHook`. When a
session opens, it reads every listed key the document declares in its
`state`; `on.init` waits for it, and a key the user writes meanwhile is
not overwritten. Each write saves the final top-level value in a
microtask (several writes save once); `null` deletes. A screen that does
not declare `cart` never erases it. A stored value of another kind than
the initial one is not restored and is reported as an `extension` error.
`await persisted.flush()` waits for every save.

## Debug inspector {#debug-inspector}

Wrap a screen in `TramaInspectorOverlay` to see, inside the app, how it
loaded (time, origins, `304`, candidate and stages), what ran (steps,
requests, navigations, state changes and errors) and the live `state`,
`env` and `params`. It reads the same records as the
[DevTools tab](../tools/devtools.md), masked as the observers see them (see
[Keeping personal data out of observations](#redaction)). It uses
`flutter/widgets.dart` only, exists only in debug and profile builds and
defaults to `enabled: kDebugMode` (in release it returns `child` with no
overhead):

```dart
TramaInspectorOverlay(
  controller: controller,
  child: TramaView(controller: controller),
)
```

`TramaInspectorObserver` is deprecated: the overlay no longer needs it.
For breakpoints, the node tree and editing the state, use the
[DevTools tab](../tools/devtools.md).

## Errors {#errors}

Every error is a `TramaError` with a `kind`, a `message` and, when it
applies, `documentId`, `nodeId`, `source` and `cause`. They all go to
`TramaFlutter.onError` (to `debugPrint` without one), already
[redacted](#redaction); none of them crashes the app.

| Kind | When | What the user sees |
|---|---|---|
| `load` | no origin could give the screen, invalid id, invalid `params` | `errorBuilder` |
| `version` | no candidate fits the app (`TramaLoadError.missing` lists what is missing) | `errorBuilder` |
| `format` | the JSON does not follow the protocol | `errorBuilder` |
| `unknownComponent` | a node of a type the app does not have | its `fallback` node, or `unknownBuilder` |
| `build` | a builder threw | that node only: `nodeErrorBuilder` |
| `expression` | an expression failed | the prop reads `null` |
| `action` | a step failed and the document had no `onError` | nothing; the sequence stops |
| `defer` | a deferred part failed | its `error` slot |
| `extension` | an observer or hook threw | nothing |

## Performance {#performance}

- **Rebuild per node.** Each node subscribes to the exact paths its
  builder read. Typing in an input bound to `form.name` rebuilds that
  input and the nodes that show `form.name`, nothing else.
- **Lists.** Lazy lists build items on demand; `ForEach` with a `key`
  keeps items' state when the list changes. A lazy list of your own keeps
  it too with `findChildIndexCallback: items.indexOf`, where `items` is
  the `TramaChildren` of `s.lazyChildren(node.children)`.
- **Writes inside long lists** expand the whole list again: about 1 ms
  more per keystroke for 5,000 items and 11 ms for 20,000 in a debug
  widget test (release builds are several times faster). Page very long
  collections.
- **Expressions** are parsed once, when the document is decoded, and
  evaluated without `eval` or code generation; a state middleware that
  only forwards costs about 0.2 µs per write.
- **Loading.** Ship the most used screens in `bundled` for an instant
  first frame offline.
- **Size.** The export warns about screens over 64 KiB and repeated
  subtrees.

## Building the app {#building-the-app}

Screens write an icon by its code point (`{"codePoint": 58727,
"fontFamily": "MaterialIcons"}`), and the app builds Flutter's `IconData`
from it at run time, with no table of names. Flutter can only trim an
icon font to the glyphs of constant `IconData`s, so it cannot know which
glyphs a screen will use: the app ships the whole MaterialIcons font
(about 1.6 MB) and every `flutter build` of an app that uses trama must
pass `--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
flutter build ios --no-tree-shake-icons
flutter build web --no-tree-shake-icons
```

Without the flag, `flutter build` for Android, iOS and macOS stops with:

```text
This application cannot tree shake icons fonts. It has non-constant instances of IconData.
Avoid non-constant invocations of IconData or try to build again with --no-tree-shake-icons.
```

`flutter build web` does not stop: it trims the font to the icons of the
app's own code, and the icons of the screens show as empty boxes. A
release build that shows no icons is this flag missing.

The fix is to build again with `--no-tree-shake-icons` (in the CI too).
`flutter run` and `flutter test` do not tree shake icons and do not accept
the flag; only `flutter build <target>` does.

## Limitations {#limitations}

- `TramaScreen` has no `onResult`: `pop` pops the route that holds the
  screen. Push the screen as its own route (`openTramaScreen`) to receive
  the value.
- After `on.popRequest` returns `true`, the view pops its route even when
  another `PopScope` of the app also blocks it.
- `trama_flutter` has no Material dialogs or sheets: `showGeneralDialog`
  is the only dialog of the package; the others need a presenter
  (`materialComponents` registers them).
- State middlewares are synchronous and run on writes only.
- Expressions are a small, side-effect-free language, not Dart: no loops,
  assignments or user-defined types.
- Each module exports one namespace; a package may have several modules.
