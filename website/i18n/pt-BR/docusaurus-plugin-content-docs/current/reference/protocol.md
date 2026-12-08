---
title: O protocolo
description: O documento JSON de uma tela, seus nós, raízes de dados e passos de ação.
---

# O protocolo

Uma tela é um documento JSON, versão `"sdui": 1`. A DSL escreve esse
documento, mas conhecer o formato ajuda a ler exportações, escrever
ferramentas e depurar. O [JSON Schema](../tools/cli.md#trama-export) dos
documentos do seu catálogo vem de `trama export --schema`.

## Documento {#document}

Uma tela é um objeto JSON:

| Chave | Significado |
|---|---|
| `sdui` | versão do protocolo (`1`); obrigatória |
| `id` | id da tela, `namespace/path` (`shop/order_details`) |
| `params` | parâmetros declarados, `{"orderId": {"type": "string", "required": true}}`; `"sensitive": true` esconde o valor dos observers |
| `state` | o estado inicial, `{"count": 0}`; suas chaves são as raízes graváveis |
| `functions` | funções do documento, `{"total": "(a, b) => a * b"}` |
| `actions` | listas de ações nomeadas, executadas com `{"do": "run", "name": ...}` |
| `templates` | nós reutilizáveis, instanciados com `{"use": ..., "with": {...}}` |
| `on` | handlers do documento: `init`, `dispose`, `popRequest` e eventos do app |
| `canPop` | guarda de saída: `true`, `false` ou `{"$": ...}` |
| `shared` | chaves de `state` que a tela aceita de fora, `["cart"]`: aberta com um `TramaSharedState`, ela lê e grava essas chaves lá, junto com as outras telas que o compartilham |
| `sensitive` | chaves de `state` que guardam dado pessoal ou segredo, `["password"]`: observers e o inspector veem `[REDACTED]` em toda escrita dentro delas; uma chave que `state` não declara é o erro `sensitive-unknown` |
| `root` | o nó raiz; obrigatório |

`TramaDocument.parse(json)` (uma `String` ou um mapa já decodificado)
compila cada expressão uma vez e lança `TramaFormatException` com o caminho
JSON do problema. Uma chave desconhecida no nível de cima é um erro: o SDK
lê só o protocolo atual. Chaves que começam com `$` são reservadas: são
ignoradas e reportadas como avisos `reserved-key`.

## Nós, props, `id` e `Key` {#nodes-props-id-and-key}

```json
{"type": "filledButton", "id": "pay", "variant": "tonal", "enabled": {"$": "total > 0"},
 "on": {"pressed": [{"do": "app.pay"}]},
 "children": [{"type": "text", "data": "Pay"}]}
```

- `type` nomeia um componente do catálogo (`text`, `column`, `shop.orderLine`),
  com o nome da classe do Flutter em lower camel case (`filledButton`).
- `variant` nomeia o construtor nomeado do Flutter (`FilledButton.tonal` é
  `"variant": "tonal"`); as props são conferidas contra esse construtor.
- Toda outra chave que não é estrutural é uma **prop**. Uma prop é uma
  constante JSON ou uma expressão `{"$": "..."}`, em qualquer profundidade
  de uma lista ou mapa. Uma string simples é sempre constante; a
  interpolação vive dentro de `{"$": ...}`: `{"$": "'Hello, ${name}'"}`.
- `id` é a identidade estável do nó (testes, diffs, estado do widget). Sem
  ele, o id é derivado da posição (`@root/2/0`). Os ids precisam ser únicos
  e não podem começar com `@`.
- `on` mapeia nomes de evento para handlers.
- `children` é a lista de nós filhos; o spec do componente diz quantos ele
  aceita (`ChildPolicy.none`, `one`, `many`).
- `bind` é um caminho de estado que o componente lê e grava (`textField`,
  `checkbox`, `switch`).
- Props e eventos mantêm os nomes dos parâmetros do Flutter: `onPressed` é
  o evento `pressed`, `mainAxisAlignment` mantém o nome.

Na DSL, um widget vira um nó e `key: const Key('pay')` vira `"id": "pay"`.

## `if`, `for`, slots, templates, `fallback` e `defer` {#if-for-slots-templates-fallback-and-defer}

```json
{"type": "text", "if": "items.length == 0", "data": "Your cart is empty"}

{"type": "shop.orderLine",
 "for": {"each": "order.items", "as": "item", "index": "i", "key": "item.sku"},
 "title": {"$": "item.name"}}

{"type": "image", "variant": "network", "src": "https://...",
 "slots": {"error": {"type": "text", "data": {"$": "'Failed: ${error}'"}}}}

{"type": "appBar", "slots": {"actions": [{"type": "iconButton"}, {"type": "iconButton"}]}}

{"templates": {"badge": {"type": "text", "data": {"$": "label"}, "style": {"color": {"$": "color"}}}},
 "root": {"type": "row", "children": [{"use": "badge", "with": {"label": "New", "color": "#2E7D32"}}]}}

{"type": "shop.rating", "value": 4, "fallback": {"type": "text", "data": "4 / 5"}}

{"type": "defer", "source": "promo/banner", "params": {"slot": "home"},
 "slots": {"placeholder": {"type": "circularProgressIndicator"}}}
```

- **`if`** (uma string de expressão) mostra o nó enquanto ela for verdadeira.
  Na DSL: `Visibility(visible: cond, child: A())`; com um `replacement`, a DSL
  escreve o componente `visibility` no lugar.
- **`for`** repete o nó para cada item de `each`. `as` (padrão `item`) e
  `index` (padrão `index`) são locais; `key` dá a cada item uma identidade
  estável, então as linhas mantêm o estado quando a lista muda. `"for":
  "items"` é a forma curta. A raiz não pode ter `for`. O item é um **alias**
  do seu caminho, então `bind: "item.done"` grava `order.items[3].done`. Na
  DSL: `ForEach(list, (item) => W(item), key: (item) => item['id'])` ou
  `ForEach.indexed`.
- **slots** são filhos nomeados (`placeholder`, `error`, `leading`)
  declarados pelo spec do componente: um único nó, ou uma lista de nós para
  um slot de lista (`actions`, de um parâmetro `List<Widget>`), cada item
  com seu próprio `for` e `if`. Um slot que representa um builder do Flutter
  (o `errorBuilder` de `Image`) enxerga os parâmetros do builder como locais
  (`error`), e `{"type": "builderChild"}` mostra o `child` que o builder
  recebeu.
- **props com locais** representam uma função do Flutter que responde na
  hora (um predicado): a expressão da prop lê os parâmetros de cada chamada
  pelo nome, como o spec os declara em `locals`
  (`"selectableDayPredicate": {"$": "day != '2026-12-25'"}`).
- **métodos** de um nó são chamados com um passo que nomeia seu `id` em
  `target`: `{"do": "animateTo", "target": "orderList", "offset": 0,
  "duration": 300, "curve": "easeOut"}`.
- **templates** são nós definidos uma vez. Um nó `use` instancia um com
  valores de `with`, visíveis dentro do template como locais (os caminhos
  continuam sendo aliases). A DSL não precisa deles: um `StatelessWidget` é
  expandido na exportação.
- **`fallback`** aparece quando o app não conhece o `type`. O componente,
  então, não é exigido pelo manifesto, e `unknown-component` vira um aviso.
  Na DSL: `Fallback(child: ShopRating(value: 4), fallback: const Text('4 / 5'))`.
- **`defer`** carrega outra tela (de qualquer namespace) mais tarde, com
  `params`. A sessão filha compartilha funções, ações e extensões, segue o
  `env` do pai e é descartada junto com ele. Na DSL:
  `Defer(source: 'promo/banner', params: {...}, placeholder: ...)`.
- **`hostSlot`** é um lugar que o app que mostra a tela preenche com um
  widget próprio, pelo `name`: `{"type": "hostSlot", "name": "promo",
  "children": [...]}`. O filho aparece quando o app não entrega nada para o
  nome, então a tela funciona sozinha. Na DSL: `HostSlot(name: 'promo',
  child: ...)`.

## As três raízes de dados: `state`, `env` e `params` {#the-three-data-roots-state-env-and-params}

| Raiz | Escrita por | Lida como | Notas |
|---|---|---|---|
| `state` | a tela (`set`, `bind`, `call.state.write`), o app (`session.write`) | `count`, `state.count`, `cart.items[0]` | declarada em `state`; a única raiz gravável; passa pelos `StateMiddleware`s |
| `env` | só o app (`TramaSession(env:)`, `session.setEnv`) | `env.user.name` | ambiente compartilhado: usuário, locale, tema, feature flags; somente leitura para a tela; os filhos de `defer` o seguem |
| `params` | quem abre a tela (params do `push`, `TramaScreen(params:)`, `TramaSession(params:)`) | `params.orderId` | declarados e tipados em `params`; conferidos na abertura; somente leitura |

Um identificador solto é uma chave de estado: `count` é `state.count`. Os
locais têm prioridade sobre ele: o item do `for`, os resultados de `as`, os
argumentos de uma ação nomeada ou de uma lambda, `event` e `error`. Gravar
em `env` ou `params` é o erro de validação `read-only`; ler um nome não
declarado é `unknown-identifier`, e gravar em um (`set`, `bind`) é o aviso
`undeclared-state`: declare toda chave de estado com seu valor inicial.

Os valores constantes de um documento decodificado (o `state` inicial, props
e argumentos constantes) são congelados: seus mapas e listas não podem ser
alterados, então o `TramaDocument` que um repositório guarda em cache e
muitas sessões compartilham nunca muda. `session.read('form')` pode devolver
um deles; copie antes de alterar em Dart, ou grave com `session.write`.

Na DSL: `state('count', 0)` declara e lê um estado (um campo `late final`
da classe da tela), `env['user']` lê o ambiente e `param<String>('id')`
declara um parâmetro, listado no getter `params` da tela. Os outros
getters da classe da tela preenchem o resto do documento: `extraState`
acrescenta estados a `state` (mesmo quando nenhum nó os lê), `shared` e
`canPop` escrevem as chaves de mesmo nome, `on` escreve `on`, e `onInit` e
`onPopRequest` escrevem `on.init` e `on.popRequest`.

### Estado compartilhado {#shared-state}

Uma chave listada em `shared` continua declarada em `state`, com seu valor
inicial, e é lida do mesmo jeito (`cart.total`): não existe raiz nova.
Quando a sessão abre com um `TramaSharedState` (`TramaSession(shared:)`, ou
um `TramaSharedScope` no Flutter), a chave vive lá: uma gravação em uma tela
notifica os caminhos que se sobrepõem a ela em todas as telas ligadas à mesma
chave. Uma chave que o estado compartilhado ainda não tem recebe o valor
inicial da primeira tela que abre com ela. Sem estado compartilhado, a chave
é local. Os `StateMiddleware`s e os observers de uma tela veem as gravações
feitas por essa tela; o app grava com `TramaSharedState.write`, que vai
direto ao estado. Uma chave em `shared` que `state` não declara é o erro
`shared-unknown`.

```dart
final checkout = TramaSharedState({'cart': {'total': 0}});
final summary = TramaSession(document: summaryDocument, shared: checkout);
final items = TramaSession(document: itemsDocument, shared: checkout);
items.write('cart.total', 12);
summary.read('cart.total'); // 12
```

## Passos de ação {#action-steps}

Um handler de evento é uma lista de passos, ou `{"do": [...], "policy": ...,
"debounce": ...}`. Cada passo é um objeto com `do`. Os handlers ficam em
`on` de um nó (`tap`, `change`…), em `on` do documento (`init`, `dispose`,
`popRequest`, eventos do app) e em `actions` (ações nomeadas).

### Todas as ações num relance {#every-action-at-a-glance}

| `do` | JSON | DSL ([`Do`](./actions.md)) | DSL (forma clássica) |
|---|---|---|---|
| `set` | `{"do": "set", "path": "count", "value": {"$": "count + 1"}}` | `Do.set(count, count + const .literal(1))` | `count.set(count + const .literal(1))` |
| `if` | `{"do": "if", "when": "count > 9", "then": [...], "else": [...]}` | `Do.when(count > const .literal(9), then: a, orElse: b)` | `If(count > const .literal(9), then: a, orElse: b)` |
| `run` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` | `Do.run(load, {'id': .literal(1)}, r)` | `load({'id': .literal(1)}, result: r)` |
| `return` | `{"do": "return", "value": {"$": "r.body"}}` | `Do.returns(r.body)` | `Return(r['body'])` |
| `emit` | `{"do": "emit", "name": "paid", "data": {"$": "total"}}` | `Do.emit('paid', total)` | `Emit('paid', total)` |
| `parallel` | `{"do": "parallel", "branches": [[...], [...]]}` | `Do.parallel([a, b])` | |
| `unawaited` | `{"do": "unawaited", "steps": [...]}` | `Do.unawaited(a)` | |
| `fetch` | `{"do": "fetch", "service": "shop.orders", "method": "POST", "path": "/orders", "body": {...}, "as": "r"}` | `Do.post(ordersApi, '/orders', body: .literal({...}), into: r)` | `fetch(ordersApi, method: .post, path: '/orders', body: .literal({...}), result: r)` |
| `push` (tela) | `{"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "r"}` | `Do.push(ProductScreen(), params: {'id': .literal(7)}, into: r)` | |
| `push` (rota) | `{"do": "push", "route": "/profile", "arguments": {"tab": 2}}` | `Do.pushNamed('/profile', arguments: .literal({'tab': 2}))` | |
| `pushReplacement` | `{"do": "pushReplacement", "screen": "shop/done", "result": true}` | `Do.pushReplacement(DoneScreen(), result: const .literal(true))` | |
| `pushAndRemoveUntil` | `{"do": "pushAndRemoveUntil", "route": "/home", "until": "first"}` | `Do.pushNamedAndRemoveUntil('/home', const .first())` | |
| `popAndPush` | `{"do": "popAndPush", "route": "/receipt", "result": true}` | `Do.popAndPushNamed('/receipt', result: const .literal(true))` | |
| `pop` | `{"do": "pop", "result": {"ok": true}}` | `Do.pop(.literal({'ok': true}))` | |
| `maybePop` | `{"do": "maybePop", "as": "r"}` | `Do.maybePop().into(r)` | |
| `popUntil` | `{"do": "popUntil", "until": "shop/home"}` | `Do.popUntil(.named(HomeScreen().id))` | |
| `canPop` | `{"do": "canPop", "as": "r"}` | `Do.canPop(r)` | |
| `showGeneralDialog` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` | `Do.showGeneralDialog(child: ..., into: r)` | |
| ação do host | `{"do": "shop.toast", "message": "Saved", "as": "r"}` | `ShowToast(message: 'Saved').into(r)` (a sua classe) | |

Chaves comuns a todo passo: `onError` (uma lista executada com `error` no
escopo) e `finally` (uma lista que sempre executa). `as` é aceito em `run`,
`fetch`, nas ações de navegação que devolvem um valor e nas ações do host.
Na DSL, elas são `.onError(...)`, `.whenComplete(...)` e `into:` /
`.into(...)` em qualquer ação.

### Fluxo de controle: `set`, `if`, `run`, `return`, `emit`, `parallel`, `unawaited` {#control-flow-set-if-run-return-emit}

Esses sete são a gramática do protocolo, interpretados pelo próprio SDK;
seus nomes nunca podem ser registrados.

- **`set`** grava `value` em `path`, um caminho de estado que pode ter
  índice (`cart.items[i].qty`) ou gravar através do alias de um item de
  `for`. A gravação é síncrona: o próximo passo já a enxerga. Ela passa
  pelos `StateMiddleware`s e notifica os assinantes.
- **`if`** executa `then` ou `else`. `when` é uma string de expressão,
  `{"$": ...}`, `true` ou `false`.
- **`run`** executa a ação nomeada `name` do documento com `args` (visíveis
  lá dentro como locais). Uma ação nomeada enxerga só seus argumentos, as
  raízes (`state`, `env`, `params`) e as funções, não os locais de quem a
  chamou. Com `as`, quem chamou recebe o valor do seu `return`.
- **`return`** encerra a ação nomeada e entrega `value` ao `as`. Numa lista
  de evento, só interrompe a lista; em `on.popRequest`, `return true` deixa
  a tela fechar. Fora desses casos, a validação reporta
  `return-outside-action`.
- **`emit`** envia `TramaEvent(name, data)` para o `onEvent` da sessão
  (`TramaFlutter(onEvent:)` no Flutter) e para os observers. Com
  `"sensitive": true`, os observers recebem `[REDACTED]` como dados; o
  `onEvent` continua recebendo os dados reais.
- **`parallel`** começa todas as listas de `branches` ao mesmo tempo e
  segue quando todas terminam. Os `as` dos passos no topo de cada ramo
  ficam visíveis depois do `parallel`, não nos outros ramos. Quando um
  ramo falha sem `onError` próprio, os outros continuam até o fim; depois
  o `parallel` falha com a primeira falha, que o seu `onError` recebe, e
  os `as` do ramo que falhou ficam `null`. Cancelar a sequência cancela
  todos os ramos.
- **`unawaited`** começa `steps` e segue na hora. O `onError` e o
  `finally` dele rodam junto com esse trabalho em segundo plano; uma falha
  sem `onError` é reportada e não interrompe a sequência. Os `as` dele
  ficam entre os seus passos. O trabalho é cancelado quando a tela é
  descartada, não por um `restart` do evento, e a política do evento não
  espera por ele.
- Dentro de `parallel` e `unawaited`, `return` é erro: a validação reporta
  `return-in-parallel` e `return-in-unawaited`.

### Efeitos: `fetch`, navegação e ações do host {#effects-fetch-navigation-and-host-actions}

Efeitos são ações registradas. `fetch` e as ações de navegação vêm com
`registry.use(sdkActions)` (incluído em `coreWidgets` no Flutter); as ações
do host são suas: classes `TramaAction` registradas com
`registry.handler`, com um nome em namespace (`shop.toast`).

**`fetch`** envia uma requisição a um serviço nomeado do app:

| Chave | Valor |
|---|---|
| `service` | o nome do `ServiceSpec`; precisa ser constante (o manifesto o lista) |
| `method` | `GET` (padrão), `POST`, `PUT`, `PATCH`, `DELETE`, `HEAD` |
| `path` | relativo ao serviço, começa com `/`, sem host (`'/orders/${id}'`) |
| `query`, `headers` | mapas; os valores viram strings, valores `null` são descartados |
| `body` | qualquer valor JSON |

Uma resposta 2xx vai para `as` como `{status, body, headers}`. Qualquer
outro status lança `error.type == 'http'` com `error.data = {status, body,
headers}`; uma exceção do serviço vira `network`; o `ServiceSpec.timeout`
vira `timeout`.

**Navegação** tem os nomes do `Navigator` do Flutter: `push`,
`pushReplacement`, `pushAndRemoveUntil`, `popAndPush`, `pop`, `maybePop`,
`popUntil`, `canPop` e `showGeneralDialog`. O destino é uma tela do trama
(`screen` + `params`) ou uma rota do app (`route` + `arguments`), exatamente
um; `showGeneralDialog` também recebe `child`, um nó da tela mostrado com o
estado dela. Os `push*` e `show*` esperam até a rota aberta sair; `as`
recebe o valor do seu `pop` (ou de `Navigator.pop`), normalizado para JSON.
**`pop`** fecha a rota do nó que disparou (a tela, ou o diálogo em que ele
está) e entrega `result` a quem a abriu. `until` é `"first"` ou o nome de
uma rota (um id de tela ou uma rota). Toda navegação passa pelos
`NavigationMiddleware`s até o `TramaNavigator` da tela; o `present` do
navigator mostra os diálogos, com o presenter que o app registrou para o
tipo (`registry.presenter`). Um design system adiciona seus próprios `show*`
como uma classe `TramaAction` que lê os argumentos de conteúdo
(`SdkActionSpecs.contentArgs`) junto das suas opções, registrada com
`registry.handler(ShowSideSheet.fromJson, const PresentHandler('sideSheet'))`;
as telas escrevem a classe. O `package:trama` declara os do Material
(`showDialog`, `showModalBottomSheet`, `showSnackBar`...), que o
`trama_components` implementa.

**Ações do host** são as classes `TramaAction` que o app registra. Os
argumentos são avaliados, conferidos contra o contrato (o que o `fromJson`
lê) quando constantes, e entregues ao handler decodificados na classe (os
valores crus ficam em `ActionCall.args`); o resultado é normalizado para
JSON (enums viram seu `name`, `DateTime` vira ISO-8601, objetos com
`toJson()` viram o JSON deles) e vai para `as`.

### `as`, `onError`, `finally` {#as-onerror-finally}

```json
{"do": "fetch", "service": "shop.orders", "path": {"$": "'/orders/${id}'"}, "as": "r",
 "onError": [{"do": "set", "path": "failure", "value": {"$": "error.type == 'http' ? error.data.status : error.message"}}],
 "finally": [{"do": "set", "path": "loading", "value": false}]}
```

- **`as`** nomeia o resultado; ele é um local dos **passos seguintes da
  mesma lista**.
- **`onError`** captura a falha do seu passo. Para `run` e `if`, a falha de
  um passo lá dentro que não tem `onError` próprio é uma falha do `run` ou
  do `if`: o `onError` mais interno no caminho a trata, com o `error` do
  passo que falhou. Dentro dele, `error` é:

  | Campo | Valor |
  |---|---|
  | `error.type` | `action` (padrão), `expression`, `timeout`, `http`, `network`, ou o `type` da `ActionException` que uma ação do host lançou |
  | `error.message` | um texto legível |
  | `error.data` | o `data` da `ActionException` (para `http`, `{status, body, headers}`), senão `null` |

  Depois do `onError`, a sequência **continua** com `as` valendo `null`,
  então proteja o que depende dele: `Do.when(r.ok, then: ...)`. Um `run`
  cuja ação falhou lá dentro continua do mesmo jeito, com seu `as` `null`.
  Sem nenhum `onError` no caminho, a falha é reportada uma vez (`TramaError`
  do tipo `action`, com a localização do passo que falhou) e a sequência
  inteira para, chamadores incluídos. Uma falha dentro de um `onError` sobe
  do mesmo jeito.

  ```json
  {"do": "run", "name": "checkout", "as": "order",
   "onError": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}]}
  ```

  Aqui, qualquer falha não tratada dentro de `checkout` (ou das ações que
  ele executa) cai neste `onError`.
- **`finally`** executa depois que o passo teve sucesso, depois do seu
  `onError` e quando a sequência é cancelada. Ele não enxerga `as` nem
  `error`. Uma falha dentro do `finally` é reportada e não muda o resultado
  do passo (um `return` ainda retorna); um `return` dentro do `finally` só
  encerra a lista do `finally`. Na DSL, é `whenComplete` (`finally` é uma
  palavra reservada do Dart): `action.whenComplete(...)` em qualquer ação,
  ou o parâmetro `whenComplete:` de `fetch`, das ações de navegação e das
  chamadas de ação nomeada.

### Políticas, `debounce` e cancelamento {#policies-debounce-and-cancellation}

```json
{"on": {"tap": {"do": [{"do": "run", "name": "save"}], "policy": "drop"},
        "change": {"do": [{"do": "run", "name": "search"}], "policy": "restart", "debounce": 300}}}
