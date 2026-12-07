---
title: Introdução
description: O que é Server-Driven UI, o que é o trama e quando usar.
---

# Introdução

O trama é um SDK leve de **Server-Driven UI** para Flutter. Uma tela do seu
app vira **dado**: um documento JSON com seus componentes, estado, ações e
navegação. Você escreve a tela em Dart, com os nomes de widget do Flutter
que já conhece; um passo de exportação a transforma em JSON versionado no
seu CDN; o app baixa o arquivo, confere se consegue abri-lo e o renderiza
com **os próprios widgets**. Publicar uma nova versão de uma tela é um
deploy de arquivos, não uma publicação nas lojas.

```dart
import 'package:trama/widgets.dart';

final count = state('count', 0);

final screen = Screen(
  id: 'demo/counter',
  build: () => Column(children: [
    Text('$count taps'),
    FilledButton(onPressed: Do.set(count, count + 1), child: const Text('+')),
  ]),
);
```

## O que é Server-Driven UI {#what-server-driven-ui-is}

Num app Flutter comum, toda tela é compilada dentro do binário. Para mudar
um texto, reordenar uma seção ou testar um fluxo novo, você gera uma nova
versão, envia para as lojas e espera as pessoas atualizarem.

Com Server-Driven UI (SDUI), parte da interface é descrita por dados que o
app busca em tempo de execução. O app leva um vocabulário (os componentes
que sabe desenhar, as ações que sabe executar) e o servidor manda
documentos escritos nesse vocabulário. O app continua nativo: desenha
widgets de verdade e mantém sua navegação, seu cliente HTTP e seus
segredos. Só a descrição da tela viaja.

## O que é o trama {#what-trama-is}

O trama é essa ideia com nomes do Flutter e ferramentas Dart de ponta a
ponta:

- **As telas são escritas em Dart.** O `package:trama/widgets.dart` tem
  classes com nomes do Flutter (`Column`, `Text`, `FilledButton`,
  `ListView`...) e os mesmos parâmetros. Estado, parâmetros e expressões são
  valores Dart tipados, e os eventos recebem ações escritas como código
  (`Do.set`, `Do.get`, `Do.push`). O analyzer, a sua IDE e as regras do
  `trama_lint` funcionam sobre elas.
- **As telas são exportadas para JSON.** O `trama export` roda as telas na
  Dart VM, confere cada uma contra os contratos do app e grava um
  `manifest.json` mais um arquivo imutável por tela, nomeado pelo hash.
- **O app renderiza.** O `trama_flutter` carrega uma tela (memória, CDN,
  cache e, por fim, a cópia embarcada no app), escolhe a versão mais nova
  que o app consegue abrir e a monta com os builders que o app registrou.
  Cada nó se reconstrói só quando o estado que ele lê muda.
- **Os contratos mantêm os dois lados honestos.** Todo componente, ação,
  função e serviço tem um spec (`ComponentSpec`, `ActionSpec`,
  `FunctionSpec`, `ServiceSpec`) compartilhado entre as telas e o app. Cada
  tela exportada lista o que exige, então um app antigo nunca abre uma tela
  que não sabe desenhar.

```mermaid
flowchart LR
  A["pacote de telas<br/>(DSL em Dart)"] -->|trama export| B["manifest.json<br/>files/*.json"]
  B -->|upload| C[CDN]
  C -->|baixa, confere, guarda em cache| D["App Flutter<br/>(seus widgets)"]
  E["pacote de contratos<br/>(specs)"] --> A
  E --> D
```

## Escrever trama comparado a escrever Flutter {#writing-trama-compared-to-writing-flutter}

Uma tela trama se lê como um método `build` do Flutter, e quase tudo o que
você sabe continua valendo. As diferenças vêm de um fato: a tela roda no
dispositivo como dado, não como Dart compilado.

