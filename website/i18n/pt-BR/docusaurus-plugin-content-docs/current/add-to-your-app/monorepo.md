---
title: Monorepo
description: Adicione o trama a um monorepo com um workspace pub; o app, os contratos e um ou mais pacotes de telas lado a lado, com fronteiras claras e pipelines separados.
---

# Monorepo

Um repositório, vários pacotes num workspace pub: o base_app, os
contratos, o base_sdui e, quando os times dividem as telas, um micro_sdui
por time ([Arquitetura](../architecture.md)). Cada pacote tem uma função,
e os contratos são a única coisa que o lado do app e o lado das telas
compartilham.

**Escolha quando** um time ou pipeline deve cuidar das telas separado do
app, quando vários times escrevem telas para um app (micro_sdui), ou
quando você quer releases de telas que nunca compilam o app Flutter.

```mermaid
flowchart TB
  subgraph repo["Workspace pub"]
    direction LR
    contracts["contracts/"]
    screens["screens/<br/>base_sdui · shop"]
    wallet["wallet/<br/>micro_sdui · wallet, payments"]
    app["app/<br/>base_app · Flutter"]
  end
  contracts --> screens
  contracts --> wallet
  contracts --> app
  wallet -->|"path, sem versão"| screens
  screens -->|"trama export"| out["Arquivos exportados<br/>assets, CDN ou servidor"]
  out --> app
```

## A estrutura {#the-layout}

```text
shop/
  pubspec.yaml                 workspace: app, contracts, screens (e mais)
  analysis_options.yaml        trama_lint strict, para todos os membros
  contracts/                   contratos: depende só de trama
    lib/contracts.dart
  screens/                     base_sdui: trama, os contratos (e os micro_sdui)
    lib/shop_module.dart       namespace shop, e o TramaScreens
    test/
  app/                         base_app: trama_flutter, trama_components, os contratos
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
| micro_sdui por time | um pacote por time, cada um com seus módulos e namespaces, agregados pelo base_sdui por path; o app abre os ids de entrada dos contratos | [`examples/micro_sdui`](https://github.com/arvidev/trama/tree/main/examples/micro_sdui) |
| Vários apps, um design system | um pacote de contratos, dois apps (cliente e back office) que registram builders para ele, telas por app | o seu |
| Telas antigas e novas | um pacote com as telas que uma versão antiga do app ainda abre, exportado como o manifest anterior | [`integration/`](https://github.com/arvidev/trama/tree/main/integration) |

Telas de pacotes diferentes ainda navegam entre si pelo id
(`Do.push(const .id('wallet/balance'))`), sem dependência entre os pacotes.

## Fronteiras {#boundaries}

- **contracts/** é a API entre os times. Um componente ou ação novo entra
  aqui primeiro, depois no app (o builder), e só então nas telas.
- **screens/** (o base_sdui) exporta e publica; cada micro_sdui é dono
  dos seus namespaces, para que dois times nunca escrevam o mesmo
  `manifest.json`.
- **app/** (o base_app) é dono da raiz de composição, dos builders, dos
  handlers, das fontes e dos arquivos de capabilities. Ele nunca importa
  `screens/` nem um micro_sdui
  ([`app_imports_sdui`](../tools/lint.md#app_imports_sdui)).

Code owners por pasta tornam as fronteiras reais na revisão.

## Pipelines {#pipelines}

Filtre os jobs de CI por caminho para que cada mudança rode o que afeta:

| Mudou | Rode | Entrega |
|---|---|---|
| `screens/**` ou um micro_sdui | `dart test`, `trama check`, depois em `screens/` `trama export --previous ... --keep-for app/capabilities/*.json --require-compatible` e publicar | telas, sem passar pelas lojas |
| `app/**` | `flutter test`, o build das lojas, `trama capabilities` da versão | o app |
| `contracts/**` | os dois | primeiro o app, depois as telas que usam o que mudou |

Como os arquivos de capabilities ficam no mesmo repositório, a exportação
das telas os lê direto: a trava de compatibilidade falha uma publicação
que tiraria uma tela de uma versão do app ainda em uso. Veja
[Compatibilidade](../reference/compatibility.md).

## Desenvolvimento local {#local-development}

Em `app/`, `trama link ../screens` e `flutter run -t lib/main_dev.dart`:
cada save no base_sdui, num micro_sdui ou nos contratos aparece depois do
hot reload. Ou o `trama dev` na raiz exporta a cada save e serve os
arquivos para o app rodando. Veja [Edições ao vivo](../app/live-edits.md).

## Limites e quando mudar {#limits}

- Um repositório significa um conjunto de permissões e um histórico para
  todos os times.
- Um workspace grande resolve e testa mais a cada mudança; os filtros por
  caminho mantêm o CI rápido.

Passe para um [multirepo](./multirepo.md) quando os times precisarem de
repositórios, permissões ou ritmo de release próprios. Os pacotes
continuam os mesmos; o que muda é como os contratos e as capabilities
viajam.
