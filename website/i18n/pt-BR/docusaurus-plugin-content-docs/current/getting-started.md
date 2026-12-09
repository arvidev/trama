---
title: Primeiros passos
description: Instale a CLI do trama, crie um projeto, rode, mude uma tela com o app aberto e leia essa primeira tela linha por linha.
---

# Primeiros passos

**Ao fim desta página** você tem um app Flutter cuja tela inicial é
escrita com trama, rodando em um dispositivo e mudando a cada vez que
você salva. Leva uns cinco minutos.

## Requisitos {#requirements}

- Flutter 3.50 ou mais novo (Dart 3.14 ou mais novo).
- `~/.pub-cache/bin` no seu `PATH`, para o comando global `trama`.

## 1. Instale a CLI {#1-install-the-cli}

```bash
dart pub global activate trama_cli
trama --help
```

## 2. Crie um projeto {#2-create-a-project}

```bash
trama create shop
```

Ele faz duas perguntas. Aperte Enter nas duas para ficar com a primeira
resposta; esta página segue o layout de três pacotes.

| Pergunta | Primeira resposta | As outras opções |
|---|---|---|
| Layout do projeto | três pacotes: o app, os contratos e as telas | um pacote: tudo dentro de um app Flutter |
| CI | um arquivo do GitHub Actions | GitLab CI, ou nenhum |

Para pular as perguntas: `trama create shop --layout three --ci github`.

O `trama create` cria um app Flutter, adiciona os arquivos do trama,
executa `flutter pub get` e exporta as telas para os assets do app. O
nome do projeto também é o namespace das telas (`shop/home`).

