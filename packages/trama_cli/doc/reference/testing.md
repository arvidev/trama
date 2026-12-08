---
title: Testing
description: Test that a module exports, a screen without Flutter, a screen in a widget test, a fragment of a real page, the capabilities of the app and the update screen.
---

# Testing

trama has no test framework of its own. Screens are tested with
`package:test` (pure Dart, in the screens package) and `flutter_test` (in
the app), with fakes in place of what leaves the app: the network, the
navigator, the CDN, the disk.

## What there is to use {#what-there-is-to-use}

| Piece | Library | For |
|---|---|---|
| `planModule`, `TestModule` | `package:trama/export.dart`, `package:trama/testing.dart` | the export of a module (or one screen) in memory |
| `TramaSession` | `package:trama/trama.dart` | a screen running without Flutter: `start`, `read`, `write`, `handle`, `dispatch`, `run` |
| `FakeService` | `package:trama/testing.dart` | programmed answers by method and path (`replyJson`, `fail`, `answer`, `delay`); records `requests` |
| `FakeNavigator` | `package:trama/testing.dart` | `results[target]` is what a push returns; records `pushed` and `popped` |
| `RecordingObserver` | `package:trama/testing.dart` | every state write, action, request and error, in order |
| `MapSource`, `MemoryStorage` | `package:trama/testing.dart` | the CDN and the disk in memory |
| `pumpTramaScreen`, `TramaTester` | `package:trama_flutter/testing.dart` | a screen in a widget test: `read`, `write`, `tap`, `enterText`, `settle` |

## 1. The module exports {#1-the-module-exports}

`trama create` writes this test. It plans the export in memory and fails
on any diagnostic:

```dart
import 'package:test/test.dart';
import 'package:trama/export.dart' show planModule;

void main() {
  test('the module exports every screen without problems', () {
    final plan = planModule(ShopModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
  });
}
```

`plan.manifest`, `plan.screens` and `plan.files` hold what the export
would write. To plan one screen alone:
`planModule(TestModule('shop', [CounterScreen()]))`.

## 2. A screen without Flutter {#2-a-screen-without-flutter}

Open the document in a `TramaSession` whose app is made of fakes. Register
what the screen uses, run `onInit` with `start`, fire events and read the
state:

```dart
test('the button greets the name typed in the field', () async {
  final observer = RecordingObserver();
  final registry = (TramaRegistry<void>()
        ..handler(ShowToast.fromJson, const NoToast())
        ..observer(observer))
      .freeze();
  final session = TramaSession(
    document: TramaDocument.parse(HomeScreen().toJson()),
    actions: registry.actions,
    extensions: registry.extensions,
  );
  await session.start();

  session.write('name', 'Ada');
  TramaNode? button;
  session.document.root.visit((node) {
    if (node.id == 'greet') button = node;
  });
  await session.handle(button!.on['pressed']!, TramaSession.rootScope);

  final toast = observer.of<ActionStarted>().single;
  expect(toast.name, 'shop.toast');
  expect(toast.args, {'message': 'Hello, Ada!'});
});

/// Runs `shop.toast` without showing anything.
final class NoToast extends TramaActionHandler<ShowToast> {
  const NoToast();

  @override
  Object? handle(ShowToast action, ActionCall call) => null;
}
```

For a screen that calls a service, register a `FakeService`:

```dart
final api = FakeService()
  ..replyJson('GET', '/products', 503, {'message': 'down'});
final registry = (TramaRegistry<void>()
      ..use(coreFunctions)
      ..use(sdkActions)
      ..service(shopApi, api))
    .freeze();
```

Then `api.requestsTo('GET', '/products')` lists what the screen asked.

A screen with Material actions (`Do.showDialog`, the pickers) adds
`..use(materialPresentations)` of `package:trama/testing.dart`. Each one
reaches the `FakeNavigator` as a presentation of its type, answered like
a push:

```dart
navigator
  ..answer('dialog', (_) => true) // the user confirms
  ..answer('datePicker', (_) => '2026-12-24');
```

For `debounce` and delays, run the test on a fake clock with
[`fake_async`](https://pub.dev/packages/fake_async).

## 3. A screen in a widget test {#3-a-screen-in-a-widget-test}

`pumpTramaScreen` shows a screen with the components you pass and fake
services, and returns a `TramaTester`:

```dart
testWidgets('the cart shows the total', (tester) async {
  final api = FakeService()..replyJson('GET', '/cart', 200, {'total': 12});
  final screen = await pumpTramaScreen(
    tester,
    CartScreen(),
    components: materialComponents,
    services: {shopApi: api},
    setup: (registry) => registry.node(Rating.fromJson, const RatingBuilder()),
    app: (screen) => MaterialApp(home: Scaffold(body: screen)),
  );

  expect(screen.read('cart.total'), 12);
  await screen.tap('checkout');
  expect(screen.navigator!.pushed, ['shop/checkout']);
});
```

`screen.settle()` pumps until no frame is scheduled and no request of its
fake services is waiting. `screen.enterText(id, text)`,
`screen.dispatch(event)`, `screen.loadMore(feed)` and `screen.errors`
cover the rest.

To find one item of a list, give the node inside the `ForEach` a `Key`
and the `ForEach` a `key:`. Each item is a widget keyed
`<id>/<item key>`:

```dart
await tester.tap(find.byKey(const ValueKey('product/p07')));
```

## 4. The whole app {#4-the-whole-app}

Pump the real composition root and swap only what leaves the app. The
`buildTrama()` that `trama create` writes takes the service as a
parameter for this:

```dart
testWidgets('the home screen greets the user', (tester) async {
  final api = FakeService()..replyJson('GET', '/products', 200, []);
  await tester.pumpWidget(App(trama: buildTrama(api: api)));
  await tester.pumpAndSettle();

  await tester.enterText(find.byKey(const ValueKey('name')), 'Ada');
  await tester.pumpAndSettle();
  expect(find.text('Hello, Ada!'), findsOneWidget);
});
```

A fragment of a real page is reached with `TramaTester.of`, from any
widget inside it:

```dart
final items = TramaTester.of(tester, find.byKey(const ValueKey('add')));
await items.tap('add');
expect(items.read('cart.count'), 1);
expect(items.eventNames, ['cart.changed']);
```

## 5. The capabilities of the app {#5-the-capabilities-of-the-app}

What a build of the app opens is `registry.capabilities`.
`trama capabilities` writes it to `capabilities/<version>.json`. A test of
your own can do the same:

```dart
test('writes the capabilities of the app', () {
  final capabilities = buildTrama().registry.capabilities;
  File('capabilities/app.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(capabilities.toJson()),
    );
});
```

Keep one file per app version you still serve and pass them to the
export (`--keep-for` and `--require-compatible`). See
[Compatibility strategies](./compatibility.md#compatibility-strategies).

## 6. Asking for an update {#6-asking-for-an-update}

When no version of a screen opens in this app and there is no bundled
copy, loading fails with a `TramaLoadError` of kind `ErrorKind.version`.
Its `missing` lists what the app lacks. Test the screen the app shows
then:

```dart
testWidgets('an app without shop.rating asks for an update', (tester) async {
  final errors = <TramaError>[];
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
    remote: MapSource(files),
    onError: errors.add,
  );
  await tester.pumpWidget(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        home: TramaScreen(
          'shop/product',
          errorBuilder: (context, error) => const Text('Update the app'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final error = errors.single as TramaLoadError;
  expect(error.kind, ErrorKind.version);
  expect(error.missing, ['component shop.rating v1']);
  expect(find.text('Update the app'), findsOneWidget);
});
```
