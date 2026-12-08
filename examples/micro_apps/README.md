# Micro-apps

One base app that hosts several micro-apps. Each micro-app is a package of
its own, pure Dart, with one or more `TramaModule`s; its screens reach the
base app as the output of `trama export`.

- `wallet/`: two modules. `WalletModule` (namespace `wallet`: the balance
  and the activity) and `PaymentsModule` (namespace `payments`: send money).
- `profile/`: one module, `ProfileModule` (namespace `profile`: the account
  and the settings).

There is no folder convention: `trama export` scans the whole `lib/` of a
package for its modules. The wallet keeps its features in `home/`,
`features/activity/` and `src/payments/` (where its second module lives
too); the profile keeps its module in `modules/` and its features in
`account/` and `settings/`.

The base app lists the micro-apps (`lib/micro_apps.dart`): a title, an icon
and the entry screen each micro-app publishes (`walletEntry`,
`profileEntry`). Past that screen, the micro-apps navigate on their own:
the wallet opens the send screen of its other module, and the profile opens
the wallet by id (`Do.push(const .id('wallet/balance'))`), with no
dependency on the wallet package.

```text
micro_apps/                  the base app (Flutter)
  lib/micro_app.dart         what the base app knows of a micro-app
  lib/micro_apps.dart        the micro-apps it hosts
  lib/home_page.dart         the launcher
  lib/trama/host.dart        the composition root
  assets/trama/              one folder per namespace, written by trama export
  test/                      the launcher, the wallet and the profile
  wallet/                    micro-app: WalletModule and PaymentsModule
  profile/                   micro-app: ProfileModule
```

Adding a micro-app is a package with its modules, its export in
`assets/trama` (declared in `pubspec.yaml`) and a line in
`lib/micro_apps.dart`.

## Run it

Export each micro-app into the assets of the base app, then run it:

```sh
(cd wallet && dart run trama_cli:trama export --out ../assets/trama)
(cd profile && dart run trama_cli:trama export --out ../assets/trama)
fvm flutter run
```

Release builds pass `--no-tree-shake-icons` (the screens send their icons
by code point, so the app keeps the whole icon font):

```sh
fvm flutter build apk --no-tree-shake-icons
```

## Test it

```sh
(cd wallet && dart test)     # both modules export, and the assets are current
(cd profile && dart test)
fvm flutter test             # the base app with every micro-app
```
