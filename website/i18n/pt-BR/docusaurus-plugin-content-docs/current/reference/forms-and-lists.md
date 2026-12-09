---
title: Formulários e listas
description: Formulários com validadores, campos vinculados ao estado, listas com chaves e listas carregadas página por página com feeds.
---

# Formulários e listas

Os campos escrevem o estado sozinhos, um `Form` valida todos juntos, e
uma lista desenha um nó por item, carregada de uma vez ou página por
página. Esta página vai de um campo só até uma lista que carrega enquanto
o usuário rola.

## Campos vinculados ao estado {#inputs-bound-to-the-state}

Os campos de entrada aceitam `bind:`, um caminho do estado que eles leem e
escrevem. Nos exemplos desta página, as linhas `late final` são campos da
classe da tela e os widgets vão no `build()` dela:

```dart
late final email = state('email', '');
late final accepted = state('accepted', false);
late final size = state<String?>('size', null);

Column(children: [
  TextField(bind: email, decoration: const InputDecoration(labelText: 'E-mail')),
  CheckboxListTile(bind: accepted, title: const Text('I accept the terms')),
  DropdownButton(
    bind: size,
    items: const [
      DropdownMenuItem(value: .literal('S'), child: Text('Small')),
      DropdownMenuItem(value: .literal('L'), child: Text('Large')),
    ],
  ),
])
```

