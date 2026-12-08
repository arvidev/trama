---
title: Contratos
description: O que é um contrato, quem o usa, onde um nó de uma tela vira um widget Flutter de verdade, um exemplo completo nos dois lados e o que acontece quando o app não tem um componente.
---

# Contratos

Um **contrato** é a classe Dart compartilhada de um componente ou de uma
ação do seu app. Um componente é uma classe que estende `TramaWidget`;
uma ação é uma classe que estende `TramaAction`. A classe fica em um
pacote (ou pasta) de Dart puro que os dois lados importam:

- as **telas** usam a classe para escrever telas: `Rating(stars: stars)`;
- o **app** liga a classe a um builder Flutter (ou a um handler de ação)
  para renderizá-la: `registry.node(Rating.fromJson, const RatingBuilder())`.

Os componentes embutidos (`Text`, `Column`, `FilledButton`...) também são
contratos. Suas classes estão em `package:trama` e seus builders em
`trama_components`. Você escreve contratos para o que seu app adiciona:
um card de produto do seu design system, uma avaliação, um mapa, uma
etapa de pagamento.

## Quem usa o quê {#who-uses-what}

| | base_sdui e micro_sdui | base_app, micro_module ou micro_app |
|---|---|---|
| importa | a classe do contrato | a classe do contrato |
| usa para | escrever telas: `Rating(stars: stars)` | decodificar nós: `Rating.fromJson` |
| adiciona | a classe ao catálogo do módulo: `specOf(Rating.fromJson)` | um builder: `RatingBuilder extends TramaBuilder<Rating>` |
| conferido por | `trama export` (`unknown-component` se faltar) | o loader (`requires` contra `capabilities`) |

O contrato responde a três perguntas:

1. **O que uma tela pode usar?** Só o que o catálogo lista. A exportação
   rejeita todo o resto.
2. **Como é um nó?** Seu `type`, suas props com seus kinds e tipos, seus
   eventos e slots, tudo derivado do `fromJson`.
3. **Qual widget o app desenha para ele?** O builder registrado com a
   classe.

## Onde um nó vira um widget {#where-a-node-becomes-a-widget}

A ligação de um nome no JSON a um widget Flutter de verdade é uma linha
no app:

```dart
registry.node(Rating.fromJson, const RatingBuilder());
```

Em tempo de execução, para cada nó de uma tela:

```mermaid
flowchart TD
  json["O nó no JSON<br/>type: shop.rating · stars: o estado stars"]
  decode["Rating.fromJson(reader)<br/>decodifica em um Rating"]
  build["RatingBuilder().build(context, rating, scope)<br/>devolve um widget Flutter"]
  ui["Row(children: [Icon(Icons.star), ...])<br/>o que o usuário vê"]
  json -->|"o registry procura shop.rating"| decode
  decode --> build
  build -->|"scope.watch(rating.stars) avalia o estado e o acompanha"| ui
```

A string `shop.rating` vem do getter `type` da classe. As telas a escrevem
na exportação; o app encontra o builder por ela. Os dois lados usam a
mesma classe, então não podem discordar.

## Um exemplo completo {#a-complete-example}

Um componente de avaliação e uma ação de toast, do contrato até a tela.
Os caminhos são os de um projeto de três pacotes; em um pacote só, são
pastas do `lib/`.

### 1. O contrato (Dart puro) {#1-the-contract}

```dart
// contracts/lib/contracts.dart
import 'package:trama/widgets.dart';

/// A row of stars, drawn by the app.
final class Rating extends TramaWidget {
  const Rating({
    super.key,
    required this.stars,
    this.label,
    this.size,
    this.onTap,
  });

  factory Rating.fromJson(NodeReader r) => Rating(
    stars: r.require<int>('stars', PropType.integer),
    label: r.text('label'),
    size: r.config.number('size'),
    onTap: r.event('tap'),
  );

  final Value<int> stars; // variable: a state, an item field or .literal(4)
  final String? label; // text: 'Rated', 'Rated $stars' or name.asText
  final double? size; // configuration: a plain constant
  final Action? onTap; // event: any action

  @override
  String get type => 'shop.rating';

  @override
  void encode(NodeWriter w) => w
    ..value('stars', stars)
    ..text('label', label)
    ..config('size', size)
    ..event('tap', onTap);
}

/// Shows a short message at the bottom of the screen; the app does it.
final class ShowToast extends TramaAction {
  ShowToast({required this.message});

  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  final String message;

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

/// What the screens of `shop` may use besides the components of trama.
final shopCatalog = TramaCatalog(
  components: [specOf(Rating.fromJson)],
  actions: [actionSpecOf(ShowToast.fromJson)],
);
```

