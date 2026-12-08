---
title: O que é o trama
description: O que é o trama, o problema que ele resolve e como as peças se encaixam, do pacote de telas até o app que as renderiza.
---

# O que é o trama

O trama é um SDK de Server-Driven UI para Flutter. Você escreve uma tela
em Dart, com os nomes dos widgets do Flutter. O `trama export` a
transforma em um arquivo JSON. Seu app baixa esse arquivo e o desenha com
os próprios widgets.

Para mudar a tela, você exporta de novo e envia o arquivo. O app pega a
nova versão no próximo carregamento, sem release nas lojas.

## O problema {#the-problem}

Em um app Flutter, cada tela é compilada dentro do binário. Para mudar um
texto, reordenar uma seção ou testar uma nova etapa do checkout, você
gera uma nova versão, espera a revisão da loja e espera as pessoas
atualizarem. Alguns usuários ficam em versões antigas por meses.

O trama tira parte da interface do binário. O app leva o que sabe
desenhar (seus componentes) e fazer (suas ações). As telas viajam como
dados e usam só esse vocabulário. O app continua sendo um app Flutter
normal: mantém sua navegação, seu cliente HTTP, seus tokens e seu design
system.

## O fluxo {#the-flow}

```text
 screens package (Dart)       trama export            files                      Flutter app
┌───────────────────────┐   ┌───────────────┐   ┌─────────────────────────┐   ┌───────────────────────┐
│ class HomeScreen      │   │ runs build()  │   │ shop/manifest.json      │   │ reads the manifest    │
│   extends Screen      │──►│ on the Dart VM│──►│ shop/files/             │──►│ picks a version it    │
│ class ShopModule      │   │ checks every  │   │   home.3f9a1c.json      │   │ can open              │
│   extends TramaModule │   │ screen        │   │   cart.b2e04d.json      │   │ draws it with its own │
└───────────────────────┘   └───────────────┘   └─────────────────────────┘   │ widgets               │
                                                  (assets, CDN or server)     └───────────────────────┘
```

1. **O pacote de telas** guarda classes Dart. Cada tela estende `Screen`
   e devolve seus widgets em `build()`. Um `TramaModule` lista as telas de
   um namespace.
2. **O `trama export`** executa cada `build()` na Dart VM, valida cada
   tela contra o que o app suporta e escreve o JSON.
3. **Os arquivos** são um `manifest.json` por namespace mais um arquivo
   por tela, nomeado pelo seu hash. Eles ficam nos assets do app, em uma
   CDN ou atrás do seu próprio servidor.
4. **O app** lê o manifest, escolhe a versão mais nova da tela que
   consegue abrir e a desenha. Quando o estado muda, só os nós que o leem
   são reconstruídos.

Aqui está uma tela inteira e o que a exportação escreve para ela:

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

final class DemoModule extends TramaModule {
  @override
  String get namespace => 'demo';

  @override
  List<Screen> get screens => [CounterScreen()];
}
```

```json
{"sdui": 1, "id": "demo/counter", "state": {"count": 0},
 "root": {"type": "column", "children": [
   {"type": "text", "data": {"$": "'${count} taps'"}},
   {"type": "filledButton",
    "on": {"pressed": [{"do": "set", "path": "count", "value": {"$": "count + 1"}}]},
    "children": [{"type": "text", "data": "+"}]}]}}
