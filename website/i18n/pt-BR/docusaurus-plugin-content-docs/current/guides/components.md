---
title: Componentes
description: Como os componentes funcionam no app, a API do TramaContext, como trocar builders pelo seu design system, ícones, tokens de tema e apps sem Material.
---

# Componentes

Um componente tem três partes, geralmente em dois pacotes:

```text
contracts package (pure Dart)         screens package            app (Flutter)
  ComponentSpec  ─────────────────────► DSL widget (Node) ───────► builder (TramaContext)
  props, events, slots,                 used in Screen(build:)     registered with the spec
  children, bind
```

A receita passo a passo está em [Criar um componente](../by-hand/component.md).
Esta página é a referência do lado do app.

## Os componentes do trama {#the-components-of-trama}

O `trama` declara os componentes do catálogo com os nomes do Flutter
(`basicCatalog`), e o `trama_components` os desenha:

| Biblioteca | Módulo | O que desenha |
|---|---|---|
| `package:trama_components/widgets.dart` | `widgetComponents` | os componentes que não precisam de Material (layout, texto e imagem, listas, grids, páginas e slivers, as animações implícitas, gestos, semântica, formulários), só com `flutter/widgets.dart`; sem Material, sem fonte de ícones |
| `package:trama_components/material.dart` | `materialComponents` | todos os componentes: os de cima mais os do Material em `material_ui` (`scaffold`, as app bars, navigation bars e drawers, abas, `card`, `listTile`, os diálogos, `snackBar`, os botões, `textField`...), as ações do Material e todos os ícones do Material |

A lista de todos os componentes, com suas variantes, eventos, slots,
métodos e `bind`, está na [referência de componentes](../reference/components.md).

## O que o `TramaContext` oferece {#what-tramacontext-offers}

Um builder é `Widget Function(TramaContext c)`:

| Membro | Devolve | Para quê |
|---|---|---|
| `value(name)` | o parâmetro avaliado, `Object?` | qualquer tipo |
| `string(name)`, `number(name)`, `integer(name)`, `flag(name)`, `list(name)`, `map(name)` | o parâmetro convertido, ou `null` | leituras tipadas |
| `has(name)` | se o nó define o parâmetro | distinguir ausente de `null` |
| `children`, `child`, `lazyChildren` | `List<Widget>`, `Widget?`, `TramaChildren` | `ChildPolicy.many` e `one`, listas lazy |
| `lazyChildren` de um spec com o parâmetro `feed` | `TramaChildren` que seguem o feed | os slots por status, a próxima página perto do fim |
| `slot(name)` | `Widget?` | filhos únicos nomeados |
| `slotList(name)` | `List<Widget>` | slots de lista, com `for` e `if` expandidos |
| `template(name)` | `TramaTemplate?` | o slot de um builder do Flutter: chame `build(locals, child)` dentro do builder |
| `variant` | `String?` | o construtor nomeado (`tonal` para `FilledButton.tonal`) |
| `icon(name)` | `IconData?` | o ícone dos `IconSet`s registrados, pelo nome no parâmetro |
| `expose(methods)` | `void` | métodos que os passos chamam com `"target": <id>` (`animateTo`, `requestFocus`) |
| `keep(key, create, dispose:)` | o objeto mantido | um `ScrollController` ou `FocusNode` que o nó possui enquanto está na tela |
| `handler(event)` | `VoidCallback?` (`null` sem passos) | `onPressed`, `onTap` |
| `handlerWith(event)` | `ValueChanged<Object?>?` | `onChanged`: o valor vira `event` |
| `dispatch(event, [payload])` | `Future<void>` | disparar a partir de código próprio |
| `hasHandler(event)` | `bool` | desabilitar um controle sem passos |
| `binding` | `TramaBinding?` (`value`, `set` devolve o valor gravado) | inputs com `bind` |
| `id` | `String` | keys, semântica |
| `context` | `BuildContext` | `Theme.of`, `MediaQuery.of` |

O `TramaStyle` converte os valores do protocolo para o Flutter (`color`,
`insets`, `alignment`, `duration`, `curve`, `fontWeight`, `borderRadius`,
`constraints`, `size`, `offset`, e `enumValue` para qualquer enum do Dart
escrito pelo nome), e o `TramaValues` os compostos cujas cores podem ser
tokens de tema (`textStyle`, `decoration`, `shape`, `borderSide`,
`gradient`), para que os seus componentes aceitem os mesmos parâmetros do
catálogo.

Bom saber:

- Leia durante o `build`, não dentro de callbacks: as leituras são as
  dependências. Em debug, ler um parâmetro, os filhos, um slot ou o `bind`
  depois que o build terminou (num callback, num `LayoutBuilder`) lança
  exceção, porque o nó não reconstruiria quando o valor mudasse.
- Em debug, ler um parâmetro, evento, slot ou `bind` que o spec não declara
  lança exceção (`ContractViolation`): spec e builder não conseguem se
  distanciar.