```

| Política | Quando o evento dispara de novo e a execução anterior ainda não terminou |
|---|---|
| `drop` (padrão) | o novo disparo é ignorado: um toque duplo paga uma vez |
| `restart` | a sequência em andamento é cancelada (seu `finally` executa) e uma nova começa |
| `queue` | o novo disparo espera e executa depois do anterior |

`debounce` (milissegundos) espera depois do último disparo e executa uma vez
com o último dado: digitar "r", "ri", "ring" envia uma requisição. A
política vale por handler e por instância de nó.

Na DSL, uma ação simples é `drop`; `.policy(...)` e `.debounce(...)` (ou
`Handler(action, policy:, debounce:)`) definem as outras, sempre sobre a
ação inteira do evento:

```dart
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
)
```

O **cancelamento** é cooperativo. O `dispose` da tela e o `restart`
cancelam a sequência em andamento: ela para antes do próximo passo, o
resultado da ação em andamento é descartado, `onError` não é chamado e nada
é reportado; o `finally` ainda executa. Os handlers do host enxergam isso em
`call.isCancelled` / `call.cancelled`, e os serviços em
`TramaRequest.cancellation`, e assim podem abortar.

### Timeouts e `sensitive` {#timeouts-and-sensitive}

```dart
final class Pay extends TramaAction {
  Pay({required this.card});

