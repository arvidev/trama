---
title: DevTools
description: A aba trama do Flutter DevTools, painel a painel, breakpoints de todo tipo, pausa do app inteiro, redação, o inspector dentro do app e o que os builds release guardam.
---

# DevTools

O `trama_flutter` traz uma aba **trama** ao Flutter DevTools. Ela responde
às perguntas que uma tela server-driven levanta: quanto a tela demorou para
abrir e onde, de onde veio o documento e por que essa versão, o que rodou e
com que resultado, como está o estado agora e por que um nó reconstruiu.
Ela também pausa as ações de uma tela num breakpoint, passo a passo.

O mesmo canal serve ao [VS Code](./vscode.md) (breakpoints nas
linhas da DSL da tela) e ao [servidor MCP](./ai-agents.md#debugging-the-running-app)
(agentes de IA lendo e pausando o app rodando). Esta página é a aba e o
inspector dentro do app.

## Como ligar {#turning-it-on}

Não há nada a acrescentar. O suporte mora no `trama_flutter` e liga sozinho
com o primeiro `TramaFlutter` ou `TramaController`:

- **Builds debug:** ligado.
- **Builds profile:** ligado, para medir um build de verdade. Desligue com
  `--dart-define=TRAMA_DEVTOOLS=false`.
- **Builds release:** não existe. Toda entrada fica atrás de uma constante
  de compilação, então o compilador remove o agente, suas strings e
  closures; um job de CI compila o app de exemplo em release e falha se
  `ext.trama`, `TramaDevToolsAgent` ou `trama:log` estiverem no binário.

Rode o app (`flutter run`), abra o DevTools (o link que o `flutter run`
mostra, ou o botão do DevTools do seu editor) e escolha a aba **trama**. Na
primeira vez, o DevTools pergunta se pode ativar a extensão do
`trama_flutter`; aceite uma vez por projeto.

Até a aba conectar, o app só grava o que é barato: os carregamentos, as
sessões e as ações registradas. Seguir cada passo, conferir os documentos e
contar rebuilds começam quando uma aba (ou o
[inspector](#the-in-app-inspector)) conecta, então um build profile mede o
app, não a ferramenta.

## Os painéis {#the-panels}

### Sessões {#sessions}

Toda tela trama aberta, agrupada pela rota Flutter que a mostra:

- **page** (um `TramaPage`), **fragment** (um `TramaScreen` dentro de uma
  página Flutter) ou **defer** (a parte de outra tela, com a mãe);
- o **grupo de estado compartilhado** a que pertence (um
  `TramaSharedScope`) e as outras sessões do grupo;
- o tempo para abrir a sessão e para desenhar o primeiro quadro;
- os **problemas** do documento contra os contratos deste app: a aba
  confere cada tela ao abrir, só em debug e profile (release nunca confere).

Escolha uma sessão nos outros painéis para ver só ela.

### Carregamento {#load}

Uma linha por carregamento de tela, do mais novo ao mais velho, como:

```text
market/cart  312 ms  manifest memory (40 s) · file remote 304 · sha ok · candidate files/cart.3c1d.json (files/cart.9f0e.json needs component market.deliveryEta v2)
  manifest 0.0 ms · fetch 188 ms · sha 2 ms · parse 41 ms · validate 9 ms · session 3 ms · first draw 69 ms
```

- **Etapas:** ler o manifesto, buscar o arquivo, conferir o SHA-256, fazer o
  parse, conferir os contratos, abrir a sessão e desenhar o primeiro quadro.
  Os mesmos `stages` chegam a todo observer em `ScreenLoaded`, também em
  release, se você quiser no seu próprio monitoramento.
- **Origens:** do manifesto (`memory` com a idade, `remote`, `cache`,
  `bundled`) e do arquivo (`remote`, `cache`, `bundled`), com `304` quando
  a CDN respondeu *not modified*, e o ETag.
- **Candidato:** a versão da tela que este app abriu e, para cada mais
  nova, o que falta a este app para abri-la. É a resposta a "por que meu
  celular mostra a tela antiga".
- **Tentativas:** as origens que falharam antes da que respondeu, em ordem,
  com o erro (um `HashMismatch` apaga o arquivo do cache).

### Ações {#actions}

Uma linha por gatilho (um toque, o `init`, o app rodando uma ação), da mais
nova à mais velha, com a duração e se algo falhou. Ela abre na árvore de
passos:

```text
12:01:03.120  tap  #checkout  (root.on.tap)  1204 ms  error
  set {path: paying, value: true}  0.0 ms  ok
  market.pay {amount: 120}  1180 ms  error {type: action, message: declined}
    market.api POST /pay  1170 ms  402
    onError set {path: error, value: declined}  0.0 ms  ok
  finally set {path: paying, value: false}  0.0 ms  ok
```

- Cada passo mostra nome, location, argumentos (avaliados), duração e
  resultado ou erro. `run`, `if`, `onError` e `finally` ficam aninhados
  sob o passo que os roda.
- Requisições a serviços e navegações ficam sob o passo que as fez.
- Filtros: por nome de ação, por erro, por sessão, só serviços.
- O app guarda as últimas 2.000 entradas, para a aba aberta depois ver o
  que já aconteceu. É um registro, não viagem no tempo: nada volta.

### Estado {#state}

O `state`, o `env` e os `params` de uma sessão em árvore, e o log das
mudanças: quando, caminho, valor antigo e novo e **quem** escreveu (um
passo, com a location, um `bind` de campo, o app por um controller, um
feed, uma restauração ou a aba).

Um **duplo clique** num valor do estado o edita (JSON). A escrita passa
pelos `StateMiddleware`s do app, como qualquer outra (um veto não muda
nada), e entra no log como escrita pela aba.

### Árvore {#tree}

Os nós da tela como o documento os tem, ao lado de:

- `if` com se o nó aparece agora, e `for` com quantos itens;
- os **rebuilds** de cada nó desde que a aba conectou (ou desde *Reset
  rebuilds*) e o caminho de estado que causou o último (`parent` quando o
  widget de cima o reconstruiu): `#total  14 rebuilds  last: cart.items`;
- os **erros** reportados para o nó, em vermelho;
- para um `hostSlot`, o tipo do widget Flutter que a página dá a ele
  (`host: DeliveryPassTile`), ou `fallback`.

Escolher um nó mostra o JSON dele e, para cada lugar onde aparece (cada
item de um `for`), o valor de cada prop agora.

### Breakpoints {#breakpoints-panel}

Veja [Breakpoints](#breakpoints) abaixo.

### Ver na DSL {#see-it-in-the-dsl}

Quando a tela foi exportada com o mapa de origem (o padrão do `trama
export`; `--no-source-map` desliga), a aba mostra onde cada passo e nó foi
escrito: `lib/cart/cart_screen.dart:88` ao lado dos passos em Ações, do
passo pausado e da pilha dele, dos breakpoints e dos nós na Árvore (o
inspector dentro do app também mostra ao lado dos passos). Com uma IDE conectada ao
DevTools (o VS Code com a extensão Dart), um botão **Open in editor** leva
àquela linha; a aba acha o pacote de telas nas pastas do seu workspace. O
mapa é lido pelas mesmas fontes das telas, só enquanto uma ferramenta está
conectada; um build release nunca o lê. Sem mapa nada a mais aparece.

## Breakpoints {#breakpoints}

Por padrão um breakpoint pausa **só o trama**: o passo espera, enquanto a
UI rola, anima e recebe toques, timers e requisições seguem e a aba segue
respondendo. Enquanto uma sequência está pausada, toda outra sequência
trama do app espera antes do próximo passo, para nada mudar debaixo de
você; escritas de fora de passos (um `bind`, o app) seguem acontecendo e
entram no log.

| Tipo | Para |
|---|---|
| Passo | antes de um passo, pela location (`root.children[3].on.tap[1]`) ou, com mapa de origem, por `file:line` da DSL da tela (`lib/cart/cart_screen.dart:88`; uma linha vazia pega a próxima linha abaixo com passos) |
| Ação | antes de qualquer passo de um nome de ação (`market.pay`), em qualquer tela ou numa |
| Nó | antes do primeiro passo de qualquer handler de um nó, pelo `id` |
| Expressão | antes de qualquer passo em que uma expressão, no escopo daquele passo, fica verdadeira (ou, como opção, enquanto for): `cart.total > 100` |
| Mudança de estado | depois do passo que escreveu um caminho ou algo abaixo dele (`cart.items`); uma escrita de fora de passos para antes do próximo passo de qualquer sequência |
| Falha | quando um passo falha, antes do `onError`, com `error` no escopo; como opção, só passos sem `onError` próprio |

Todo breakpoint aceita também:

- uma **tela**, para valer só nela;
- uma **condição**, uma expressão no escopo do passo
  (`args.amount > 500`, com `args` os argumentos do passo): só para quando
  verdadeira;
- uma **contagem de acertos**: `3` (o terceiro), `%3` (a cada três), `>=3`;
- uma **mensagem de log**, que o torna um **logpoint**: o texto, com
  partes `${expression}`, vai para o log de Ações e nada para;
- **app inteiro**: parar o app inteiro no depurador Dart (abaixo).

Uma expressão ou condição que falha desliga o breakpoint, e o painel diz
por quê.

Na pausa, o painel mostra o passo, os argumentos, os locais (`event`,
`item`, o `as` dos passos anteriores), a pilha de `run` e o resultado do
passo anterior. Então:

- **Continue**;
- **Next**: o próximo passo da mesma lista ou de uma mais rasa;
- **Step into**: o próximo passo, mesmo dentro de `run`, `if`, `onError`
  ou `finally`;
- **Step out**: o próximo passo de uma lista mais rasa;
- **Evaluate**: qualquer expressão no escopo do passo.

Uma pausa acaba sozinha quando a sequência é cancelada (política
`restart`, um `dispose`), quando a tela fecha e no hot reload. O tempo
pausado não conta na duração do passo nem no `timeout` da ação. Um toque
durante a pausa segue a política do handler: `drop` ignora (a sequência
pausada ainda está rodando), `queue` espera, `restart` cancela a pausada.

Uma pausa pedida pelo [servidor MCP](./ai-agents.md#debugging-the-running-app)
aparece com a marca "paused by mcp".

### Pausar o app inteiro {#pausing-the-whole-app}

Com **app inteiro**, o breakpoint para o app no depurador Dart: a UI
congela e o seu editor mostra a pilha Dart. Use para ver código Dart: o
handler de uma ação do seu app, ou o código Flutter que escreveu o estado
compartilhado. Um breakpoint de **mudança de estado** com app inteiro para
dentro da própria escrita, então a pilha mostra exatamente quem escreveu,
um passo, um `bind` ou um widget seu.

O app para numa função chamada `_tramaBreak`, cujos locais são o passo, os
argumentos, os locais e a pausa inteira, já redigidos. Com o app congelado
a aba não responde; retome pelo seu editor (a
[extensão do VS Code](./vscode.md) faz Next e Step into de lá
também).

## Redação {#redaction}

A aba nunca recebe dados pessoais nem segredos: o app redige o que envia,
com as mesmas regras dos observers
([Dados pessoais fora das observações](../reference/flutter-app.md#redaction)):

- as chaves escolhidas por `TramaRegistry.redactKeys` (`password`, `token`,
  `cvv` e afins por padrão), em qualquer profundidade;
- o que o documento marca como sensível (`state(..., sensitive: true)` na
  DSL), somado às regras do app;
- valores JWT e `Bearer` em qualquer texto;
- argumentos, resultado e erro de ações `sensitive` e corpos de serviços
  `sensitive`;
- uma expressão que você avalia (ou uma prop na Árvore, ou um logpoint) e
  que nomeia uma chave de estado sensível responde `[REDACTED]`.

Textos longos (mais de 4 KB), listas e mapas (mais de 100 itens) e
aninhamento fundo são cortados com uma nota do que ficou de fora. Escrever
num caminho redigido pela aba é permitido; a leitura continua
`[REDACTED]`.

O canal é o VM service de um build debug ou profile: local, com um código
de autenticação na URI. Um build profile entregue à QA expõe o estado a
quem tem essa URI; a redação é o que o protege.

## O inspector dentro do app {#the-in-app-inspector}

O `TramaInspectorOverlay` é a versão simples da aba, dentro do app, para um
aparelho sem computador por perto. Ele mostra três abas: **Load** (tempo,
origens, `304`, candidato e etapas do último carregamento da tela),
**Actions** (passos, requisições, navegações, mudanças de estado e erros,
do mais novo ao mais velho) e **State**. Sem breakpoints, sem edição.

```dart
TramaInspectorOverlay(
  controller: controller, // from TramaScreen(onController:) or trama.controller
  child: TramaView(controller: controller),
)
```

Ele mostra a tela do `controller:` (sem ele, a do `TramaControllerScope`
mais próximo acima), lê os mesmos registros da aba, já redigidos, e não
precisa de aba conectada. O padrão é `enabled: kDebugMode`; em profile
passe `enabled: true`. Em release ele devolve o filho sem widgets extras, e
o código dele não é compilado.

Se você registrava o `TramaInspectorObserver`, tire-o do registry e do
overlay: ele está obsoleto e sai na 1.0.

## Garantias de release {#release-guarantees}

| | Debug | Profile | Release |
|---|---|---|---|
| A aba trama, `ext.trama.*` | sim | sim (exceto com `TRAMA_DEVTOOLS=false`) | não compilado |
| Breakpoints, pausa do app inteiro | sim | sim | não compilado |
| Conferir documentos ao carregar | depois que uma aba conecta | depois que uma aba conecta | nunca |
| Inspector dentro do app | `enabled` | `enabled: true` | devolve o filho |
| `stages` em `ScreenLoaded` | sim | sim | sim (para os seus observers) |

Em release o núcleo do trama guarda um teste de `null` por passo, onde um
depurador poderia estar.

## Por baixo {#under-the-hood}

A aba fala com o app por service extensions (`ext.trama.hello`,
`ext.trama.actions`, `ext.trama.setBreakpoints` e outras) e eventos
(`trama:log`, `trama:paused`). O protocolo está documentado para quem faz
ferramentas em
[`doc/devtools_protocol.md`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/doc/devtools_protocol.md).
Para seguir um caso real do primeiro sintoma até a causa, veja
[Depurar uma tela](../guides/debug-a-screen.md).
