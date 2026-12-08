# micro_sdui

One Flutter app that shows the screens of several teams. Each team writes
its screens in a package of its own; one package gathers them all and is
the only one that exports. Four roles:

| Role | Folder | Package | What it is |
|---|---|---|---|
| base_app | `./` | `micro_apps_app` | the Flutter app: creates `TramaFlutter` and `TramaScope`, lists the micro-apps and reads the screens from `assets/trama` |
| base_sdui | `base_sdui/` | `base_sdui` | pure Dart: `MicroSduiScreens extends TramaScreens` lists every module; the only package that runs `trama export` |
| micro_sdui | `wallet/`, `profile/` | `wallet_sdui`, `profile_sdui` | pure Dart, one per team: the modules and screens, grouped by `WalletScreens` and `ProfileScreens` |
| contracts | `contracts/` | `micro_sdui_contracts` | pure Dart, shared by the app and the micro_sdui: the entry ids `walletEntry` and `profileEntry` |

- `wallet/`: two modules. `WalletModule` (namespace `wallet`: the balance
  and the activity) and `PaymentsModule` (namespace `payments`: send money).
- `profile/`: one module, `ProfileModule` (namespace `profile`: the account
  and the settings).

**The base_app never imports a base_sdui or a micro_sdui.** It depends
only on `contracts/` and opens each micro-app by its entry id
(`lib/micro_apps.dart`); the screens reach it as the files that the
base_sdui exports. The `app_imports_sdui` rule of `trama_lint` reports such
an import as an error. Past the entry screen, the micro_sdui navigate on
their own: the wallet opens the send screen of its other module, and the
profile opens the wallet by the id of the contracts
(`Do.push(const .id(walletEntry))`), with no dependency on the wallet
package.

The base_sdui depends on each micro_sdui by `path:`, without a version, and
composes their `TramaScreens`:

```dart
final class MicroSduiScreens extends TramaScreens {
  const MicroSduiScreens();

  @override
  List<TramaModule> get modules => [
    ...const WalletScreens().modules,
    ...const ProfileScreens().modules,
  ];
}
```

`trama export` in `base_sdui/` exports exactly those modules, the
micro_sdui ones included. Inside a micro_sdui there is no folder
convention: the wallet keeps its features in `home/`, `features/activity/`
and `src/payments/`; the profile keeps its module in `modules/` and its
features in `account/` and `settings/`.

```text
micro_sdui/                  base_app (Flutter, package micro_apps_app)
  lib/micro_app.dart         what the base_app knows of a micro-app
  lib/micro_apps.dart        the micro-apps it lists, by entry id
  lib/home_page.dart         the launcher
  lib/trama/host.dart        the composition root
  assets/trama/              one folder per namespace, written by base_sdui
  test/                      the launcher, the wallet and the profile
  contracts/                 contracts: walletEntry, profileEntry
  base_sdui/                 base_sdui: MicroSduiScreens, the export
  wallet/                    micro_sdui wallet_sdui: WalletScreens
  profile/                   micro_sdui profile_sdui: ProfileScreens
```

Adding a micro-app is a micro_sdui with its modules and a `TramaScreens`,
a `path:` dependency and a line in `MicroSduiScreens` of the base_sdui, its
entry id in `contracts/`, its namespace in `assets/trama` (declared in
`pubspec.yaml`) and a line in `lib/micro_apps.dart`.

## Run it

Export every module from the base_sdui into the assets of the base_app,
then run it:

```sh
(cd base_sdui && dart run trama_cli:trama export --out ../assets/trama)
fvm flutter run
```

Release builds pass `--no-tree-shake-icons` (the screens send their icons
by code point, so the app keeps the whole icon font):

```sh
fvm flutter build apk --no-tree-shake-icons
```

## See the screens live

Link the base_sdui to the app in debug. `trama link` writes
`lib/main_dev.dart` (out of git), the only file of the app that imports the
base_sdui; every saved screen shows up after the hot reload:

```sh
dart run trama_cli:trama link base_sdui
fvm flutter run -t lib/main_dev.dart
dart run trama_cli:trama unlink        # when you are done
```

Or run `trama dev` in this folder: it exports the base_sdui (the only
package with a `TramaScreens` that is not listed by another) and serves the
screens to the debug build as you save them.

## Test it

```sh
(cd wallet && dart test)       # WalletScreens and both modules export
(cd profile && dart test)      # ProfileScreens and its module export
(cd base_sdui && dart test)    # every module, and the assets are current
fvm flutter test               # the base_app with every micro-app
```
