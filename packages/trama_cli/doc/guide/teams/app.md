<!-- Generated from https://trama.arvidev.com/docs/teams/app/; edit the site. -->

# Splitting the app

Each team owns a part of the app: a micro_module, which lives only inside the app, or a micro_app, which also runs alone. The base_app aggregates them and starts trama once.

## 1. A micro_module

A Flutter package of the bar team (`flutter create --template=package bar_feature`), with `trama_flutter` and the contracts. It gives two things to the app: what it registers, as a function, and its entry, a widget that opens its screen by id:

`bar_feature/lib/bar_feature.dart`:

```dart
import 'package:foo_contracts/foo_contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'foo_badge_builder.dart';

/// What the bar team adds to the registry of the app.
void barWidgets(TramaWidgets registry) =>
    registry.node(FooBadge.fromJson, const FooBadgeBuilder());

/// The entry of the bar team in the app: it opens the screen by id.
class BarEntry extends StatelessWidget {
  const BarEntry({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    title: const Text('Bar'),
    onTap: () => openTramaScreen(context, 'bar/home'),
  );
}
```

## 2. A micro_app

A Flutter app of the baz team. Its page goes inside the base_app:

`baz_app/lib/baz_page.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The page of the baz team: inside the app, or alone.
class BazPage extends StatelessWidget {
  const BazPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: SafeArea(child: TramaScreen('foo/home')));
}
```

And its `main` runs it alone, with its own `TramaScope` and its own export in the assets:

`baz_app/lib/main.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'baz_page.dart';

/// The baz team runs its app alone, with its own scope.
void main() => runApp(
  TramaScope(
    trama: TramaFlutter(
      registry: (TramaWidgets()..use(materialComponents)).freeze(),
      remote: const AssetSource('assets/trama'),
    ),
    child: const MaterialApp(home: BazPage()),
  ),
);
```

## 3. The base_app aggregates them

It depends on the contracts, on `bar_feature` and on `baz_app`, never on the screens:

```bash
cd app
flutter pub add trama_flutter trama_components \
  'foo_contracts:{"path":"../contracts"}' \
  'bar_feature:{"path":"../bar_feature"}' \
  'baz_app:{"path":"../baz_app"}'
cd ..
```

`app/lib/main.dart`:

```dart
import 'package:bar_feature/bar_feature.dart';
import 'package:baz_app/baz_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

void main() {
  final trama = TramaFlutter(
    registry: (TramaWidgets()
          ..use(materialComponents)
          ..use(barWidgets)) // what the bar team registers
        .freeze(),
    // In debug, the screens of trama link or trama dev; in release, the assets.
    remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
    pageRoute: (page, settings) => MaterialPageRoute(
      settings: settings,
      builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
    ),
  );
  runApp(TramaScope(trama: trama, child: const MaterialApp(home: HomePage())));
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const BarEntry(), // micro_module of the bar team
          ListTile(
            title: const Text('Baz'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BazPage()),
            ), // micro_app of the baz team
          ),
        ],
      ),
    ),
  );
}
```

`..use(barWidgets)` runs the function of the bar team on the registry. The export of the base_sdui goes to the assets of the app, with every namespace declared in `pubspec.yaml` (`assets/trama/foo/`, `assets/trama/bar/` and their `files/`).

In a multirepo, the same dependencies are git dependencies, the contracts with the tag the screens use. In a monolith, micro_module and micro_app are folders of the app.

## Next

[Combinations and contracts](https://trama.arvidev.com/docs/teams/combinations/)

Source: https://trama.arvidev.com/docs/teams/app/
