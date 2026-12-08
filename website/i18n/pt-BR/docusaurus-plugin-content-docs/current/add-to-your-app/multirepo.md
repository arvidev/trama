---
title: Multirepo
description: Os papéis do trama em vários repositórios. Contratos versionados, o base_app, o base_sdui que publica tudo e um repositório de micro_sdui por time, e como capabilities e arquivos publicados viajam entre eles.
---

# Multirepo

Vários repositórios: os contratos, o base_app, o base_sdui e um
repositório de micro_sdui por time que escreve telas. Cada time é dono do
seu repositório; o base_sdui agrega todos e é o único que publica
([Arquitetura](../architecture.md)).

**Escolha quando** os times precisam de repositórios, permissões e fluxo de
revisão próprios, ou quando as telas são escritas por times que não devem
ver o código do app.

```mermaid
flowchart TB
  contracts["repo de contratos<br/>pacote versionado"]
  app["repo do base_app<br/>Flutter, builders, handlers"]
  teamA["repo de micro_sdui · time A<br/>namespace shop"]
  teamB["repo de micro_sdui · time B<br/>namespace wallet"]
  base["repo do base_sdui<br/>TramaScreens"]
  caps[("capabilities<br/>das versões lançadas do app")]
  host[("CDN ou trama_server<br/>trama/shop, trama/wallet")]
  contracts -->|"^1.4.0"| app
  contracts -->|"^1.4.0"| teamA
  contracts -->|"^1.4.0"| teamB
  teamA -->|"git, sem tag"| base
  teamB -->|"git, sem tag"| base
  app -->|"trama capabilities"| caps
  caps --> base
  base -->|"publica todos os namespaces"| host
  host -->|"uma fonte"| app
```

## Os repositórios {#the-repositories}

| Repositório | Papel | Depende de | Entrega |
|---|---|---|---|
| contratos | contratos | `trama` | uma versão do pacote |
| app | base_app (e seus micro_module e micro_app) | `trama_flutter`, `trama_components`, os contratos | o build das lojas e o arquivo de capabilities dele |
| um por time | micro_sdui | `trama`, os contratos | nada: o base_sdui o exporta |
| telas | base_sdui | `trama`, os contratos, cada micro_sdui (git, sem tag) | os arquivos exportados de todos os namespaces |

O repositório do app nunca depende do base_sdui nem de um micro_sdui; a
regra de lint [`app_imports_sdui`](../tools/lint.md#app_imports_sdui)
garante isso.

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

## Os micro_sdui sem versão {#micro-sdui-without-a-version}

O base_sdui depende de cada micro_sdui por git, **sem** tag, então cada
exportação pega o código mais novo de todos os times:

```yaml title="base_sdui/pubspec.yaml"
dependencies:
  wallet_sdui:
    git:
      url: git@github.com:acme/wallet_sdui.git
      ref: main
```

Dois hábitos mantêm isso seguro:

- **O lock ainda fixa um commit.** O `pubspec.lock` registra o commit de
  cada dependência git, então o CI do base_sdui roda `dart pub upgrade`
  antes da exportação; senão ele exporta o commit do último lock.
- **A `main` de um micro_sdui é sempre exportável.** O CI dele roda
  `dart test` e `trama check` em cada merge request: uma `main` quebrada
  trava a publicação de todos os times.

## As capabilities viajam do app para as telas {#capabilities}

Um app instalado só abre as telas que consegue desenhar. Cada release do
app roda `trama capabilities`, que escreve `capabilities/<versão>.json`.
O base_sdui precisa desses arquivos para manter um candidato que toda
versão do app ainda em uso consiga abrir:

1. o CI do app publica o arquivo de cada release num lugar que o
   base_sdui lê: uma pasta do repositório de contratos, um artefato de CI
   ou um bucket;
2. o CI do base_sdui os baixa e exporta com
   `--previous <o manifest no ar> --keep-for <os arquivos> --require-compatible`.

A trava então falha uma publicação que tiraria uma tela de uma versão
ainda em uso. Apague um arquivo quando aquela versão não for mais
atendida. Veja [Compatibilidade](../reference/compatibility.md).

## Um único publicador {#publishing}

O CI do base_sdui publica todos os namespaces sob um prefixo que o app
lê:

```text
https://cdn.example.com/trama/shop/manifest.json      micro_sdui do time A
https://cdn.example.com/trama/wallet/manifest.json    micro_sdui do time B
```

O app tem uma fonte remota para todos
(`HttpTramaSource(Uri.parse('https://cdn.example.com/trama/'))`). Uma
mudança de um time muda só os arquivos dos seus namespaces: os outros
mantêm seus hashes. Rode o CI do base_sdui quando um micro_sdui recebe um
merge (um gatilho ou um agendamento), para que uma correção chegue aos
usuários sem esperar. Veja
[De onde vêm as telas](../delivery/where-screens-come-from.md#who-publishes).

## A cópia empacotada {#bundled-copy}

O app continua levando uma cópia das telas em `assets/trama/` para o
primeiro uso offline. Num multirepo, o repositório do app não as exporta:
o CI dele baixa a pasta no ar de cada namespace (o `manifest.json` e os
arquivos que ele lista) para `assets/trama/<namespace>/` antes do build das
lojas.

## Desenvolvimento local {#local-development}

Para ver as telas no app rodando enquanto você as edita:

1. clone o base_sdui ao lado do app e, no app, rode
   `trama link ../base_sdui`;
2. para editar um micro_sdui também, clone-o e adicione-o ao
   `pubspec_overrides.yaml` do app, o pacote que resolve o base_sdui
   ligado (o `trama link` já mantém esse arquivo fora do git); overrides
   do próprio base_sdui só valem quando você roda a exportação ou os
   testes dele:

```yaml title="app/pubspec_overrides.yaml"
dependency_overrides:
  # trama link: begin
  base_sdui:
    path: ../base_sdui
  # trama link: end
  wallet_sdui:
    path: ../wallet_sdui
```

3. `flutter pub get` e `flutter run -t lib/main_dev.dart`: cada save, no
   base_sdui ou no micro_sdui, aparece depois do hot reload. O
   `trama unlink` remove o base_sdui; remova a linha do micro_sdui você
   mesmo.

Veja [Edições ao vivo](../app/live-edits.md).

## Prós e contras {#trade-offs}

- Mais partes móveis: uma release de contratos, capabilities que viajam e
  um base_sdui que acompanha todos os times. Automatize cada passo no CI
  antes do segundo time entrar.
- Uma mudança que mexe em contratos, app e telas leva três releases, nessa
  ordem.
- Em troca, cada time é dono do seu repositório e das suas permissões,
  cada publicação tem o código mais novo de todos os times, e uma
  atualização do app nunca fica presa a uma mudança de telas.

:::warning Um ponto de partida
Os scripts de publicação, os jobs de CI e o `trama_server` que o trama
oferece são um ponto de partida mínimo para testes de usabilidade. Num
multirepo é onde você mais vai adaptá-los: identidades, rotação de
chaves, onde ficam as capabilities. Revise para a sua empresa antes de
depender deles.
:::
