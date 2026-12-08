# trama only

An app whose screens are all trama screens. The Flutter app is only the
shell that hosts them: it registers the Material components, says where the
screens come from and opens the first one.

The flow is a counter, a list and a detail:

1. `counter/home`: a counter. Save the current count, or open the saved ones.
2. `counter/saved`: the saved counts, in a list.
3. `counter/detail`: one saved count. "Restore this count" closes the
   screen with the count; the list hands it back to the counter, which
   shows it.

It shows typed state (`state('count', 0)`, `state<List<int>>`), typed
parameters (`param<int>`), navigation between trama screens with a result
(`Do.push(..., into:)` and `Do.pop(value)`), and a list keyed by its items.

```text
trama_only/
  screens/                     pure Dart: the screens, written with the DSL
    lib/counter_module.dart    the TramaModule, namespace "counter"
    lib/counter/               the counter screen
    lib/saved/                 the list and detail screens
    test/                      export without diagnostics, assets up to date
  app/                         Flutter: the shell
    lib/main.dart
    lib/app.dart               MaterialApp whose home is TramaPage('counter/home')
    lib/trama/host.dart        the composition root (registry, where screens come from)
    assets/trama/counter/      the output of trama export, committed
    test/                      the flow, end to end
```

## Run it

Export the screens into the assets of the app, then run the app:

```sh
cd screens
dart run trama_cli:trama export --out ../app/assets/trama
cd ../app
fvm flutter run
```

Release builds pass `--no-tree-shake-icons`: the screens send their icons
by code point, so the app keeps the whole icon font.

```sh
fvm flutter build apk --no-tree-shake-icons
```

## Test it

```sh
(cd screens && dart test)        # the screens export, and the assets are current
(cd app && fvm flutter test)     # count, save, open, restore
```
