---
title: Add a component
description: A component of your app in five steps, from the contract class to the screen that uses it.
---

# Add a component

**Goal:** screens can write `PriceTag(amount: price)` and the app draws
it with its own widget. Why each step exists is in
[Contracts](../reference/contracts.md).

| Step | Three packages | One package |
|---|---|---|
| 1. the class | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. the catalog | the same file | the same file |
| 3. the builder | `app/lib/trama/price_tag.dart` | `lib/trama/price_tag.dart` |
| 4. the registration | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 5. the use | a screen | a screen |

## 1. The class {#1-the-class}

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

Pick the [kind](../reference/props.md) of each prop: `Value<T>` for what
follows the state, `String` for text, the plain type for configuration.

## 2. The catalog {#2-the-catalog}

```dart
final shopCatalog = TramaCatalog(
  components: [specOf(PriceTag.fromJson)],
);
```

## 3. The builder {#3-the-builder}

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

## 4. The registration {#4-the-registration}

```dart
..node(PriceTag.fromJson, const PriceTagBuilder())
```

## 5. The use {#5-the-use}

```dart
PriceTag(amount: price)
PriceTag(amount: const .literal(9.9), strike: true)
```

## Before you ship {#before-you-ship}

- An app released before this component cannot open screens that use
  it. Wrap it in `Fallback` if older apps must keep the same screen. See
  [When the app does not have a component](../reference/contracts.md#when-the-app-does-not-have-a-component).
- Raise `int get version` when screens start to depend on a change.
