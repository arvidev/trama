---
title: 1. Crie o projeto
description: Crie o app tasks com o trama create, escolha um layout e rode.
---

# 1. Crie o projeto

**Objetivo:** um app Flutter cuja tela inicial é uma tela trama, rodando
num dispositivo.

## Crie {#create-it}

```bash
trama create tasks --layout three --ci github
```

```text
trama: creating tasks (three packages (app, contracts, screens), GitHub Actions)
trama: flutter create
trama: dart format
trama: flutter pub get
trama: exporting the screens

Created tasks. Run the app:
  cd tasks
  dart run trama_cli:trama dev
```

`tasks` é o nome do projeto. Também é o namespace das telas
(`tasks/home`) e dos contratos (`tasks.api`, `tasks.toast`). Sem
`--layout` e `--ci`, o comando pergunta.

## Escolha um layout {#pick-a-layout}

| | `--layout three` | `--layout single` |
|---|---|---|
| O que é | três pacotes num pub workspace: `app/`, `contracts/`, `screens/` | um pacote Flutter |
| Contratos | `contracts/lib/contracts.dart`, `contracts/lib/widgets.dart` | `lib/trama/contracts/` |
| Telas | `screens/lib/screens/` | `lib/trama/screens/` |
| Testes de tela | `screens/test/` | `test/` |
| Host e builders | `app/lib/trama/` | `lib/trama/` |
| Telas exportadas | `app/assets/trama/tasks/` | `assets/trama/tasks/` |
| Escolha quando | as telas puderem um dia sair por um pipeline próprio | você quer começar pequeno |

Este tutorial usa três pacotes. Com um pacote, o código é o mesmo: só
mudam os caminhos e os imports dos contratos
(`package:tasks/trama/contracts/widgets.dart` no lugar de
`package:tasks_contracts/widgets.dart`).

Os arquivos que importam agora:

```text
tasks/
  contracts/lib/contracts.dart   tasks.badge, tasks.toast, tasks.api and tasksCatalog
  contracts/lib/widgets.dart     TasksBadge(...) and toast(...) for the screens
  screens/lib/catalog.dart       the catalog the export checks the screens against
  screens/lib/screens/home.dart  the first screen
  screens/test/home_test.dart    its test
  app/lib/main.dart              the Flutter app
  app/lib/trama/host.dart        buildTrama(): what the screens may use
  app/assets/trama/tasks/        the exported screens, bundled in the app
```

## Rode {#run-it}

```bash
cd tasks
trama dev
```

O `trama dev` exporta as telas, serve para o app e roda o `flutter run`.
Passe um dispositivo depois de `--`: `trama dev -- -d macos`. O
[passo 7](./dev-and-tests.md) fala mais dele.

## O que você vê {#what-you-see}

O app abre uma página com o título `tasks`, um campo, uma saudação, três
passos e um botão **Say hello**. Digite um nome: a saudação acompanha.
Toque no botão: uma snack bar diz olá. Essa página é a tela
`screens/lib/screens/home.dart`, desenhada com widgets Material.

## Vá além {#go-further}

- Todas as opções do comando: [referência da CLI](../reference/cli.md#trama-create).
- A primeira tela linha por linha: [Primeiros passos](../getting-started.md#5-the-first-screen-explained).
- Onde fica cada arquivo quando você adiciona algo na mão:
  [Na mão, passo a passo](../by-hand/index.md#where-the-files-are).
