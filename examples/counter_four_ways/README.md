# Counter four ways

One counter, four screens that look the same, each made a different way:

| Screen | Made with |
|---|---|
| Flutter only | a Flutter page |
| trama only | a trama screen |
| Flutter with trama | a Flutter page with a trama fragment inside it |
| trama with Flutter | a trama screen with a component of the app, drawn with Flutter |

All four read and change the same count: increment it in any of them and
the others show the new value.

## How the count is shared

- The app owns one `SharedCounter` (`app/lib/counter/shared_counter.dart`),
  a `TramaSharedState` with the key `count`.
- The app puts a `TramaSharedScope` with that state above the navigator
  (`MaterialApp.builder`), so every page pushed on it sees it.
- Every trama screen declares `count` as a state and lists it in `shared`
  (the `SharedCount` mixin of `screens/lib/shared/`). Under the scope, the
  screen reads and writes the count of the app instead of its own.
- The Flutter pages read the count from the `SharedCounter` and rebuild
  when it changes.

The trama counter (`CounterBody`, written with the DSL) and the Flutter
counter (`CounterView`) draw the same thing. "trama with Flutter" uses
`CounterPanel`, a component declared in `contracts/` (pure Dart) and drawn
by `CounterPanelBuilder` in the app with `CounterView`.

```text
counter_four_ways/
  contracts/   pure Dart: CounterPanel, the component the app draws
  screens/     pure Dart: the trama screens, namespace "counter"
    lib/shared/               SharedCount mixin, CounterBody
    lib/trama_only/           "trama only"
    lib/trama_with_flutter/   "trama with Flutter"
    lib/fragment/             the fragment of "Flutter with trama"
  app/         Flutter
    lib/counter/   SharedCounter, CounterView, CounterPanelBuilder
    lib/pages/     home, "Flutter only", "Flutter with trama"
    lib/trama/host.dart       the composition root
    assets/trama/counter/     the output of trama export, committed
    test/                     the four screens share the count
```

## Run it

```sh
cd screens
dart run trama_cli:trama export --out ../app/assets/trama
cd ../app
fvm flutter run
```

Release builds pass `--no-tree-shake-icons` (the screens send their icons
by code point, so the app keeps the whole icon font):

```sh
fvm flutter build apk --no-tree-shake-icons
```

## Test it

```sh
(cd screens && dart test)        # the screens export, and the assets are current
(cd app && fvm flutter test)     # the four screens show and change one count
```