Cada parte tem uma função:

| Parte | Função |
|---|---|
| o construtor | o que as telas escrevem, no mesmo estilo do Flutter |
| os campos | as props, cada uma de um [kind](./props.md): `Value<int>`, `String`, um tipo simples, uma `Action` |
| `fromJson` | lê um nó de volta para a classe. Ele também é o contrato: `specOf` o executa uma vez para descobrir cada prop, seu tipo e seu kind |
| `encode` | escreve os campos no nó, em uma ordem fixa |
| `type` (ou `name` em uma ação) | o nome no JSON. Nomes do app levam um namespace (`shop.`); nomes sem ponto pertencem ao trama |

O `fromJson` só lê e constrói. Nada de lógica que dependa de um valor e
nada de I/O: o SDK o executa com placeholders para derivar o contrato.

### 2. O módulo lista o catálogo {#2-the-module-lists-the-catalog}

```dart
// screens/lib/shop_module.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'product_screen.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [ProductScreen()];
}
```

### 3. Uma tela usa as classes {#3-a-screen-uses-the-classes}

```dart
// screens/lib/product_screen.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final stars = state('stars', 3);

  @override
  Widget build() => Column(
    children: [
      const Text('How was it?'),
      Rating(
        stars: stars,
        label: '$stars of 5',
        size: 28,
        onTap: Do.set(stars, stars + const .literal(1))
            .then(ShowToast(message: 'Thanks!')),
      ),
    ],
  );
}
```

O `trama export` escreve:

```json
{"sdui": 1, "id": "shop/product", "state": {"stars": 3},
 "root": {"type": "column", "children": [
   {"type": "text", "data": "How was it?"},
   {"type": "shop.rating", "stars": {"$": "stars"}, "label": {"$": "'${stars} of 5'"},
    "size": 28,
    "on": {"tap": [
      {"do": "set", "path": "stars", "value": {"$": "stars + 1"}},
      {"do": "shop.toast", "message": "Thanks!"}]}}]}}
```

e, no manifest, a tela exige `shop.rating` e `shop.toast`:

```json
"requires": {"sdui": 1, "expr": 1,
  "components": {"column": 1, "shop.rating": 1, "text": 1},
  "actions": {"shop.toast": 1}, "functions": {}, "services": {}}
```

### 4. O app os renderiza (Flutter) {#4-the-app-renders-them}

```dart
// app/lib/trama/rating.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop_contracts/contracts.dart';
import 'package:trama_flutter/trama_flutter.dart';

final class RatingBuilder extends TramaBuilder<Rating> {
  const RatingBuilder();

  @override
  Widget build(BuildContext context, Rating node, TramaBuildScope s) {
    final stars = s.watch(node.stars) ?? 0; // evaluated and tracked
    final label = s.text(node.label); // the final text, or null
    return InkWell(
      onTap: s.handler(node.onTap),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= stars ? Icons.star : Icons.star_border, size: node.size),
          if (label != null) Text(label),
        ],
      ),
    );
  }
}

final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(action.message)));
    }
    return null;
  }
}
```

O builder lê cada prop conforme seu kind:

| Leitura | Para |
|---|---|
| `s.watch(node.stars)` | uma prop variável: a avalia e reconstrói o nó quando ela muda |
| `s.text(node.label)` | uma prop de texto: a constante, ou a interpolação avaliada |
| `node.size` | uma prop de configuração, como está |
| `s.handler(node.onTap)` | um evento: um `VoidCallback`, ou `null` quando a tela não deu nenhuma ação |
| `s.raw(node.color)`, `s.icon(node.icon)` | uma classe de valor da DSL, um ícone |
| `s.child(node.child)`, `s.children(node.children)` | nós filhos e slots |

O handler recebe a ação já decodificada, com os argumentos avaliados:
`action.message` é o texto final.

### 5. O registro {#5-the-registration}

```dart
// app/lib/trama/host.dart
TramaFlutter buildTrama() => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..node(Rating.fromJson, const RatingBuilder())
        ..handler(ShowToast.fromJson, const ShowToastHandler()))
      .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
);
```

