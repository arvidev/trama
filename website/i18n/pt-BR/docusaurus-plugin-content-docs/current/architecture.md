---
title: Arquitetura
description: Os papéis de um projeto trama (base_app, micro_module, micro_app, base_sdui, micro_sdui e os contratos), o que cada um importa, as regras entre eles e as duas fronteiras de que tratam todas as outras páginas.
---

# Arquitetura

Um projeto trama é formado por alguns pacotes, cada um com um **papel**. O
resto da documentação usa estes nomes; os seus pacotes podem ter qualquer
nome (`acme_screens`, `wallet_ui`...).

| Papel | O que é | Onde roda |
|---|---|---|
| **contratos** | os componentes, ações, funções e serviços que as telas podem usar, como classes em Dart puro | nos dois lados |
| **base_sdui** | o pacote de telas: as suas próprias telas e módulos, e os micro_sdui que ele agrega. O único que exporta e publica | `trama export` (Dart VM, CI) |
| **micro_sdui** | as telas de um time, agregadas pelo base_sdui; ele não publica | dentro da exportação do base_sdui |
| **base_app** | o app Flutter que inicia o trama: registry, builders, handlers, fontes e o `TramaScope` do app inteiro. Um agregador de pacotes micro_app e micro_module, ou um app único | no dispositivo |
| **micro_module** | uma parte do base_app que não roda sozinha (uma funcionalidade de um time); ela abre telas e pode registrar builders ou handlers | dentro do base_app |
| **micro_app** | uma parte do base_app que normalmente também roda como um app próprio, com o seu próprio início (e, quando precisa, o seu próprio scope) | dentro do base_app, ou sozinho |

```mermaid
flowchart TB
  contracts["contratos<br/>Dart puro"]
  subgraph sdui["lado das telas · Dart puro"]
    direction TB
    microA["micro_sdui<br/>time A"]
    microB["micro_sdui<br/>time B"]
    base["base_sdui<br/>TramaScreens"]
    microA -->|"path ou git, sem versão"| base
    microB -->|"path ou git, sem versão"| base
  end
  subgraph app["lado do app · Flutter"]
    direction TB
    baseApp["base_app<br/>TramaFlutter + TramaScope"]
    microApp["micro_app"]
    microModule["micro_module"]
    microApp --> baseApp
    microModule --> baseApp
  end
  files[("arquivos exportados<br/>assets, CDN ou trama_server")]
  contracts --> sdui
  contracts --> app
  base -->|"trama export"| files
  files -->|"lidos em tempo de execução"| baseApp
  base -.->|"só em debug: trama link"| baseApp
```

## O lado das telas {#screens-side}

O **base_sdui** declara um `TramaScreens`: a lista de todos os módulos que
a exportação publica. Ele lista os seus próprios módulos e os módulos de
cada micro_sdui, que pode agrupar os seus em um `TramaScreens` próprio:

```dart
// micro_sdui of the wallet team (package wallet_sdui)
final class WalletScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [WalletModule(), PaymentsModule()];
}

// base_sdui
final class AcmeScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [
    ShopModule(),
    ...WalletScreens().modules,
  ];
}
```

O base_sdui depende de cada micro_sdui **sem versão**: por `path` em um
repositório, por `git` sem tag entre repositórios. Cada exportação então
tem o código mais novo de todos os times, e um único CI publica todos os
namespaces. Um projeto pequeno tem só um base_sdui; os micro_sdui chegam
quando os times dividem as telas. Veja
[Telas e módulos](./reference/screens-and-modules.md).

## O lado do app {#app-side}

O **base_app** cria o único `TramaFlutter` do app: o registry com os
builders dos componentes e os handlers das ações, as fontes de onde vêm as
telas e o `TramaScope` acima de tudo ([Integrando](./integrate.md)).
Pacotes micro_module e micro_app se encaixam nele; eles abrem telas pelo
id e podem registrar os seus próprios builders e handlers
([micro_module e micro_app](./app/modules.md)).

## Os contratos {#contracts}

Um contrato tem duas metades. A **classe** fica no pacote de contratos,
em Dart puro: as telas a escrevem (`Rating(stars: stars)`) e a exportação
a confere. O **builder** (ou o handler, para uma ação) fica no lado do
app, no base_app ou no micro_module ou micro_app dono da funcionalidade:
ele transforma o nó em um widget Flutter. Os dois lados importam a mesma
classe, então não podem discordar. Veja [Contratos](./reference/contracts.md).

## As regras {#rules}

1. **O lado do app nunca importa o lado das telas.** Um base_app, um
   micro_module ou um micro_app lê as telas como arquivos exportados,
   nunca como código: em produção, o app não conhece o base_sdui. A regra
   de lint [`app_imports_sdui`](./tools/lint.md#app_imports_sdui) avisa
   sobre esse import. A única exceção é para debug, fora do git:
   [`trama link`](./app/live-edits.md).
2. **O lado das telas nunca importa Flutter.** Telas, módulos e contratos
   rodam na Dart VM durante a exportação
   ([`screen_imports_flutter`](./tools/lint.md#screen_imports_flutter)).
3. **Só o base_sdui exporta e publica.** Um micro_sdui chega aos usuários
   por meio dele; dois módulos nunca dividem um namespace.
4. **Telas de pacotes diferentes se encontram pelo id.** Uma tela de um
   micro_sdui abre outra com `Do.push(const .id('wallet/balance'))`, sem
   dependência entre eles. Os ids que o app abre (a entrada de cada micro
   app) ficam nos contratos, não nas telas.

## Duas fronteiras {#two-boundaries}

Todas as outras páginas tratam de uma de duas fronteiras:

- **trama ↔ app**: como o app inicia o trama, mostra telas, executa as
  ações delas e as mistura com páginas Flutter.
  [Integrando](./integrate.md), [micro_module e micro_app](./app/modules.md),
  [Flutter e trama juntos](./app/flutter-and-trama.md),
  [Edições ao vivo](./app/live-edits.md) e [O app Flutter](./reference/flutter-app.md).
- **trama ↔ API/CDN**: como os arquivos exportados chegam ao app:
  empacotados nos assets, de uma CDN ou de um servidor, com cache e
  fallback.
  [De onde vêm as telas](./delivery/where-screens-come-from.md),
  [Carregamento, cache e fallback](./delivery/loading-and-cache.md),
  [Publicar numa CDN](./guides/publishing.md), [trama_server](./tools/server.md)
  e [Compatibilidade](./reference/compatibility.md).

## Simples ou dividido {#simple-or-split}

| Projeto | Pacotes |
|---|---|
| Simples | contratos, um base_sdui, um base_app (`trama create --layout three`) |
| Um pacote | os três papéis como pastas de um único app Flutter (`trama create --layout single`) |
| Dividido por time | micro_sdui por time agregados pelo base_sdui; pacotes micro_module e micro_app agregados pelo base_app |

O código de uma tela não muda de um para o outro: só onde os pacotes
ficam e quem depende de quem. Onde cada papel fica:
[App monolítico](./add-to-your-app/monolith.md),
[Monorepo](./add-to-your-app/monorepo.md) e
[Multirepo](./add-to-your-app/multirepo.md).
