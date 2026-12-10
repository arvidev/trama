<!-- Generated from https://trama.arvidev.com/docs/app/components/; edit the site. -->

# A component of your own

A component of your own is a widget of your app that the screens place like any other: a class in the contracts, a builder in the app.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## 1. The contract

`FooBadge`, in [the contracts](https://trama.arvidev.com/docs/app/contracts/), extends `TramaWidget`: its `type` is the name in the JSON, `fromJson` reads the props and `encode` writes them.

| Read with | Field | What it takes |
| --- | --- | --- |
| `r.require<int>(...)` | `Value<int>` | a value: a state, an item, a parameter or `.literal(3)` |
| `r.text('label')` | `String?` | a text: fixed, or with expressions inside (`'$count new'`) |
| `r.event('tap')` | `Action?` | an event: any action |
| `r.config.number('size')` | `double?` | configuration: a plain constant |

The catalog lists it with `specOf(FooBadge.fromJson)`.

## 2. A screen uses it

`foo_badge_screen.dart`:

```dart
import 'package:trama/widgets.dart';

import '../contracts/foo_contracts.dart';

final class FooBadgeScreen extends Screen {
  FooBadgeScreen() : super('foo/badge');

  late final count = state('count', 3);

  @override
  Widget build() => Column(
    children: [
      Fallback(
        child: FooBadge(
          key: const Key('badge'),
          count: count,
          label: '$count new',
          onTap: count
              .set(const .literal(0))
              .then(ShowFooToast(message: 'All read')),
        ),
        fallback: Text('$count new'),
      ),
    ],
  );
}
```

Generated JSON: `foo/badge`:

```json
{
  "id": "foo/badge",
  "root": {
    "children": [
      {
        "count": {
          "$": "count"
        },
        "fallback": {
          "data": {
            "$": "'${count} new'"
          },
          "type": "text"
        },
        "id": "badge",
        "label": {
          "$": "'${count} new'"
        },
        "on": {
          "tap": [
            {
              "do": "set",
              "path": "count",
              "value": 0
            },
            {
              "do": "foo.toast",
              "message": "All read"
            }
          ]
        },
        "type": "foo.badge"
      }
    ],
    "type": "column"
  },
  "sdui": 1,
  "state": {
    "count": 3
  }
}
```

## 3. The app draws it

`foo_badge_builder.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'contracts/foo_contracts.dart';

/// Draws FooBadge with a widget of the app.
final class FooBadgeBuilder extends TramaBuilder<FooBadge> {
  const FooBadgeBuilder();

  @override
  Widget build(BuildContext context, FooBadge node, TramaBuildScope s) {
    final count = s.watch(node.count) ?? 0; // evaluated and tracked
    final label = s.text(node.label); // the final text, or null
    return InkWell(
      onTap: s.handler(node.onTap),
      child: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Text(label ?? ''),
      ),
    );
  }
}
```

Every prop goes through the scope `s`: `s.watch(node.count)` evaluates a value and redraws the node when it changes, `s.text(node.label)` gives the final text and `s.handler(node.onTap)` the callback that runs the action. The builder runs inside a `build`: keep it fast and free of side effects.

## 4. The app registers it

```dart
TramaWidgets()
  ..use(materialComponents)
  ..node(FooBadge.fromJson, const FooBadgeBuilder())
```

With many components, a list: `const fooComponents = [TramaComponent(FooBadge.fromJson, FooBadgeBuilder())]` and `..nodes(fooComponents)`.

## Apps that do not have it yet

An app version released before `FooBadge` cannot draw it. `Fallback` keeps the screen opening there: those apps show `fallback` instead. It covers only the component: everything else the screen requires, such as the action `foo.toast` of `onTap`, must be in the app, or the screen does not open in it. The app says what to show then:

```dart
TramaScreen(
  'foo/badge',
  errorBuilder: (context, error) =>
      error is TramaLoadError && error.kind == ErrorKind.version
          ? const Text('Update the app')
          : const Text('Try again'),
)
```

## Next

[An action of your own](https://trama.arvidev.com/docs/app/actions/)

Source: https://trama.arvidev.com/docs/app/components/