- `binding.set(value)` devolve o que o estado guarda depois. Quando um
  `StateMiddleware` normaliza ou veta a escrita, mostre o valor devolvido.
- `TramaStyle.alignment` devolve um `AlignmentGeometry`: os nomes
  direcionais (`topStart`, `centerEnd`) seguem a direção do texto.
- Um builder que lança exceção quebra só o seu nó: o erro é reportado (tipo
  `build`) e o nó mostra o placeholder de erro.
- Um nó cujo `type` o app não tem mostra o seu nó `fallback`, ou uma caixa
  vazia (com uma nota em debug), e reporta `unknownComponent`.

## Como os parâmetros são escritos {#how-props-are-written}

```json
{"type": "textField", "id": "email", "bind": "email",
 "keyboardType": "emailAddress",
 "decoration": {"labelText": "E-mail", "errorText": {"$": "emailError"}},
 "slots": {"prefixIcon": {"type": "icon", "icon": "mail"}},
 "on": {"submitted": [{"do": "unfocus", "target": "email"}]}}
```

- Todo parâmetro aceita uma constante ou uma expressão `{"$": "..."}`.
- Um `enum` do Dart é escrito pelo nome do valor (`"clipBehavior": "hardEdge"`).
- `Color` é `#RRGGBB`, `#AARRGGBB` ou um token `@name`; `EdgeInsets` é um
  número, `[horizontal, vertical]` ou `[left, top, right, bottom]`;
  `Alignment` é um nome de `Alignment` ou `AlignmentDirectional`, ou
  `[x, y]`; `Duration` é em milissegundos; `TextStyle` é o nome de um
  estilo do `TextTheme` ou um mapa dos seus campos (com `theme` para
  partir de um estilo); `BoxDecoration`, `ButtonStyle` e `InputDecoration`
  são mapas dos seus campos.
- Um parâmetro `Widget` é um slot com o mesmo nome; um `List<Widget>` é um
  slot de lista; um builder (`errorBuilder`) é um slot (`error`) cujos nós
  leem os parâmetros do builder como locais, e
  `{"type": "builderChild"}` mostra o seu `child`.
- Um controller vira `bind` (o texto do `textField`, o valor do
  `checkbox`) ou o `id` do nó, cujos métodos um passo chama com `target`
  (`animateTo`, `jumpTo`, `requestFocus`, `unfocus`).
- `enabled` é o parâmetro extra dos botões, dos chips, de `checkbox`,
  `switch`, `slider`, `segmentedButton` e `dropdownButton`: um callback
  `null` no Flutter.
- Um builder que devolve uma lista de widgets vira um slot de lista: o
  `itemBuilder` do `popupMenuButton` é `items`.
- Datas são texto ISO 8601 (`2026-12-04`) e horas são `HH:mm`.
- Uma função que responde na hora é uma expressão sobre locais com o nome
  dos seus parâmetros: `"selectableDayPredicate": {"$": "day != '2026-12-25'"}`.

## Trocar um builder pelo seu design system {#swapping-a-builder-for-your-design-system}

As telas dizem `"type": "filledButton"`; qual widget isso vira é decisão do
app. Registre um builder seu para o **mesmo spec** depois do
`materialComponents`, com `override: true`:

```dart
Widget brandButton(TramaContext c) {
  final onPressed = (c.flag('enabled') ?? true) ? c.handler('pressed') : null;
  return switch (c.variant) {
    'tonal' => BrandSecondaryButton(onPressed: onPressed, child: c.child),
    _ => BrandPrimaryButton(onPressed: onPressed, child: c.child),
  };
}

final registry = (TramaWidgets()
      ..use(materialComponents)
      ..component(
        const ComponentDefinition(filledButtonSpec, brandButton),
        override: true,
      ))
    .freeze();
```

- Use o spec de `package:trama/trama.dart` (`filledButtonSpec`,
  `textSpec`, `textFieldSpec`...): um spec diferente sob um nome do
  catálogo é rejeitado, então as capabilities do app não mudam.
- Cada nome pode ser sobrescrito uma vez.
- `buttonStyleOf` e `inputDecorationOf` do `trama_components` leem
  `ButtonStyle` e `InputDecoration` como o catálogo faz.

## Componentes próprios {#components-of-your-own}

Nomes do app levam um namespace (`shop.card`); o builder fica no app e o
spec nos contratos:

```dart
const shopCard = ComponentSpec(
  'shop.card',
  props: {
    'title': Prop(PropType.string, required: true),
    'subtitle': Prop(PropType.string),
  },
  events: {'tap'},
  slots: {'leading'},
);

Widget buildShopCard(TramaContext c) => Card(
  child: ListTile(
    leading: c.slot('leading'),
    title: Text(c.string('title') ?? ''),
    subtitle: c.has('subtitle') ? Text(c.string('subtitle') ?? '') : null,
    onTap: c.handler('tap'),
  ),
);
```