O `node` liga uma classe de componente ao seu builder. O `handler` liga
uma classe de ação ao seu handler. A partir daqui, todo nó do tipo
`shop.rating` em qualquer tela vira um widget `RatingBuilder`.

## Quando o app não tem um componente {#when-the-app-does-not-have-a-component}

O trama confere em três momentos.

**1. Na exportação: o catálogo.** Uma tela que usa uma classe que o
catálogo do módulo não lista falha:

```text
trama: ProductScreen (shop/product): error unknown-component at root.children[1]:
  component "shop.rating" is not in the catalog; declare the component in the
  catalog of the module or use one of the basic catalog
trama: ProductScreen (shop/product): error unknown-action at root.children[1].on.tap[1]:
  action "shop.toast" is not in the catalog; declare the action in the catalog of
  the module or fix the name
```

**2. No carregamento: requisitos e capabilities.** Cada tela exportada
lista o que exige (`shop.rating: 1`). Cada build do app sabe o que
consegue abrir: `registry.capabilities`, escrito em um arquivo pelo
`trama capabilities`. Quando o app abre uma tela, ele escolhe a versão
mais nova cujos requisitos atende. Um app lançado antes de o `Rating`
existir não abre a nova versão. Ele abre:

- uma versão mais antiga da tela que o manifest ainda guarda
  (`trama export --previous ... --keep-for ...`), ou então
- a cópia embutida nos seus assets, ou então
- nada: `TramaScreen` mostra seu `errorBuilder` com um `TramaLoadError`
  do tipo `ErrorKind.version`, cujo `missing` diz
  `component shop.rating v1`. O app pode mostrar uma tela de atualização.

```dart
TramaScreen(
  'shop/product',
  errorBuilder: (context, error) =>
      error is TramaLoadError && error.kind == ErrorKind.version
          ? const UpdateAppView()
          : const RetryView(),
)
```

**3. Dentro de uma tela: `Fallback`.** Para manter uma única versão que
funcione em apps antigos e novos, envolva o novo componente:

```dart
Fallback(
  child: Rating(stars: stars),
  fallback: Text('$stars / 5'),
)
```

A tela deixa de exigir `shop.rating`, e a exportação informa uma classe
ausente como aviso em vez de erro. Um app que tem o builder desenha o
`Rating`; um mais antigo desenha o texto.

Se um nó de tipo desconhecido chegar ao app mesmo assim (um documento
escrito à mão, um teste), o nó mostra seu `fallback`, ou o
`unknownBuilder` do `TramaFlutter`. O resto da tela continua sendo
renderizado.

Os detalhes, com as flags de CI, estão em
[Compatibilidade e versões](./compatibility.md).

## Mudando um contrato {#changing-a-contract}

- Adicione props opcionais em vez de mudar o significado das existentes.
- Aumente `int get version => 2` na classe quando novas telas dependerem
  de uma mudança (uma nova prop, um novo evento). As telas que a usam
  passam a exigir `shop.rating: 2`, e os apps mais antigos mantêm seus
  candidatos mais antigos.
- Mantenha a ordem do `encode`. Ela decide os bytes, e portanto o hash,
  de toda tela exportada que usa o componente.

## Funções e serviços {#functions-and-services}

Funções e serviços são contratos sem classe para escrever:

| Contrato | Nos contratos | Nas telas | No app |
|---|---|---|---|
| função | `const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1)` | `invoke(formatMoney.name, [price])`, em geral por um helper | `..function(FunctionDefinition(formatMoney, impl))` |
| serviço | `const shopApi = ServiceSpec('shop.api')` | `Do.get(shopApi, '/products')` | `..service(shopApi, HttpTramaService(...))` |

Liste-os no catálogo: `TramaCatalog(functions: [...], services: [...])`.
Veja [Funções](./state-and-expressions.md#functions) e
[Serviços](./services.md).

## Um registry que não renderiza {#a-registry-that-does-not-render}

Um servidor Dart, uma ferramenta ou um teste pode conhecer os contratos
sem o Flutter:

```dart
final registry = TramaRegistry<void>()..declare(Rating.fromJson);
```

Ele valida documentos e calcula capabilities, mas não desenha nada.

## Receitas {#recipes}

- [Adicionar um componente](../guides/add-a-component.md), passo a passo.
- [Adicionar uma ação](../guides/add-an-action.md), passo a passo.
- [Componentes](./components.md): os componentes embutidos, ícones, tokens
  e como substituir seus builders pelo seu design system.
