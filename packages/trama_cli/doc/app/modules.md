---
title: micro_module and micro_app
description: Split the app side by team. A micro_module opens screens and may register builders and handlers inside the base_app; a micro_app also runs alone and may keep a scope of its own.
---

# micro_module and micro_app

The base_app makes the one `TramaFlutter` of the app and puts its
`TramaScope` above everything ([Add trama to an existing app](../integrate.md)). Teams that
own a part of the app plug into it as a **micro_module** or a
**micro_app** ([Architecture](../architecture.md)). Neither imports a
base_sdui or a micro_sdui: they open screens by id, and the screens reach
the app as exported files.

| | micro_module | micro_app |
|---|---|---|
| Runs alone | no | usually, as an app of its own |
| Depends on | `trama_flutter`; the contracts when it registers builders or handlers | `trama_flutter` and the contracts |
| Scope | the one of the base_app | the one of the base_app, or its own |

## Open screens by id {#open-screens-by-id}

Any widget under the `TramaScope` opens a screen by id. Keep the ids the
app opens (the entry of each part) in the contracts, where the base_app,
the micro_module and the micro_sdui that declares the screen all see them:

```dart
// contracts
const walletEntry = 'wallet/balance';

// micro_module (Flutter)
ListTile(
  title: const Text('Wallet'),
  onTap: () => openTramaScreen(context, walletEntry),
)
```

`TramaScreen(walletEntry)` puts the screen inside a page instead. The
ways to register it in a router are in [Routes and routers](./routing.md).

## Register what a part owns {#register-what-a-part-owns}

A component or an action that belongs to one team has its class in the
contracts and its builder or handler in that team's package. The package
exposes one function that registers them, and the base_app composes the
registry with it:

```dart
// micro_module of the wallet team
void walletWidgets(TramaWidgets registry) => registry
  ..node(BalanceCard.fromJson, const BalanceCardBuilder())
  ..handler(OpenStatement.fromJson, const OpenStatementHandler());

// base_app
TramaFlutter buildTrama() => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..use(walletWidgets)
        ..use(profileWidgets))
      .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
);
```

Every screen of the app can then use `BalanceCard`, whatever micro_sdui
wrote it. The capabilities of the app (`trama capabilities`) list
everything the composed registry has.

## A micro_app that runs alone {#micro-app-alone}

A micro_app has a `main` of its own, which makes a `TramaFlutter` with the
same registration function, so it opens its screens the same way inside
the base_app and alone:

```dart
// micro_app: lib/main.dart, to run it alone
void main() => runApp(
  TramaScope(
    trama: TramaFlutter(
      registry: (TramaWidgets()
            ..use(materialComponents)
            ..use(walletWidgets))
          .freeze(),
      remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
      bundled: const AssetSource('assets/trama'),
    ),
    child: const MaterialApp(home: TramaScreen(walletEntry)),
  ),
);
```

Alone, the micro_app is a base_app: it can link the base_sdui in debug
with [`trama link`](./live-edits.md) like any base_app.

## A scope of its own {#scope-of-its-own}

Inside the base_app, a micro_app uses the scope of the base_app by
default: one registry, one cache, one shared state. When it needs other
sources (another CDN or server), another registry or state kept apart,
it puts its own `TramaScope` around its part of the tree; the screens
below it use the nearest scope:

```dart
// micro_app, inside the base_app
Widget build(BuildContext context) => TramaScope(
  trama: walletTrama, // a TramaFlutter of the micro_app
  child: const TramaScreen(walletEntry),
);
```

A screen pushed from there is a new route, and a `TramaPage` loads
through the `TramaScope` above the `Navigator` that shows it: a micro_app
whose pushed screens must stay in its own scope needs a `Navigator` below
that scope. Keep one scope when you can: two scopes load and cache the
same files twice and do not share state.
