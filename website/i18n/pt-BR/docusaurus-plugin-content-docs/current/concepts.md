---
title: Como funciona
description: As três partes de um projeto trama (contratos, telas e app), o caminho de uma tela da classe Dart até os widgets no dispositivo, as duas regras que mantêm as partes separadas e as palavras que o resto da documentação usa.
---

# Como funciona

Em [Primeiros passos](./getting-started.md) você rodou um projeto e mudou
uma tela com o app aberto. Esta página explica o que aconteceu, usando
esse mesmo projeto. **Ao fim** você conhece as três partes de um projeto
trama, o que cada uma faz e as palavras que as outras páginas usam.

## As três partes {#three-parts}

O `trama create` escreveu três pacotes. Cada um tem um nome nesta
documentação:

| Parte | No seu projeto | Linguagem | O que guarda |
|---|---|---|---|
| **contratos** | `contracts/` | Dart puro | o que as telas podem usar do app: uma classe por componente (`ShopBadge`) e por ação (`ShowToast`), os serviços e o catálogo que lista tudo |
| **base_sdui** (as telas) | `screens/` | Dart puro | as classes `Screen` e o `TramaModule` que as lista |
| **base_app** (o app) | `app/` | Flutter | o widget Flutter que desenha cada componente, o código que executa cada ação e as páginas onde as telas aparecem |

```mermaid
flowchart LR
  contracts["contratos<br/>ShopBadge, ShowToast"]
  screens["base_sdui · as telas<br/>HomeScreen, ShopModule"]
  files[("arquivos exportados<br/>JSON")]
  app["base_app · o app<br/>ShopBadgeBuilder, ShowToastHandler"]
  contracts --> screens
  contracts --> app
  screens -->|"trama export"| files
  files -->|"lidos com o app rodando"| app
```

Repare nas setas. As telas e o app importam os contratos, e **nada mais
liga os dois**: o app nunca importa as telas. Ele lê os arquivos que a
exportação escreveu.

Em um projeto de um pacote só (`--layout single`), as três partes são
três pastas do app (`lib/trama/contracts/`, `lib/trama/screens/` e o
resto de `lib/`), e tudo nesta página continua valendo.

## De uma classe Dart até os widgets {#from-dart-to-widgets}

Acompanhe a `HomeScreen` do arquivo que você editou até o dispositivo.

### 1. Você escreve a tela {#you-write}

`screens/lib/home.dart` é uma classe Dart. O `build()` dela devolve
objetos que descrevem a tela: um `Column`, um `TextField` ligado ao
estado `name`, um `ShopBadge`, um botão cujo `onPressed` é
`ShowToast(...)`. Nada disso importa o Flutter.

### 2. O `trama export` transforma em arquivos {#export}

A exportação executa cada `build()` na Dart VM, no seu computador ou no
CI, nunca no dispositivo. Para cada tela, ela:

- confere que todo componente, ação, função e serviço que a tela usa
  está no catálogo do módulo (o `ShopBadge` está; um componente que o
  catálogo não lista falha com `unknown-component`);
- escreve a tela como um arquivo JSON, nomeado com o hash do conteúdo;
- escreve um `manifest.json` que lista todas as telas do namespace, o
  arquivo de cada uma e o que esse arquivo **exige** de um app.

```text
app/assets/trama/shop/
  manifest.json                 as telas do namespace shop
  files/home.6eb339862e38.json  a tela shop/home
```

(Ao lado de cada tela há um `.map.json`: o source map que as ferramentas
usam para apontar de um nó de volta para a sua linha de Dart.)

O `trama dev` fez isso a cada save.

### 3. O app carrega a tela {#load}

O app pede uma tela pelo id: `TramaScreen('shop/home')`. O trama então:

1. lê o `shop/manifest.json` da **fonte** que o app recebeu (os assets,
   uma CDN, um servidor);
2. encontra `shop/home` e escolhe a versão mais nova cujos requisitos
   este build do app atende;
3. lê esse arquivo e confere o hash.

Uma tela que precisa de um componente que esta versão do app não tem
nunca é aberta: o app pega uma versão mais antiga da tela, ou a cópia
que está nos assets.

### 4. O app desenha {#draw}

O app montou um **registry** quando iniciou: uma lista que liga cada nome
que uma tela pode usar a um código Flutter. Este é o `buildTrama()` em
`app/lib/trama/host.dart`:

```dart
TramaWidgets()
  ..use(materialComponents)                              // column, text, textField...
  ..node(ShopBadge.fromJson, const ShopBadgeBuilder())   // shop.badge
  ..handler(ShowToast.fromJson, const ShowToastHandler()) // shop.toast
```

Para cada nó do JSON, o trama procura o `type` dele no registry e chama o
builder. `column` vira um `Column` do Flutter. `shop.badge` vira o que o
`ShopBadgeBuilder` devolver:

