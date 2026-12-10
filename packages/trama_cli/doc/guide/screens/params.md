<!-- Generated from https://trama.arvidev.com/docs/screens/params/; edit the site. -->

# Screen parameters

Parameters are what a screen receives when it opens: the id of the item it shows, the tab to start on. Unlike the state, the screen does not change them.

The files of this section go in the folder of the screens: `lib/screens/` (quick) or `screens/lib/` (good practices).

`foo_details_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooDetailsScreen extends Screen {
  FooDetailsScreen() : super('foo/details');

  late final fooId = param<String>('fooId'); // required
  late final tab = param<int?>('tab'); // optional

  @override
  List<ParamRef<Object?>> get params => [fooId, tab];

  @override
  Widget build() => Column(
    children: [
      Text('Foo $fooId'),
      Text('Tab ${tab.orElse(const .literal(0))}'),
    ],
  );
}
```

Generated JSON: `foo/details`:

```json
{
  "sdui": 1,
  "id": "foo/details",
  "params": {
    "fooId": {
      "required": true,
      "type": "string"
    },
    "tab": {
      "type": "integer"
    }
  },
  "root": {
    "type": "column",
    "children": [
      {
        "type": "text",
        "data": {
          "$": "'Foo ${params.fooId}'"
        }
      },
      {
        "type": "text",
        "data": {
          "$": "'Tab ${params.tab ?? 0}'"
        }
      }
    ]
  }
}
```

- `param<String>('fooId')` is required; `param<int?>('tab')` , with a nullable type, is optional.
- `params` lists them; a parameter that is not listed does not reach the JSON.
- They are read like a state, in expressions: `tab.orElse(const .literal(0))` .

## Passing them from the app

```dart
TramaScreen('foo/details', params: {'fooId': '42', 'tab': 2})
```

Opening the screen without a required parameter fails:

```text
screen "foo/details" requires the parameter "fooId" ("string")
```

From another screen, the parameters go with the navigation: see section 4.

## Next

[Lists](https://trama.arvidev.com/docs/screens/lists/)

Source: https://trama.arvidev.com/docs/screens/params/
