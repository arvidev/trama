<!-- Generated from https://trama.arvidev.com/docs/first-screen/run/; edit the site. -->

# Run and change the screen

Run the app, change the screen, export again and see the change: the whole cycle of a trama screen.

## Run the app

**Quick:**

```bash
flutter run
```

**Good practices:**

```bash
cd app
flutter run
```

**Check:** the app shows **0 taps** and a **+** button; each tap adds one.

## Change the screen

Change the text of the screen:

`foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('Taps: $count'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

Export again:

**Quick:**

```bash
dart run trama_cli:trama export --out assets/trama
```

**Good practices:**

```bash
cd screens
dart run trama_cli:trama export --out ../app/assets/trama
cd ..
```

The summary shows `~ foo/home`: the screen changed, and the file has a new hash. Stop the app and run it again.

**Check:** the app shows **Taps: 0**. Only the JSON changed: the code of the app did not.

## Test it

A widget test opens the app as the user does: the screen comes from the assets, and a tap changes the count.

**Quick:**

`test/foo_screen_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:foo_app/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the screen comes from the assets and counts taps', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    expect(find.text('0 taps'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('1 taps'), findsOneWidget);
  });
}
```

```bash
flutter test
```

**Good practices:**

`app/test/foo_screen_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:app/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the screen comes from the assets and counts taps', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    expect(find.text('0 taps'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('1 taps'), findsOneWidget);
  });
}
```

```bash
cd app
flutter test
```

## Build for release

A screen sends its icons as code points, so Flutter cannot tell which icons the app uses. Every `flutter build` of an app with trama keeps the whole icon font:

```bash
flutter build apk --no-tree-shake-icons
```

## Next

The screen runs from the assets. The next section writes richer screens: state, actions, lists and forms.

Source: https://trama.arvidev.com/docs/first-screen/run/
