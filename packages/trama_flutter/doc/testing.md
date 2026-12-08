# Testing trama screens

[Português](testing.pt-BR.md)

The testing guide (a screen without Flutter, a screen in the app, hybrid
pages, the `capabilities.json` of the app, asking for an update) lives on
the documentation site:
[trama.arvidev.com/docs/reference/testing](https://trama.arvidev.com/docs/reference/testing/).

The apps under [`examples/`](../../../examples) of the repository have
widget tests that use these helpers.

## `package:trama_flutter/testing.dart`

The widget-test helpers, for `flutter test`. They re-export the test
doubles of `package:trama_core/testing.dart` (`FakeService`,
`FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource`).

| Helper | Does |
|---|---|
| `pumpTramaScreen(tester, screen, components: ..., services: ...)` | Shows a `TramaDocument`, its JSON or an instance of a DSL `Screen` class (`OrdersScreen()`) with the components of the app and fake services, checks that it is valid and lets it start. It navigates with a `FakeNavigator` (or the real routes with `fakeNavigator: false`) inside `app`, a bare `WidgetsApp` by default |
| `TramaTester.of(tester, finder)` | The trama fragment of a real Flutter page, around the widget `finder` finds |
| `settle()` | Pumps until no frame is scheduled and no request of the fake services is waiting, on the fake clock |
| `read`, `write` | The state of the screen |
| `node(id)`, `tap(id)`, `enterText(id, text)` | Nodes by id (`id/key` for an item of a `for`) |
| `dispatch(event, data)`, `call(id, method)` | `on.<event>` of the screen; a method of a node (`validate`, `save` and `reset` of a `form`) |
| `feed(name)`, `loadMore(name)`, `refresh(name)`, `scrollToEnd(id)` | Feeds and the scrollables bound to them |
| `errors`, `events`, `eventNames`, `navigator` | What the screen reported, emitted and pushed |

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/testing.dart';

testWidgets('the orders screen loads its first page', (tester) async {
  final api = FakeService()
    ..replyJson('GET', '/orders', 200, {'items': [], 'next': null});
  final screen = await pumpTramaScreen(
    tester,
    OrdersScreen(), // a Screen class of the DSL
    components: materialComponents,
    services: {shopApi: api},
    app: (screen) => MaterialApp(home: Scaffold(body: screen)),
  );
  expect(screen.feed('orders')!['status'], 'ready');
  await screen.tap('new-order');
  expect(screen.navigator!.pushed, ['shop/new_order']);
  expect(screen.errors, isEmpty);
});
```

A fragment of a page:

```dart
final items = TramaTester.of(tester, find.byKey(const Key('add-Coffee')));
await items.tap('add-Coffee');
expect(items.read('cart.count'), 1);
expect(items.eventNames, isEmpty);
```

[`examples/counter_four_ways/app/test/shared_counter_test.dart`](../../../examples/counter_four_ways/app/test/shared_counter_test.dart)
tests a counter shared by Flutter pages and trama screens.
