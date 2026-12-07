# Tests in detail

## A helper for the screens package

Copy it into `screens/test/support.dart` and register what your screens
use. It is your code, not API.

```dart
// screens/test/support.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' show Screen;

/// A screen open in a session whose app is made of fakes.
final class OpenedScreen {
  OpenedScreen(Screen screen, {Map<String, Object?> params = const {}}) {
    final registry =
        (TramaRegistry<void>()
              ..use(coreFunctions)
              ..use(sdkActions)
              ..service(shopApi, api)
              ..action(
                ActionDefinition(showToast, (call) {
                  toasts.add(call.string('message'));
                  return null;
                }),
              )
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

  /// Runs `onInit`.
  Future<void> start() => session.start(context: navigator.context);

  /// Fires [event] of the node whose `Key` is [key], as a tap would.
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

## HTTP and navigation

```dart
// screens/test/products_test.dart
import 'package:shop_screens/screens/products.dart' as products;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('the products load on init', () async {
    final screen = OpenedScreen(products.screen);
    screen.api.replyJson('GET', '/products', 200, [
      {'id': 'p1', 'name': 'Coffee'},
    ]);

    await screen.start();

    expect(screen.session.read('products'), hasLength(1));
    expect(screen.session.read('loading'), isFalse);
    expect(screen.api.requestsTo('GET', '/products'), hasLength(1));
  });

  test('a 503 shows the status and stops loading', () async {
    final screen = OpenedScreen(products.screen);
    screen.api.replyJson('GET', '/products', 503, {'message': 'down'});

    await screen.start();

    expect(screen.session.read('failure'), 'HTTP 503');
    expect(screen.session.read('loading'), isFalse);
    expect(screen.errors, isEmpty);
  });
}
```

```dart
// screens/test/picker_test.dart
import 'package:shop_screens/screens/picker.dart' as picker;
import 'package:shop_screens/screens/quantity.dart' as quantity;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('the quantity picked comes back to the cart', () async {
    final screen = OpenedScreen(picker.screen);
    screen.navigator.results['shop/quantity'] = 2;

    await screen.fire('choose', 'pressed');

    expect(screen.navigator.pushed, ['shop/quantity']);
    expect(screen.session.read('cart'), 2);
  });

  test('done pops the quantity', () async {
    final screen = OpenedScreen(quantity.screen);
    await screen.fire('done', 'pressed');
    expect(screen.navigator.popped, [1]);
  });
}
```

`navigator.results[target]` is what a `Do.push` of that screen or route
gets back; `navigator.pushed` lists what was opened, `navigator.popped`
the values given to `Do.pop`. The `validate` method of a `Form` runs in
the app, so validators are tested in the app (or through the schema of
the form, see `trama-forms`).

## Every screen exports

```dart
// screens/test/screens_test.dart
import 'package:shop_screens/catalog.dart';
import 'package:shop_screens/screens/counter.dart' as counter;
import 'package:shop_screens/screens/products.dart' as products;
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  test('the screens export without errors', () {
    final plan = ExportPlanner(
      catalog: catalog,
      base: basicCatalog,
      package: 'shop_screens',
    ).plan([
      ScreenEntry('lib/screens/counter.dart', () => counter.screen),
      ScreenEntry('lib/screens/products.dart', () => products.screen),
    ]);
    expect(plan.errors, isEmpty, reason: plan.errors.join('\n'));
  });
}
```

`trama check` in CI does the same for every file and also checks that
the exported files are up to date.

## In the app

```dart
// app/test/home_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shop/main.dart';
import 'package:shop/trama/host.dart';

void main() {
  testWidgets('the home screen opens from the exported assets', (
    tester,
  ) async {
    await tester.pumpWidget(App(trama: buildTrama()));
    await tester.pumpAndSettle();

    expect(find.text('Hello!'), findsOneWidget);
  });
}
```

- Pump the real composition root (`buildTrama()`) and swap only what
  leaves the app: a `FakeService` for the backend, a `MapSource` for the
  CDN. Export the screens into the assets first (`trama export`).
- Requests are asynchronous: pump until no `FakeService.inFlight` is
  waiting.
- A fragment in a page: take the `TramaController` from the `TramaView`
  above one of its nodes (`find.ancestor(of: ..., matching:
  find.byType(TramaView))`) to read its state and hear its events.
- A Flutter page awaiting a screen: `final result =
  openTramaScreen(context, 'shop/quantity')`, tap, then
  `expect(await result, 1)`.
