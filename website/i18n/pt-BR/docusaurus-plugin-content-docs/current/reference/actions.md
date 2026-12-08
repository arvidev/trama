---
title: Ações
description: Eventos recebem uma Action. Do e o seu JSON, encadeamento com then, onError, whenComplete e into, parallel e unawaited, erros, resultados, ações nomeadas, políticas, debounce, eventos para o app.
---

# Ações

Todo evento do DSL recebe uma `Action`: `onPressed:`, `onTap:`,
`onChanged:`, e os getters `onInit`, `onPopRequest` e `on` de uma tela.
Uma ação é uma lista de passos que o dispositivo executa. Você a escreve
como código; ela vira o JSON do protocolo.

```dart
late final loading = state('loading', false);
late final failure = state<String?>('failure', null);
late final details = state<Object?>('details', null);

Action load() {
  final order = local<HttpResult>('order');
  return loading.set(const .literal(true))
      .then(Do.get(shopApi, '/orders/1', into: order))
      .onError(
        (e) => failure.set(
          when(e.isHttp, .literal('Server said ${e.status}'), e.message),
        ),
      )
      .whenComplete(loading.set(const .literal(false)))
      .then(Do.when(order.ok, then: details.set(order.body)));
}
```

```json
[
  {"do": "set", "path": "loading", "value": true},
  {"do": "fetch", "service": "shop.api", "path": "/orders/1", "as": "order",
   "onError": [{"do": "set", "path": "failure",
     "value": {"$": "error.type == 'http' ? 'Server said ${error.data.status}' : error.message"}}],
   "finally": [{"do": "set", "path": "loading", "value": false}]},
  {"do": "if", "when": "order != null",
   "then": [{"do": "set", "path": "details", "value": {"$": "order.body"}}]}
]
```

Depois de `onError` a sequência continua, então o último passo confere
`order.ok` antes de ler a resposta.

## Valores em ações {#values-in-actions}

Ações são tipadas como as props:

- o valor escrito em um `Ref<T>` é um `Value<T>`: `count.set(count +
  const .literal(1))`, `Do.set(name, const .literal(''))`;
- uma condição é um `Value<bool?>`;
- um caminho, um nome de rota e um id de tela são textos;
- argumentos, params, corpos e dados de evento são JSON escolhido pela
  tela, então recebem `Value<Object?>`: um mapa de valores (`{'id': item['id'],
  'page': const .literal(1)}`) ou `.literal({...})` para um corpo inteiro.

## `Do` e o JSON que ele escreve {#do-and-the-json-it-writes}

