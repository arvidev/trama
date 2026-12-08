---
title: Navegação e diálogos
description: As ações de navegação com os nomes do Navigator do Flutter, resultados que voltam, diálogos, as ações Material e a proteção de saída.
---

# Navegação e diálogos

Navegar é um passo como outro qualquer, com os nomes do `Navigator` do
Flutter. O destino é uma **tela trama** ou uma **rota do app**.
O valor que a rota aberta devolve com pop volta para o passo que a abriu.

## As ações de navegação {#the-navigation-actions}

| DSL | JSON |
|---|---|
| `Do.push(ProductScreen(), params: {'id': .literal(7)}, into: r)` | `{"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "r"}` |
| `Do.push(.id('promo/banner'))` | `{"do": "push", "screen": "promo/banner"}` |
| `Do.pushNamed('/profile', arguments: .literal({'tab': 2}), into: r)` | `{"do": "push", "route": "/profile", "arguments": {"tab": 2}, "as": "r"}` |
| `Do.pushReplacement(DoneScreen(), result: const .literal(true))` | `{"do": "pushReplacement", "screen": "shop/done", "result": true}` |
| `Do.pushReplacementNamed('/home')` | `{"do": "pushReplacement", "route": "/home"}` |
| `Do.pushAndRemoveUntil(.id('auth/login'), const .first())` | `{"do": "pushAndRemoveUntil", "screen": "auth/login", "until": "first"}` |
| `Do.pushNamedAndRemoveUntil('/home', const .first())` | `{"do": "pushAndRemoveUntil", "route": "/home", "until": "first"}` |
| `Do.popAndPush(ReceiptScreen())` | `{"do": "popAndPush", "screen": "shop/receipt"}` |
| `Do.pop(quantity)` | `{"do": "pop", "result": {"$": "quantity"}}` |
| `Do.maybePop()` | `{"do": "maybePop"}` |
| `Do.popUntil(.named(HomeScreen().id))` | `{"do": "popUntil", "until": "shop/home"}` |
| `Do.canPop(back)` | `{"do": "canPop", "as": "back"}` |
| `Do.showGeneralDialog(child: w, into: r)` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` |

- **A tela de destino** é um `ScreenTarget`: uma instância de uma classe de
  tela do pacote (`ProductScreen()`, cujos `params` a exportação confere),
  ou `.id('namespace/name')` para uma tela de outro pacote ou escolhida em
  tempo de execução (`.id('shop/${kind}')`, `.id(next.asText)`).
- **`until`** é um `RouteMatch`: `const .first()` ou `.named('/home')`.
  Para uma tela trama, `.named(HomeScreen().id)`.
- Duas telas podem abrir uma à outra: criar uma instância só roda o seu
  construtor.

## Ir e voltar {#going-there-and-back}

```dart
final picked = local<int?>('picked');

FilledButton(
  onPressed: Do.push(
    ProductScreen(),
    params: {'id': item['id']},
    into: picked,
  ).then(Do.when(picked.isNotNull, then: cart.set(cart + picked))),
  child: const Text('Choose'),
)
```

A tela de produto fecha com `Do.pop(quantity)` e o valor cai em
`picked` (`null` quando o usuário só volta). O mesmo vale para uma
rota do app: `Do.pushNamed('/scanner', into: code)`, e a página Flutter
chama `Navigator.pop(context, code)`.

Regras que vale conhecer:

- `push` não tem timeout: ele espera o usuário.
- `pop` fecha a rota do nó que disparou, não a rota do topo. Um
  `pop` em um diálogo fecha o diálogo.
- `pop` na primeira rota de um navigator falha: não há para onde voltar.
- `pushReplacement` entrega `result` a quem abriu a tela substituída.
- Toda navegação passa pelos `NavigationMiddleware`s do app, que podem
  bloqueá-la, reescrevê-la ou registrá-la em log.

Como o app monta as suas rotas (`onRoute`, `pages`, `pageRoute`) e abre
telas a partir do Flutter está em
[Integração em um app existente](../app/flutter-and-trama.md#open-flutter-from-trama).

## Diálogos: `child`, `screen` ou `route` {#dialogs-child-screen-or-route}

`showGeneralDialog`, e toda ação `show*`, recebe exatamente um conteúdo:

| Conteúdo | Sessão | Uso |
|---|---|---|
| `child`: um nó desta tela | a própria da tela: lê e escreve o seu estado | um painel de filtros que atualiza a lista atrás dele |
| `screen` e `params` | a sua própria | um seletor mantido por outro time |
| `routeName` e `arguments` | o app | uma página de pagamento nativa como diálogo |

```dart
final confirm = local<bool?>('confirm');

FilledButton(
  onPressed: Do.showGeneralDialog(
    barrierDismissible: true,
    child: Center(
      child: Column(
        children: [
          const Text('Delete the order?'),
          FilledButton(
            onPressed: Do.pop(const .literal(true)),
            child: const Text('Delete'),
          ),
        ],
      ),
    ),
    into: confirm,
  ).then(Do.when(confirm.eq(const .literal(true)), then: Do.run(deleteOrder))),
  child: const Text('Delete'),
)
```

O app mostra o conteúdo com o **presenter** registrado para o tipo
da ação. `coreWidgets` registra `generalDialog`;
`materialComponents` adiciona `dialog`, `modalBottomSheet` e `snackBar`.
Um design system adiciona os seus com uma `TramaAction` e um `PresentHandler`:

```dart
// contracts (pure Dart)
final class ShowCupertinoSheet extends TramaAction {
  ShowCupertinoSheet({this.child});

