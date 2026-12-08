---
title: Monorepo
description: Adicione o trama a um monorepo com um workspace pub; o app, os contratos e um ou mais pacotes de telas lado a lado, com fronteiras claras e pipelines separados.
---

# Monorepo

Um repositório, vários pacotes num workspace pub: o app, os contratos e um
ou mais pacotes de telas. Cada pacote tem uma função, e os contratos são a
única coisa que o app e as telas compartilham.

**Escolha quando** um time ou pipeline deve cuidar das telas separado do
app, quando vários produtos dividem um app (micro-apps), ou quando você
quer releases de telas que nunca compilam o app Flutter.

```mermaid
flowchart TB
  subgraph repo["Workspace pub"]
    direction LR
    contracts["contracts/"]
    screens["screens/<br/>shop"]
    wallet["wallet/<br/>wallet, payments"]
    app["app/<br/>Flutter"]
  end
  contracts --> screens
  contracts --> wallet
  contracts --> app
  screens -->|"trama export"| out["Arquivos exportados<br/>assets, CDN ou servidor"]
  wallet -->|"trama export"| out
  out --> app
```

## A estrutura {#the-layout}

```text
shop/
  pubspec.yaml                 workspace: app, contracts, screens (e mais)
  analysis_options.yaml        trama_lint strict, para todos os membros
  contracts/                   depende só de trama
    lib/contracts.dart
  screens/                     depende de trama e dos contratos
    lib/shop_module.dart       namespace shop
    test/
  app/                         depende de trama_flutter, trama_components e dos contratos
    lib/trama/host.dart
    capabilities/              o que cada versão lançada do app abre
    assets/trama/shop/
```

O `trama create shop --layout three` escreve isso, com `app/`,
`contracts/` e `screens/`. As setas só apontam para um lado: as telas
nunca dependem do app, e o app nunca depende das telas. Ele as carrega
como arquivos.

## Formas possíveis {#shapes}

| Forma | Pacotes | Exemplo |
|---|---|---|
| App + contratos + telas | um pacote de telas, um namespace | `trama create --layout three` |
| Micro-apps | um pacote por produto, cada um com seus módulos e namespaces; o app lista as telas de entrada | [`examples/micro_apps`](https://github.com/arvidev/trama/tree/main/examples/micro_apps) |
| Vários apps, um design system | um pacote de contratos, dois apps (cliente e back office) que registram builders para ele, telas por app | o seu |
| Telas antigas e novas | um pacote com as telas que uma versão antiga do app ainda abre, exportado como o manifest anterior | [`integration/`](https://github.com/arvidev/trama/tree/main/integration) |

Telas de pacotes diferentes ainda navegam entre si pelo id
(`Do.push(const .id('wallet/balance'))`), sem dependência entre os pacotes.

## Fronteiras {#boundaries}

- **contracts/** é a API entre os times. Um componente ou ação novo entra
  aqui primeiro, depois no app (o builder), e só então nas telas.
- **screens/** é dono dos seus namespaces. Dê a cada pacote namespaces
  próprios para que dois times nunca publiquem o mesmo `manifest.json`.
- **app/** é dono da raiz de composição, dos builders, dos handlers, das
  fontes e dos arquivos de capabilities.

Code owners por pasta tornam as fronteiras reais na revisão.

## Pipelines {#pipelines}

Filtre os jobs de CI por caminho para que cada mudança rode o que afeta:

| Mudou | Rode | Entrega |
|---|---|---|
| `screens/**` | `dart test`, `trama check`, `trama export --previous ... --keep-for app/capabilities/*.json --require-compatible`, publicar | telas, sem passar pelas lojas |
| `app/**` | `flutter test`, o build das lojas, `trama capabilities` da versão | o app |
| `contracts/**` | os dois | primeiro o app, depois as telas que usam o que mudou |

Como os arquivos de capabilities ficam no mesmo repositório, a exportação
das telas os lê direto: a trava de compatibilidade falha uma publicação
que tiraria uma tela de uma versão do app ainda em uso. Veja
[Compatibilidade](../reference/compatibility.md).

## Desenvolvimento local {#local-development}

O `trama dev` na raiz (ou dentro de `app/` ou de um pacote de telas)
exporta cada pacote de telas a cada save e os serve para o app rodando. Um
comando, todos os pacotes, com os contratos observados também.

## Limites e quando mudar {#limits}

- Um repositório significa um conjunto de permissões e um histórico para
  todos os times.
- Um workspace grande resolve e testa mais a cada mudança; os filtros por
  caminho mantêm o CI rápido.

Passe para um [multirepo](./multirepo.md) quando os times precisarem de
repositórios, permissões ou ritmo de release próprios. Os pacotes
continuam os mesmos; o que muda é como os contratos e as capabilities
viajam.
