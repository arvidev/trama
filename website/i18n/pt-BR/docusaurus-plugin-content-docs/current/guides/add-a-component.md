---
title: Criar um componente
description: Um componente do seu app em cinco passos, da classe do contrato até a tela que usa ele.
---

# Criar um componente

**Objetivo:** as telas poderem escrever `PriceTag(amount: price)` e o app
desenhar com o widget dele. O porquê de cada passo está em
[Contratos](../reference/contracts.md).

| Passo | Três pacotes | Um pacote |
|---|---|---|
| 1. a classe | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. o catálogo | o mesmo arquivo | o mesmo arquivo |
| 3. o builder | `app/lib/trama/price_tag.dart` | `lib/trama/price_tag.dart` |
| 4. o registro | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 5. o uso | uma tela | uma tela |

## 1. A classe {#1-the-class}

```dart
final class PriceTag extends TramaWidget {
  const PriceTag({super.key, required this.amount, this.strike});

  factory PriceTag.fromJson(NodeReader r) => PriceTag(
    amount: r.require<num>('amount', PropType.number),
    strike: r.config.boolean('strike'),
  );

  final Value<num> amount; // variable: follows the state
  final bool? strike; // configuration: a constant

  @override
  String get type => 'shop.priceTag';

  @override
  void encode(NodeWriter w) => w
    ..value('amount', amount)
    ..config('strike', strike);
}
```

Escolha o [tipo](../reference/props.md) de cada prop: `Value<T>` para o que
acompanha o estado, `String` para texto, o tipo simples para configuração.

## 2. O catálogo {#2-the-catalog}

```dart
final shopCatalog = TramaCatalog(
  components: [specOf(PriceTag.fromJson)],
);
```

## 3. O builder {#3-the-builder}

```dart
import 'package:material_ui/material_ui.dart';
import 'package:shop_contracts/contracts.dart';
import 'package:trama_flutter/trama_flutter.dart';

final class PriceTagBuilder extends TramaBuilder<PriceTag> {
  const PriceTagBuilder();

  @override
  Widget build(BuildContext context, PriceTag node, TramaBuildScope s) {
    final amount = s.watch(node.amount) ?? 0;
    return Text(
      '\$${amount.toStringAsFixed(2)}',
      style: TextStyle(
        decoration: node.strike == true ? TextDecoration.lineThrough : null,
      ),
    );
  }
}
```

## 4. O registro {#4-the-registration}

```dart
..node(PriceTag.fromJson, const PriceTagBuilder())
```

## 5. O uso {#5-the-use}

```dart
PriceTag(amount: price)
PriceTag(amount: const .literal(9.9), strike: true)
```

## Antes de publicar {#before-you-ship}

- Um app lançado antes deste componente não consegue abrir telas que o
  usam. Envolva ele em `Fallback` se apps mais antigos precisam continuar
  com a mesma tela. Veja
  [Quando o app não tem um componente](../reference/contracts.md#when-the-app-does-not-have-a-component).
- Aumente `int get version` quando as telas passarem a depender de uma
  mudança.
