<!-- Generated from https://trama.arvidev.com/docs/screens/testing/; edit the site. -->

# Testing screens

Three levels: the module exports, a screen runs its actions without Flutter, and a screen works drawn by the app.

## Without Flutter

`planModule` runs the checks of the export inside a test. `TramaSession` opens the JSON of a screen and runs its actions, with no widget.

**Quick:**

In the tests of the app, with `flutter_test`:

`test/foo_screen_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:foo_app/screens/foo_module.dart';
import 'package:foo_app/screens/foo_screen.dart';
import 'package:trama/export.dart' show planModule;
import 'package:trama/trama.dart';

void main() {
  test('the module exports without problems', () {
    final plan = planModule(FooModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
  });

  test('the button adds one to the count', () async {
    final registry = TramaRegistry<void>().freeze();
    final session = TramaSession(
      document: TramaDocument.parse(FooScreen().toJson()),
      actions: registry.actions,
      extensions: registry.extensions,
    );
    await session.start();

    TramaNode? button;
    session.document.root.visit((node) {
      if (node.type == 'filledButton') button = node;
    });
    await session.handle(button!.on['pressed']!, TramaSession.rootScope);

    expect(session.read('count'), 1);
  });
}
```

```bash
flutter test
```

**Good practices:**

In the package of the screens, which is pure Dart: add `test` first.

```bash
cd screens
dart pub add --dev test
```

`screens/test/foo_screen_test.dart`:

```dart
import 'package:foo_screens/foo_module.dart';
import 'package:foo_screens/foo_screen.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart' show planModule;
import 'package:trama/trama.dart';

void main() {
  test('the module exports without problems', () {
    final plan = planModule(FooModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
  });

  test('the button adds one to the count', () async {
    final registry = TramaRegistry<void>().freeze();
    final session = TramaSession(
      document: TramaDocument.parse(FooScreen().toJson()),
      actions: registry.actions,
      extensions: registry.extensions,
    );
    await session.start();

    TramaNode? button;
    session.document.root.visit((node) {
      if (node.type == 'filledButton') button = node;
    });
    await session.handle(button!.on['pressed']!, TramaSession.rootScope);

    expect(session.read('count'), 1);
  });
}
```

```bash
dart test
cd ..
```

## Drawn, in the app

**Quick:**

`pumpTramaScreen`, from `package:trama_flutter/testing.dart`, draws a `Screen` with the builders you pass, with no export and no assets. It returns a `TramaTester`. For the screen of [Actions and events](https://trama.arvidev.com/docs/screens/actions/):

`test/foo_screen_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/testing.dart';
import 'package:foo_app/screens/foo_screen.dart';

void main() {
  testWidgets('save emits the count', (tester) async {
    final screen = await pumpTramaScreen(
      tester,
      FooScreen(),
      components: materialComponents,
      app: (screen) => MaterialApp(home: Scaffold(body: screen)),
    );

    await screen.tap('add');
    await screen.tap('save');

    expect(screen.read('count'), 1);
    expect(find.text('Saved 1'), findsOneWidget);
    expect(screen.eventNames, ['foo.saved']);
  });
}
```

|   |   |
| --- | --- |
| `tap(id)` | taps the node with that key |
| `enterText(id, text)` | types into a field |
| `read(path)` | reads the state |
| `write(path, value)` | writes the state |
| `dispatch(event, data)` | sends an event from the app |
| `events, eventNames` | the events the screen emitted |
| `errors` | the errors of the screen |

It also takes `params`, `env`, `hostSlots`, `services` (with a `FakeService` that answers fixed replies) and `app:`, the widget around the screen; Material inputs need a `Scaffold` above them.

**Good practices:**

The app does not import the screens, so its widget tests open the **exported** screen, as the user does: the test of [Run and change the screen](https://trama.arvidev.com/docs/first-screen/run/). Export before running them.

`TestModule('foo', [FooScreen()])` is a module for tests, without writing a class.

## Rules of your own

A `TramaValidator` is a rule of your project that the export checks on every screen: fixed texts, missing ids, sizes. It reports problems and never changes the screen:

`no_fixed_text.dart`:

```dart
import 'package:trama/trama.dart';

/// A rule of the project: texts come from the state or a translation,
/// never fixed in the screen.
final class NoFixedText implements TramaValidator {
  const NoFixedText();

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) {
    final issues = <TramaIssue>[];
    document.visitNodes((node) {
      if (node.type == 'text' && node.props['data'] is TramaConstant) {
        issues.add(
          TramaIssue(
            'fixed-text',
            node.location,
            'use a translation instead of a fixed text',
            severity: Severity.warning,
          ),
        );
      }
    });
    return issues;
  }
}
```

The module lists it:

`foo_module.dart`:

```dart
@override
List<TramaValidator> get validators => const [NoFixedText()];
```

```text
trama: lib/foo_screen.dart (foo/home): warning fixed-text at root.children[1].children[0]: use a translation instead of a fixed text
trama: 1 screen exported to assets/trama/foo (3 files written, 0 removed)
```

A warning is printed and the export goes on. With `Severity.error`, the export stops and writes nothing:

```text
trama: lib/foo_screen.dart (foo/home): error fixed-text at root.children[1].children[0]: use a translation instead of a fixed text
trama: 1 problem; nothing was written
```

## Next

The screens use what trama brings. Section 4 ties them to the app: navigation, components, actions and services of your own.

Source: https://trama.arvidev.com/docs/screens/testing/
