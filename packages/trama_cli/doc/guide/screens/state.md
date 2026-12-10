<!-- Generated from https://trama.arvidev.com/docs/screens/state/; edit the site. -->

# State and expressions

The state is the data of a screen. Expressions read it, and every part of the screen that reads a state redraws when it changes.

The files of this section go in the folder of the screens: `lib/screens/` (quick) or `screens/lib/` (good practices).

`foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final name = state('name', '');
  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      TextField(
        key: const Key('name'),
        bind: name,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      Text(
        when(
          name.trim().isEmpty,
          const .literal('Hello!'),
          .literal('Hello, $name!'),
        ).asText,
      ),
      Text('$count taps'),
      Visibility(
        visible: count > const .literal(2),
        child: const Text('More than two'),
      ),
      FilledButton(
        key: const Key('add'),
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
      Text('Version ${env['appVersion']}'),
    ],
  );
}
```

Generated JSON: `foo/home`:

```json
{
  "sdui": 1,
  "id": "foo/home",
  "state": {
    "name": "",
    "count": 0
  },
  "root": {
    "type": "column",
    "children": [
      {
        "type": "textField",
        "id": "name",
        "bind": "name",
        "decoration": {
          "labelText": "Name"
        }
      },
      {
        "type": "text",
        "data": {
          "$": "isEmpty(trim(name)) ? 'Hello!' : 'Hello, ${name}!'"
        }
      },
      {
        "type": "text",
        "data": {
          "$": "'${count} taps'"
        }
      },
      {
        "type": "text",
        "if": "count > 2",
        "data": "More than two"
      },
      {
        "type": "filledButton",
        "id": "add",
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
        "children": [
          {
            "type": "text",
            "data": "+"
          }
        ]
      },
      {
        "type": "text",
        "data": {
          "$": "'Version ${env.appVersion}'"
        }
      }
    ]
  }
}
```

## State

- `state('name', '')` declares a state with its first value; the type comes from that value, or from `state<T>` : `state<List<Object?>>('items', [])` , `state<String?>('note', null)` .
- Declare states as `late final` fields of the screen. A state lives as long as the screen is open.
- `state('password', '', sensitive: true)` hides the value from logs, observers and the inspector, which see `[REDACTED]` .
- `bind: name` ties a field to a state: what the user types is written to `name` .

## Expressions

An expression is Dart code that becomes a formula in the JSON, evaluated by the app. `'$count taps'` is not a fixed text: it is the formula `'${count} taps'`, evaluated each time `count` changes.

| Dart | What it is |
| --- | --- |
| `count + const .literal(1)`, `price * quantity` | arithmetic |
| `count > const .literal(3)` | comparison |
| `a.eq(b), a.neq(b), a.isNull, a.isNotNull` | equality |
| `a.and(b), a.or(b), a.not()` | logic |
| `note.orElse(const .literal('No note'))` | `note ?? 'No note'` |
| `when(cond, a, b)` | `cond ? a : b` |
| `'Total: $total'` | interpolation |
| `foo['bar'], items.at(const .literal(0))` | member and index; reading through `null` gives `null` |
| `text.length, text.isEmpty, text.trim(), text.toUpperCase(), text.contains(x)` | text |
| `items.length, items.where(f), items.map(f), items.any(f), items.append(x), items.removeAt(i)` | lists, with Dart lambdas |
| `maxOf(a, b), minOf(a, b)` | `max`, `min` |
| `lit(100) - discount` | a constant that starts a chain |
| `value.cast<String?>()` | the same expression with another Dart type |

- A constant where an expression is expected is `.literal(x)` ; in a `const` context, `const .literal(1)` .
- `==` compares Dart objects and gives a `bool` , so it does not compile where a condition is expected. Use `.eq()` .
- `when(...)` gives an expression; `.asText` turns it into the text of a `Text` .

## Showing and hiding

`Visibility(visible: ..., child: ...)` shows `child` while the condition is true; `replacement:` is what shows otherwise.

## env

`env` is read-only data the app gives to the screens: the version of the app, the user, the language. The screen reads `env['appVersion']`; the app gives it to every screen or to one:

```dart
TramaFlutter(
  registry: ...,
  env: {'appVersion': '2.0.0'}, // every screen
)

TramaScreen('foo/home', env: {'appVersion': '2.0.0'}) // this screen
```

## Next

[Actions and events](https://trama.arvidev.com/docs/screens/actions/)

Source: https://trama.arvidev.com/docs/screens/state/
