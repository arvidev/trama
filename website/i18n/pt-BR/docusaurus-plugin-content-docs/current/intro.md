---
title: O que é o trama
description: O que é o trama, o problema que ele resolve, uma tela inteira do Dart ao JSON, quando usar e em que ordem ler esta documentação.
---

# O que é o trama

O trama é um SDK de Server-Driven UI para Flutter. Você escreve uma tela
em Dart, com os nomes dos widgets do Flutter. Um comando a transforma em
um arquivo JSON. Seu app baixa esse arquivo e o desenha com os próprios
widgets.

Para mudar a tela, você exporta de novo e envia o arquivo. Os apps já
instalados mostram a nova versão na próxima vez que abrirem a tela, sem
release nas lojas.

## O problema {#the-problem}

Em um app Flutter, cada tela é compilada dentro do binário. Para mudar um
texto, reordenar uma seção ou testar uma nova etapa do checkout, você
gera uma nova versão, espera a revisão da loja e espera as pessoas
atualizarem. Alguns usuários ficam em versões antigas por meses.

O trama tira parte da interface do binário. O app leva o que sabe
**desenhar** (seus componentes) e **fazer** (suas ações). As telas viajam
como dados e usam só esse vocabulário. O app continua sendo um app
Flutter normal: mantém sua navegação, seu cliente HTTP, seus tokens e seu
design system.

## A ideia em uma figura {#the-flow}

```mermaid
flowchart LR
  write["1 · Você escreve<br/>uma tela em Dart"] --> export["2 · trama export<br/>confere e escreve o JSON"]
  export --> files["3 · Os arquivos<br/>assets, CDN ou servidor"]
  files --> app["4 · Seu app<br/>desenha com os widgets dele"]
```

1. **Você escreve** uma tela como uma classe Dart, em um pacote sem
   Flutter.
2. **O `trama export`** a executa no seu computador (ou no CI), confere
   que ela usa só o que o seu app suporta e escreve o JSON.
3. **Os arquivos** vão para onde o app consegue ler: os assets dele, uma
   CDN ou o seu próprio servidor.
4. **Seu app** lê o JSON e desenha cada parte com um widget Flutter de
   verdade.

## Uma tela, do começo ao fim {#one-screen}

Aqui está uma tela inteira:

```dart
import 'package:trama/widgets.dart';

final class CounterScreen extends Screen {
  CounterScreen() : super('demo/counter');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}
```

Ela se lê como um método `build`, mas aqui `Column`, `Text` e
`FilledButton` não são widgets do Flutter: são classes do trama com os
mesmos nomes, e elas montam um documento. É isto que a exportação escreve
para ela:

```json
{"sdui": 1, "id": "demo/counter", "state": {"count": 0},
 "root": {"type": "column", "children": [
   {"type": "text", "data": {"$": "'${count} taps'"}},
   {"type": "filledButton",
    "on": {"pressed": [{"do": "set", "path": "count", "value": {"$": "count + 1"}}]},
    "children": [{"type": "text", "data": "+"}]}]}}
```

O código Dart nunca roda no celular. O celular recebe o JSON: os nós, o
estado, expressões como `count + 1` e os passos de cada evento. O app
desenha `column` com o `Column` dele, `text` com o `Text` dele, e executa
o `set` quando o botão é pressionado.

## O que muda em relação ao Flutter puro {#what-changes-from-plain-flutter}

Toda diferença vem de um fato: a tela chega ao dispositivo como dados,
não como Dart compilado.

| | Flutter | trama |
|---|---|---|
| Widgets | qualquer widget | os componentes embutidos mais os que o seu app registra, com os nomes e parâmetros do Flutter |
| Estado | `StatefulWidget`, `setState`, uma biblioteca de estado | `state('nome', inicial)`, escrito por ações ou ligado a um campo com `bind:` |
| Lógica | qualquer código Dart | expressões (`count + 1`, `items.where(...)`, `when(c, a, b)`) mais funções e ações do app |
| Eventos | callbacks | uma `Action`: `count.set(...)`, `Do.get(...)`, `Do.push(...)`, encadeadas com `then` e `onError` |
| HTTP | qualquer cliente | `Do.get(api, '/path')` em um serviço que o app registra; a tela nunca vê um host nem um token |
| Release | build, revisão, atualização | `trama export`, envio dos arquivos |

O que as expressões não fazem (formatar dinheiro, ler um sensor, desenhar
um gráfico) fica no Flutter, e as telas chegam até lá pelo nome.

## Quando usar {#when-to-use-it}

Use o trama nas partes do app que mudam com frequência: onboarding,
seções da home, campanhas, formulários, páginas de conta, etapas do
checkout, fluxos de ajuda.

Você não migra o app inteiro. A maioria dos apps mistura os dois: telas
do trama abrem páginas Flutter, páginas Flutter abrem telas do trama, e
qualquer uma pode ter partes da outra dentro.

Não use para jogos, animações customizadas pesadas ou lógica que precisa
da linguagem Dart inteira. As expressões são uma linguagem pequena; o que
for maior que isso pertence a um componente ou a uma ação do app.

## Como ler esta documentação {#the-path}

O menu lateral é uma trilha. Cada seção só precisa das anteriores:

| Seção | Você aprende | Comece em |
|---|---|---|
| **1. Comece aqui** | o que é o trama, um projeto rodando na sua máquina e o que cada parte dele faz | [Primeiros passos](./getting-started.md) |
| **2. Escreva telas** | a DSL: estado, ações, navegação, requisições, formulários, seus próprios componentes | [Telas e módulos](./reference/screens-and-modules.md) |
| **3. Coloque no seu app** | adicionar o trama a um app que já existe e abrir telas pelas suas rotas | [Adicione o trama a um app existente](./integrate.md) |
| **4. Entregue as telas** | publicar telas em uma CDN ou servidor, com cache e pensando nas versões antigas do app | [De onde vêm as telas](./delivery/where-screens-come-from.md) |
| **5. Cresça com times** | dividir telas e app entre times e repositórios | [Arquitetura](./architecture.md) |

Depois disso, as **Receitas** são guias curtos, e **Ferramentas** e
**Referência** servem para consulta.

Com pressa? Leia [Primeiros passos](./getting-started.md) e
[Como funciona](./concepts.md); com essas duas você acompanha qualquer
outra página.

## Exemplos {#examples}

O repositório tem três projetos de exemplo:

| Exemplo | Mostra |
|---|---|
| [`examples/trama_only`](https://github.com/arvidev/trama/tree/main/examples/trama_only) | um app em que todas as telas são escritas com trama |
| [`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways) | um contador compartilhado em quatro telas idênticas: só Flutter, só trama, Flutter com trama dentro e trama com Flutter dentro |
| [`examples/micro_sdui`](https://github.com/arvidev/trama/tree/main/examples/micro_sdui) | um app cujas telas são escritas por dois times e publicadas juntas |

## Próximo passo {#next}

[Primeiros passos](./getting-started.md): crie um projeto e veja uma tela
mudar com o app rodando.
