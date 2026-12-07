---
title: Navegação e diálogos
description: As ações de navegação com os nomes do Navigator do Flutter, diálogos, as ações do Material e o guard de saída.
---

# Navegação e diálogos

A navegação é um passo da tela como outro qualquer, com os nomes do
`Navigator` do Flutter. O destino é uma **tela trama** (`screen` e
`params`) ou uma **rota do app** (`route` e `arguments`), e o valor que a
rota aberta devolve no pop volta para o passo que a abriu.

## As ações de navegação {#the-navigation-actions}

| DSL | JSON | Flutter |
|---|---|---|
| `Do.push(product.screen, params: {'id': 7}, into: r)` | `{"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "r"}` | `push` |
| `Do.pushNamed('/profile', arguments: {'tab': 2}, into: r)` | `{"do": "push", "route": "/profile", "arguments": {"tab": 2}, "as": "r"}` | `pushNamed` |
| `Do.pushReplacement('shop/done', result: true)` | `{"do": "pushReplacement", "screen": "shop/done", "result": true}` | `pushReplacement` |
| `Do.pushReplacementNamed('/home')` | `{"do": "pushReplacement", "route": "/home"}` | `pushReplacementNamed` |
| `Do.pushAndRemoveUntil('auth/login', const RouteMatch.first())` | `{"do": "pushAndRemoveUntil", "screen": "auth/login", "until": "first"}` | `pushAndRemoveUntil` |
| `Do.pushNamedAndRemoveUntil('/home', const RouteMatch.first())` | `{"do": "pushAndRemoveUntil", "route": "/home", "until": "first"}` | `pushNamedAndRemoveUntil` |
| `Do.popAndPush('shop/receipt', result: true)` | `{"do": "popAndPush", "screen": "shop/receipt", "result": true}` | `popAndPushNamed`, com uma tela trama |
| `Do.popAndPushNamed('/receipt', result: true)` | `{"do": "popAndPush", "route": "/receipt", "result": true}` | `popAndPushNamed` |
| `Do.pop({'ok': true})` | `{"do": "pop", "result": {"ok": true}}` | `pop` |
| `Do.maybePop().into(r)` | `{"do": "maybePop", "as": "r"}` | `maybePop` |
| `Do.popUntil(home)` | `{"do": "popUntil", "until": "shop/home"}` | `popUntil` |
| `Do.canPop(back)` | `{"do": "canPop", "as": "back"}` | `canPop` |
| `Do.showGeneralDialog(child: w, into: r)` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` | `showGeneralDialog` |

- `screen` aceita uma `Screen` do mesmo pacote (os `params` dela são
  checados na geração), um id de tela ou uma expressão. Um id constante do
  namespace do pacote que a exportação não produz é o erro
  `unknown-screen`.
- `until` aceita um `RouteMatch` (`RouteMatch.first()`, `RouteMatch.named`),
  uma `Screen` ou o nome de uma rota.
- Telas que abrem uma à outra precisam de um tipo explícito
  (`final Screen screen = Screen(...)`) para quebrar o ciclo de inferência
  do Dart.

## Ir e voltar {#going-there-and-back}

```dart
final picked = local<int?>('picked');

FilledButton(
  onPressed: Do.push(product.screen, params: {'id': item['id']}, into: picked)
      .then(Do.when(picked.neq(null), then: Do.set(cart, cart + picked))),
  child: const Text('Choose'),
)
```

A tela do produto fecha com `Do.pop(quantity)` e o valor chega em
`picked`, normalizado para JSON (`null` quando o usuário só volta). O mesmo
vale para uma rota do app: `Do.pushNamed('/scanner', into:
code)`, e a página Flutter faz `Navigator.pop(context, code)`.

Regras que vale conhecer:

- `push` não tem timeout: ele espera o usuário.
- `pushReplacement`: quem abriu a tela substituída recebe o `result`.
- `pop` fecha a rota do nó que disparou, não a rota do topo: um `pop` num
  diálogo fecha o diálogo; um `pop` de uma tela que já não está no topo
  remove a rota dela e ainda completa quem a abriu.
- `pop` na primeira rota de um navigator falha (`error.type` `action`):
  não há para onde voltar.
- `popUntil` com um nome que nenhuma rota tem para na primeira rota e falha
  com `error.type` `route-match` (o Flutter não expõe a pilha, então não dá
  para olhar antes de fazer o pop).
- Toda navegação passa pelos `NavigationMiddleware`s do app, que podem
  bloquear, reescrever ou registrar a navegação.

Como o app monta as rotas (`onRoute`, `pages`, `pageRoute`) e abre telas a
partir do Flutter está em
[Integrar a um app existente](../integrate.md#10-open-flutter-routes-from-trama-screens).

## Diálogos: `child`, `screen` ou `route` {#dialogs-child-screen-or-route}

`showGeneralDialog`, e todo `show*` que um design system adiciona, recebe
exatamente um conteúdo:

| Conteúdo | Sessão | Uso |
|---|---|---|
| `child`: um nó da tela | a da própria tela: lê e escreve o estado dela | um painel de filtros que atualiza a lista atrás dele |
| `screen` + `params` | a sua própria | um seletor de outro time sobre o checkout |
| `route` + `arguments` (`routeName:` na DSL; um nome de `TramaFlutter.pages`) | a do app | uma página de pagamento nativa como diálogo |

```dart
final confirm = local<bool?>('confirm');