| `Do` | JSON |
|---|---|
| `Do.all([a, b])` | os passos de `a`, depois os de `b` |
| `Do.nothing` | nenhum passo |
| `Do.parallel([a, b])` | `{"do": "parallel", "branches": [[...a], [...b]]}` |
| `Do.unawaited(a)` | `{"do": "unawaited", "steps": [...a]}` |
| `count.set(v)`, `Do.set(count, v)` | `{"do": "set", "path": "count", "value": ...}` |
| `Do.when(c, then: a, orElse: b)` | `{"do": "if", "when": ..., "then": [...], "else": [...]}` |
| `Do.run(load, {'id': .literal(1)}, r)` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` |
| `Do.returns(r.body)` | `{"do": "return", "value": {"$": "r.body"}}` |
| `Do.emit('paid', total)` | `{"do": "emit", "name": "paid", "data": {"$": "total"}}` |
| `Do.get(api, '/items', query: {...}, into: r)` | `{"do": "fetch", "service": "api", "path": "/items", "query": {...}, "as": "r"}` |
| `Do.post(api, '/items', body: .literal({...}))` | `{"do": "fetch", ..., "method": "POST", "body": {...}}` |
| `Do.put`, `Do.patch`, `Do.delete` | o mesmo com `PUT`, `PATCH`, `DELETE` |
| `Do.method(const Key('list'), 'jumpTo', {'value': .literal(0)})` | `{"do": "jumpTo", "target": "list", "value": 0}` |
| `ShowToast(message: 'Saved')`, uma ação do seu app | `{"do": "shop.toast", "message": "Saved"}` |
| `Do.push`, `Do.pop`, `Do.pushNamed`... | veja [Navegação](./navigation.md) |
| `Do.showDialog`, `Do.showSnackBar`... | veja [Navegação](./navigation.md#material-actions) |

`count.set(v)` confere que `v` tem exatamente o tipo de `count`.
`Do.set(count, v)` deixa o Dart ampliar o tipo. Os dois escrevem o mesmo
JSON.

## Encadeamento {#chaining}

| Método | O que faz | JSON |
|---|---|---|
| `a.then(b)` | `a`, depois `b` | os passos de ambos |
| `a.onError((e) => h)` | quando o último passo falha, roda `h`; a sequência continua | `"onError": [...]` nesse passo |
| `a.onErrorDo(h)` | o mesmo, sem ler o erro; `onErrorDo(Do.nothing)` o ignora | `"onError": [...]` |
| `a.whenComplete(f)` | roda `f` depois do último passo, aconteça o que acontecer | `"finally": [...]` |
| `a.into(r)` | dá nome ao resultado do último passo | `"as": "r"` |
| `a.policy(.restart)` | o que acontece quando o evento dispara de novo durante a execução | `{"do": [...], "policy": "restart"}` |
| `a.debounce(d, policy: .restart)` | espera `d` depois do último disparo | `{"do": [...], "policy": "restart", "debounce": 300}` |

`onError`, `whenComplete` e `into` valem para o **último passo escrito
antes deles**: em `a.then(b).onError(h)`, para `b`. Em `Do.all([...])`
valem para o grupo inteiro:

```dart
Do.all([
  Do.get(shopApi, '/cart'),
  Do.post(shopApi, '/checkout'),
]).onError((e) => failure.set(e.message))
```

## Ao mesmo tempo {#running-at-the-same-time}

`Do.all` e `then` executam um passo depois do outro: dois `Do.get`
seguidos fazem uma requisição, esperam a resposta e só então fazem a
outra. Duas chamadas mudam isso:

| Chamada | O que faz | O próximo passo roda |
|---|---|---|
| `Do.parallel([a, b])` | começa `a` e `b` ao mesmo tempo | quando os dois terminam |
| `Do.unawaited(a)` | começa `a` por conta própria | na hora, sem esperar `a` |

```dart
final profile = local<HttpResult>('profile');
final orders = local<HttpResult>('orders');

FilledButton(
  child: const Text('Open'),
  onPressed: Do.all([
    loading.set(const .literal(true)),
    Do.parallel([
      Do.get(shopApi, '/profile', into: profile),
      Do.get(shopApi, '/orders', into: orders),
    ])
        .onError((e) => failure.set(e.message))
        .whenComplete(loading.set(const .literal(false))),
    name.set(profile.body.field<String?>('name')),
    Do.unawaited(Track(event: 'home_opened')).onErrorDo(Do.nothing),
    Do.push(.id('shop/home')),
  ]),
)
```

As duas requisições saem juntas. O `name.set` roda quando as duas
responderam, então pode ler `profile`. O `Track` começa e o `Do.push`
roda sem esperar por ele.

**`Do.parallel`**

- Cada item é um ramo, e um ramo pode ser uma cadeia (`a.then(b)`): os
  passos dele rodam em ordem, enquanto os outros ramos rodam ao mesmo
  tempo.
- Um resultado guardado com `into:` num ramo fica visível **depois** do
  grupo, não nos outros ramos (eles ainda não terminaram). Dois ramos não
  podem guardar o resultado no mesmo local.
- Quando um ramo falha sem `onError` próprio, os outros ramos continuam
  até o fim. Depois o grupo falha com a primeira falha, que o `onError` do
  grupo recebe. Em seguida, os resultados dos ramos que terminaram estão
  preenchidos e os do ramo que falhou ficam `null`.
- Cancelar a sequência (a tela sai, `restart`) cancela todos os ramos.

**`Do.unawaited`**

- O `onError` e o `whenComplete` dele pertencem ao trabalho em segundo
  plano: `Do.unawaited(a).onErrorDo(Do.nothing)` ignora uma falha de `a`,
  e o `whenComplete` roda quando `a` termina, não na hora. Uma falha sem
  `onError` vai para o `TramaFlutter.onError` e não para a sequência que
  o começou.
- Um resultado guardado com `into:` dentro dele só é visível dentro dele.
  Ler esse resultado depois do `Do.unawaited` leria um valor que talvez
  ainda não exista, então o export recusa.
- Ele roda até terminar ou até a tela sair. Um `restart` do evento não o
  cancela, e a `policy` não espera por ele: com `drop`, o botão aceita um
  novo toque assim que os passos que esperam terminam.

Para mostrar um valor assim que ele chega, sem segurar o resto, grave num
estado dentro do `Do.unawaited`; a tela redesenha quando ele chega:

```dart
final news = local<HttpResult>('news');