Mais tarde, `trama create shop --sample shop` adiciona uma loja pequena
para você ler: uma lista sobre uma API falsa, uma tela de produto, um
formulário e partes do trama dentro de uma página Flutter. Todas as
opções estão na [referência da CLI](./tools/cli.md#trama-create).

:::warning Um ponto de partida, não uma configuração de produção

O projeto, o arquivo de CI e o script de publicação que o `trama create`
grava, assim como os padrões de cache e de autenticação do trama, são um
ponto de partida mínimo, funcional e seguro para os primeiros testes de
usabilidade. Revise e adapte tudo isso à sua empresa antes de depender
deles; o uso é por sua conta e risco, e o projeto trama não assume nenhuma
responsabilidade pela proteção das suas telas ou dos seus dados.

:::

## 3. Rode {#3-run-it}

```bash
cd shop
trama dev
```

O `trama dev` exporta as telas, serve os arquivos para o app e executa
`flutter run` no mesmo terminal (`r`, `R` e `q` vão para o Flutter). Para
escolher o dispositivo, passe os argumentos depois de `--`:

```bash
trama dev -- -d chrome
```

O app abre em uma página com um campo de texto, uma saudação e um botão.

## 4. Mude a tela {#4-edit-and-save}

Abra `screens/lib/home.dart`, mude o texto `'Hello!'` e salve.

O app mostra a mudança em cerca de um segundo e mantém o que você digitou
no campo. Você não recompilou o app: o `trama dev` exportou a tela de
novo e o app carregou o JSON novo.

Agora quebre de propósito: apague um parêntese de fechamento e salve. O
terminal mostra o erro e o app mantém a última versão boa. Corrija e
salve de novo.

## 5. Leia a primeira tela {#5-the-first-screen-line-by-line}

Este é o `screens/lib/home.dart`:

```dart
import 'package:shop_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final name = state('name', '');

  late final steps = state('steps', [
    {'id': 'run', 'text': 'Run trama dev at the root of the project'},
    {'id': 'edit', 'text': 'Edit screens/lib/home.dart'},
    {'id': 'save', 'text': 'Save it: the app shows the change'},
  ]);

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        TextField(
          key: const Key('name'),
          bind: name,
          decoration: const InputDecoration(labelText: 'Your name'),
        ),
        Text(
          when(
            name.isEmpty,
            const .literal('Hello!'),
            .literal('Hello, $name!'),
          ).asText,
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Visibility(
          visible: name.isNotEmpty,
          child: const ShopBadge(label: 'New here'),
        ),
        ForEach(
          steps,
          (step) => Text('${step['text']}'),
          key: (step) => step['id'],
        ),
        FilledButton(
          key: const Key('greet'),
          onPressed: ShowToast(message: 'Hello, $name!'),
          child: const Text('Say hello'),
        ),
      ],
    ),
  );
}
```

| Linha | O que faz |
|---|---|
| `import 'package:trama/widgets.dart'` | a DSL. As classes têm os nomes do Flutter, mas montam um documento, não widgets |
| `class HomeScreen extends Screen` | a tela. `super('shop/home')` é o id dela: `<namespace>/<nome>` |
| `late final name = state('name', '')` | uma chave do estado da tela, com o valor inicial |
| `TextField(bind: name)` | digitar escreve em `name`; toda parte que lê `name` é reconstruída |
| `when(name.isEmpty, ..., ...).asText` | uma expressão, avaliada no dispositivo. `$name` dentro de um texto acompanha o estado |
| `Visibility(visible: name.isNotEmpty, ...)` | o filho só existe enquanto a condição é verdadeira |
| `ShopBadge(label: ...)` | um componente do **seu app**, não do trama |
| `ForEach(steps, ..., key: ...)` | um nó por item de uma lista; a key mantém a identidade de cada linha |
| `onPressed: ShowToast(...)` | uma ação do **seu app**: quem executa é código Flutter |

Duas linhas apontam para fora da tela: `ShopBadge` e `ShowToast` não
fazem parte do trama. A tela só diz o nome deles; quem desenha o badge e
mostra o toast é o app. [Como funciona](./concepts.md) segue essa ligação
de ponta a ponta.

A tela é listada em um **módulo**, em `screens/lib/shop_module.dart`:

```dart
final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen()];
}
```

Uma tela nova entra em `screens`. A exportação falha com
`unlisted-screen` quando uma classe de tela não está em nenhum módulo,
então nenhuma tela fica esquecida.

## 6. O que você tem {#what-you-have}

```text
shop/
  contracts/      o que as telas podem usar do app: ShopBadge, ShowToast
  screens/        as telas: home.dart e o módulo
  app/            o app Flutter
    lib/trama/    onde o app desenha o ShopBadge e executa o ShowToast
    assets/trama/ as telas exportadas, em JSON
```

Três pacotes, cada um com uma função. A próxima página explica os três.

## Outras formas de rodar {#other-ways-to-run}

Você não precisa disto agora; volte quando precisar.

**Sem o `trama dev`.** O `flutter run` em `app/` mostra as telas da
última exportação. Para exportar à mão:

```bash
cd screens
trama export --out ../app/assets/trama
```

**Com o hot reload da sua IDE, sem servidor.** Ligue as telas ao app uma
vez e rode o app pelo ponto de entrada que o link escreveu:

```bash
cd app
trama link ../screens
flutter run -t lib/main_dev.dart
```

Cada save aparece depois de um hot reload. Veja
[Edições ao vivo](./app/live-edits.md).

**Antes de um commit.** Confira que a exportação está em dia e rode os
testes:

```bash
cd screens
trama check --out ../app/assets/trama
dart test
```

**Um build de release** precisa de `--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
```

As telas enviam ícones como code points, então o Flutter não consegue
enxugar a fonte de ícones. Veja
[Build do app](./reference/flutter-app.md#building-the-app).

**Dentro de um projeto,** o `trama` global executa a versão do
`trama_cli` do `pubspec.lock` do projeto, então os comandos sempre batem
com os pacotes do projeto. Todos os comandos e opções estão na
[referência da CLI](./tools/cli.md).

## Próximo passo {#next-steps}

[Como funciona](./concepts.md): o que são os três pacotes e como a tela
que você acabou de editar virou widgets no dispositivo.
