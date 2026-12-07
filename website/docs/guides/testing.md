---
title: Testing
description: Recipes to test trama screens without Flutter, screens in the app, hybrid pages, the capabilities of the app and the update screen.
---

# Testing

trama has no test framework of its own. Screens are tested with
[`package:test`](https://pub.dev/packages/test) (pure Dart, in the package
of the screens) and `flutter_test` (in the app), with the fakes of
`package:trama/testing.dart` in place of what leaves the app: the network,
the navigator, the CDN, the disk.

Every recipe below is a test that runs in the CI of this repository, on the
[example app](https://github.com/arvidev/trama/tree/main/packages/trama_flutter/example); each section links to it. Copy what you need into
your project: the helpers are a few lines of your own code, not API.

## What there is to use {#what-there-is-to-use}

| Piece | Library | For |
|---|---|---|
| `FakeService` | `package:trama/testing.dart` | Programmed answers by method and path (`replyJson`, `fail`, `answer`), with a `delay`; records `requests` and `cancelled`; `inFlight` counts the requests still being answered |
| `FakeNavigator` | `package:trama/testing.dart` | `results[target]` is what a `push` of that screen or route returns; records `requests`, `pushed` and `popped` |
| `RecordingObserver` | `package:trama/testing.dart` | Every state write, action, request and error, in order (`of<StateChanged>()`) |
| `MapSource`, `MemoryStorage` | `package:trama/testing.dart` | The CDN and the disk in memory |
| `TramaSession` | `package:trama/trama.dart` | Opens a document without Flutter: `start`, `read`, `write`, `handle`, `dispatch`, `run` |
| `TramaController` | `package:trama_flutter` | The running screen in the app: `read`, `write`, `watch`, `events`, `dispatch`, `call` |
| `ExportPlanner` | `package:trama/export.dart` | Checks in a test that the screens export without diagnostics |

The same fakes are in `package:trama_core/testing.dart`; a screens package
already depends on `trama`, so `package:trama/testing.dart` needs nothing
more in the `pubspec.yaml`.

## 1. A screen without Flutter {#1-a-screen-without-flutter}

In the package of the screens, open the screen in a `TramaSession` whose
app is made of fakes: register the service, the functions and the actions
the screen uses, run `on.init` with `start`, fire events and read the state.

```yaml
# screens/pubspec.yaml
dev_dependencies:
  fake_async: ^1.3.0 # only for debounce and delays
  test: ^1.25.0
```

```dart
final class OpenedScreen {
  OpenedScreen(Screen screen, {Map<String, Object?> params = const {}}) {
    final registry = (TramaRegistry<void>()
          ..use(coreFunctions)
          ..use(sdkActions)
          ..service(shopApi, api)
          ..function(FunctionDefinition(formatMoney, (args) => '\$${args.first}'))
          ..action(ActionDefinition(showToast, (call) {
            toasts.add(call.string('message'));
            return null;
          }))
          ..observer(observer))
        .freeze();
    session = TramaSession(
      document: TramaDocument.parse(screen.toJson()),
      params: params,
      functions: registry.functions,
      actions: registry.actions,
      extensions: registry.extensions,
      onError: errors.add,
    );
  }

  final api = FakeService();
  final navigator = FakeNavigator();
  final observer = RecordingObserver();
  final toasts = <String?>[];
  final errors = <TramaError>[];
  late final TramaSession session;

  Future<void> start() => session.start(context: navigator.context);

  /// Fires [event] of the node with the key [key], as a tap would.
  Future<void> fire(String key, String event, [Object? data]) {
    TramaNode? found;
    session.document.root.visit((node) {
      if (node.id == key) found = node;
    });
    return session.handle(
      found!.on[event]!,
      TramaSession.rootScope.child({'event': data}),
      context: navigator.context,
    );
  }
}
```

`init`, and a 503 that the screen handles with `onError`:

```dart
test('a 503 shows the message and stops loading', () async {
  final screen = OpenedScreen(catalog.screen);
  screen.api.replyJson('GET', '/products', 503, {'message': 'down'});

  await screen.start();

  expect(screen.session.read('failure'), 'Could not load products (http 503)');
  expect(screen.session.read('loading'), isFalse);
  expect(screen.errors, isEmpty);
});
```

A screen with Material actions (`Do.showDialog`, `Do.showModalBottomSheet`,
`Do.showSnackBar`, the pickers) needs them in the registry of the test:
`..use(materialPresentations)` of `package:trama/testing.dart`. Each one
reaches the `FakeNavigator` as a presentation of its type (`dialog`,
`adaptiveDialog`, `modalBottomSheet`, `snackBar`, `datePicker`,
`dateRangePicker`, `timePicker`), answered like a push:

```dart
screen.navigator
  ..answer('dialog', (_) => true)          // the user confirms
  ..answer('datePicker', (_) => '2026-12-24');
```

A result coming back from navigation: `FakeNavigator.results` is what the
pushed screen or route pops.

```dart
test('the step picked in a native page comes back', () async {
  final screen = OpenedScreen(counter.screen);
  screen.navigator.results['/step'] = 5;

  await screen.fire('pick-step', 'pressed');

  expect(screen.navigator.pushed, ['/step']);
  expect(screen.session.read('step'), 5);
});
```

`debounce` and delays on a fake clock, with
[`fake_async`](https://pub.dev/packages/fake_async):

```dart
test('typing in the search asks once, after the debounce', () {
  fakeAsync((async) {
    final screen = OpenedScreen(catalog.screen);
    screen.api.replyJson('GET', '/products', 200, []);
    unawaited(screen.start());
    async.flushMicrotasks();

    for (final text in ['t', 'te', 'tea']) {
      screen.session.write('query', text);
      unawaited(screen.fire('search', 'changed', text));
      async.elapse(const Duration(milliseconds: 100));
    }
    async.elapse(const Duration(milliseconds: 200));

    final searches = screen.api.requestsTo('GET', '/products');
    expect(searches, hasLength(2)); // init and one search
    expect(searches.last.query, {'q': 'tea'});
  });
});
```

The handler of a node inside `ForEach` runs in the scope of its item:
`node.repeat!.item` and `node.repeat!.index` are the names of the locals.

Test: [`screens/test/session_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/screens/test/session_test.dart)
(also the item of a `ForEach`, a `pop` with a value, a failure and
`inFlight`). That every screen exports without diagnostics:
[`screens/test/screens_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/screens/test/screens_test.dart).

## 2. A screen in the app {#2-a-screen-in-the-app}

In the app, pump the real composition root of the app and swap only what
leaves it: the service for a `FakeService` and the CDN for a `MapSource`
over the exported files. The example builds its `ShopHost` (registry,
middlewares, `TramaFlutter`) like this:

```dart
MapSource remoteFiles() => MapSource(diskFiles('assets/trama'));

ShopHost testHost({Duration latency = const Duration(milliseconds: 200)}) {
  final api = ShopApi(latency: latency); // answers through a FakeService
  _services.add(api.fake);
  return ShopHost(api: api, remote: remoteFiles(), bundled: bundledFiles());
}
```

Loading and requests are asynchronous. Pump until nothing is scheduled and
no request of the fakes is waiting:

```dart
Future<void> settle(WidgetTester tester) async {
  final end = tester.binding.clock.now().add(const Duration(minutes: 1));
  while (true) {
    await tester.pumpAndSettle();
    if (_services.every((service) => service.inFlight == 0)) return;
    if (tester.binding.clock.now().isAfter(end)) {
      throw TestFailure('the app did not settle: a request is still waiting');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
}
```

Then a test reads like the user's steps:

```dart
testWidgets('the product screen returns the quantity to the catalog', (tester) async {
  final host = testHost();
  await tester.pumpWidget(ShopApp(host: host));
  await settle(tester);
  await tapText(tester, 'Catalog');

  await tapText(tester, 'Coffee beans');
  await tapText(tester, '+');
  await tapText(tester, 'Add to cart');

  expect(find.text('2 items in your cart'), findsOneWidget);
  expect(host.api.cart, {'p1': 2});
  expect(host.errors, isEmpty);
});
```

For a document the test already has, skip the loading:
`TramaScreen.document(document)` under a `TramaScope`.

To find one item of a list, give the node of the `ForEach` a `Key` and the
`ForEach` a `key:`. Each item is a widget keyed `<id>/<item key>`:

```dart
ForEach(
  products,
  (item) => ProductCard(key: const Key('product'), title: item['name']),
  key: (item) => item['id'],
)

// in the test
await tester.tap(find.byKey(const ValueKey('product/p07')));
```

The export accepts that `Key` while no step targets the node (a `target`
step on it would not know which item to call).

Tests: [`test/support.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/support.dart) (the helpers),
[`test/flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart) (loading with
cache and fallback, navigation, `fetch` with errors and cancellation,
`debounce`, events, feeds) and
[`test/host_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/host_test.dart) (middlewares and
persisted state).

## 3. Hybrid screens {#3-hybrid-screens}

| Case | How to test it | Test |
|---|---|---|
| A trama screen opens a Flutter page | Tap in the trama screen; the real router of the app opens the page; close it with a value and check the trama state | `flow 2` in [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart) |
| A Flutter page opens a trama screen | Push `TramaPage.route(...)` or call `openTramaScreen(context, id)` from the page, close the trama screen with `pop(value)` and check the value the Flutter code got | `flow 4` in [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart) |
| A trama fragment in a Flutter page | Pump the real page and take the `TramaController` of the fragment to read its state and hear its events | `the controller of a fragment...` in [`hybrid_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/hybrid_test.dart) |
| A Flutter widget in a trama screen | The real builder of the app runs (`shop.card`, a `hostSlot`); interact with the widget and check the trama state | `flow 3` and `flow 10` in [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart), `the page fills the hostSlot...` in [`hybrid_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/hybrid_test.dart) |
| Fragments sharing state | Write in one fragment (or in the shared state, from Flutter) and check that the other one rebuilt | `adding in the items fragment...` and `the native coupon field...` in [`hybrid_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/hybrid_test.dart) |

A Flutter page awaiting a trama screen:

```dart
final profile = tester.element(find.byKey(const Key('order')));
final result = openTramaScreen(profile, 'shop/counter');
await settle(tester);
await tapText(tester, '+1');
await tapText(tester, 'Done'); // the screen runs pop(count)
expect(await result, 1);
```

The controller of a fragment of the real page: the `TramaView` around one of
its nodes holds it.

```dart
testWidgets('the controller of a fragment reads its state and hears its events', (tester) async {
  await tester.pumpWidget(TramaScope(
    trama: trama,
    child: const MaterialApp(home: CartPage()),
  ));
  await tester.pumpAndSettle();
  final items = tester
      .widget<TramaView>(find.ancestor(
        of: find.byKey(const Key('add-Coffee')),
        matching: find.byType(TramaView),
      ))
      .controller;
  final events = <TramaEvent>[];
  final subscription = items.events.listen(events.add);
  addTearDown(() => unawaited(subscription.cancel()));

  await tester.tap(find.byKey(const Key('add-Coffee')));
  await tester.pumpAndSettle();
  expect(items.read('cart'), {'count': 1, 'total': 12, 'coupon': ''});
  expect(items.watch('cart.count').value, 1);

  await tester.tap(find.byKey(const Key('checkout')));
  await tester.pumpAndSettle();
  expect(events.single.name, 'cart.checkout');
});
```

Cancel the subscription without awaiting it (`unawaited(...)`): inside
`testWidgets`, awaiting `cancel()` of the `events` stream can keep the test
from finishing.

## 4. The `capabilities.json` of the app {#4-the-capabilitiesjson-of-the-app}

What a build of the app opens is `registry.capabilities`. A test writes it,
so each release keeps the file of its version:

```dart
test('writes the capabilities of the app', () {
  File('capabilities/app.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(ShopHost().registry.capabilities.toJson())}\n',
    );
});
```

Keep one file per app version still served (`capabilities/app-3.1.json`,
`capabilities/app-4.0.json`) and give them to the export:
`--keep-for capabilities/app-3.1.json,capabilities/app-4.0.json
--require-compatible` keeps a candidate each version opens and fails (exit
code 3) before one of them loses a screen. See the
[compatibility strategies](./compatibility.md#compatibility-strategies).

Test: [`test/capabilities_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/capabilities_test.dart).

## 5. Asking for an update {#5-asking-for-an-update}

When no candidate opens in this app and there is no bundled copy, loading
fails with a `TramaLoadError` of kind `ErrorKind.version`, whose `missing`
lists what the app lacks. The `errorBuilder` of the app turns it into an
update screen:

```dart
Widget screenError(BuildContext context, Object error) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    if (error is TramaLoadError && error.kind == ErrorKind.version)
      const Text('Update the app to open this screen'),
    Text(error is TramaError ? error.message : '$error'),
  ],
);
```

```dart
testWidgets('nothing fits: a readable version error on screen', (tester) async {
  final host = testHost(withCard: false); // an app without shop.card
  await pumpShop(tester, host);

  final error = host.errors.single as TramaLoadError;
  expect(error.kind, ErrorKind.version);
  expect(error.missing, hasLength(1));
  expect(find.text('Update the app to open this screen'), findsOneWidget);
});
```

Test: `flow 11` in [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart);
the error screen is `screenError` in
[`lib/shop/host.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/lib/shop/host.dart).