Digitar escreve no estado, e uma escrita no estado aparece no campo no
próximo frame. Um `StateMiddleware` do app pode normalizar (uma máscara)
ou vetar a escrita; o campo mostra o que o estado guarda depois disso.
`TextField`, `Checkbox`, `Switch`, `Slider`, `Radio` (dentro de um
`RadioGroup`), os chips, `DropdownButton`, `DropdownMenu`,
`SegmentedButton`, `NavigationBar`, `TabBar` e outros aceitam `bind`; a
[referência de componentes](./components.md#the-catalog) diz o que cada um
vincula.

## Formulários e validadores {#forms-and-validators}

`Form`, `FormField`, `TextFormField`, `DropdownButtonFormField`,
`DropdownMenuFormField` e `InputDatePickerFormField` aceitam os
parâmetros do Flutter. O `validator` é uma função sobre o valor, escrita
como expressão: devolve o texto do erro, ou `null` quando o valor é
válido. Ele pode ler o estado, então um campo pode conferir outro. A key
do `Form` o nomeia para seus métodos, como um `GlobalKey<FormState>` faz
no Flutter:

```dart
const auth = ServiceSpec('auth');
late final email = state('email', '');
late final serverError = state<String?>('serverError', null);
late final ok = local<bool?>('ok');
const signup = Key('signup');

Form(
  key: signup,
  child: Column(children: [
    TextFormField(
      bind: email,
      decoration: const InputDecoration(labelText: 'E-mail'),
      validator: (value) => when(
        value.cast<String?>().trim().isEmpty,
        const .literal('Enter the e-mail'),
        const .literal(null),
      ),
    ),
    FilledButton(
      onPressed: Do.method(signup, 'validate', const {}, ok).then(
        Do.when(
          ok,
          then: Do.post(auth, '/users', body: .literal({'email': email}))
              .onError((e) => serverError.set(e.message)),
        ),
      ),
      child: const Text('Create account'),
    ),
  ]),
)
```

```json
{"type": "form", "id": "signup", "children": [{"type": "column", "children": [
  {"type": "textFormField", "bind": "email",
   "decoration": {"labelText": "E-mail"},
   "validator": {"$": "trim(value) == '' ? 'Enter the e-mail' : null"}},
  {"type": "filledButton", "on": {"pressed": [
    {"do": "validate", "target": "signup", "as": "ok"},
    {"do": "if", "when": "ok", "then": [
      {"do": "fetch", "service": "auth", "method": "POST", "path": "/users",
       "body": {"email": {"$": "email"}},
       "onError": [{"do": "set", "path": "serverError", "value": {"$": "error.message"}}]}]}]},
   "children": [{"type": "text", "data": "Create account"}]}]}]}
```

- Os métodos do `FormState` (`validate`, `save`, `reset`, `clearError`)
  são métodos do nó `form`, e os do `FormFieldState` são métodos de cada
  campo, chamados com `Do.method(key, name, args, into)`. O `validate`
  devolve se todos os valores são válidos.
- `autovalidateMode` aceita os valores do Flutter (`disabled`, `always`,
  `onUserInteraction`, `onUserInteractionIfError`, `onUnfocus`), no
  formulário ou em um campo.
- Erros do servidor chegam a um campo por `forceErrorText`
  (`forceErrorText: serverErrors['email'].asText`). Um envio que os limpa e
  valida na mesma sequência (`serverErrors.set(const .literal({}))` e depois
  `Do.method(form, 'validate', ...)`) funciona: o `validate` vê o que os
  passos anteriores escreveram, como todo passo.
- `reset` traz de volta o valor que o campo tinha quando apareceu.
- `FormField` envolve qualquer componente: o filho dele é um template com
  o local `field` (`value`, `errorText`, `hasError`, `isValid`), e um
  filho vinculado ao mesmo caminho altera o valor do campo.

```json
{"type": "formField", "bind": "terms",
 "validator": {"$": "value == true ? null : 'Accept the terms'"},
 "children": [{"type": "checkboxListTile", "bind": "terms",
   "isError": {"$": "field.hasError"},
   "slots": {"subtitle": {"type": "text", "if": "field.hasError",
     "data": {"$": "field.errorText"}}}}]}
```

`Form` e `FormField` também vêm com `widgetComponents`, então os campos
de um design system participam de um formulário ao serem envolvidos em um
`FormField`.

## As regras de um formulário para o back-end {#the-rules-of-a-form-for-the-backend}

`trama export --form-schemas <dir>` grava, para cada `Form` de cada tela,
um JSON Schema (Draft 2020-12) dos valores dos seus campos, para o
back-end conferir o payload com as mesmas regras do app:
`<dir>/<screen id>/<form id>.schema.json` (`form1`, `form2`... para um
formulário sem `Key`).

```bash
trama export --out build/trama --form-schemas build/forms
```

Para o formulário `signup` acima ele grava (resumido):

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Form \"signup\" of shop/signup",
  "type": "object",
  "properties": {
    "email": {
      "type": "string",
      "pattern": "\\S",
      "x-trama-rules": [
        {"message": "Enter the e-mail", "invalidWhen": "trim(value) == ''", "translated": true}
      ]
    }
  },
  "required": ["email"],
  "x-trama-screen": "shop/signup",
  "x-trama-form": "signup"
}
```

- Uma propriedade por caminho de estado que um campo vincula
  (`address.city` vira objetos aninhados). Campos dentro de um `ForEach`
  ou de outro `Form` não fazem parte do formulário.
- O `type` vem do campo (`textFormField` é texto) ou do valor inicial do
  estado; um valor inicial `null` aceita `null`. `enum` lista os valores
  constantes dos itens de um dropdown; `maxLength` vem da prop.
- Cada regra de um `validator` (`test ? 'message' : ...`) vira palavras
  do JSON Schema quando o teste só lê `value`: vazio (`isEmpty`, `trim`,
  `== ''`), `== null`, tamanhos, comparações de um campo numérico,
  igualdade, `contains`, `startsWith` e `endsWith` com um texto
  constante, combinados com `!`, `&&` e `||`.
- Um campo cujas regras recusam um valor vazio ou `null` é `required`, a
  não ser que esteja sob um `if` (`x-trama-if` traz a condição).
- `x-trama-rules` lista cada regra com a mensagem, o teste que a faz
  falhar e `translated`. Uma regra que lê outro estado (a confirmação de
  uma senha) ou outra função fica com `"translated": false`: o back-end a
  implementa. `x-trama-validator` guarda a expressão inteira.

Para aproveitar ao máximo, escreva validadores sobre `value` com as
funções acima e envie os valores pelos caminhos que os campos vinculam
(`body: .literal({'email': email})`).

## Listas com chaves {#lists-with-keys}

```dart
ListView(children: [
  ForEach(
    tasks,
    (task) => CheckboxListTile(bind: task.field<bool>('done'), title: Text('${task['title']}')),
    key: (task) => task['id'],
  ),
])
```

- `ListView`, `GridView`, `PageView`, `SliverList` e `SliverGrid` são
  preguiçosos: os itens são construídos sob demanda.
- `key:` mantém o estado de cada item (texto, foco, rolagem) quando itens
  são adicionados, removidos ou movidos. Uma chave que não lê nem o item
  nem o índice vira o aviso `duplicate-item-key` da exportação.
- Uma escrita em um campo de um item reconstrói só esse item, mas o nó
  que contém o `ForEach` expande a lista inteira de novo: o custo é
  linear no número de itens (cerca de 1 ms a mais por tecla com 5.000
  itens em um build de debug). Pagine coleções muito longas.

## Listas em páginas {#lists-in-pages}

Uma lista que vem de um serviço página por página é um `feed`. O `load`
dele escreve a ação de **uma** página; a sessão cuida do resto: de onde
continuar, nunca pedir duas vezes ao mesmo tempo, respostas atrasadas,
itens repetidos, o fim.

```dart
const shop = ServiceSpec('shop.api');

