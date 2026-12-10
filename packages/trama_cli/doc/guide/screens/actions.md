<!-- Generated from https://trama.arvidev.com/docs/screens/actions/; edit the site. -->

# Actions and events

An action is what a screen does when something happens: a tap, a change, the screen opening, an event from the app. Actions are steps in the JSON that the app runs.

The files of this section go in the folder of the screens: `lib/screens/` (quick) or `screens/lib/` (good practices).

`foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final count = state('count', 0);
  late final message = state('message', '');

  late final save = NamedAction<int>(
    'save',
    build: (p) => Do.all([
      message.set(.literal('Saved $count')),
      Do.emit('foo.saved', count),
      Do.returns(count),
    ]),
  );

  @override
  Action get onInit => message.set(const .literal('Ready'));

  @override
  Map<String, Action> get on => {
    'reset': count.set(const .literal(0)),
    'setCount': count.set(event['value'].cast<int>()),
  };

  @override
  Widget build() => Column(
    children: [
      Text('$message'),
      Text('$count taps'),
      FilledButton(
        key: const Key('add'),
        onPressed: count
            .set(count + const .literal(1))
            .then(
              Do.when(
                count > const .literal(4),
                then: count.set(const .literal(0)),
              ),
            ),
        child: const Text('+'),
      ),
      FilledButton(
        key: const Key('save'),
        onPressed: Do.run(save),
        child: const Text('Save'),
      ),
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
    "message": "",
    "count": 0
  },
  "actions": {
    "save": [
      {
        "do": "set",
        "path": "message",
        "value": {
          "$": "'Saved ${count}'"
        }
      },
      {
        "do": "emit",
        "name": "foo.saved",
        "data": {
          "$": "count"
        }
      },
      {
        "do": "return",
        "value": {
          "$": "count"
        }
      }
    ]
  },
  "on": {
    "init": [
      {
        "do": "set",
        "path": "message",
        "value": "Ready"
      }
    ],
    "reset": [
      {
        "do": "set",
        "path": "count",
        "value": 0
      }
    ],
    "setCount": [
      {
        "do": "set",
        "path": "count",
        "value": {
          "$": "event.value"
        }
      }
    ]
  },
  "root": {
    "type": "column",
    "children": [
      {
        "type": "text",
        "data": {
          "$": "'${message}'"
        }
      },
      {
        "type": "text",
        "data": {
          "$": "'${count} taps'"
        }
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
            },
            {
              "do": "if",
              "when": "count > 4",
              "then": [
                {
                  "do": "set",
                  "path": "count",
                  "value": 0
                }
              ]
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
        "type": "filledButton",
        "id": "save",
        "on": {
          "pressed": [
            {
              "do": "run",
              "name": "save"
            }
          ]
        },
        "children": [
          {
            "type": "text",
            "data": "Save"
          }
        ]
      }
    ]
  }
}
```

## Steps and chaining

| Dart | What it does |
| --- | --- |
| `count.set(value)` | writes a state |
| `a.then(b)` | `a`, then `b` |
| `Do.all([a, b])` | the steps in order |
| `Do.when(cond, then: a, orElse: b)` | `a` or `b` |
| `Do.parallel([a, b])` | starts both; the next step runs when both end |
| `Do.unawaited(a)` | starts `a` and goes on without waiting |
| `a.whenComplete(b)` | `b` after `a`, whatever happened |
| `Do.run(save, args, into)` | runs a named action |
| `Do.returns(value)` | the result of a named action |
| `Do.emit('name', data)` | an event to the app |
| `Do.nothing` | no step |

Calling a service of the app and navigating are actions too: see section 4.

## Named actions

`NamedAction` writes a sequence once, under a name, and `Do.run` runs it from any place of the screen. `params:` lists its arguments, read with `p('name')`; `Do.returns` gives its result, which `Do.run(save, {}, result)` puts in a `local`.

## When the screen opens

`onInit` runs once, when the screen opens.

## Events to the app

`Do.emit('foo.saved', count)` sends an event with a name and data. The app receives it in `onEvent`:

```dart
TramaScreen(
  'foo/home',
  onEvent: (event) => print('${event.name}: ${event.data}'), // foo.saved: 2
)
```

## Events from the app

`on` maps an event name to an action; `event['value']` reads the data of the event. The app sends it through the controller of the screen:

```dart
TramaController? controller;

TramaScreen('foo/home', onController: (c) => controller = c)

await controller?.dispatch('setCount', {'value': 9});
```

## Firing again while running

`.policy(...)` says what happens when the event fires again before the action ends; `.debounce(duration)` waits until the firings stop:

|   |   |
| --- | --- |
| `.drop` | (default) the new firing is ignored: a double tap runs once |
| `.restart` | the running sequence is cancelled and a new one starts |
| `.queue` | the new firing waits for the previous one |

`chaining.dart`:

```dart
final class ChainingScreen extends Screen {
  ChainingScreen() : super('foo/chaining');

  late final query = state('query', '');
  late final a = state('a', 0);
  late final b = state('b', 0);
  late final busy = state('busy', false);
  late final result = local<int?>('result');

  late final search = NamedAction<int>(
    'search',
    build: (p) => Do.returns(query.length),
  );

  @override
  Widget build() => Column(
    children: [
      TextField(
        bind: query,
        onChanged: Do.run(search).debounce(
          const Duration(milliseconds: 300),
          policy: .restart,
        ),
      ),
      FilledButton(
        onPressed: Do.all([
          busy.set(const .literal(true)),
          Do.parallel([
            a.set(const .literal(1)),
            b.set(const .literal(2)),
          ]),
          Do.unawaited(Do.emit('foo.opened')),
          Do.run(search, const {}, result),
        ])
            .whenComplete(busy.set(const .literal(false)))
            .policy(.queue),
        child: const Text('Go'),
      ),
      Text('${lit(100) - a}'),
    ],
  );
}
```

## Next

[Screen parameters](https://trama.arvidev.com/docs/screens/params/)

Source: https://trama.arvidev.com/docs/screens/actions/
