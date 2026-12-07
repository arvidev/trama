---
title: Criar um serviço
description: Adicione um serviço HTTP (spec, implementação, registro, middlewares) na mão, em qualquer um dos dois layouts de projeto.
---

# Criar um serviço

Um serviço é uma API que as telas chamam pelo nome. A tela só nomeia o
serviço e um caminho relativo (`Do.get(ordersApi, '/orders/7')`); o app
decide o host, os headers e o token. Como exemplo, `shop.orders`.

| Passo | Três pacotes | Um pacote |
|---|---|---|
| 1. spec e catálogo | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. implementação | `app/lib/trama/orders_api.dart` | `lib/trama/orders_api.dart` |
| 3. registro | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 4. uso | `screens/lib/screens/*.dart` | `lib/trama/screens/*.dart` |

Um serviço não precisa de helper na DSL: as telas usam `Do.get`,
`Do.post`, `Do.put`, `Do.patch`, `Do.delete` e `Do.fetch` com o spec.

## 1. O spec {#1-the-spec}

```dart
// contracts.dart
const ordersApi = ServiceSpec('shop.orders', timeout: Duration(seconds: 10));

final shopCatalog = TramaCatalog(
  components: const [shopBadge],
  actions: const [showToast],
  services: const [shopApi, ordersApi], // add it here
);
```

O `ServiceSpec` aceita uma `version`, um `timeout` (a requisição falha
com `error.type` `timeout`) e `sensitive: true` (os observers veem só o
método, o caminho e o status).

## 2. A implementação {#2-the-implementation}

Um `TramaService` tem um único método, `Future<TramaResponse>
send(TramaRequest request)`. No Android, iOS e desktop, o
`HttpTramaService` de `package:trama_core/io.dart` já resolve: JSON na
entrada e na saída, com cancelamento incluído.

```dart
// app/lib/trama/orders_api.dart
import 'package:trama_core/io.dart';

final ordersService = HttpTramaService(
  Uri.parse('https://api.example.com/v1'),
  headers: const {'accept': 'application/json'},
  timeout: const Duration(seconds: 15),
);
```

Na web, ou com o cliente que você já usa, escreva um em cima do
`package:http` (uma dependência do app, não do trama):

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

O `request.path` sempre começa com uma única `/` e nunca sai da base: não
tem host, nem segmento `.` ou `..` (mesmo com percent-encoding), nem `\`,
`?` ou `#`; a query chega em `request.query`. O runtime recusa qualquer
outro caminho antes de chamar o serviço, então concatená-lo ao caminho da
base, como acima, é seguro. O `request.cancellation` avisa quando a tela
não quer mais a resposta.

## 3. Registre, com middlewares {#3-register-it-with-middlewares}

```dart
// host.dart, inside buildTrama()
registry: (TramaWidgets()
      ..use(materialComponents)
      ..service(ordersApi, ordersService) // here
      ..serviceMiddleware(AuthHeader(tokens), service: ordersApi.name))
    .freeze(),
```

Um middleware de serviço adiciona o que a tela nunca deve ver:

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

Os middlewares de serviço globais (sem `service:`) rodam por fora dos de
um serviço; o `request.service` informa a eles o destino. O timeout do
spec roda por dentro de todos.

## 4. Use em uma tela {#4-use-it-in-a-screen}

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

- Uma resposta 2xx vai para o `into:` como `{status, body, headers}`
  (`HttpResult`: `response.status`, `response.body`, `response.headers`,
  `response.ok`).
- Qualquer outro status falha com `error.type` `http` e `error.data =
  {status, body, headers}`; uma exceção do serviço vira `network`; o
  timeout vira `timeout`.
- Depois de uma falha tratada, a sequência continua com `response` igual
  a `null`: proteja o que o lê (`Do.when(response.ok, ...)`). As regras
  de lint `unhandled_request_error` e `result_after_on_error` pegam os
  dois erros.

## 5. Teste {#5-test-it}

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

O `FakeService` também tem `fail` (uma falha de rede), `answer` (uma
função), `delay`, `requests` e `inFlight`. Veja
[Testes](../guides/testing.md).

## Checklist {#checklist}

- [ ] o spec está em `services:` do `TramaCatalog`;
- [ ] a implementação está registrada em `buildTrama()` com o mesmo spec,
      junto com os middlewares;
- [ ] as telas usam caminhos relativos e tratam as falhas com `onError`.
