<!-- Generated from https://trama.arvidev.com/docs/screens/parts/; edit the site. -->

# Reusable and deferred parts

Parts written once and used in several screens, a place filled by another screen loaded later and a place the app fills with a widget of its own.

The files of this section go in the folder of the screens: `lib/screens/` (quick) or `screens/lib/` (good practices).

## Reusing a part: StatelessWidget

A `StatelessWidget` of trama groups other nodes, as in Flutter. A function that returns a widget works the same way. Both are **inlined** by the export where they are used: the JSON has no trace of them.

`foo_tag.dart`:

```dart
import 'package:trama/widgets.dart';

/// A part used by several screens: inlined where it is used.
final class FooTag extends StatelessWidget {
  const FooTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Chip(label: Text(label));
}

/// A helper function works the same way.
Widget fooTitle(String text) =>
    Text(text, style: const TextStyle(fontWeight: FontWeight.bold));
```

## The screen

`foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_tag.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  @override
  Widget build() => Column(
    children: [
      fooTitle('Foo'),
      const FooTag('new'),
      const Defer(
        source: 'foo/banner',
        params: {'placement': .literal('home')},
        placeholder: SizedBox(height: 48),
        error: SizedBox.shrink(),
      ),
      const HostSlot(name: 'footer', child: Text('No footer')),
    ],
  );
}
```

## Loading another screen in a place: Defer

`Defer(source: 'foo/banner', ...)` fills the place with the screen `foo/banner`, loaded after this one opens. It is a whole screen, with its own state and parameters: a banner owned by another team, a slow section. `placeholder` shows while it loads, `error` when it fails.

`foo_banner_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooBannerScreen extends Screen {
  FooBannerScreen() : super('foo/banner');

  late final placement = param<String>('placement');

  @override
  List<ParamRef<Object?>> get params => [placement];

  @override
  Widget build() => Text('Banner on $placement');
}
```

Both screens are listed in the module and exported together; the app loads `foo/banner` the same way it loads any screen.

## A place the app fills: HostSlot

`HostSlot(name: 'footer', child: ...)` is a place that the Flutter page showing the screen fills with its own widget. Its `child` shows when the page gives nothing:

```dart
TramaScreen('foo/home', hostSlots: {'footer': Text('From the app')})
```

## Fallback

`Fallback(child: ..., fallback: ...)` shows `fallback` in apps that do not have the component of `child` yet. It matters for components of your app, which older app versions may lack: see section 4.

## Next

[Built-in components and actions](https://trama.arvidev.com/docs/screens/built-in/)

Source: https://trama.arvidev.com/docs/screens/parts/
