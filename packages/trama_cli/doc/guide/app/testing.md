<!-- Generated from https://trama.arvidev.com/docs/app/testing/; edit the site. -->

# Testing in the app

Tests of the screens together with what the app adds: its components, actions, services and navigation.

**Quick:**

The app imports the screens, so a test draws a `Screen` with the components, actions and services of the app, records navigation, or runs the whole app with a fake service:

`test/foo_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:foo_app/contracts/foo_contracts.dart';
import 'package:foo_app/foo_badge_builder.dart';
import 'package:foo_app/screens/foo_badge_screen.dart';
import 'package:foo_app/screens/foo_screen.dart';
import 'package:foo_app/show_foo_toast_handler.dart';
import 'package:foo_app/trama_setup.dart';

void main() {
  testWidgets('a screen with the components of the app', (tester) async {
    final screen = await pumpTramaScreen(
      tester,
      FooBadgeScreen(),
      components: materialComponents,
      setup: (registry) => registry
        ..node(FooBadge.fromJson, const FooBadgeBuilder())
        ..handler(ShowFooToast.fromJson, const ShowFooToastHandler()),
      app: (screen) => MaterialApp(home: Scaffold(body: screen)),
    );
    await screen.tap('badge');
    expect(screen.read('count'), 0);
  });

  testWidgets('a navigation, recorded', (tester) async {
    final screen = await pumpTramaScreen(
      tester,
      FooScreen(),
      components: materialComponents,
      app: (screen) => MaterialApp(home: Scaffold(body: screen)),
    );
    await screen.tap('open');
    expect(screen.navigator!.pushed, ['foo/details']);
  });

  testWidgets('the whole app, with a fake service', (tester) async {
    final api = FakeService()..replyJson('GET', '/foos/1', 200, {'title': 'One'});
    await tester.pumpWidget(TramaScope(
      trama: buildTrama(api: api),
      child: const MaterialApp(home: Scaffold(body: TramaScreen('foo/load'))),
    ));
    await tester.pumpAndSettle();
    final screen = TramaTester.of(tester, find.text('Foo One'), fakes: [api]);
    expect(screen.read('foo'), {'title': 'One'});
    expect(api.requestsTo('GET', '/foos/1'), hasLength(1));
  });
}
```

**Good practices:**

The app does not import the screens: its tests run the app with the exported screens, as in the last test of the other tab. `TramaTester.of(tester, finder)` takes the screen around a widget the finder finds, with the same methods as `pumpTramaScreen`.

```dart
testWidgets('the whole app, with a fake service', (tester) async {
    final api = FakeService()..replyJson('GET', '/foos/1', 200, {'title': 'One'});
    await tester.pumpWidget(TramaScope(
      trama: buildTrama(api: api),
      child: const MaterialApp(home: Scaffold(body: TramaScreen('foo/load'))),
    ));
    await tester.pumpAndSettle();
    final screen = TramaTester.of(tester, find.text('Foo One'), fakes: [api]);
    expect(screen.read('foo'), {'title': 'One'});
    expect(api.requestsTo('GET', '/foos/1'), hasLength(1));
  });
```

| Helper | What it does |
| --- | --- |
| `setup:` | registers the components and handlers of the app |
| `services: {fooApi: api}` | answers the services |
| `FakeService` | fixed answers (`replyJson`, `fail`), and the requests it got (`requests`, `requestsTo`) |
| `screen.navigator!.pushed` | the screens and routes a screen opened, with no real navigation (`fakeNavigator: false` uses the real one) |
| `TramaTester.of(tester, finder, fakes: [api])` | the screen around a widget of a real app |

## Next

Screens and app are tied. Section 5 takes the screens out of the assets and serves them from a server, so they change without a store release.

Source: https://trama.arvidev.com/docs/app/testing/
