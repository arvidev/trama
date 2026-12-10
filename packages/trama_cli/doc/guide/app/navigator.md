<!-- Generated from https://trama.arvidev.com/docs/app/navigator/; edit the site. -->

# Navigation with Navigator

How the app opens screens with the `Navigator` of Flutter, and how a screen opens another screen or a page of the app.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## Two screens

`FooScreen` opens `FooDetailsScreen` with a parameter and adds what it gives back:

`foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_details_screen.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final picked = local<int?>('picked');
  late final total = state('total', 0);

  @override
  Widget build() => Column(
    children: [
      Text('Total: $total'),
      FilledButton(
        key: const Key('open'),
        onPressed:
            Do.push(
              FooDetailsScreen(),
              params: {'fooId': const .literal('42')},
              into: picked,
            ).then(
              Do.when(
                picked.isNotNull,
                then: total.set(total + picked.cast<int>()),
              ),
            ),
        child: const Text('Open foo 42'),
      ),
      TextButton(
        key: const Key('profile'),
        onPressed: Do.pushNamed('/profile'),
        child: const Text('Profile'),
      ),
    ],
  );
}
```

`foo_details_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooDetailsScreen extends Screen {
  FooDetailsScreen() : super('foo/details');

  late final fooId = param<String>('fooId');

  @override
  List<ParamRef<Object?>> get params => [fooId];

  @override
  Widget build() => Column(
    children: [
      Text('Foo $fooId'),
      FilledButton(
        key: const Key('pick'),
        onPressed: Do.pop(const .literal(2)),
        child: const Text('Pick 2'),
      ),
    ],
  );
}
```

Both are listed in the module and exported, as in section 2.

## The routes trama builds

When trama opens a screen itself (a `Do.push`, `openTramaScreen`, a route name that is a screen id), it builds the route with `pageRoute`. A screen draws only its content: the `Scaffold` and the app bar come from here. `pages` are the Flutter pages a screen may open by name.

`trama_setup.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'profile_page.dart';

TramaFlutter buildTrama() => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: const AssetSource('assets/trama'),
  // The route trama builds when it opens a screen itself.
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(
      appBar: AppBar(),
      body: SafeArea(child: page),
    ),
  ),
  // The Flutter pages a screen may open by name.
  pages: {'/profile': (context, arguments) => const ProfilePage()},
);
```

## Opening screens from the app

`main.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama_setup.dart';

void main() {
  final trama = buildTrama();
  runApp(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        home: const HomePage(),
        // A route name that is a screen id opens that screen.
        onGenerateRoute: trama.onGenerateRoute,
      ),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () => openTramaScreen(context, 'foo/home'),
            child: const Text('Open foo'),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(
              context,
              'foo/details',
              arguments: {'fooId': '7'},
            ),
            child: const Text('Open foo 7 by name'),
          ),
        ],
      ),
    ),
  );
}
```

- `openTramaScreen(context, 'foo/home')` pushes a screen and completes with what it pops.
- `onGenerateRoute: trama.onGenerateRoute` makes a screen id a route name: `Navigator.pushNamed(context, 'foo/details', arguments: {...})` opens the screen with those parameters. Deep links work the same way. With routes of your own: `(settings) => trama.onGenerateRoute(settings) ?? myRoutes(settings)` .
- `TramaPage('foo/home')` is the screen as a page widget, for a `routes:` table: `'/foo': (context) => const Scaffold(body: TramaPage('foo/home'))` .

## Navigating from a screen

| Dart | What it does |
| --- | --- |
| `Do.push(FooDetailsScreen(), params: {...}, into: r)` | opens a screen; `r` gets what it pops |
| `Do.push(.id('foo/details'))` | the same, by id: a screen of another module |
| `Do.pushNamed('/profile', arguments: ..., into: r)` | opens a page of the app |
| `Do.pushReplacement(...), Do.pushReplacementNamed(...)` | replaces the current route |
| `Do.pushAndRemoveUntil(...), Do.pushNamedAndRemoveUntil(...)` | opens and removes routes until one |
| `Do.popAndPush(...), Do.popAndPushNamed(...)` | closes this route and opens another |
| `Do.pop(value)` | closes this route, giving `value` back |
| `Do.maybePop(), Do.popUntil(...), Do.canPop(r)` | as in the `Navigator` |

`Do.pushNamed('/profile')` opens, in order: what `onRoute` of `TramaFlutter` returns; the page of `pages`; or the named routes of the `MaterialApp`. When screens come from a server you do not fully control, `allowNamedRoute` says which names the last step may open. The Flutter page answers with `Navigator.pop(context, value)`, and the value goes to the `into` of the screen.

## Asking before leaving

`canPop` says whether the user may leave freely; when it is false, `onPopRequest` runs and its result decides:

`foo_edit_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooEditScreen extends Screen {
  FooEditScreen() : super('foo/edit');

  late final note = state('note', '');
  late final dirty = state('dirty', false);
  late final leave = local<bool?>('leave');

  // Leaving is free until the user types.
  @override
  Value<bool> get canPop => dirty.not();

  // Otherwise, this runs and its result says whether to leave.
  @override
  Action get onPopRequest => Do.showDialog(
    builder: (context) => AlertDialog(
      title: const Text('Discard the note?'),
      actions: [
        TextButton(
          onPressed: Do.pop(const .literal(false)),
          child: const Text('Stay'),
        ),
        FilledButton(
          onPressed: Do.pop(const .literal(true)),
          child: const Text('Discard'),
        ),
      ],
    ),
    into: leave,
  ).then(Do.returns(leave.eq(const .literal(true))));

  @override
  Widget build() => TextField(
    key: const Key('note'),
    bind: note,
    onChanged: dirty.set(const .literal(true)),
    decoration: const InputDecoration(labelText: 'Note'),
  );
}
```

## Next

[Navigation with go_router](https://trama.arvidev.com/docs/app/go-router/)

Source: https://trama.arvidev.com/docs/app/navigator/
