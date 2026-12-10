<!-- Generated from https://trama.arvidev.com/docs/delivery/errors/; edit the site. -->

# Errors and observability

No error of a screen crashes the app. Every one becomes a `TramaError` with a `kind`, goes to `onError` and to the observers, and the screen shows what fits.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## The kinds of error

| kind | When | What the user sees |
| --- | --- | --- |
| `load` | no place could give the screen: sources failed, a hash did not match, the screen is not in the manifest | `errorBuilder` |
| `version` | no candidate fits the app; `TramaLoadError.missing` lists what is missing | `errorBuilder` |
| `format` | the JSON does not follow the protocol | `errorBuilder` |
| `unknownComponent` | a component the app does not have, with no `fallback` | `unknownBuilder` |
| `build` | a builder threw | `nodeErrorBuilder`, that node only |
| `expression` | an expression failed | the value is `null` |
| `action` | a step failed with no `onError`; the sequence stopped | nothing |
| `defer` | a `Defer` could not be loaded | its `error` |
| `extension` | an observer or a hook threw | nothing |

```dart
TramaFlutter(
  registry: registry,
  remote: ...,
  onError: (error) => crashReporter.log('${error.kind.name}: ${error.message}'),
)
```

## Logs

`LoggingObserver` writes one line for each thing that happens:

```dart
..observer(LoggingObserver(debugPrint))
```

```text
[trama] foo/login loaded from remote (manifest remote) in 41 ms
[trama] foo/login opened
[trama] foo/login state user = {name: Ada, password: [REDACTED]}
[trama] foo/login action fetch {body: {name: Ada, password: [REDACTED]}, method: POST, path: /login, service: foo.api}
[trama] foo.api POST /login 500 in 0 ms
[trama] foo/login error TramaError(action): action "fetch" failed: service "foo.api" answered 500 to POST /login [screen foo/login · root.on.pressed[1]]
```

## Observers of your own

An observer receives every `TramaObservation` (`ScreenOpened`, `ScreenLoaded`, `ActionStarted`, `ActionFailed`, `StateChanged`, `ServiceRequested`, `Navigated`, `ErrorReported` and others) and changes nothing:

`analytics.dart`:

```dart
import 'package:trama_flutter/trama_flutter.dart';

/// Sends what happens in the screens to your analytics.
final class Analytics implements TramaObserver {
  Analytics(this.track);

  final void Function(String event) track;

  @override
  void observe(TramaObservation event) {
    switch (event) {
      case ScreenOpened(:final screen):
        track('open $screen');
      case ActionFailed(:final name, :final errorType):
        track('fail $name:$errorType');
      default:
    }
  }
}
```

```dart
..observer(Analytics(tracker.track))
```

```text
[open foo/login, fail fetch:http]
```

## Personal data stays out

Before an observation reaches an observer, and before an error reaches `onError`, trama hides the values of keys such as password, token, authorization, cookie, pin, cvv, card number, cpf and cnpj, values marked `sensitive`, and text shaped like a JWT or `Bearer <value>`. They become `[REDACTED]`, as in the logs above. Your own code (handlers, services, builders) still gets the real values. To add keys:

```dart
..redactKeys([
  ...RedactKey.defaults,
  RedactKey.contains('email'),
  RedactKey.word('card number'),
])
```

## Next

The screens come from a server. Section 6 splits the work between teams and repositories.

Source: https://trama.arvidev.com/docs/delivery/errors/
