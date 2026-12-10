<!-- Generated from https://trama.arvidev.com/docs/; edit the site. -->

# Introduction

trama is a Server-Driven UI SDK for Flutter. You write a screen in Dart, with the Flutter widget names you already know. The screen is exported as JSON, your app downloads it and draws it with **its own widgets**. A new version of a screen is a deploy of files, not a store release.

## The same screen, written twice

On the left, a Flutter widget. On the right, the same screen in trama. The names are the same, but the trama classes come from `package:trama/widgets.dart`: they do not build widgets, they describe the screen. That description becomes the JSON below them.

`Flutter · lib/foo_screen.dart`:

```dart
import 'package:material_ui/material_ui.dart';

class FooScreen extends StatefulWidget {
  const FooScreen({super.key});

  @override
  State<FooScreen> createState() => _FooScreenState();
}

class _FooScreenState extends State<FooScreen> {
  int count = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: () => setState(() => count = count + 1),
        child: const Text('+'),
      ),
    ],
  );
}
```

`trama · lib/foo_screen.dart`:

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

Generated JSON: `foo/home`:

```json
{
  "id": "foo/home",
  "root": {
    "children": [
      {
        "data": {
          "$": "'${count} taps'"
        },
        "type": "text"
      },
      {
        "children": [
          {
            "data": "+",
            "type": "text"
          }
        ],
        "on": {
          "pressed": [
            {
              "do": "set",
              "path": "count",
              "value": {
                "$": "count + 1"
              }
            }
          ]
        },
        "type": "filledButton"
      }
    ],
    "type": "column"
  },
  "sdui": 1,
  "state": {
    "count": 0
  }
}
```

What changes:

- The screen has an id, `foo/home` . The app asks for the screen by that id.
- The state is declared with `state('count', 0)` , not kept in a field of a `State` .
- `onPressed` takes an action, `count.set(...)` , not a Dart function. The Dart code of a screen never runs on the phone: the phone runs the JSON.

## When it fits

- **A screen changes without a store release.** Publishing new JSON files changes the screen for every user, on the next load.
- **A screen uses only what the app offers.** The components, actions, functions and services a screen can use are the ones the app registered. A screen that needs something new waits for an app version that adds it; meanwhile, older apps keep opening the newest version of the screen they can draw.
- **The logic of a screen is expressions and actions.** Anything else, such as calling an API or opening a page of the app, is code of the app that the screen calls by name.

## Next

[How it works](https://trama.arvidev.com/docs/how-it-works/): the path of this screen from the Dart class to the widgets on the device.

Source: https://trama.arvidev.com/docs/