```dart
final class ShopBadgeBuilder extends TramaBuilder<ShopBadge> {
  const ShopBadgeBuilder();

  @override
  Widget build(BuildContext context, ShopBadge node, TramaBuildScope s) =>
      Chip(label: Text(s.text(node.label) ?? ''));
}
```

Por isso as telas usam os **seus** widgets. Um design system vira um
conjunto de builders.

### 5. O usuário faz alguma coisa {#events}

Digitar no campo escreve o estado `name`. O trama sabe quais nós leem
`name` e reconstrói só esses.

Apertar o botão executa os passos do evento. Os passos do trama (`set`,
`push`, `fetch`...) rodam dentro do trama. O `shop.toast` é seu: o
registry o entrega ao `ShowToastHandler`, código Flutter comum que mostra
um `SnackBar`.

## Os contratos são a ligação {#contracts}

Uma mesma classe dos contratos é usada dos dois lados:

| | Nas telas | No app |
|---|---|---|
| Um componente, `ShopBadge` | escrito como um widget: `ShopBadge(label: 'New here')` | desenhado pelo `ShopBadgeBuilder` |
| Uma ação, `ShowToast` | escrita como um passo: `onPressed: ShowToast(message: ...)` | executada pelo `ShowToastHandler` |
| Um serviço, `shopApi` | citado em uma requisição: `Do.get(shopApi, '/products')` | respondido pelo cliente HTTP que o app registra |

Como os dois lados compilam contra a mesma classe, eles não têm como
discordar sobre um nome ou um parâmetro. Para dar algo novo às telas,
você adiciona nesta ordem: a classe nos contratos, o builder ou handler
no app, e só então as telas usam. [Contratos](./reference/contracts.md)
mostra um exemplo completo.

## Duas regras {#two-rules}

1. **Telas e contratos nunca importam o Flutter**, nem `dart:ui`, nem
   `dart:io`. A exportação os executa na Dart VM, onde o Flutter não
   existe.
2. **O app nunca importa as telas.** Ele as lê como arquivos. É isso que
   permite mudar uma tela sem um novo build do app.

O lint do trama avisa das duas enquanto você digita
([`screen_imports_flutter`](./tools/lint.md#screen_imports_flutter) e
[`app_imports_sdui`](./tools/lint.md#app_imports_sdui)).

## Palavras que você vai encontrar {#vocabulary}

| Palavra | Significado |
|---|---|
| **tela** | uma classe que estende `Screen`; no dispositivo, um documento JSON |
| **id da tela** | `<namespace>/<nome>`, como `shop/home`. O app e as outras telas abrem uma tela pelo id |
| **namespace** | a primeira parte do id. Cada namespace tem o próprio manifest, então é publicado sozinho |
| **módulo** | um `TramaModule`: as telas de um namespace e o catálogo contra o qual elas são conferidas |
| **contrato** | uma classe que os dois lados compartilham: um componente (`TramaWidget`), uma ação (`TramaAction`), um serviço ou uma função |
| **catálogo** | um `TramaCatalog`: a lista de contratos que as telas de um módulo podem usar |
| **registry** | o `TramaWidgets`, no app: cada contrato ligado ao código Flutter que o desenha ou executa |
| **capabilities** | o que um build do app consegue abrir, derivado do registry dele |
| **exportação** | o `trama export`: executa as telas, confere, escreve o manifest e os arquivos |
| **manifest** | o `manifest.json`: as telas de um namespace, os arquivos delas e o que cada arquivo exige |
| **fonte** | de onde o app lê os arquivos: `AssetSource` (os assets), uma fonte HTTP, a sua própria |
| **state**, **params**, **env** | os três tipos de dado que uma tela lê: o estado dela, o que quem a abriu passou, e o que o app dá a todas as telas |

## Os pacotes do trama {#packages}

Cada parte depende de um pacote diferente:

| Pacote | Quem depende dele | O que é |
|---|---|---|
| `trama` | contratos e telas | a DSL (`Screen`, `Text`, `Column`, `Do`...) e a exportação |
| `trama_flutter` | o app | o renderizador: `TramaFlutter`, `TramaScope`, `TramaScreen` |
| `trama_components` | o app | os builders Flutter dos componentes embutidos |
| `trama_cli` | dev dependency | o comando `trama` |
| `trama_lint` | dev dependency | as regras de lint |
| `trama_core` | raramente, direto | o núcleo em Dart puro sobre o qual os outros são feitos |

[Pacotes](./packages.md) tem os detalhes.

## Próximo passo {#next}

Escolha o que você precisa agora:

- **Escrever mais telas**: [Telas e módulos](./reference/screens-and-modules.md),
  a primeira página da seção 2.
- **Usar o trama em um app que já existe**:
  [Adicione o trama a um app existente](./integrate.md), a primeira
  página da seção 3.
