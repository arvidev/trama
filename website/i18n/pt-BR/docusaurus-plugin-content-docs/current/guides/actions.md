---
title: Ações
description: Como escrever eventos com Do, encadear com then, onError, whenComplete e into, políticas, debounce, ações nomeadas, erros tipados e resultados.
---

# Ações

Todo evento do DSL recebe um valor do tipo `Action`: `onPressed:`,
`onTap:`, `onChanged:`, `Screen(onInit:, onPopRequest:, on: {...})` e o
`on:` de um `Node`. Uma `Action` guarda outras ações (uma sequência, uma
condição, um tratador de erro, um `finally`, uma política), então um handler
lê como código e ainda vira o JSON do protocolo.

```dart
final order = local<HttpResult>('order');

FilledButton(
  child: const Text('Load'),
  onPressed: Do.set(loading, true)
      .then(Do.get(ordersApi, '/orders/1', into: order))
      .onError((e) => Do.set(failure, when(e.isHttp, e.status, e.message)))
      .whenComplete(Do.set(loading, false))
      .then(Do.set(details, order.body)),
)
```

```json
[
  {"do": "set", "path": "loading", "value": true},
  {"do": "fetch", "service": "shop.orders", "path": "/orders/1", "as": "order",
   "onError": [{"do": "set", "path": "failure",
                "value": {"$": "error.type == 'http' ? error.data.status : error.message"}}],
   "finally": [{"do": "set", "path": "loading", "value": false}]},
  {"do": "set", "path": "details", "value": {"$": "order.body"}}
]
```

## `Do` e o JSON que ele escreve {#do-and-the-json-it-writes}

| `Do` | JSON |
|---|---|
| `Do.all([a, b])` | os passos de `a`, depois os de `b` |
| `Do.nothing` | nenhum passo (um evento com ele fica sem handler) |
| `Do.set(count, count + 1)` | `{"do": "set", "path": "count", "value": {"$": "count + 1"}}` |
| `Do.when(c, then: a)` | `{"do": "if", "when": ..., "then": [...]}` |
| `Do.when(c, then: a, orElse: b)` | `{"do": "if", "when": ..., "then": [...], "else": [...]}` |
| `Do.run(load, {'id': 1}, r)` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` |
| `Do.returns(r.body)` | `{"do": "return", "value": {"$": "r.body"}}` |
| `Do.emit('paid', {'total': total})` | `{"do": "emit", "name": "paid", "data": {...}}` |
| `Do.get(api, '/items', query: {...}, headers: {...}, into: r)` | `{"do": "fetch", "service": "api", "path": "/items", "query": {...}, "headers": {...}, "as": "r"}` |
| `Do.post(api, '/items', body: {...})` | `{"do": "fetch", "service": "api", "method": "POST", "path": "/items", "body": {...}}` |
| `Do.put`, `Do.patch`, `Do.delete` | o mesmo, com `"method": "PUT"`, `"PATCH"`, `"DELETE"` |
| `Do.fetch(api, '/items', method: .head)` | `{"do": "fetch", ..., "method": "HEAD"}` |
| `Do.call(toastSpec, {'message': 'Saved'}, r)` | `{"do": "shop.toast", "message": "Saved", "as": "r"}` |
| `Do.method(const Key('list'), 'jumpTo', {'value': 0})` | `{"do": "jumpTo", "target": "list", "value": 0}` |
| `Do.push`, `Do.pushNamed`, `Do.pop`, `Do.showGeneralDialog`... | as ações de navegação, veja [Navegação](./navigation.md) |
| `Do.showDialog`, `Do.showSnackBar`, `Do.showDatePicker`... | as ações do Material, veja [Navegação](./navigation.md#material-actions) |

## Encadeamento {#chaining}

| Método | O que faz | JSON |
|---|---|---|
| `a.then(b)` | `a` e depois `b`, como uma ação só; as cadeias são planas | os passos dos dois |
| `a.onError((e) => h)` | quando o último passo falha, roda `h` e a sequência continua | `"onError": [...]` nesse passo |
| `a.onErrorDo(h)` | o mesmo, para um tratador que não lê o erro; `onErrorDo(Do.nothing)` ignora o erro | `"onError": [...]` |
| `a.whenComplete(f)` | `finally`: roda `f` depois do último passo, aconteça o que acontecer | `"finally": [...]` |
| `a.into(r)` | dá nome ao resultado do último passo (`run`, `fetch`, navegação, ações do app) | `"as": "r"` |
| `a.policy(.restart)` | concorrência do evento inteiro | `{"do": [...], "policy": "restart"}` |
| `a.debounce(d, policy: .restart)` | espera `d` depois do último disparo | `{"do": [...], "policy": "restart", "debounce": 300}` |

`onError`, `whenComplete` e `into` valem para o **último passo escrito
antes deles**: em `a.then(b).onError(h)`, é o `b`. Em `Do.all([...])`
valem para o **grupo inteiro**:

```dart
Do.all([
  Do.get(api, '/cart'),
  Do.post(api, '/checkout'),
]).onError((e) => Do.set(failure, e.message))
```

```json
[{"do": "if", "when": true,
  "then": [{"do": "fetch", "service": "api", "path": "/cart"},
           {"do": "fetch", "service": "api", "method": "POST", "path": "/checkout"}],
  "onError": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}]}]
