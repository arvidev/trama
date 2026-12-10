<!-- Generated from https://trama.arvidev.com/docs/first-screen/screen/; edit the site. -->

# Write the screen and the module

Two files: the screen, and the module that lists it. Both import only `package:trama/widgets.dart`.

**Quick:**

The screen:

`lib/screens/foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

The module, which gives the screen its namespace and lists it:

`lib/screens/foo_module.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_screen.dart';

final class FooModule extends TramaModule {
  @override
  String get namespace => 'foo';

  @override
  List<Screen> get screens => [FooScreen()];
}
```

**Good practices:**

The screen:

`screens/lib/foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

The module, which gives the screen its namespace and lists it:

`screens/lib/foo_module.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_screen.dart';

final class FooModule extends TramaModule {
  @override
  String get namespace => 'foo';

  @override
  List<Screen> get screens => [FooScreen()];
}
```

## The screen

- `FooScreen` extends `Screen` . `super('foo/home')` is its id: the namespace `foo` and the name `home` .
- `state('count', 0)` declares a piece of state with its first value. `'$count taps'` is not a Dart string at run time: it becomes an expression the app evaluates each time `count` changes.
- `count.set(count + const .literal(1))` is an action: when the button is pressed, the app adds 1 to `count` .

## The module

`FooModule` extends `TramaModule`. Its `namespace` is the first part of the id of every screen it lists, and the name of the folder the export writes. A screen whose id is outside the namespace does not export:

```text
trama: lib/foo_screen.dart (bar/home): error namespace: the id is outside the namespace "foo" of FooModule; use "foo/home", or list FooScreen in the module of the namespace "bar"
```

> **Why no Flutter here:** The export runs the `build()` of each screen on the Dart VM, where there is no Flutter. `Column`, `Text` and `FilledButton` here are trama classes with Flutter names.

## Next

[Export the screen](https://trama.arvidev.com/docs/first-screen/export/)

Source: https://trama.arvidev.com/docs/first-screen/screen/