  factory ShowCupertinoSheet.fromJson(ArgsReader r) =>
      ShowCupertinoSheet(child: r.node('child'));

  final Widget? child;

  @override
  String get name => 'brand.showCupertinoSheet';

  @override
  void encode(ArgsWriter w) => w.node('child', child);
}

// app
registry
  ..handler(ShowCupertinoSheet.fromJson, const PresentHandler('cupertinoSheet'))
  ..presenter(
    'cupertinoSheet',
    (context, presentation) => showCupertinoSheet<Object?>(
      context: context,
      pageBuilder: (_) => presentation.content,
    ),
  );
```

Quando a sequência que abriu um diálogo é cancelada (a tela sai,
um `restart`), o diálogo fecha. A política `drop` padrão evita que um
toque duplo abra dois.

## Ações Material {#material-actions}

`package:trama` tem as ações Material, com os nomes e parâmetros
das funções do Flutter. `materialComponents` as implementa.

| DSL | Flutter | `into:` recebe |
|---|---|---|
| `Do.showDialog(builder: ..., into: r)` | `showDialog` | o valor do `pop` lá dentro |
| `Do.showModalBottomSheet(...)` | `showModalBottomSheet` | o valor do `pop` lá dentro |
| `Do.showSnackBar(SnackBar(...))` | `ScaffoldMessenger.showSnackBar` | por que fechou: `action`, `timeout`, `swipe`, `dismiss`, `hide` ou `remove` |
| `Do.hideCurrentSnackBar()`, `Do.removeCurrentSnackBar()`, `Do.clearSnackBars()` | os métodos do `ScaffoldMessenger` | |
| `Do.showDatePicker(firstDate: ..., lastDate: ...)` | `showDatePicker` | o dia como texto ISO 8601, ou `null` |
| `Do.showDateRangePicker(...)` | `showDateRangePicker` | `{"start": ..., "end": ...}`, ou `null` |
| `Do.showTimePicker(initialTime: ...)` | `showTimePicker` | `'HH:mm'`, ou `null` |

```dart
final confirm = local<bool?>('confirm');

TextButton(
  onPressed: Do.showDialog(
    builder: (context) => AlertDialog(
      title: const Text('Delete the order?'),
      actions: [
        TextButton(
          onPressed: Do.pop(const .literal(false)),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: Do.pop(const .literal(true)),
          child: const Text('Delete'),
        ),
      ],
    ),
    into: confirm,
  ).then(
    Do.when(
      confirm,
      then: Do.showSnackBar(const SnackBar(content: Text('Deleted'))),
    ),
  ),
  child: const Text('Delete'),
)
```

Datas e horas são texto:
`Do.showDatePicker(firstDate: const .literal('2026-01-01'), lastDate:
const .literal('2026-12-31'), into: day)` dá `'2026-12-04'`. Os
seletores usam os `MaterialLocalizations` do app.

## Proteção de saída {#exit-guard}

Uma tela pode proteger trabalho não salvo:

```dart
final class CheckoutFormScreen extends Screen {
  CheckoutFormScreen() : super('shop/checkout_form');

  late final note = state('note', '');
  late final dirty = state('dirty', false);
  late final leave = local<bool?>('leave');

  @override
  Value<bool> get canPop => dirty.not();

  @override
  Action get onPopRequest => Do.pushNamed('/confirm-leave', into: leave)
      .then(Do.returns(leave.eq(const .literal(true))));

  @override
  Widget build() => TextField(
    bind: note,
    onChanged: dirty.set(const .literal(true)),
    decoration: const InputDecoration(labelText: 'Note'),
  );
}
```

```json
{"canPop": {"$": "!dirty"},
 "on": {"popRequest": [
   {"do": "push", "route": "/confirm-leave", "as": "leave"},
   {"do": "return", "value": {"$": "leave == true"}}]}}
```

Enquanto `canPop` é verdadeiro, o botão voltar fecha a tela normalmente.
Quando é falso, o botão voltar do sistema e `Navigator.maybePop` rodam
`onPopRequest`, e a tela só fecha se ele terminar com
`Do.returns(const .literal(true))`.

- `Do.pop(value)` dentro de `onPopRequest` fecha a tela com esse
  valor.
- `Do.pop` da própria tela e um `Navigator.pop` direto ignoram a proteção;
  `Do.maybePop` passa por ela.

## Cadeias entre os dois mundos {#chains-across-both-worlds}

A navegação se compõe entre trama e Flutter, e cada valor volta por
todos os `await`:

```mermaid
sequenceDiagram
  participant Start as StartPage · Flutter
  participant Offer as journey/offer · trama
  participant Details as DetailsPage · Flutter
  Start->>Offer: openTramaScreen('journey/offer')
  Note over Start: aguarda
  Offer->>Details: Do.pushNamed('/details', into: details)
  Note over Offer: aguarda
  Details-->>Offer: Navigator.pop(context, answer)
  Note over Offer: details = answer
  Offer-->>Start: Do.pop(details)
  Note over Start: openTramaScreen o devolve
```

O exemplo
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways)
alterna entre páginas Flutter e telas trama que compartilham um contador.