late final orders = feed<Map<String, Object?>>(
  'orders',
  by: .cursor,
  key: (order) => order['id'],
  load: (page) {
    final r = local<HttpResult>('r');
    return Do.get(shop, '/orders',
            query: {'cursor': page.cursor, 'limit': page.size}, into: r)
        .then(Do.returns(.literal({'items': r.body['data'], 'next': r.body['next']})));
  },
);

RefreshIndicator(
  onRefresh: orders.refresh(),
  child: ListView(
    feed: orders,
    empty: const Center(child: Text('No orders')),
    children: [
      ForEach(orders.items, (order) => ListTile(title: Text('${order['number']}')),
          key: (order) => order['id']),
    ],
  ),
)
```

| Parâmetro do `feed(...)` | O que é |
|---|---|
| `by` | `.cursor` (a página recebe `page.cursor`, o `next` da página anterior; um `next` `null` é o fim), `.page` (`page.page`, a partir de `firstPage`) ou `.offset` (`page.offset`, quantos itens já vieram) |
| `load` | a ação de uma página, terminando com `Do.returns`: `{'items': [...], 'next': cursor}` com `.cursor`; `{'items': [...]}` ou a lista com `.page` e `.offset`, opcionalmente com `total` ou `hasMore` (uma página menor que `pageSize` é o fim) |
| `pageSize` | quantos itens uma página pede (`page.size`), 20 por padrão |
| `key` | a identidade de um item, para descartar os repetidos |
| `args` | mais argumentos, avaliados a cada pedido de página (`page.arg('status')`): dois feeds podem compartilhar um serviço com filtros diferentes. Viram parâmetros da ação da página, então uma chave não pode ter o nome de um estado da tela (`args: {'filter': category}`, não `{'category': category}`) |
| `firstPage` | o número da primeira página, com `.page` |
| `autoload` | se a primeira página carrega quando uma lista vinculada ao feed aparece (`true` por padrão) |

- `orders.items`, `orders.status` (`idle`, `loading`, `ready`,
  `loadingMore`, `refreshing`, `error`, `moreError`), `orders.end`,
  `orders.error`, `orders.next` e `orders.total` leem o estado dele.
- `orders.loadMore()` e `orders.refresh()` são as ações dele. Chame
  `refresh` quando um filtro mudar (com `debounce` em um campo de busca).
- `ListView`, `GridView`, `PageView`, `SliverList` e `SliverGrid` aceitam
  `feed:`: a próxima página carrega perto do fim da lista, e os slots
  `loading`, `error`, `empty`, `end`, `loadingMore` e `moreError` aparecem
  conforme o status. Sem eles, o `materialComponents` mostra um indicador
  de progresso e um botão de tentar de novo.
- Um `RefreshIndicator` cujo `onRefresh` é `orders.refresh()` mantém o
  spinner até a nova primeira página chegar.
- As requisições dentro do `load` são tratadas pelo feed: uma falha da
  primeira página vira o status `error`, de uma página seguinte
  `moreError`, cada um com opção de tentar de novo. Um `refresh` que falha
  num feed que já tem itens os mantém: o status volta a `ready` e `error`
  guarda a falha, para a tela avisar com
  `Visibility(visible: orders.error.isNotNull.and(orders.status.eq(const .literal('ready'))), ...)`.