```

O código Dart nunca roda no celular. O celular recebe o JSON: nós, o
estado, expressões como `count + 1` e os passos de cada evento.

## Como as peças se encaixam {#how-the-pieces-fit}

Um projeto que usa o trama tem três partes. Elas podem ser três pacotes
ou pastas de um único app Flutter.

| Parte | Linguagem | O que guarda | Quem usa |
|---|---|---|---|
| **Contratos** | Dart puro | uma classe por componente ou ação que seu app adiciona (`Rating`, `ShowToast`), os serviços e as funções, e um `TramaCatalog` que os lista | as telas e o app |
| **Telas** | Dart puro | as classes `Screen` e seu `TramaModule` | `trama export` |
| **App** | Flutter | um builder por componente, um handler por ação, os serviços e o lugar onde as telas são exibidas | seus usuários |

Os contratos são o elo. Uma tela escreve `Rating(stars: stars)`. A
exportação confere que `Rating` está no catálogo. O app registra
`registry.node(Rating.fromJson, const RatingBuilder())`, então um nó do
tipo `shop.rating` vira o widget que `RatingBuilder` devolve. A página
[Contratos](./reference/contracts.md) mostra o caminho inteiro.

Os seis pacotes do trama se dividem da mesma forma:

| Pacote | Lado |
|---|---|
| `trama_core` | núcleo em Dart puro: protocolo, expressões, validação, carregamento, a sessão que executa uma tela |
| `trama` | a DSL (`Text`, `Column`, `FilledButton`...) e a exportação |
| `trama_flutter` | o renderer do app |
| `trama_components` | os builders Flutter dos componentes embutidos |
| `trama_cli` | o comando `trama` |
| `trama_lint` | regras de lint para o analyzer |

[Pacotes](./packages.md) diz o que cada um faz e quando você depende
dele.

## O que muda em relação ao Flutter puro {#what-changes-from-plain-flutter}

Uma tela do trama se lê como um método `build`. As diferenças vêm de um
fato: a tela roda no dispositivo como dado, não como Dart compilado.

| | Flutter | trama |
|---|---|---|
| Widgets | qualquer widget | os componentes embutidos mais os que seu app registra, com os nomes e parâmetros do Flutter |
| Estado | `StatefulWidget`, `setState`, uma biblioteca de estado | `state('name', initial)`, escrito por ações ou ligado a um campo com `bind:` |
| Lógica | qualquer código Dart | expressões (`count + 1`, `items.where(...)`, `when(c, a, b)`) mais funções e ações do app |
| Eventos | callbacks | uma `Action`: `count.set(...)`, `Do.get(...)`, `Do.push(...)`, encadeadas com `then` e `onError` |
| HTTP | qualquer cliente | `Do.get(api, '/path')` em um serviço que o app registra; a tela nunca vê um host nem um token |
| Release | build, revisão, atualização | `trama export`, enviar os arquivos |

O que as expressões não conseguem fazer (formatar dinheiro, ler um
sensor, desenhar um gráfico) fica no Flutter e chega às telas por um
contrato.

## Quando usar {#when-to-use-it}

Use o trama nas partes de um app que mudam com frequência: onboarding,
seções da home, campanhas, formulários, páginas de conta, etapas do
checkout, fluxos de ajuda. A maioria dos apps mistura os dois: telas do
trama abrem páginas Flutter, páginas Flutter abrem telas do trama, e
cada lado pode conter partes do outro. Veja
[Integrando a um app existente](./integrate.md).

Não use para jogos, animações personalizadas pesadas ou lógica que exija
a linguagem Dart inteira. As expressões são uma linguagem pequena; o que
for maior que isso pertence a um componente ou a uma ação do app.

## Exemplos {#examples}

O repositório tem três projetos de exemplo:

| Exemplo | Mostra |
|---|---|
| [`examples/trama_only`](https://github.com/arvidev/trama/tree/main/examples/trama_only) | um app cujas telas são todas escritas com o trama |
| [`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways) | um contador compartilhado em quatro telas idênticas: só Flutter, só trama, Flutter com trama dentro e trama com Flutter dentro |
| [`examples/micro_apps`](https://github.com/arvidev/trama/tree/main/examples/micro_apps) | um app base que hospeda micro-apps, cada um com seus próprios módulos |

## Para onde ir depois {#where-to-go-next}

| Quero | Leia |
|---|---|
| rodar um projeto em cinco minutos | [Primeiros passos](./getting-started.md) |
| saber de qual pacote depender | [Pacotes](./packages.md) |
| entender como uma tela chega a um widget real | [Contratos](./reference/contracts.md) |
| adicionar o trama a um app que já tenho | [Integrando a um app existente](./integrate.md) |
| aprender a DSL | [Telas e módulos](./reference/screens-and-modules.md) |
| seguir uma receita curta | [Adicionar uma tela](./guides/add-a-screen.md) |