FilledButton(
  onPressed: Do.showGeneralDialog(
    barrierDismissible: true,
    child: Center(child: Column(children: [
      const Text('Delete the order?'),
      FilledButton(onPressed: Do.pop(true), child: const Text('Delete')),
    ])),
    into: confirm,
  ).then(Do.when(confirm.eq(true), then: Do.run(deleteOrder))),
  child: const Text('Delete'),
)
```

O app mostra o conteúdo com o **presenter** registrado para o tipo da ação:
o `coreWidgets` registra `generalDialog`, e o `materialComponents`
adiciona `dialog`, `modalBottomSheet` e `snackBar`. Um design system
registra o seu próprio tipo, ou troca um existente, sem mexer na
navegação:

```dart
// in the app
registry
  ..action(presentAction(showCupertinoSheetSpec, 'cupertinoSheet'))
  ..presenter('cupertinoSheet', (context, presentation) =>
      showCupertinoSheet<Object?>(
        context: context,
        pageBuilder: (_) => presentation.content,
      ));
```

e o adiciona ao `Do` para as telas com uma extension em `DoActions` e
`Do.present` (veja [Ações](./actions.md#the-classic-forms)). Quando a
sequência que abriu um diálogo é cancelada (a tela sai de cena, um
`restart`), o diálogo fecha; a política `drop` (a padrão) evita que um
toque duplo abra dois.

## Ações do Material {#material-actions}

O `package:trama` declara as ações do Material com os nomes e os
parâmetros das funções do Flutter, e o `materialComponents` do
`trama_components` as implementa:

| DSL | O que faz | O `into:` recebe |
|---|---|---|
| `Do.showDialog(builder: ..., child: ..., screen: ..., routeName: ...)` | `showDialog` | o valor do `pop` lá dentro |
| `Do.showModalBottomSheet(...)` | `showModalBottomSheet` | o valor do `pop` lá dentro |
| `Do.showSnackBar(SnackBar(...))` | `ScaffoldMessenger.showSnackBar` | por que fechou: `action`, `timeout`, `swipe`, `dismiss`, `hide` ou `remove` |
| `Do.hideCurrentSnackBar()`, `Do.removeCurrentSnackBar()`, `Do.clearSnackBars()` | os métodos do `ScaffoldMessenger` | |
| `Do.showDatePicker(firstDate:, lastDate:, ...)` | `showDatePicker` | o dia como texto ISO 8601 (`'2026-12-04'`), ou `null` |
| `Do.showDateRangePicker(...)` | `showDateRangePicker` | `{"start": ..., "end": ...}`, ou `null` |
| `Do.showTimePicker(initialTime: '08:30', ...)` | `showTimePicker` | `'HH:mm'`, ou `null` |

```dart
final confirm = local<bool?>('confirm');

TextButton(
  onPressed: Do.showDialog(
    builder: (context) => AlertDialog(
      title: const Text('Delete the order?'),
      actions: [
        TextButton(onPressed: Do.pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: Do.pop(true), child: const Text('Delete')),
      ],
    ),
    into: confirm,
  ).then(Do.when(confirm, then: Do.showSnackBar(
    const SnackBar(content: Text('Deleted')),
  ))),
  child: const Text('Delete'),
)
```

Datas e horas são texto: `Do.showDatePicker(firstDate: '2026-01-01',
lastDate: '2026-12-31', into: day)` dá `'2026-12-04'`. Uma sequência
cancelada por `restart` ou pela saída da tela fecha o snack bar dela. Os
pickers usam o `MaterialLocalizations` do app.

## Guard de saída {#exit-guard}

Uma tela pode proteger trabalho não salvo:

```dart
final dirty = state('dirty', false);
final leave = local<bool?>('leave');

final Screen screen = Screen(
  id: 'shop/checkout_form',
  canPop: dirty.not(),
  onPopRequest: Do.pushNamed('/confirm-leave', into: leave)
      .then(Do.returns(leave.eq(true))),
  build: ...,
);
```

```json
{"canPop": {"$": "!dirty"},
 "on": {"popRequest": [
   {"do": "push", "route": "/confirm-leave", "as": "leave"},
   {"do": "return", "value": {"$": "leave == true"}}]}}
```

`canPop` é `true`, `false` ou uma expressão; só com `onPopRequest` ele
vale `false`. Enquanto for verdadeiro, o botão voltar fecha normalmente.
Quando for falso, o botão voltar do sistema e o `Navigator.maybePop`
rodam o `on.popRequest`, e a tela só fecha se ele terminar com
`Do.returns(true)`. Um segundo voltar enquanto o handler roda é ignorado.

- `Do.pop(value)` dentro do `on.popRequest` já fecha a tela com esse valor,
  o handler retorne `true` depois ou não.
- Quando o documento permite sair mas outro `PopScope` do app bloqueia, o
  `on.popRequest` não roda: quem decide é o app.
- `Do.pop` da própria tela e um `Navigator.pop` direto pulam o guard;
  `Do.maybePop` passa por ele.

## Cadeias entre os dois mundos {#chains-across-both-worlds}

A navegação se compõe entre o trama e o Flutter, e cada valor volta por
todos os `await`:

```text
(1) StartPage (Flutter)
      openTramaScreen(context, 'journey/offer', params: {...})
(2)   journey/offer (trama, vinda do servidor)
        Do.pushNamed('/flutter-details', arguments: {...}, into: details)
(3)     DetailsPage (Flutter, montada pelo onRoute)
          Navigator.push(... TramaScreen.document(localScreen) ...)
(4)       uma tela local (trama, montada com o DSL no app)
            Do.pop({...})
(3)     DetailsPage recebe e faz o pop: Navigator.pop(context, answer)
(2)   journey/offer recebe em `details` e faz o pop com ele: Do.pop(details)
(1) StartPage recebe de openTramaScreen
```

O [app de exemplo](https://github.com/arvidev/trama/tree/main/packages/trama_flutter/example)
do repositório roda exatamente essa cadeia.