Do.unawaited(
  Do.get(shopApi, '/news', into: news).then(latest.set(news.body.cast())),
).onErrorDo(Do.nothing)
```

`Return` não pode ficar dentro de `Do.parallel` nem de `Do.unawaited`.

## Erros {#errors}

Um passo que falha interrompe a sequência, a menos que um `onError` o
trate. Depois de `onError`, a sequência **continua**, e o `into:` do passo
que falhou é `null`. Proteja o que o lê.

O handler recebe um `ActionError`. Seus membros são expressões:

| Membro | O que é |
|---|---|
| `e.type` | `action`, `http`, `network`, `timeout`, `expression`, ou o `type` de uma `ActionException` do app |
| `e.message` | a mensagem |
| `e.status`, `e.body`, `e.headers` | de uma falha HTTP |
| `e.isHttp`, `e.isNetwork`, `e.isTimeout` | atalhos para `e.type` |
| `e.isType('payment_declined')` | um tipo de erro do seu app |

```dart
Do.post(shopApi, '/orders', body: draft).onError(
  (e) => Do.when(
    e.isHttp.and(e.status.eq(const .literal(409))),
    then: failure.set(const .literal('The order changed, reload it')),
    orElse: failure.set(e.message),
  ),
)
```

Sem nenhum `onError`, a falha vai para `TramaFlutter.onError` (tipo
`action`) e a sequência inteira para. Uma sequência cancelada nunca roda
`onError`. As regras de lint `unhandled_request_error` e
`result_after_on_error` pegam os dois erros enquanto você digita.

## Resultados {#results}

`local<HttpResult>('r')` é o tipo do `into:` dos verbos HTTP:
`r.status`, `r.body`, `r.headers` e `r.ok` (verdadeiro após uma resposta
2xx; após uma falha tratada, `r` é `null`):

```dart
final page = local<HttpResult>('page');

Do.get(shopApi, '/products', query: {'q': query}, into: page)
    .onErrorDo(Do.nothing)
    .then(Do.when(page.ok, then: products.set(page.body.cast())))
```

`Do.run` tipa o seu `into:` com o `T` da `NamedAction<T>`.
`Do.push` e `.into(...)` de uma ação do app aceitam um local de qualquer
tipo.

## Ações nomeadas {#named-actions}

Uma `NamedAction` é escrita uma vez no documento e executada pelo nome,
com argumentos. Ela pode devolver um valor.

```dart
final class OrderScreen extends Screen {
  OrderScreen() : super('shop/order');

  late final orderId = param<String>('orderId');
  late final order = state<Map<String, Object?>?>('order', null);
  late final loaded = local<Map<String, Object?>?>('loaded');