```

O `if` com `"when": true` é como o protocolo protege um grupo (uma falha
dentro de um `if` vai para o `onError` dele), então um local criado dentro
do grupo só é visível dentro dele. Sem `onError` nem `whenComplete`, o
`Do.all` coloca os passos direto na sequência que o contém.

## Erros: `onError` e `ActionError` {#errors-onerror-and-actionerror}

Um passo que falha interrompe a sequência, a não ser que um `onError` no
caminho trate a falha. Depois do `onError` a sequência **continua**, com o
`into:` do passo que falhou valendo `null`: proteja o que lê esse valor.

O tratador do `onError` recebe um `ActionError`, cujos membros são
expressões sobre `error`:

| Membro | Expressão |
|---|---|
| `e.type` | `error.type`: `action`, `http`, `network`, `timeout`, `expression` ou o `type` de uma `ActionException` |
| `e.message` | `error.message` |
| `e.data` | `error.data` |
| `e.status`, `e.body`, `e.headers` | `error.data.status`, `.body`, `.headers` (falhas HTTP) |
| `e.isHttp`, `e.isNetwork`, `e.isTimeout` | `error.type == 'http'`, `'network'`, `'timeout'` |
| `e.isType('payment_declined')` | `error.type == 'payment_declined'` |
| `e.value` | `error`, o objeto inteiro |

```dart
Do.post(api, '/orders', body: draft).onError((e) => Do.when(
  e.isHttp.and(e.status.eq(409)),
  then: Do.set(failure, 'The order changed, reload it'),
  orElse: Do.set(failure, e.message),
))
```

- Em `run` e `if`, a falha de um passo interno que não tem `onError`
  próprio é uma falha do `run` ou do `if`: o `onError` mais interno no
  caminho a trata.
- Sem nenhum `onError`, a falha é reportada uma vez (um `TramaError` do
  tipo `action` para `TramaFlutter.onError`) e a sequência inteira para,
  inclusive quem a chamou.
- Uma sequência cancelada nunca roda o `onError`.

As regras de lint `unhandled_request_error` (uma requisição sem `onError`)
e `result_after_on_error` (ler um resultado depois do `onError` sem
proteção) pegam os dois erros enquanto você digita.

## Resultados: `into` e `HttpResult` {#results-into-and-httpresult}

`local<HttpResult>('r')` é o tipo do `into:` dos verbos HTTP. Ele tem
`r.status`, `r.body`, `r.headers` e `r.ok` (`r != null`: a requisição
respondeu 2xx; depois de uma falha tratada o local é `null`):

```dart
final page = local<HttpResult>('page');

Do.get(api, '/products', query: {'q': query}, into: page)
    .onErrorDo(Do.nothing)
    .then(Do.when(page.ok, then: Do.set(products, page.body)))
```

`Do.run` tipa o `into:` com o `T` do `NamedAction<T>`; `Do.push`,
`Do.pushNamed` e `Do.call` aceitam um local de qualquer tipo.

## Ações nomeadas {#named-actions}

Uma `NamedAction` é escrita uma vez no documento e executada pelo nome, com
argumentos, e pode devolver um valor:

```dart
final loadOrder = NamedAction<Map<String, Object?>>(
  'loadOrder',
  params: ['id'],
  build: (p) {
    final response = local<HttpResult>('response');
    return Do.get(ordersApi, '/orders/${p('id')}', into: response)
        .then(Do.returns(response.body));
  },
);

final loaded = local<Map<String, Object?>?>('loaded');

