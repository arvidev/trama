---
title: Construa um app do zero
description: Um tutorial passo a passo que constrói um pequeno app de tarefas com o trama, do trama create à publicação das telas.
---

# Construa um app do zero

Em oito passos curtos você constrói o **tasks**, um pequeno app Flutter
cujas telas são escritas com o trama: uma tela inicial com um resumo vindo
do servidor, um formulário que o servidor pode recusar, uma lista
carregada página por página, uma sheet e um diálogo, uma página Flutter
que contém uma tela trama, testes e a publicação das telas.

Cada passo tem um objetivo, o código, o que você vê no app e um link para
o guia que vai mais fundo. Todo trecho vem de um projeto construído com
estes passos, que passa no `flutter analyze --fatal-warnings` com o preset
strict do lint, nos testes dele e no `trama check`.

## O que você precisa {#what-you-need}

- Flutter 3.50 ou mais novo, com um dispositivo ou um simulador.
- A CLI do trama: `dart pub global activate trama_cli` (veja
  [Primeiros passos](../getting-started.md#1-install-the-cli)).
- Cerca de uma hora.

## Os passos {#the-steps}

| Passo | Você aprende |
|---|---|
| [1. Crie o projeto](./create-the-project.md) | `trama create`, os dois layouts, onde fica cada arquivo |
| [2. A primeira tela](./first-screen.md) | layout, texto, estado e uma ação |
| [3. Serviços e requisições](./services.md) | um serviço do app, uma requisição, carregamento e erros |
| [4. Um formulário](./forms.md) | validadores no dispositivo e erros vindos do servidor |
| [5. Uma lista em páginas](./lists.md) | um feed, a próxima página perto do fim, puxar para atualizar |
| [6. Navegação, diálogos e sheets](./navigation.md) | resultados que voltam, um diálogo, uma sheet, uma tela trama dentro de uma página Flutter |
| [7. Edição rápida e testes](./dev-and-tests.md) | `trama dev`, um teste de tela sem Flutter, um teste de widget |
| [8. Publique as telas](./publish.md) | `trama export`, a CDN, o cache, a compatibilidade e o `trama check` |

## O app que você constrói {#the-app-you-build}

```mermaid
flowchart LR
  page["HomePage<br/>(Flutter)"] --> home["tasks/home"]
  home -->|push| form["tasks/new_task"]
  home -->|push| list["tasks/list"]
  list -->|sheet| sheet["tasks/task_sheet"]
  sheet -->|dialog| confirm["Delete the task?"]
```

As telas chamam um serviço, o `tasks.api`. Enquanto você não tem um
servidor, o app responde com um backend falso em memória, então todo
passo roda num dispositivo sem rede nenhuma.