  late final loadOrder = NamedAction<Map<String, Object?>>(
    'loadOrder',
    params: ['id'],
    build: (p) {
      final response = local<HttpResult>('response');
      return Do.get(shopApi, '/orders/${p('id')}', into: response)
          .then(Do.returns(response.body));
    },
  );

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit =>
      Do.run(loadOrder, {'id': orderId}, loaded).then(order.set(loaded));

  @override
  Widget build() => Text('Order ${order['number']}');
}
```

O corpo vê só os seus argumentos `p('name')`, as raízes (`state`, `env`,
`params`) e outras ações nomeadas. `Do.returns` o encerra e entrega o
valor ao `into:`. No app, `await controller.run('loadOrder', args:
{'id': 'A-1'})` devolve o mesmo valor.

## Políticas, debounce e cancelamento {#policies-debounce-and-cancellation}

| Política | Quando o evento dispara de novo enquanto a execução anterior não terminou |
|---|---|
| `drop` (padrão) | o novo disparo é ignorado: um toque duplo paga uma vez |
| `restart` | a sequência em execução é cancelada (o seu `finally` roda) e uma nova começa |
| `queue` | o novo disparo espera o anterior |

```dart
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
)
```

`debounce` espera depois do último disparo: digitar "r", "ri", "ring" envia
uma requisição. A política pertence à ação inteira do evento, então não
pode ficar dentro de `Do.all` nem de `then(...)`.

O cancelamento é cooperativo. Quando a tela sai, ou `restart` cancela uma
execução, a sequência para antes do próximo passo e o `finally` ainda
roda. Handlers do app percebem isso em `call.isCancelled`, e os serviços em
`TramaRequest.cancellation`.

## Eventos para o app {#events-to-the-app}

`Do.emit('purchase', total)` envia um `TramaEvent(name, data)` para
`TramaFlutter(onEvent:)`, `TramaScreen(onEvent:)`, `controller.events`
e os observers. Use para dizer "isso aconteceu" (analytics, um badge
nativo). Para dizer "faça isso e talvez responda", use uma
[ação do app](./contracts.md).

No sentido contrário, `controller.dispatch('refresh', data)` roda a
entrada `'refresh'` do getter `on` da tela, com os dados em `event`:

```dart
@override
Map<String, Action> get on => {
  'refresh': Do.run(reload).policy(.restart),
  'cartChanged': cartCount.set(event['count'].cast()),
};
```

## Timeouts e dados sensíveis {#timeouts-and-sensitive-data}

Uma classe de ação do app pode definir `timeout` e `sensitive`:

```dart
final class Pay extends TramaAction {
  Pay({required this.card});

  factory Pay.fromJson(ArgsReader r) =>
      Pay(card: r.require<String>('card', PropType.string));

  final Value<String> card; // the token in the state

  @override
  String get name => 'shop.pay';

  @override
  Duration? get timeout => const Duration(seconds: 15);

  @override
  bool get sensitive => true;

  @override
  void encode(ArgsWriter w) => w.value('card', card);
}

const wallet = ServiceSpec(
  'shop.wallet',
  timeout: Duration(seconds: 10),
  sensitive: true,
);
```

- `timeout` faz a ação (ou a requisição) falhar com `e.type` `timeout`
  e a cancela. Não há timeout padrão.
- `sensitive: true` mantém argumentos, resultados e erros fora de
  mensagens e observações. Um serviço sensível mostra só o método, o
  caminho e o status.

## Estendendo o `Do` {#adding-to-do}

Um design system pode adicionar suas ações ao `Do` com uma extension em
`DoActions` que devolve as suas classes `TramaAction`:

```dart
extension SideSheetActions on DoActions {
  Action showSideSheet({Widget? child, double? width, Ref<Object?>? into}) {
    final action = ShowSideSheet(child: child, width: width);
    return into == null ? action : action.into(into);
  }
}
```
