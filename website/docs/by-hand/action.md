---
title: Create an action
description: Add an action of your app (spec, DSL call, Flutter handler, registration) by hand, in either project layout.
---

# Create an action

An action is something the app does when a screen asks: share a link,
open the camera, add to a native cart, show a toast. As an example,
`shop.share`, which returns whether the user shared.

| Step | Three packages | One package |
|---|---|---|
| 1. spec and catalog | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. DSL function | `contracts/lib/widgets.dart` | `lib/trama/contracts/widgets.dart` |
| 3. handler | `app/lib/trama/share.dart` | `lib/trama/share.dart` |
| 4. registration | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 5. use | `screens/lib/screens/*.dart` | `lib/trama/screens/*.dart` |

## 1. The spec {#1-the-spec}

```dart
// contracts.dart
const shareSpec = ActionSpec(
  'shop.share',
  args: {
    'text': Prop(PropType.string, required: true),
    'url': Prop(PropType.string),
  },
  timeout: Duration(seconds: 30),
);

final shopCatalog = TramaCatalog(
  components: const [shopBadge],
  actions: const [showToast, shareSpec], // add it here
  services: const [shopApi],
);
```

`ActionSpec` takes `args` (checked when they are constants), a `version`,
an optional `timeout` (the action fails with `error.type` `timeout`) and
`sensitive: true` to keep its arguments and result out of logs and
observers.

## 2. The DSL function {#2-the-dsl-function}

```dart
// widgets.dart
Action share(Object text, {Object? url, Ref<Object?>? into}) =>
    Do.call(shareSpec, {'text': text, 'url': url}, into);
```

`Do.call` checks the arguments against the spec while the screen is
generated. A `null` argument is left out.

## 3. The handler {#3-the-handler}

```dart
// app/lib/trama/share.dart
import 'package:trama_flutter/trama_flutter.dart';

Future<Object?> share(ActionCall call) async {
  final text = call.string('text')!;
  final url = call.string('url');
  final shared = await nativeShare(text, url: url); // your code
  if (!shared) {
    throw ActionException('The user closed the sheet', type: 'share_cancelled');
  }
  return {'shared': true};
}
```

| `ActionCall` member | What it is |
|---|---|
| `args`, `call['x']`, `string`, `number`, `flag` | the evaluated arguments |
| `state.read(path)`, `state.write(path, value)` | the state of the screen that fired it |
| `buildContext` | the `BuildContext` of the node that fired it, or of its screen once the node left the tree |
| `context.navigator` | the `TramaNavigator` of the screen |
| `ports.service(name)`, `ports.navigate(request)` | the services and the navigation pipeline |
| `cancelled`, `isCancelled`, `cancellation` | the screen left or the event restarted: stop working |

What the handler returns is normalized to JSON (enums become their name,
`DateTime` ISO 8601 text, objects with `toJson()` their result) and goes to
the `into:` of the step. Throw `ActionException(message, type:, data:)`
to fail: the screen sees `error.type`, `error.message` and `error.data`
in `onError`. Check `call.buildContext?.mounted` before using the context
after an `await`.

## 4. Register it {#4-register-it}

```dart
// host.dart, inside buildTrama()
registry: (TramaWidgets()
      ..use(materialComponents)
      ..component(const ComponentDefinition(shopBadge, badge))
      ..action(const ActionDefinition(showToast, toast))
      ..action(const ActionDefinition(shareSpec, share)) // here
      ..service(shopApi, api ?? const NoBackend()))
    .freeze(),
```

with `import 'share.dart';` at the top of `host.dart`. The handler is a
top-level function, so the definition can be `const`.

## 5. Use it in a screen {#5-use-it-in-a-screen}

```dart
final shared = local<Object?>('shared');
final failure = state<String?>('failure', null);

FilledButton(
  onPressed: share('Look at this', url: 'https://example.com/p1', into: shared)
      .onError((e) => Do.when(
            e.isType('share_cancelled'),
            then: Do.nothing,
            orElse: Do.set(failure, e.message),
          )),
  child: const Text('Share'),
)
```

```json
{"do": "shop.share", "text": "Look at this", "url": "https://example.com/p1", "as": "shared",
 "onError": [{"do": "if", "when": "error.type == 'share_cancelled'", "then": [],
              "else": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}]}]}
```

Without `onError`, a failure is reported to `TramaFlutter.onError` and the
sequence stops. See [Actions](../guides/actions.md) for chaining,
policies and cancellation.

## 6. Test it {#6-test-it}

In a screen test, register a fake handler and read what it received:

```dart
final calls = <Map<String, Object?>>[];
final registry = (TramaRegistry<void>()
      ..use(coreFunctions)
      ..use(sdkActions)
      ..action(ActionDefinition(shareSpec, (call) {
        calls.add(call.args);
        return {'shared': true};
      })))
    .freeze();
```

Or record every action with a `RecordingObserver` and
`observer.of<ActionStarted>()`, as the test of `trama create` does.

## Actions or events? {#actions-or-events}

- An **action** is "do this now, and maybe answer": the screen waits for
  it and gets its result or its error.
- An **event** (`Do.emit('order.placed', data)`) is "this happened": it
  goes to `TramaFlutter(onEvent:)` and to the observers, and the screen
  does not wait. Use it for analytics and for state the app owns.

## Checklist {#checklist}

- [ ] the spec is in the `TramaCatalog` of the contracts;
- [ ] the DSL function passes the arguments of the spec to `Do.call`;
- [ ] the handler is registered in `buildTrama()` with the same spec;
- [ ] screens handle its failure with `onError` (the lint rule
      `unhandled_request_error` covers requests; actions are up to you).
