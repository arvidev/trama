---
title: Criar uma tela
description: Uma tela nova em quatro passos, da classe até o app mostrando ela.
---

# Criar uma tela

**Objetivo:** uma tela nova `shop/orders` que o app consiga abrir.

## 1. Escreva a classe {#1-write-the-class}

Em qualquer arquivo de `lib/` do pacote de telas:

```dart
// screens/lib/orders/orders_screen.dart
import 'package:trama/widgets.dart';

final class OrdersScreen extends Screen {
  OrdersScreen() : super('shop/orders');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count orders'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('Add'),
      ),
    ],
  );
}
```

O id começa com o namespace do módulo.

## 2. Liste no módulo {#2-list-it-in-the-module}

```dart
@override
List<Screen> get screens => [HomeScreen(), OrdersScreen()];
```

Uma classe de tela que nenhum módulo lista faz a exportação falhar com
`unlisted-screen`.

## 3. Exporte e confira {#3-export-and-check}

Com o app ligado (`trama link`, veja [Edições ao vivo](../app/live-edits.md))
ou o `trama dev` rodando, basta salvar. Sem nenhum dos dois:

```bash
trama export --out ../app/assets/trama
dart test
```

## 4. Abra a tela {#4-open-it}

A partir de outra tela:

```dart
FilledButton(onPressed: Do.push(OrdersScreen()), child: const Text('Orders'))
```

A partir do Flutter:

```dart
await openTramaScreen(context, 'shop/orders');
```

Para registrá-la no `go_router`, no flutter_modular ou nas suas rotas
nomeadas, veja [Rotas e roteadores](../app/routing.md).

## Próximos passos {#next}

- Params e estado: [Estado e expressões](../reference/state-and-expressions.md).
- Opções como `onInit` e `canPop`:
  [Telas e módulos](../reference/screens-and-modules.md#screen-options).
- Um teste para ela: [Testes](../reference/testing.md).
