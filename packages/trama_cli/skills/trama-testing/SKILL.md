---
name: trama-testing
description: Test trama screens - open a screen in a TramaSession without Flutter, with FakeService for HTTP and FakeNavigator for navigation, fire events by node key, read the state, check that every screen exports cleanly, and test screens and hybrid pages in the Flutter app. Use when writing or fixing tests of trama screens.
---

# Testing screens

trama has no test framework of its own: screens are tested with
`package:test` in the screens package and `flutter_test` in the app,
with the fakes of `package:trama/testing.dart` in place of what leaves
the app (`FakeService`, `FakeNavigator`, `RecordingObserver`,
`MapSource`).

```dart
// screens/test/counter_test.dart
import 'package:shop_screens/counter.dart';
import 'package:test/test.dart';
import 'package:trama/trama.dart';

void main() {
  test('+1 adds one', () async {
    final session = TramaSession(
      document: TramaDocument.parse(CounterScreen().toJson()),
    );
    await session.start();

    TramaNode? add;
    session.document.root.visit((node) {
      if (node.id == 'add') add = node;
    });
    await session.handle(add!.on['pressed']!, TramaSession.rootScope);

    expect(session.read('count'), 1);
  });
}
```

## Rules

1. Open the JSON of the screen (`CounterScreen().toJson()`) in a `TramaSession`
   whose registry has what the screen uses: `coreFunctions`,
   `sdkActions` (fetch, navigation), the services as `FakeService`, the
   actions of the app as handlers that record their calls
   (`..handler(ShowToast.fromJson, RecordToast(toasts))`, with
   `RecordToast` a `TramaActionHandler<ShowToast>`).
2. `session.start()` runs `onInit`; fire an event by finding the node by
   its `Key` and calling `session.handle(node.on['pressed']!, ...)`.
3. Program answers before acting: `api.replyJson('GET', '/products',
   200, [...])`; `navigator.results['shop/quantity'] = 2`.
4. Assert on the state (`session.read('loading')`), the requests
   (`api.requestsTo('GET', '/products')`), the navigation
   (`navigator.pushed`) and the errors (`onError:` of the session).
5. Keep a test that plans the export of the module and expects no
   diagnostics (`planModule(ShopModule())` of
   `package:trama/export.dart`), so CI fails before the export does. To
   export one screen alone, wrap it in a `TestModule('shop',
   [CounterScreen()])` of `package:trama/testing.dart`.
6. In the app, pump the real `buildTrama()` and swap only the service and
   the source (see `references/tests.md`).

## References

- `references/tests.md`: a reusable `OpenedScreen` helper, HTTP and
  navigation tests, the export test of the module, tests in the app and
  of hybrid pages.