  factory Pay.fromJson(ArgsReader r) =>
      Pay(card: r.require<String>('card', PropType.string));

  final Value<String> card; // variable: the token in the state

  @override
  String get name => 'shop.pay';

  @override
  Duration? get timeout => const Duration(seconds: 15);

  @override
  bool get sensitive => true;

  @override
  void encode(ArgsWriter w) => w.value('card', card);
}

const wallet = ServiceSpec('shop.wallet', timeout: Duration(seconds: 10), sensitive: true);
```

- O `timeout` da ação (`ActionSpec.timeout` no contrato dela) faz a ação falhar com `error.type == 'timeout'` e
  cancela seu `call.cancelled`. Ele roda dentro dos middlewares da ação,
  então um middleware de confirmação não é cortado e um retry ganha um prazo
  novo. `ServiceSpec.timeout` funciona do mesmo jeito em volta do próprio
  serviço. Não existe timeout padrão.
- O `sensitive` da ação (`ActionSpec.sensitive`): argumentos, resultados e erros nunca aparecem em
  mensagens, no `TramaError` reportado nem em observações.
  `ServiceSpec.sensitive`: os observers veem só método, caminho e status, e
  todo `fetch` para ele conta como uma ação sensível.
- Além disso, toda observação é redigida: os valores de chaves como
  `password` ou `token`, o que o documento marca como `sensitive` e
  valores JWT ou `Bearer` viram `[REDACTED]`. Veja [Dados pessoais fora
  das observações](./flutter-app.md#redaction).

## Tokens de tema {#theme-tokens}

Uma prop de cor (`PropType.color`) aceita `#RRGGBB`, `#AARRGGBB` ou um token
do tema com prefixo `@` (`@primary`, `@surfaceContainer`, `@brand.accent`);
um estilo de texto aceita o nome de um papel tipográfico (`headlineMedium`)
ou um mapa dos seus campos, com `theme` para partir de um papel:

```json
{"type": "container", "padding": 16,
 "decoration": {"color": "@surfaceContainer", "borderRadius": 12,
                "border": {"color": "@outlineVariant"}},
 "children": [{"type": "text", "data": "Adapts to the theme",
               "style": {"theme": "headlineMedium", "color": "@primary"}}]}
```

O app os resolve (veja [Componentes](./components.md#theme-tokens)).

## Validação {#validation}

`tramaValidate(document, catalog)` confere um documento contra os contratos
sem executá-lo, e a exportação o roda em toda tela. Os códigos que ele
reporta estão listados na [referência da CLI](../tools/cli.md#check-codes).
