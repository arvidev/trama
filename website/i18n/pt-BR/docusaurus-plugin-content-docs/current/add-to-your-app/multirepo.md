---
title: Multirepo
description: Adicione o trama em vários repositórios; um pacote de contratos versionado, o repositório do app e um repositório por time de telas, e como capabilities e arquivos publicados viajam entre eles.
---

# Multirepo

Vários repositórios: o app, um pacote de contratos e um repositório por
time que escreve telas. Cada time publica os próprios namespaces no próprio
ritmo; o app lê todos de uma única fonte.

**Escolha quando** os times precisam de repositórios, permissões e ritmo de
release próprios, ou quando as telas são escritas por times que não devem
ver o código do app.

```mermaid
flowchart TB
  contracts["repo de contratos<br/>pacote versionado"]
  app["repo do app<br/>Flutter, builders, handlers"]
  teamA["repo de telas · time A<br/>namespace shop"]
  teamB["repo de telas · time B<br/>namespace wallet"]
  caps[("capabilities<br/>das versões lançadas do app")]
  host[("CDN ou trama_server<br/>trama/shop, trama/wallet")]
  contracts -->|"^1.4.0"| app
  contracts -->|"^1.4.0"| teamA
  contracts -->|"^1.4.0"| teamB
  app -->|"trama capabilities"| caps
  caps --> teamA
  caps --> teamB
  teamA -->|"publica shop"| host
  teamB -->|"publica wallet"| host
  host -->|"uma fonte"| app
```

## Os repositórios {#the-repositories}

| Repositório | Guarda | Depende de | Publica |
|---|---|---|---|
| contratos | componentes, ações, serviços e o catálogo deles | `trama` | uma versão do pacote |
| app | o app Flutter, builders, handlers, fontes | `trama_flutter`, `trama_components`, os contratos | o build das lojas e o arquivo de capabilities dele |
| telas (um por time) | telas e módulos dos namespaces do time | `trama`, os contratos | os arquivos exportados dos seus namespaces |

## Os contratos como pacote versionado {#versioned-contracts}

Todos os repositórios dependem da mesma versão dos contratos. Hospede onde
seus pacotes já ficam:

- um repositório privado de pacotes (um servidor pub hospedado), como
  `hosted: https://pub.example.com` em `dependencies`;
- ou uma dependência git fixada numa tag:

```yaml
dependencies:
  shop_contracts:
    git:
      url: git@github.com:acme/shop_contracts.git
      ref: v1.4.0
```

Versione como uma API. Um componente ou ação novo é uma versão minor: o
app entrega o builder primeiro, depois as telas podem usá-lo. Remover ou
mudar um é uma versão major. A exportação recusa uma tela que usa algo que
os contratos não declaram.

## As capabilities viajam do app para as telas {#capabilities}

Um app instalado só abre as telas que consegue desenhar. Cada release do
app roda `trama capabilities`, que escreve `capabilities/<versão>.json`.
Os repositórios de telas precisam desses arquivos para manter um
candidato que toda versão do app ainda em uso consiga abrir:

1. o CI do app publica o arquivo de cada release num lugar que todos os
   times leem: uma pasta do repositório de contratos, um artefato de CI ou
   um bucket;
2. cada CI de telas os baixa e exporta com
   `--previous <o manifest no ar> --keep-for <os arquivos> --require-compatible`.

A trava então falha uma publicação que tiraria uma tela de uma versão
ainda em uso. Apague um arquivo quando aquela versão não for mais
atendida. Veja [Compatibilidade](../reference/compatibility.md).

## Publicação por time {#publishing}

Cada time publica só os seus namespaces, sob um prefixo que o app lê:

```text
https://cdn.example.com/trama/shop/manifest.json      time A
https://cdn.example.com/trama/wallet/manifest.json    time B
```

O app tem uma fonte remota para todos
(`HttpTramaSource(Uri.parse('https://cdn.example.com/trama/'))`).

| Onde | Controle por time |
|---|---|
| Um bucket ou CDN | um prefixo por namespace, e uma identidade de CI por time que só escreve no seu prefixo |
| [trama_server](../tools/server.md) | regras de leitura por namespace (`TRAMA_ACCESS_FILE`). Ele tem uma chave de publicação para todos os namespaces: chaves por time são uma das adaptações a fazer para a sua empresa, ou rode um servidor por time |

Dois times nunca devem publicar o mesmo namespace: o último substituiria o
manifest do outro.

## A cópia empacotada {#bundled-copy}

O app continua levando uma cópia das telas em `assets/trama/` para o
primeiro uso offline. Num multirepo, o repositório do app não as exporta:
o CI dele baixa a pasta no ar de cada namespace (o `manifest.json` e os
arquivos que ele lista) para `assets/trama/<namespace>/` antes do build das
lojas.

## Desenvolvimento local {#local-development}

O `trama dev` funciona com um app Flutter que tem pacotes de telas em
pastas próprias. Para trabalhar nas telas junto com o app:

1. clone o repositório de telas numa pasta do checkout do app, fora do git
   (`.gitignore`);
2. aponte os contratos para o seu clone local com um
   `pubspec_overrides.yaml` quando estiver mudando eles também:

```yaml title="pubspec_overrides.yaml"
dependency_overrides:
  shop_contracts:
    path: ../shop_contracts
```

3. rode `trama dev` no app: ele exporta as telas clonadas a cada save e as
   serve para o app rodando.

## Prós e contras {#trade-offs}

- Mais partes móveis: uma release de contratos, capabilities que viajam e
  uma publicação por time. Automatize cada passo no CI antes do segundo
  time entrar.
- Uma mudança que mexe em contratos, app e telas leva três releases, nessa
  ordem.
- Em troca, cada time é dono do seu repositório, permissões e ritmo de
  release, e uma atualização do app nunca fica presa a uma mudança de
  telas.

:::warning Um ponto de partida
Os scripts de publicação, os jobs de CI e o `trama_server` que o trama
oferece são um ponto de partida mínimo para testes de usabilidade. Num
multirepo é onde você mais vai adaptá-los: identidades por time, rotação
de chaves, onde ficam as capabilities. Revise para a sua empresa antes de
depender deles.
:::
