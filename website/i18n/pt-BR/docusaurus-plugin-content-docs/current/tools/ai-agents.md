---
title: Agentes de IA
description: O servidor MCP do trama e as skills que ensinam um agente de código com IA a escrever telas.
---

# Agentes de IA

Um agente de código com IA escreve boas telas do trama quando consegue
consultar os contratos, conferir o próprio trabalho e ler a documentação.
O trama dá duas coisas a ele:

- **`trama mcp`**, um servidor MCP com ferramentas sobre o projeto;
- **skills**, guias curtos no formato Agent Skills (`SKILL.md`).

## O servidor MCP {#the-mcp-server}

O `trama mcp` serve as ferramentas por stdio. Registre-o no cliente MCP do
agente com a pasta do projeto (o `trama doctor` mostra a entrada com o
caminho da pasta atual):

```json
{
  "mcpServers": {
    "trama": {"command": "trama", "args": ["mcp", "--project", "/path/to/shop"]}
  }
}
```

O projeto é encontrado como o `trama dev` o encontra: a raiz de um projeto
criado pelo `trama create`, o `app/` ou o `screens/` dele, ou um pacote de
telas sozinho.

| Ferramenta | O que faz |
|---|---|
| `trama_screens` | lista os pacotes de telas, cada um com `name`, `root`, `out`, os seus `modules` (`class`, `file`, `namespace`: as classes que estendem `TramaModule`) e as suas `screens` (`class`, `file`, `id`, `exported`: as classes que estendem `Screen`, e se a exportação já as tem) |
| `trama_catalog` | os nomes dos componentes, ações, funções e serviços que as telas podem usar; com `name`, o contrato inteiro de um deles (props e tipos, variantes, eventos, slots, locais, métodos, `bind`) |
| `trama_check` | `trama check --format json`: cada problema, com `code`, `source`, `screen` e `path` |
| `trama_explain` | o que um código de problema significa e como corrigir |
| `trama_validate` | confere um documento JSON de tela contra o catálogo do pacote |
| `trama_export` | exporta as telas; um dry run, a não ser com `dryRun` em `false`; `formSchemas` grava o [JSON Schema de cada formulário](../reference/forms-and-lists.md#the-rules-of-a-form-for-the-backend) |
| `trama_docs` | busca nesta documentação e nas skills, ou devolve uma página |

As ferramentas acima trabalham nos arquivos; [as do depurador](#debugging-the-running-app)
trabalham no app rodando.

As ferramentas executam a mesma exportação da linha de comando, com os
catálogos e os validadores dos módulos do projeto, e não escrevem nada na saída padrão
além do protocolo. O primeiro `trama_catalog` compila o pacote de telas
(alguns segundos); as chamadas seguintes reaproveitam o resultado até um
arquivo Dart mudar.

## Depurar o app rodando {#debugging-the-running-app}

O mesmo servidor alcança um app rodando (build debug ou profile) pelo VM
service dele e pelo agente do trama que a aba do DevTools usa. Com o
`trama dev` não precisa de mais nada: ele executa `flutter run
--vmservice-out-file=app/.dart_tool/trama/vm_service_uri`, e as
ferramentas leem esse arquivo. Para um app iniciado de outro jeito, passe
a URI do VM service, o `http://127.0.0.1:<port>/<code>=/` que o
`flutter run` imprime, para `trama mcp --vm-service <uri>` ou para a
ferramenta `trama_connect`.

| Ferramenta | O que faz |
|---|---|
| `trama_connect` | conecta a um app (por padrão o do `trama dev`) e lista as telas dele |
| `trama_sessions` | as telas abertas, os fragmentos e os grupos de estado compartilhado, com tempos de carregamento e problemas de validação |
| `trama_load` | as etapas de cada carregamento, a origem, o `304`, o hash e por que cada candidato foi escolhido |
| `trama_actions` | os últimos passos, requisições, navegações, mudanças de estado, emits e erros, filtrados por `session`, `name`, `errors` ou `since` |
| `trama_state` | o estado, o env e os params de uma tela, ou um `path` deles |
| `trama_write` | grava um caminho do estado, passando pelos `StateMiddleware`s do app (um veto não muda nada) |
| `trama_tree` | a árvore de nós com contagem de rebuilds e erros; com `node`, o JSON e as props atuais dele |
| `trama_breakpoints` | lista, define, adiciona e remove breakpoints, como na aba do DevTools: num nó, num passo de ação, numa expressão que fica verdadeira, numa escrita num caminho do estado ou numa falha, com `condition`, `hitCondition`, `logMessage` (um logpoint) e `wholeApp` |
| `trama_pause` | pausa o trama no próximo passo |
| `trama_wait_pause` | espera uma pausa e devolve onde parou, a pilha, os argumentos e locais, o passo anterior e o `frame` |
| `trama_eval` | avalia uma expressão no escopo de um frame pausado ou de uma tela |
| `trama_variables` | pagina as variáveis de um frame ou de uma tela por caminho |
| `trama_resume` | `continue`, `next`, `in` ou `out` |

Só o trama pausa: a UI, os timers e o VM service continuam, e toda
sequência do trama no app espera até o `trama_resume`. Os valores chegam
redigidos pelo app, como a aba do DevTools os vê: chaves do `RedactKey`,
as marcas `sensitive` do documento, valores JWT e `Bearer`. Nenhuma
ferramenta executa uma ação ou um serviço do app.

Toda localização de passo que as ferramentas devolvem (uma pausa, a
pilha dela e o passo anterior, as entradas do `trama_actions`, os
breakpoints) vem também como `source`, o lugar na DSL, como
`screens/lib/home/home_screen.dart:42:7`. As ferramentas leem isso dos source
maps (`files/*.map.json`) da exportação do projeto: a que o `trama dev`
mantém nos assets do app, ou o `--out` do `trama export`. Um breakpoint de
ação também aceita uma linha da DSL: `{"id": "pay", "kind": "action",
"location": "screens/lib/cart/checkout_screen.dart:42"}` vira um breakpoint
por passo escrito nessa linha (ou na próxima linha abaixo com passos).
Quando um arquivo da DSL mudou depois da exportação que gravou o mapa
dele, a resposta traz uma entrada em `warnings`: exporte de novo (o
`trama dev` faz isso ao salvar).

Um breakpoint com `wholeApp` para o app inteiro no depurador do Dart (a UI
também congela). Os comandos do agente esperam até ele continuar, então as
ferramentas leem o app parado pelo VM service: só `trama_wait_pause`,
`trama_eval`, `trama_variables` e `trama_resume` respondem até lá.

## Skills {#skills}

As skills ficam em
[`packages/trama_cli/skills`](https://github.com/arvidev/trama/tree/main/packages/trama_cli/skills),
uma pasta cada, com um `SKILL.md` curto e `references/` que o agente lê
quando precisa dos detalhes:

| Skill | Ensina |
|---|---|
| `trama-screens` | uma tela com a DSL: estado, params, expressões, widgets, contratos |
| `trama-actions` | ações, serviços, navegação, ações nomeadas, erros |
| `trama-forms` | formulários, validadores, erros do servidor, o JSON Schema de um formulário |
| `trama-lists` | listas com chaves, feeds, puxar para atualizar |
| `trama-hybrid` | trama e Flutter na mesma página, nos dois sentidos |
| `trama-testing` | testes sem Flutter e no app |
| `trama-mcp` | as ferramentas do `trama mcp`, para escrever telas e depurar o app rodando |

`trama create <name> --skills` copia as skills para `.claude/skills/` do
projeto novo. Num projeto que já existe, copie as pastas `trama-*` para a
pasta de onde o seu agente carrega skills. Todo exemplo Dart delas compila
e exporta num projeto criado pelo `trama create`, e elas acompanham a
versão do `trama_cli` com que vêm.
