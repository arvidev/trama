---
title: Add a service
description: An HTTP service in four steps, from the spec to a screen that calls it.
---

# Add a service

**Goal:** screens can call `Do.get(ordersApi, '/orders')`, and the app
decides the host and the token.

## 1. The spec (contracts) {#1-the-spec}

```dart
const ordersApi = ServiceSpec('shop.orders', timeout: Duration(seconds: 10));

final shopCatalog = TramaCatalog(services: const [ordersApi]);
```

## 2. The implementation (app) {#2-the-implementation}

```dart
import 'package:trama_core/io.dart';

final ordersService = HttpTramaService(Uri.parse('https://api.example.com/v1'));
```

On the web, write a `TramaService` over your HTTP client; see
[Services](../reference/services.md#in-the-app).

## 3. The registration (app) {#3-the-registration}

```dart
..service(ordersApi, ordersService)
..serviceMiddleware(AuthHeader(tokens), service: ordersApi.name)
```

The middleware adds the token, so screens never see it.

## 4. The use (screen) {#4-the-use}

```dart
late final orders = state<List<Object?>>('orders', []);
late final failure = state<String?>('failure', null);

@override
Action get onInit {
  final r = local<HttpResult>('r');
  return Do.get(ordersApi, '/orders', into: r)
      .onError((e) => failure.set(e.message))
      .then(Do.when(r.ok, then: orders.set(r.body.cast())));
}
```

Always handle the failure with `onError`, and read the result under
`Do.when(r.ok, ...)`. The lint warns when you forget either.

## Test it {#test-it}

```dart
final api = FakeService()..replyJson('GET', '/orders', 200, []);
```

See [Testing](../reference/testing.md).