Um design system normalmente publica um **módulo**, uma função simples que
registra os componentes dele:

```dart
void shopDesignSystem(TramaWidgets registry) => registry
  ..component(const ComponentDefinition(shopCard, buildShopCard))
  ..component(const ComponentDefinition(shopRating, rating));

final registry = (TramaWidgets()
      ..use(materialComponents)
      ..use(shopDesignSystem))
    .freeze();
```

O pacote de telas lista os specs no seu catálogo, então a exportação
checa os parâmetros e registra que a tela requer `shop.card`; um app sem
ele recorre a um candidato mais antigo ou à cópia embarcada.

### Campos que recebem dado pessoal {#sensitive-components}

Um componente cujo valor é dado pessoal ou segredo (uma senha, um número
de cartão, um documento) declara `sensitive: true` no spec:

```dart
const passwordField = ComponentSpec(
  'shop.passwordField',
  bind: PropType.string,
  events: {'submitted'},
  sensitive: true,
);
```

A exportação então marca, no documento de cada tela que o usa, o estado
que o `bind` dele escreve, o estado que os handlers dos eventos dele
escrevem a partir de `event` (`Do.set(draft, event)`) e o `emit` desses
handlers que envia `event` (`"sensitive": true`). Observers, logs e o
inspector veem `[REDACTED]` nesses pontos; a tela e o builder continuam
com o valor real. Veja [Dados pessoais fora das
observações](./flutter-app.md#redaction).

## Ícones {#icons}

O `materialComponents` registra o `materialIcons`, um `IconSet` com todos
os ícones do Material pelo nome da constante em `Icons` (`refresh`,
`arrow_back`, `shopping_cart`). Um conjunto de ícones do app aceita um
prefixo:

```dart
registry.icons(const IconSet({'logo': BrandIcons.logo}, prefix: 'brand'));
```

```json
{"type": "icon", "icon": "brand.logo", "size": 32}
```

Um nome que nenhum conjunto de ícones tem vira aviso na exportação
(`unknown-icon`) e mostra `Icons.help_outline`. Com o mapa inteiro, o
Flutter deixa de reduzir a fonte de ícones: um app que importa
`material.dart` embarca a fonte inteira. O `widgets.dart` não registra
nenhum conjunto de ícones e não traz fonte.

## Tokens de tema {#theme-tokens}

As cores de todos os componentes resolvem `@<token>` contra o
`ColorScheme` do Material 3 ativo (`materialColorTokens`), e os estilos de
texto resolvem nomes do `TextTheme` (`materialTextStyles`), então as telas
acompanham os temas claro e escuro. Os tokens de cor aceitos incluem
`@primary`, `@onPrimary`, `@primaryContainer`, `@secondary`, `@tertiary`,
`@error`, `@surface`, `@onSurface`, `@onSurfaceVariant`,
`@surfaceContainerLowest` até `@surfaceContainerHighest`, `@outline`,
`@outlineVariant`, `@inverseSurface`, `@inversePrimary` e `@scrim`; os
estilos de texto vão de `displayLarge` a `labelSmall`.

O `TramaTheme` os sobrescreve ou adiciona tokens do seu design system, para
a subárvore abaixo dele:

```dart
TramaTheme(
  colors: const {
    'primary': Color(0xFF1565C0),
    'brand.accent': Color(0xFF00897B),
  },
  textStyles: const {
    'hero': TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
  },
  child: const TramaScreen('shop/home'),
)
```

Num builder seu, resolva uma cor com
`TramaStyle.colorOf(c.context, c.value('color'))` e um token de tipografia
com `TramaStyle.textStyleOf(c.context, c.string('style'))`.

## Sem Material {#without-material}

Um app com outro visual importa `package:trama_components/widgets.dart` e
adiciona builders próprios para os componentes que precisam de Material. O
`widgetComponents` já traz o `coreWidgets` e reserva os nomes do
`basicCatalog` para os specs deles:

```dart
import 'package:trama/trama.dart';
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

final registry = (TramaWidgets()
      ..use(widgetComponents)
      ..icons(const IconSet({'add': BrandIcons.add}))
      ..component(const ComponentDefinition(filledButtonSpec, buildButton))
      ..component(const ComponentDefinition(textFieldSpec, buildTextField)))
    .freeze();
```

Sem Material, os tokens de tema vêm só do `TramaTheme` mais próximo. Uma
tela que usa um componente que o app não registrou é pulada em favor de um
candidato compatível, exatamente como acontece com os componentes de
design system.

Quando um `TramaRegistry` é montado na mão (um servidor, um teste), reserve
os nomes básicos antes de registrar builders para eles:
`registry.reserve(basicCatalog)`. O `widgetComponents` e o
`materialComponents` já fazem isso.
