---
title: 7. Fast edits and tests
description: Edit screens with trama dev and test them without Flutter and in the app.
---

# 7. Fast edits and tests

**Goal:** see each save in the running app in about a second, and pin
what the screens do with tests.

## Edit with `trama dev` {#edit-with-trama-dev}

At the root of the project:

```bash
trama dev -- -d macos
```

It does three things:

1. exports the screens into `app/assets/trama`, and again on every save of
   `screens/` or `contracts/`, with a compiler that stays resident;
2. serves that folder on `http://localhost:7357` and tells the app what
   changed;
3. runs `flutter run` in `app/`, sharing the terminal: `r`, `R` and `q`
   go to Flutter.

The app reads that server through `TramaDev.sourceOr(...)` in
`buildTrama()`, only in debug builds. In release, it is the source you
passed, and nothing of `trama dev` stays in the app.

## What you see while editing {#what-you-see-while-editing}

Change `'Today'` to `'Hoje'` in `home.dart` and save: the app shows it in
about a second, without losing the screen state. Now break the screen:
give a `Visibility` the condition `summary['open'] == 0` and save. The
terminal prints the problem with the file of the screen:

```text
trama: lib/screens/home.dart (tasks/home): error dsl: Bad state: "==" on a trama expression compares Dart objects at generation time and freezes the result; use .eq(): a.eq(b)
```

The app keeps the last good version under a thin yellow warning until
the next save fixes it (`summary['open'].eq(0)`).

Screens and contracts reload on save. A change in `app/` (`host.dart`, a
builder, `main.dart`) is Flutter code: press `r` or `R`.

## Test a screen without Flutter {#test-a-screen-without-flutter}

A screen is a document, so the package of the screens tests it on the
Dart VM, with fakes in place of the app. One helper opens the exported
JSON of a screen with a `FakeService` as `tasks.api`. Create
`screens/test/open.dart`:

```dart
import 'package:tasks_contracts/contracts.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';

/// Opens the exported [json] of a screen, with [api] as `tasks.api`.
TramaSession open(Map<String, Object?> json, FakeService api) {
  final registry =
      (TramaRegistry<void>()
            ..use(coreFunctions)
            ..use(sdkActions)
            ..action(ActionDefinition(showToast, (_) => null))
            ..service(tasksApi, api))
          .freeze();
  return TramaSession(
    document: TramaDocument.parse(json),
    functions: registry.functions,
    actions: registry.actions,
    extensions: registry.extensions,
  );
}
```

Replace the generated `screens/test/home_test.dart`:

```dart
import 'package:tasks_screens/screens/home.dart' as home;
import 'package:test/test.dart';
import 'package:trama/testing.dart';

import 'open.dart';

void main() {
  test('shows the summary of the server', () async {
    final api = FakeService()
      ..replyJson('GET', '/summary', 200, {'open': 3, 'done': 2});
    final session = open(home.screen.toJson(), api);

    await session.start();

    expect(session.read('summary'), {'open': 3, 'done': 2});
    expect(session.read('loading'), isFalse);
  });

  test('a 503 shows the error, and Try again loads it', () async {
    final api = FakeService()
      ..replyJson('GET', '/summary', 503)
      ..replyJson('GET', '/summary', 200, {'open': 1, 'done': 0});
    final session = open(home.screen.toJson(), api);

    await session.start();
    expect(session.read('failure'), 'The server answered 503');

    await session.run('load');
    expect(session.read('failure'), isNull);
    expect(session.read('summary'), {'open': 1, 'done': 0});
  });
}
```

- `session.start()` runs `onInit` and waits for it, request included.
- `session.read` reads the state; `session.run('load')` runs a named
  action, as the **Try again** button does.
- `FakeService` answers in order: the first `GET /summary` gets 503, the
  next ones 200.

The form, in `screens/test/new_task_test.dart`. `save` is a
`NamedAction`, so the test runs it without the `Form` widget, and a
`FakeNavigator` receives the `pop`:

```dart
import 'package:tasks_screens/screens/new_task.dart' as new_task;
import 'package:test/test.dart';
import 'package:trama/testing.dart';

import 'open.dart';

void main() {
  test('a title the server refuses shows under the field', () async {
    final api = FakeService()
      ..replyJson('POST', '/tasks', 422, {
        'errors': {'title': 'You already have a task with this title'},
      });
    final session = open(new_task.screen.toJson(), api);
    await session.start();

    session.write('title', 'Task 1');
    await session.run('save');

    expect(api.requests.single.body, {'title': 'Task 1'});
    expect(session.read('serverErrors'), {
      'title': 'You already have a task with this title',
    });
    expect(session.read('saving'), isFalse);
  });

  test('a saved task closes the screen with it', () async {
    final api = FakeService()
      ..replyJson('POST', '/tasks', 201, {'id': 't9', 'title': 'Buy milk'});
    final navigator = FakeNavigator();
    final session = open(new_task.screen.toJson(), api);
    await session.start();

    session.write('title', '  Buy milk ');
    await session.run('save', context: navigator.context);

    expect(api.requests.single.body, {'title': 'Buy milk'});
    expect(navigator.popped, [
      {'id': 't9', 'title': 'Buy milk'},
    ]);
  });
}
```

```bash
cd screens
dart test
```

With one package, the screen tests and the app tests share `test/` and
both run with `flutter test`.

## Test the app {#test-the-app}

In the app, pump the real `App` with a fast `FakeBackend` and tap as a
user would. `app/test/home_page_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tasks/backend.dart';
import 'package:tasks/main.dart';
import 'package:tasks/trama/host.dart';

/// Pumps frames until the screens loaded and the backend answered.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('the refresh of the app bar loads the summary again', (
    tester,
  ) async {
    final backend = FakeBackend(latency: const Duration(milliseconds: 10));
    await tester.pumpWidget(App(trama: buildTrama(api: backend)));
    await settle(tester);
    expect(find.text('30 open, 15 done'), findsOneWidget);

    backend.tasks.removeAt(0); // Task 45, which is done
    await tester.tap(find.byTooltip('Refresh'));
    await settle(tester);

    expect(find.text('30 open, 14 done'), findsOneWidget);
  });
}
```

The screens come from the bundled assets, so export them before
`flutter test`. Loading and requests are asynchronous: `settle` pumps
frames for two seconds of fake time, more than the latency.

```bash
cd app
flutter test
```

## Go further {#go-further}

- How `trama dev` reaches an emulator or a phone: [CLI reference](../reference/cli.md#trama-dev).
- Fakes, `debounce` on a fake clock, hybrid pages: [Testing](../guides/testing.md).
