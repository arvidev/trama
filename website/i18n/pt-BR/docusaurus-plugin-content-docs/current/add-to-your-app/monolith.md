---
title: App monolítico
description: Adicione o trama a um único pacote de app Flutter num só repositório; onde ficam os contratos, as telas e os arquivos exportados, e como as telas chegam ao app.
---

# App monolítico

Um repositório, um pacote Flutter. Os contratos, as telas e o lado do app
do trama ficam dentro do `lib/` do app, e um único pipeline compila, testa
e entrega tudo.

**Escolha quando** um time cuida do app e das telas, você quer testar o
trama em poucas telas primeiro, ou o app é pequeno o bastante para que
mais pacotes só adicionem cerimônia.

```mermaid
flowchart LR
  subgraph repo["O app Flutter"]
    direction TB
    contracts["lib/trama/contracts/<br/>os componentes e ações que as telas podem usar"]
    screens["lib/trama/screens/<br/>classes Screen e TramaModule"]
    host["lib/trama/host.dart<br/>registry, builders, handlers, fontes"]
    assets["assets/trama/shop/<br/>a cópia exportada"]
  end
  screens -->|"trama export"| assets
  contracts --> screens
  contracts --> host
  assets -->|"empacotada"| host
```

## A estrutura {#the-layout}

```text
shop/
  pubspec.yaml                     o app: trama, trama_flutter, trama_components
  analysis_options.yaml            include: package:trama_lint/strict.yaml
  lib/main.dart
  lib/trama/host.dart              buildTrama(): a raiz de composição
  lib/trama/contracts/             o que as telas podem usar além do catálogo básico
  lib/trama/screens/               as telas e o módulo delas (namespace shop)
  test/                            testes de tela sem Flutter
  assets/trama/shop/               manifest.json e files/, escritos pelo trama export
```

Comece com `trama create shop --layout single`, ou adicione os mesmos
arquivos ao app que você já tem seguindo
[Adicione o trama a um app existente](../integrate.md).
Nenhuma pasta é especial: o `trama export` acha os módulos em qualquer
lugar de `lib/`.

:::note
Telas e contratos nunca importam Flutter, `dart:ui` ou `dart:io`, mesmo
dentro do app, porque o `trama export` os roda na Dart VM. A regra de lint
`screen_imports_flutter` avisa enquanto você digita.
:::

## Os papéis em um pacote {#the-roles}

Os papéis da [Arquitetura](../architecture.md) aqui são pastas:

| Papel | Pasta |
|---|---|
| contratos | `lib/trama/contracts/` |
| base_sdui | `lib/trama/screens/`, com o seu `TramaScreens` |
| base_app | `lib/main.dart` e `lib/trama/host.dart` |

As regras continuam valendo dentro do pacote: as telas e os contratos
nunca importam Flutter, e o código do app lê as telas como arquivos
exportados, nunca como código. Para ver as telas enquanto você as edita,
o `trama link` sem pasta liga o pacote a ele mesmo em debug
([Edições ao vivo](../app/live-edits.md)).

## De onde vêm as telas {#where-the-screens-come-from}

A exportação em `assets/trama/` vai junto com o app. Para mudar telas
sem passar pelas lojas, publique a mesma exportação numa CDN ou no
`trama_server` e mantenha os assets como a cópia offline; os três arranjos
estão em [De onde vêm as telas](../delivery/where-screens-come-from.md#setups).

## Misturando com páginas Flutter {#mixing-with-flutter-pages}

Um monolito raramente passa todas as páginas para o trama, e nem precisa:

- abra uma tela do trama a partir de uma página Flutter ou do seu
  roteador, e uma página Flutter a partir de uma tela
  ([Rotas e roteadores](../app/routing.md));
- ponha uma tela do trama dentro de uma página Flutter, ou um widget
  Flutter dentro de uma tela ([fragmentos e slots](../app/flutter-and-trama.md#trama-inside-flutter));
- compartilhe estado entre os dois lados ([estado compartilhado](../app/flutter-and-trama.md#shared-state)).

Comece com uma tela que muda muito (uma home, uma oferta, um formulário),
mantenha o resto em Flutter e mova mais quando valer a pena.

## O pipeline {#the-pipeline}

Um job de CI faz tudo, nesta ordem:

1. `flutter analyze` e `flutter test` (os testes de tela rodam na Dart VM);
2. `trama check`: a cópia exportada em `assets/trama` está atualizada e
   cada tela cabe nos contratos;
3. com uma fonte remota, `trama export` numa pasta de build e
   `scripts/trama_publish.sh publish` (escrito pelo
   `trama create --publish ...`);
4. o build das lojas, com `--no-tree-shake-icons`.

A correção de uma tela pode sair só com os passos 1 a 3, sem nova versão
nas lojas.

## Limites e quando mudar {#limits}

- Telas e app dividem um `pubspec.yaml`, um fluxo de revisão e um ciclo de
  release.
- Quem edita telas pode editar o app, e vice-versa.
- Exportar exige resolver todo o grafo de dependências do app.

Passe para um [monorepo](./monorepo.md) quando outro time ou pipeline
deve cuidar das telas, ou quando você quiser publicar telas sem compilar o
app. Os contratos e as telas vão para pacotes próprios como estão; nada
neles depende do app.