final screen = Screen(
  id: 'shop/order',
  onInit: Do.run(loadOrder, {'id': orderId}, loaded).then(Do.set(order, loaded)),
  build: () => ...,
);
```

O corpo enxerga só o `p('name')` dos seus `params` declarados, as raízes
(`state`, `env`, `params`) e as outras ações nomeadas, não os locais de
quem a chamou. `Do.returns` encerra a ação e entrega o valor ao `into:`. No
app, `await controller.run('loadOrder', args: {'id': 'A-1'})` devolve o
mesmo valor. O assist "Extract to a NamedAction" do `trama_lint` move uma
cadeia para dentro de uma.

## Políticas, `debounce` e cancelamento {#policies-debounce-and-cancellation}

| Política | Quando o evento dispara de novo e a execução anterior ainda não terminou |
|---|---|
| `drop` (padrão) | o novo disparo é ignorado: um toque duplo paga uma vez só |
| `restart` | a sequência em andamento é cancelada (o `finally` dela roda) e uma nova começa |
| `queue` | o novo disparo espera e roda depois do anterior |

```dart
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
)
```

O `debounce` espera depois do último disparo e roda uma vez com o último
dado: digitar "r", "ri", "ring" manda uma requisição só. A política vale
por handler e por instância de nó, e pertence à ação inteira do evento:
pode ser escrita em qualquer ponto da cadeia, mas não dentro de `Do.all`
nem de `then(...)`. `Handler(action, policy:, debounce:)` é a mesma coisa
em forma de classe. A regra de lint `input_action_without_debounce` avisa
sobre um `onChanged` que faz requisição sem `debounce`.

O **cancelamento** é cooperativo. A tela sair de cena e o `restart`
cancelam a sequência em andamento: ela para antes do próximo passo, o
resultado da ação em andamento é descartado, o `onError` não é chamado e
nada é reportado; o `finally` ainda roda. Os handlers do app enxergam isso
em `call.isCancelled` e `call.cancelled`, e os serviços em
`TramaRequest.cancellation`, para poderem abortar.

## Eventos para o app {#events-to-the-app}

`Do.emit('purchase', {'total': total})` envia um `TramaEvent(name, data)`
para `TramaFlutter(onEvent:)`, para `TramaScreen(onEvent:)`, para
`controller.events` e para os observers. Use para "isso aconteceu"
(analytics, um badge nativo); para "faça isso e talvez responda", use uma
[ação do app](../by-hand/action.md).

No sentido contrário, `controller.dispatch('refresh', data)` roda o handler
`Screen(on: {'refresh': ...})`, com os dados em `event`:

```dart
Screen(
  id: 'shop/cart',
  on: {
    'refresh': Do.run(reload).policy(.restart),
    'cartChanged': Do.set(cartCount, event['count']),
  },
  build: ...,
)
```

## Timeouts e dados sensíveis {#timeouts-and-sensitive-data}

```dart
const pay = ActionSpec(
  'shop.pay',
  args: {'card': Prop(PropType.string, required: true)},
  timeout: Duration(seconds: 15),
  sensitive: true,
);
const wallet = ServiceSpec('shop.wallet', timeout: Duration(seconds: 10), sensitive: true);
```

- `timeout` faz a ação (ou a requisição) falhar com `error.type`
  `timeout` e a cancela. Ele roda dentro dos middlewares, então um
  middleware de confirmação não é cortado no meio e um retry ganha um prazo
  novo. Não existe timeout padrão.
- `sensitive: true` mantém argumentos, resultados e erros fora das
  mensagens, dos erros reportados e das observações. Um serviço sensível
  mostra só o método, o caminho e o status.

## As formas clássicas {#the-classic-forms}

Além do `Do`, as mesmas ações existem como classes e métodos, e os dois
estilos se misturam numa cadeia só:

| `Do` | Forma clássica |
|---|---|
| `Do.set(count, count + 1)` | `count.set(count + 1)` |
| `Do.when(c, then: a, orElse: b)` | `If(c, then: a, orElse: b)` |
| `Do.run(load, {'id': 1}, r)` | `load({'id': 1}, result: r)` |
| `Do.returns(r.body)` | `Return(r['body'])` |
| `Do.emit('paid', total)` | `Emit('paid', total)` |
| `Do.post(api, '/orders', body: {...}, into: r)` | `fetch(api, method: .post, path: '/orders', body: {...}, result: r)` |
| `Do.call(toastSpec, {'message': 'Saved'}, r)` | `HostAction(toastSpec, args: {'message': 'Saved'}, result: r)` |

Estenda o `Do` para o seu design system com uma extension em `DoActions`:

```dart
extension SideSheetActions on DoActions {
  Action showSideSheet({Widget? child, Object? screen, Ref<Object?>? into}) =>
      present(showSideSheetSpec, child: child, screen: screen, into: into);
}
```