| | Flutter | trama |
|---|---|---|
| Widgets | qualquer widget, qualquer construtor | os componentes do catálogo mais os que o seu app registra, com os nomes e parâmetros do Flutter |
| Estado | `StatefulWidget`, `setState`, a sua biblioteca de estado | `state('name', initial)`, escrito com `Do.set` ou vinculado a um campo com `bind:` |
| Lógica | qualquer código Dart | expressões: uma linguagem pequena e sem efeitos colaterais (`count + 1`, `items.where(...)`, `when(a, b, c)`), mais funções e ações que o app fornece |
| Eventos | callbacks | uma `Action`: `Do.set`, `Do.get`, `Do.push`, encadeada com `then`, `onError`, `whenComplete` |
| HTTP | qualquer cliente | `Do.get(api, '/path')` num serviço que o app registra; a tela nunca vê um host nem um token |
| Navegação | `Navigator.push`, rotas | os mesmos nomes (`Do.push`, `Do.pop`, `Do.pushNamed`), para telas trama ou para rotas do app |
| Versão | build, revisão das lojas, atualização | `trama export`, enviar os arquivos |

O que a linguagem de expressões não consegue fazer (formatar dinheiro, ler
um sensor, um widget customizado pesado) continua no Flutter e é exposto às
telas por um contrato: um componente, uma ação, uma função ou um serviço.

## Quando usar {#when-to-use-it}

Use o trama quando uma parte do app precisa mudar **sem uma publicação nas
lojas**: onboarding, seções da home, campanhas, formulários, páginas de
pedido e de conta, passos de checkout, fluxos de ajuda. O servidor (ou um
CDN) decide o que cada pessoa vê, enquanto o app mantém os componentes, a
navegação, o cliente HTTP e todos os segredos.

A maioria dos apps mistura os dois mundos. Telas trama abrem páginas
Flutter e páginas Flutter abrem telas trama, com resultados voltando nos
dois sentidos; uma página Flutter pode conter fragmentos trama e uma tela
trama pode conter widgets Flutter. Veja
[Integrar a um app existente](./integrate.md).

Ele não serve para jogos, animações pesadas em canvas customizado nem
lógica que precisa da linguagem Dart completa: as expressões são uma
linguagem pequena, e qualquer coisa maior pertence a um componente ou a
uma ação do app.

## Princípios {#design-principles}

- **Lançar sem lançar versão.** Mude textos, layouts, fluxos e ofertas no
  servidor; todo app instalado pega a mudança no próximo carregamento.
- **Seu design system, não um genérico.** As telas nomeiam componentes
  (`shop.card`, `filledButton`); o app decide em quais widgets eles viram.
- **Seguro por contrato.** A exportação confere as telas contra os
  contratos, e cada tela exportada lista o que exige; um app antigo abre
  uma versão mais velha e compatível ou a cópia embarcada nele.
- **Nativo onde importa.** O HTTP passa por serviços que o app registra; a
  navegação passa pelo `Navigator` do app.
- **Pequeno e explícito.** Sem geração de código em tempo de execução, sem
  `eval`, sem estado global. Middlewares e portas em cada etapa
  (carregamento, decodificação, ações, estado, HTTP, navegação) deixam o
  app plugar o que precisa.

## Para onde ir agora {#where-to-go-next}

| Quero | Leia |
|---|---|
| saber o que cada pacote faz | [Pacotes](./packages.md) |
| rodar um primeiro projeto em cinco minutos | [Primeiros passos](./getting-started.md) |
| construir um app inteiro, passo a passo | [Construa um app do zero](./tutorials/index.md) |
| adicionar o trama a um app que já tenho | [Integrar a um app existente](./integrate.md) |
| adicionar uma tela, componente, ação ou serviço na mão | [Na mão, passo a passo](./by-hand/index.md) |
| aprender a DSL | [Escrevendo telas](./guides/dsl.md) e [Ações](./guides/actions.md) |
| conhecer todos os comandos e regras de lint | [CLI](./reference/cli.md) e [Lint](./reference/lint.md) |
