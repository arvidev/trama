---
title: Create a service
description: Add an HTTP service (spec, implementation, registration, middlewares) by hand, in either project layout.
---

# Create a service

A service is an API the screens call by name. The screen only names the
service and a relative path (`Do.get(ordersApi, '/orders/7')`); the app
decides the host, the headers and the token. As an example,
`shop.orders`.

| Step | Three packages | One package |
|---|---|---|
| 1. spec and catalog | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. implementation | `app/lib/trama/orders_api.dart` | `lib/trama/orders_api.dart` |
| 3. registration | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 4. use | `screens/lib/screens/*.dart` | `lib/trama/screens/*.dart` |

A service needs no DSL helper: screens use `Do.get`, `Do.post`, `Do.put`,
`Do.patch`, `Do.delete` and `Do.fetch` with the spec.

## 1. The spec {#1-the-spec}

```dart
// contracts.dart
const ordersApi = ServiceSpec('shop.orders', timeout: Duration(seconds: 10));

final shopCatalog = TramaCatalog(
  components: const [shopBadge],
  actions: const [showToast],
  services: const [shopApi, ordersApi], // add it here
);
```

`ServiceSpec` takes a `version`, a `timeout` (the request fails with
`error.type` `timeout`) and `sensitive: true` (observers see only the
method, the path and the status).

## 2. The implementation {#2-the-implementation}

A `TramaService` has one method, `Future<TramaResponse> send(TramaRequest
request)`. On Android, iOS and desktop, `HttpTramaService` of
`package:trama_core/io.dart` is ready: JSON in and out, cancellation
included.

```dart
// app/lib/trama/orders_api.dart
import 'package:trama_core/io.dart';

final ordersService = HttpTramaService(
  Uri.parse('https://api.example.com/v1'),
  headers: const {'accept': 'application/json'},
  timeout: const Duration(seconds: 15),
);
```

On the web, or with the client you already use, write one over
`package:http` (a dependency of the app, not of trama):

```dart
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:trama_flutter/trama_flutter.dart';

final class HttpService implements TramaService {
  HttpService(this.client, this.base);

  final http.Client client;
  final Uri base;

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    final uri = base.replace(
      path: '${base.path}${request.path}',
      queryParameters: request.query.isEmpty ? null : request.query,
    );
    final message = http.Request(request.method, uri)
      ..headers.addAll({'content-type': 'application/json', ...request.headers});
    if (request.body != null) message.body = jsonEncode(request.body);
    final response = await http.Response.fromStream(await client.send(message));
    return TramaResponse(
      response.statusCode,
      body: response.body.isEmpty ? null : jsonDecode(response.body),
      headers: response.headers,
    );
  }
}
```

`request.path` always starts with a single `/` and never leaves the base:
it has no host, no `.` or `..` segment (even percent-encoded), no `\`, `?`
or `#`; the query arrives in `request.query`. The runtime refuses any
other path before calling the service, so appending it to the base path,
as above, is safe. `request.cancellation` tells when the screen no longer
wants the answer.

## 3. Register it, with middlewares {#3-register-it-with-middlewares}

```dart
// host.dart, inside buildTrama()
registry: (TramaWidgets()
      ..use(materialComponents)
      ..service(ordersApi, ordersService) // here
      ..serviceMiddleware(AuthHeader(tokens), service: ordersApi.name))
    .freeze(),
```

A service middleware adds what the screen must never see:

```dart
final class AuthHeader implements ServiceMiddleware {
  AuthHeader(this.tokens);

  final TokenStore tokens; // your code

  @override
  Future<TramaResponse> handle(
    TramaRequest request,
    Next<TramaRequest, TramaResponse> next,
  ) async {
    final response = await next(request.copyWith(
      headers: {...request.headers, 'authorization': 'Bearer ${tokens.access}'},
    ));
    if (response.status != 401) return response;
    await tokens.refresh();
    return next(request.copyWith(
      headers: {...request.headers, 'authorization': 'Bearer ${tokens.access}'},
    ));
  }
}
```

Global service middlewares (without `service:`) run outside the ones of a
service; `request.service` tells them the target. The spec timeout runs
inside all of them.

## 4. Use it in a screen {#4-use-it-in-a-screen}

```dart
final orderId = param<String>('orderId');
final order = state<Map<String, Object?>?>('order', null);
final loading = state('loading', false);
final failure = state<String?>('failure', null);

final screen = Screen(
  id: 'shop/order',
  params: [orderId],
  onInit: _load(),
  build: () => ...,
);

Action _load() {
  final response = local<HttpResult>('response');
  return Do.set(loading, true)
      .then(Do.get(ordersApi, '/orders/$orderId', into: response))
      .onError((e) => Do.set(failure, when(e.isHttp, 'HTTP ${e.status}', e.message)))
      .whenComplete(Do.set(loading, false))
      .then(Do.when(response.ok, then: Do.set(order, response.body)));
}
```

- A 2xx answer goes to `into:` as `{status, body, headers}`
  (`HttpResult`: `response.status`, `response.body`, `response.headers`,
  `response.ok`).
- Any other status fails with `error.type` `http` and
  `error.data = {status, body, headers}`; an exception of the service is
  `network`; the timeout is `timeout`.
- After a handled failure the sequence goes on with `response` set to
  `null`: guard what reads it (`Do.when(response.ok, ...)`). The lint
  rules `unhandled_request_error` and `result_after_on_error` catch both
  mistakes.

## 5. Test it {#5-test-it}

```dart
final api = FakeService()
  ..replyJson('GET', '/orders/A-1', 200, {'id': 'A-1', 'total': 12});
final registry = (TramaRegistry<void>()
      ..use(coreFunctions)
      ..use(sdkActions)
      ..service(ordersApi, api))
    .freeze();
// ... open the screen in a TramaSession and start it ...
expect(api.requestsTo('GET', '/orders/A-1'), hasLength(1));
```

`FakeService` also has `fail` (a network failure), `answer` (a function),
`delay`, `requests` and `inFlight`. See [Testing](../guides/testing.md).

## Checklist {#checklist}

- [ ] the spec is in `services:` of the `TramaCatalog`;
- [ ] the implementation is registered in `buildTrama()` with the same
      spec, with its middlewares;
- [ ] screens use relative paths and handle failures with `onError`.
