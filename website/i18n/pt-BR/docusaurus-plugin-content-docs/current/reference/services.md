---
title: Serviços e requisições
description: HTTP a partir de uma tela, por meio de serviços que o app registra. ServiceSpec, Do.get e os outros verbos, resultados e erros, o TramaService do app e os seus middlewares.
---

# Serviços e requisições

Uma tela nunca fala com um host. Ela nomeia um **serviço** e um caminho
relativo; o app decide o host, os headers e o token.

```text
screen:   Do.get(shopApi, '/orders/7')
            │  {"do": "fetch", "service": "shop.api", "path": "/orders/7"}
            ▼
app:      registry.service(shopApi, HttpTramaService(Uri.parse('https://api.example.com/v1')))
            │  middlewares add the token, retry on 401, log
            ▼
          GET https://api.example.com/v1/orders/7
```

## O contrato: `ServiceSpec` {#servicespec}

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

| Opção | O que faz |
|---|---|
| `version` | aumente quando as telas dependem de uma mudança da API (`1` por padrão) |
| `timeout` | a requisição falha com `e.type` `timeout` depois dele |
| `sensitive` | os observers veem só o método, o caminho e o status |

## Na tela {#in-the-screen}

| DSL | Requisição |
|---|---|
| `Do.get(shopApi, '/orders', query: {'page': page}, into: r)` | `GET /orders?page=...` |
| `Do.post(shopApi, '/orders', body: draft, into: r)` | `POST` com corpo JSON |
| `Do.put`, `Do.patch(...)` | o mesmo com `PUT`, `PATCH` |
| `Do.delete(shopApi, '/orders/$id')` | `DELETE` |
| `Do.fetch(shopApi, '/orders', method: .head)` | qualquer método |

- O caminho é um texto: uma constante, uma interpolação (`'/orders/$id'`) ou
  `path.asText`. Ele nunca sai do serviço: sem host, sem `..`, sem `?`
  nem `#`. A query vai em `query:`.
- `body:` é um `Value<Object?>`: um estado como está (`body: draft`) ou
  `.literal({...})` com expressões dentro.
- `query:` e `headers:` são mapas de valores.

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

## Resultados e erros {#results-and-errors}

- Uma resposta 2xx cai em `into:` como um `HttpResult`: `r.status`, `r.body`,
  `r.headers`, `r.ok`.
- Outro status falha com `e.type` `http`, e `e.status`, `e.body`.
- Uma exceção do serviço é `network`; o timeout é `timeout`.
- Depois de uma falha tratada a sequência continua e `r` é `null`. Proteja
  o que o lê: `Do.when(r.ok, then: ...)`.

As regras de lint `unhandled_request_error` e `result_after_on_error`
pegam um `onError` ausente e uma leitura sem proteção. Mais em
[Ações](./actions.md#errors).

## No app: `TramaService` {#in-the-app}

Um serviço é um método: `Future<TramaResponse> send(TramaRequest
request)`. No Android, iOS e desktop, o `HttpTramaService` de
`package:trama_core/io.dart` já vem pronto, com JSON de entrada e saída e
cancelamento:

```dart
import 'package:trama_core/io.dart';

final shopService = HttpTramaService(
  Uri.parse('https://api.example.com/v1'),
  headers: const {'accept': 'application/json'},
  timeout: const Duration(seconds: 15),
);
```

Os `authorization`, `cookie` e `proxy-authorization` que ele recebe em
`headers` prevalecem sobre os que uma tela envia (`protectedHeaders`), a
tela nunca vê o `set-cookie` (`forwardSetCookie`), e um corpo acima de
`maxResponseBytes` (8 MiB) falha como `network`. Veja
[O app Flutter](./flutter-app.md#ports).

Na web, ou com o cliente HTTP que você já usa, escreva um:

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

`request.path` sempre começa com uma `/` e nunca sai da base, então
concatená-lo é seguro. `request.cancellation` avisa quando a tela não quer
mais a resposta.

## Registro e middlewares {#registration-and-middlewares}

```dart
registry: (TramaWidgets()
      ..use(materialComponents)
      ..service(shopApi, shopService)
      ..serviceMiddleware(AuthHeader(tokens), service: shopApi.name))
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

Um middleware sem `service:` roda para todo serviço;
`request.service` diz a ele qual é o alvo.

## Testes {#tests}

O `FakeService` de `package:trama/testing.dart` responde requisições em
testes:

```dart
final api = FakeService()
  ..replyJson('GET', '/orders/A-1', 200, {'id': 'A-1', 'total': 12});
```

Ele também tem `fail` (uma falha de rede), `answer` (uma função), `delay`,
`requests` e `requestsTo`. Veja [Testes](./testing.md).

## Listas vindas de um serviço {#lists-from-a-service}

Uma lista que chega página por página é um feed. Veja
[Listas em páginas](./forms-and-lists.md#lists-in-pages).
