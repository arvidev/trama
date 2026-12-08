---
title: Carregar uma lista página por página
description: Uma lista preguiçosa alimentada por um serviço, com puxar para atualizar, um estado vazio e a próxima página carregada perto do fim.
---

# Carregar uma lista página por página

**Objetivo:** uma lista de pedidos que carrega 20 por vez de um serviço,
com puxar para atualizar e uma mensagem quando não há nenhum.

```dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class OrdersScreen extends Screen {
  OrdersScreen() : super('shop/orders');

  late final orders = feed<Map<String, Object?>>(
    'orders',
    by: .cursor,
    key: (order) => order['id'],
    load: (page) {
      final r = local<HttpResult>('r');
      return Do.get(
        shopApi,
        '/orders',
        query: {'cursor': page.cursor, 'limit': page.size},
        into: r,
      ).then(
        Do.returns(.literal({'items': r.body['data'], 'next': r.body['next']})),
      );
    },
  );

  @override
  Widget build() => RefreshIndicator(
    onRefresh: orders.refresh(),
    child: ListView(
      feed: orders,
      empty: const Center(child: Text('No orders')),
      children: [
        ForEach(
          orders.items,
          (order) => ListTile(title: Text('${order['number']}')),
          key: (order) => order['id'],
        ),
      ],
    ),
  );
}
```

| Peça | O que faz |
|---|---|
| `feed(..., by: .cursor)` | a próxima página começa no `next` da anterior; um `next` `null` é o fim |
| `load: (page) => ...` | a ação de uma página, terminando com `Do.returns(.literal({'items': ..., 'next': ...}))` |
| `ListView(feed: orders)` | carrega a primeira página quando aparece, e a próxima perto do fim |
| `empty:` | mostrado quando a primeira página não tem itens; `loading`, `error`, `end` e `moreError` funcionam do mesmo jeito |
| `orders.refresh()` | carrega a primeira página de novo; o spinner fica até ela chegar |

O feed cuida do resto: uma requisição por vez, respostas atrasadas, itens
repetidos (pelo `key`) e novas tentativas depois de uma falha. Números de
página e offsets também funcionam (`by: .page`, `by: .offset`). Veja
[Listas em páginas](../reference/forms-and-lists.md#lists-in-pages).
