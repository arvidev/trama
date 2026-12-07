---
title: Criar um componente
description: Adicione um componente do seu app (spec, widget da DSL, builder Flutter, registro) na mão, em qualquer um dos dois layouts de projeto.
---

# Criar um componente

Um componente é um widget do seu app que as telas podem usar: um card de
produto, uma avaliação, um gráfico. Como exemplo, um `shop.rating` que
mostra estrelas e deixa o usuário escolher um valor.

| Passo | Três pacotes | Um pacote |
|---|---|---|
| 1. spec e catálogo | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. widget da DSL | `contracts/lib/widgets.dart` | `lib/trama/contracts/widgets.dart` |
| 3. builder Flutter | `app/lib/trama/rating.dart` | `lib/trama/rating.dart` |
| 4. registro | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 5. uso | `screens/lib/screens/*.dart` | `lib/trama/screens/*.dart` |

## 1. O spec {#1-the-spec}

```dart
// contracts.dart
const shopRating = ComponentSpec(
  'shop.rating',
  props: {
    'max': Prop(PropType.integer),
    'size': Prop(PropType.oneOf(['small', 'large'])),
  },
  events: {'change'},
  bind: PropType.integer,
);

final shopCatalog = TramaCatalog(
  components: const [shopBadge, shopRating], // add it here
  actions: const [showToast],
  services: const [shopApi],
);
```

| Campo | O que declara |
|---|---|
| name | `namespace.name`; nomes sem ponto pertencem ao trama |
| `props` | `Prop(type, required:)` com `PropType.string`, `number`, `integer`, `boolean`, `color`, `insets`, `list`, `map`, `any` ou `oneOf([...])` |
| `events` | nomes sem `on` (`tap`, `change`), disparados pelo builder |
| `slots` | widgets filhos nomeados (`leading`, `trailing`) |
| `children` | `ChildPolicy.none` (padrão), `one` ou `many` |
| `bind` | o tipo de um valor que o componente lê e escreve no estado (campos de entrada) |
| `sensitive` | `true` quando o valor é dado pessoal ou segredo (senha, número de cartão): os observers veem `[REDACTED]` no estado que ele vincula e no `event` que os handlers dele escrevem ou emitem ([mais](../guides/components.md#sensitive-components)) |
| `version` | um inteiro, `1` por padrão; aumente quando telas novas dependerem de uma mudança |

## 2. O widget da DSL {#2-the-dsl-widget}

Para que as telas escrevam `ShopRating(...)` como um widget Flutter:

```dart
// widgets.dart
final class ShopRating extends StatelessWidget {
  const ShopRating({super.key, this.bind, this.max, this.size, this.onChanged});

  final Ref<int?>? bind;
  final Object? max;
  final String? size;
  final Action? onChanged;

  @override
  Widget build(BuildContext context) => Node(
    shopRating,
    key: key,
    bind: bind,
    props: {'max': max, 'size': size},
    on: {'change': onChanged},
  );
}
```

- As props são `Object` (ou `Object?`) para aceitar constantes e
  expressões: `ShopRating(max: settings['stars'])`. Props `null` ficam de
  fora.
- O `Node` confere props, eventos, slots, filhos e `bind` contra o spec
  na geração da tela, então um erro de digitação derruba a exportação com
  uma mensagem clara.
- Slots são campos `Widget?` passados como `slots: {'leading': leading}`;
  filhos vão em `children: [...]` ou `child:`.

## 3. O builder Flutter {#3-the-flutter-builder}

```dart
// app/lib/trama/rating.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

Widget rating(TramaContext c) {
  final binding = c.binding;
  final change = c.handlerWith('change');
  final value = (binding?.value as num?)?.toInt() ?? 0;
  final size = c.string('size') == 'large' ? 40.0 : 24.0;
  return Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 1; i <= (c.integer('max') ?? 5); i++)
      IconButton(
        iconSize: size,
        icon: Icon(i <= value ? Icons.star : Icons.star_border),
        onPressed: () {
          binding?.set(i);
          change?.call(i);
        },
      ),
  ]);
}
```

Leia props, filhos e o binding durante o build, não dentro de callbacks:
o que o builder lê é do que o nó depende. Em debug, ler algo que o spec
não declara lança uma exceção, então spec e builder não se desencontram.
A API completa do `TramaContext` está em
[Componentes](../guides/components.md#what-tramacontext-offers).

## 4. Registre {#4-register-it}

```dart
// host.dart, inside buildTrama()
registry: (TramaWidgets()
      ..use(materialComponents)
      ..component(const ComponentDefinition(shopBadge, badge))
      ..component(const ComponentDefinition(shopRating, rating)) // here
      ..action(const ActionDefinition(showToast, toast))
      ..service(shopApi, api ?? const NoBackend()))
    .freeze(),
```

e `import 'rating.dart';` no topo do `host.dart`. Registrar o mesmo nome
duas vezes lança uma exceção; `override: true` substitui um registro de
propósito.

## 5. Use em uma tela {#5-use-it-in-a-screen}

```dart
final stars = state('stars', 3);

ShopRating(
  bind: stars,
  max: 5,
  onChanged: toast('Thanks for rating'),
)
```

```json
{"type": "shop.rating", "bind": "stars", "max": 5,
 "on": {"change": [{"do": "shop.toast", "message": "Thanks for rating"}]}}
```

## Quando o componente muda {#when-the-component-changes}

- Adicionar uma prop ou um evento opcional é seguro; aumente `version`
  quando telas novas dependerem dele. Os apps lançados antes disso abrem
  então um candidato mais antigo dessas telas (ou a cópia embarcada) em
  vez de uma tela que desenhariam errado.
- Para manter uma única versão de uma tela funcionando em apps que ainda
  não têm o componente, envolva-o em `Fallback(child: ShopRating(...),
  fallback: const Text('3 / 5'))`.
- Mudar o significado de uma prop é uma quebra de compatibilidade para as
  telas antigas: prefira uma prop nova.

Veja [Compatibilidade e versões](../guides/compatibility.md).

## Checklist {#checklist}

- [ ] o spec está no `TramaCatalog` dos contratos;
- [ ] o widget da DSL passa ao `Node` todas as props, slots e eventos do
      spec;
- [ ] o builder está registrado em `buildTrama()` com o mesmo spec;
- [ ] `trama export` (ou `trama dev`) aceita a tela que o usa.
