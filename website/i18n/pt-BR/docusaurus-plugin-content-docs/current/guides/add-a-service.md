---
title: Criar um serviço
description: Um serviço HTTP em quatro passos, do spec até a tela que chama ele.
---

# Criar um serviço

**Objetivo:** as telas poderem chamar `Do.get(ordersApi, '/orders')`, e o
app decidir o host e o token.

## 1. O spec (contratos) {#1-the-spec}

```dart
const ordersApi = ServiceSpec('shop.orders', timeout: Duration(seconds: 10));

final shopCatalog = TramaCatalog(services: const [ordersApi]);
```

## 2. A implementação (app) {#2-the-implementation}

```dart
import 'package:trama_core/io.dart';

final ordersService = HttpTramaService(Uri.parse('https://api.example.com/v1'));
```

Na web, escreva um `TramaService` sobre o seu cliente HTTP; veja
[Serviços](../reference/services.md#in-the-app).

## 3. O registro (app) {#3-the-registration}

```dart
..service(ordersApi, ordersService)
..serviceMiddleware(AuthHeader(tokens), service: ordersApi.name)
```

O middleware adiciona o token, então as telas nunca o veem.

## 4. O uso (tela) {#4-the-use}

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

Trate sempre a falha com `onError` e leia o resultado dentro de
`Do.when(r.ok, ...)`. O lint avisa quando você esquece qualquer um dos
dois.

## Teste {#test-it}

```dart
final api = FakeService()..replyJson('GET', '/orders', 200, []);
```

Veja [Testes](../reference/testing.md).
