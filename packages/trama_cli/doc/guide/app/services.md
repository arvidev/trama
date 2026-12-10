<!-- Generated from https://trama.arvidev.com/docs/app/services/; edit the site. -->

# Services

A service is how a screen gets data: the screen asks a named service for a path, and the app decides how to answer, usually with your API.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## 1. The contract

`foo_contracts.dart`:

```dart
const fooApi = ServiceSpec('foo.api');
```

The catalog lists it in `services:`. `ServiceSpec('foo.api', timeout: Duration(seconds: 10), sensitive: true)` sets a timeout and hides the bodies from logs.

## 2. A screen calls it

`foo_load_screen.dart`:

```dart
import 'package:trama/widgets.dart';

import '../contracts/foo_contracts.dart';

final class FooLoadScreen extends Screen {
  FooLoadScreen() : super('foo/load');

  late final foo = state<Map<String, Object?>?>('foo', null);
  late final loading = state('loading', false);
  late final failure = state<String?>('failure', null);

  @override
  Action get onInit {
    final response = local<HttpResult>('response');
    return loading
        .set(const .literal(true))
        .then(Do.get(fooApi, '/foos/1', into: response))
        .onError(
          (e) => failure.set(
            when(e.isHttp, .literal('HTTP ${e.status}'), e.message),
          ),
        )
        .whenComplete(loading.set(const .literal(false)))
        .then(Do.when(response.ok, then: foo.set(response.body.cast())));
  }

  @override
  Widget build() => Visibility(
    visible: loading.not(),
    replacement: const LinearProgressIndicator(),
    child: Text(failure.orElse(.literal('Foo ${foo['title']}')).asText),
  );
}
```

- `Do.get(fooApi, '/foos/1', into: response)` sends a request; `Do.post` , `Do.put` , `Do.patch` and `Do.delete` take a `body` . `query:` and `headers:` take expressions.
- `response.ok` , `response.status` and `response.body` read the answer.
- `.onError((e) => ...)` runs when the step fails, and the sequence goes on; `.whenComplete(...)` runs in any case.

|   |   |
| --- | --- |
| `e.message` | the message |
| `e.status, e.body, e.headers` | of an HTTP failure |
| `e.isHttp, e.isNetwork, e.isTimeout` | the kind of failure |
| `e.isType('...')` | an error type of your app |

## 3. The app answers it

`HttpTramaService`, from `package:trama_core/io.dart`, sends the requests to a base URL as JSON. Add `trama_core` to the app: `flutter pub add trama_core`.

`trama_setup.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'contracts/foo_contracts.dart';
import 'foo_badge_builder.dart';
import 'show_foo_toast_handler.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..node(FooBadge.fromJson, const FooBadgeBuilder())
        ..handler(ShowFooToast.fromJson, const ShowFooToastHandler())
        ..service(
          fooApi,
          api ?? HttpTramaService(Uri.parse('https://api.example.com/v1')),
        ))
      .freeze(),
  remote: const AssetSource('assets/trama'),
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
);
```

Any class that implements `TramaService` (one method, `send(TramaRequest)`, returning a `TramaResponse`) answers a service: a client of your own, a local database, a fake in tests.

## Headers, tokens and retries

A `ServiceMiddleware` sees every request of a service before it leaves:

`auth_header.dart`:

```dart
/// Adds the token of the user to every request of foo.api.
final class AuthHeader implements ServiceMiddleware {
  AuthHeader(this.token);

  final String Function() token;

  @override
  Future<TramaResponse> handle(
    TramaRequest request,
    Next<TramaRequest, TramaResponse> next,
  ) => next(
    request.copyWith(
      headers: {...request.headers, 'authorization': 'Bearer ${token()}'},
    ),
  );
}
```

```dart
..serviceMiddleware(AuthHeader(() => session.token), service: fooApi.name)
```

## Next

[Theme](https://trama.arvidev.com/docs/app/theme/)

Source: https://trama.arvidev.com/docs/app/services/
