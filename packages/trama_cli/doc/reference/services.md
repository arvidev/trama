---
title: Services and requests
description: HTTP from a screen through services the app registers. ServiceSpec, Do.get and the other verbs, results and errors, the TramaService of the app and its middlewares.
---

# Services and requests

A screen never talks to a host. It names a **service** and a relative
path; the app decides the host, the headers and the token.

```text
screen:   Do.get(shopApi, '/orders/7')
            │  {"do": "fetch", "service": "shop.api", "path": "/orders/7"}
            ▼
app:      registry.service(shopApi, HttpTramaService(Uri.parse('https://api.example.com/v1')))
            │  middlewares add the token, retry on 401, log
            ▼
          GET https://api.example.com/v1/orders/7
```

## The contract: `ServiceSpec` {#servicespec}

```dart
// contracts
const shopApi = ServiceSpec('shop.api');
const wallet = ServiceSpec(
  'shop.wallet',
  timeout: Duration(seconds: 10),
  sensitive: true,
);

final shopCatalog = TramaCatalog(services: const [shopApi, wallet]);
```

| Option | What it does |
|---|---|
| `version` | raise it when screens depend on a change of the API (`1` by default) |
| `timeout` | the request fails with `e.type` `timeout` after it |
| `sensitive` | observers see only the method, the path and the status |

## In the screen {#in-the-screen}

| DSL | Request |
|---|---|
| `Do.get(shopApi, '/orders', query: {'page': page}, into: r)` | `GET /orders?page=...` |
| `Do.post(shopApi, '/orders', body: draft, into: r)` | `POST` with a JSON body |
| `Do.put`, `Do.patch(...)` | the same with `PUT`, `PATCH` |
| `Do.delete(shopApi, '/orders/$id')` | `DELETE` |
| `Do.fetch(shopApi, '/orders', method: .head)` | any method |

- The path is a text: a constant, an interpolation (`'/orders/$id'`) or
  `path.asText`. It never leaves the service: no host, no `..`, no `?`
  or `#`. The query goes in `query:`.
- `body:` is a `Value<Object?>`: a state as it is (`body: draft`) or
  `.literal({...})` with expressions inside.
- `query:` and `headers:` are maps of values.

```dart
final class OrderScreen extends Screen {
  OrderScreen() : super('shop/order');

  late final orderId = param<String>('orderId');
  late final order = state<Map<String, Object?>?>('order', null);
  late final loading = state('loading', false);
  late final failure = state<String?>('failure', null);

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit {
    final response = local<HttpResult>('response');
    return loading
        .set(const .literal(true))
        .then(Do.get(shopApi, '/orders/$orderId', into: response))
        .onError(
          (e) => failure.set(
            when(e.isHttp, .literal('HTTP ${e.status}'), e.message),
          ),
        )
        .whenComplete(loading.set(const .literal(false)))
        .then(Do.when(response.ok, then: order.set(response.body.cast())));
  }

  @override
  Widget build() => Visibility(
    visible: loading.not(),
    replacement: const LinearProgressIndicator(),
    child: Text(failure.orElse(.literal('Order ${order['id']}')).asText),
  );
}
```

## Results and errors {#results-and-errors}

- A 2xx answer lands in `into:` as an `HttpResult`: `r.status`, `r.body`,
  `r.headers`, `r.ok`.
- Another status fails with `e.type` `http`, and `e.status`, `e.body`.
- An exception of the service is `network`; the timeout is `timeout`.
- After a handled failure the sequence goes on and `r` is `null`. Guard
  what reads it: `Do.when(r.ok, then: ...)`.

The lint rules `unhandled_request_error` and `result_after_on_error`
catch a missing `onError` and an unguarded read. More in
[Actions](./actions.md#errors).

## In the app: `TramaService` {#in-the-app}

A service is one method: `Future<TramaResponse> send(TramaRequest
request)`. On Android, iOS and desktop, `HttpTramaService` of
`package:trama_core/io.dart` is ready, with JSON in and out and
cancellation:

```dart
import 'package:trama_core/io.dart';

final shopService = HttpTramaService(
  Uri.parse('https://api.example.com/v1'),
  headers: const {'accept': 'application/json'},
  timeout: const Duration(seconds: 15),
);
```

The `authorization`, `cookie` and `proxy-authorization` it is given in
`headers` win over the ones a screen sends (`protectedHeaders`), the
screen never sees `set-cookie` (`forwardSetCookie`), and a body over
`maxResponseBytes` (8 MiB) fails as `network`. See
[The Flutter app](./flutter-app.md#ports).

On the web, or with the HTTP client you already use, write one:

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
      ..headers.addAll({
        'content-type': 'application/json',
        ...request.headers,
      });
    if (request.body != null) message.body = jsonEncode(request.body);
    final response = await http.Response.fromStream(
      await client.send(message),
    );
    return TramaResponse(
      response.statusCode,
      body: response.body.isEmpty ? null : jsonDecode(response.body),
      headers: response.headers,
    );
  }
}
```

`request.path` always starts with one `/` and never leaves the base, so
appending it is safe. `request.cancellation` tells when the screen no
longer wants the answer.

## Registration and middlewares {#registration-and-middlewares}

```dart
registry: (TramaWidgets()
      ..use(materialComponents)
      ..service(shopApi, shopService)
      ..serviceMiddleware(AuthHeader(tokens), service: shopApi.name))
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
    Future<TramaResponse> send() => next(
      request.copyWith(
        headers: {...request.headers, 'authorization': 'Bearer ${tokens.access}'},
      ),
    );
    final response = await send();
    if (response.status != 401) return response;
    await tokens.refresh();
    return send();
  }
}
```

A middleware without `service:` runs for every service;
`request.service` tells it the target.

## Tests {#tests}

`FakeService` of `package:trama/testing.dart` answers requests in tests:

```dart
final api = FakeService()
  ..replyJson('GET', '/orders/A-1', 200, {'id': 'A-1', 'total': 12});
```

It also has `fail` (a network failure), `answer` (a function), `delay`,
`requests` and `requestsTo`. See [Testing](./testing.md).

## Lists from a service {#lists-from-a-service}

A list that comes page by page is a feed. See
[Lists in pages](./forms-and-lists.md#lists-in-pages).
