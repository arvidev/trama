---
title: Estado e expressões
description: Estado, params, env e locais; expressões escritas em Dart e avaliadas no dispositivo; Visibility, ForEach e funções.
---

# Estado e expressões

Uma tela tem quatro fontes de dados. Ler qualquer uma delas em Dart dá uma
**expressão** (`Expr<T>`): um valor tipado que a exportação escreve como
texto (`count + 1`) e o dispositivo avalia.

| Fonte | Declarada com | Quem escreve | Lida no JSON como |
|---|---|---|---|
| estado | `state('count', 0)` | a tela (ações, inputs) e o app | `count` |
| params | `param<String>('id')` | quem abre a tela | `params.id` |
| env | nada | o app | `env.user` |
| locais | `local<T>('r')` | uma sequência de passos | `r` |

## Estado {#state}

```dart
late final count = state('count', 0);
late final form = state('form', {'name': '', 'email': ''});
late final items = state<List<Map<String, Object?>>>('items', []);
```

`state(name, initial)` declara uma chave do estado da tela e devolve um
`StateRef<T>`. Só o estado pode mudar enquanto a tela está aberta. Três
coisas o escrevem:

- **uma ação**: `count.set(count + const .literal(1))`, ou um caminho
  dentro dele: `Do.set(form['name'], const .literal(''))`;
- **um input** com `bind:`: `TextField(bind: form.field<String>('name'))`.
  Digitar escreve o estado; uma escrita aparece no input;
- **o app**: `controller.write('count', 3)`.

Uma escrita reconstrói só os nós que leem um caminho sobreposto.
As coleções são substituídas, nunca alteradas no lugar:
`items.set(items.append(.literal({'id': 'n1', 'done': false})))`.

`ref['key']` lê um caminho como `Ref<Object?>`. `ref.field<T>('key')` o lê
com um tipo, para um input que o vincula.

Um estado que guarda dados pessoais ou um segredo recebe `sensitive: true`.
Observers, logs e DevTools passam a ver `[REDACTED]`:

```dart
late final password = state('password', '', sensitive: true);
```

## Params {#params}

```dart
late final orderId = param<String>('orderId'); // required
late final tab = param<int?>('tab'); // optional
late final accent = param<String?>('accent', type: PropType.color);

@override
List<ParamRef<Object?>> get params => [orderId, tab, accent];
```

O tipo vem de `T`; um `T` não anulável é obrigatório. Quem abre a tela os
passa: `Do.push(OrderScreen(), params: {'orderId': id})` ou
`TramaScreen('shop/order', params: {...})`. A exportação confere todo
`Do.push` do pacote com os params do seu destino. Params são somente
leitura: copie um para o estado em `onInit` se a tela precisar alterá-lo.
`sensitive: true` funciona como no estado.

## env {#env}

`env` são dados do app, somente leitura, que toda tela pode ler: o
usuário, o locale, feature flags.

```dart
Text('Hello, ${env['user']['name']}')
```

O app o define em `TramaFlutter(env: {...})` e pode alterá-lo enquanto
roda (`envListenable`). Um nó que lê `env` é reconstruído quando ele muda.
Veja [Dados do app: `env`](../app/flutter-and-trama.md#env).

## Locais {#locals}

`local<T>('name')` é um valor que vive só dentro da sequência de passos
que o preenche, como a resposta de uma requisição:

```dart
final r = local<HttpResult>('r');

Do.get(shopApi, '/cart', into: r).then(items.set(r.body.cast()))
```

Ler um local fora da sua sequência falha na exportação.

## Expressões em Dart {#expressions-in-dart}

| Dart | Expressão |
|---|---|
| `count + const .literal(1)`, `price * quantity` | aritmética |
| `count > const .literal(3)` | comparação |
| `a.eq(b)`, `a.neq(b)`, `a.isNull`, `a.isNotNull` | igualdade |
| `a.and(b)`, `a.or(b)`, `a.not()` | lógica |
| `note.orElse(const .literal('No note'))` | `note ?? 'No note'` |
| `when(cond, a, b)` | `cond ? a : b` |
| `'Total: $total'` | interpolação |
| `order['items']`, `items.at(const .literal(0))` | membro e índice; ler através de `null` dá `null` |
| `text.length`, `text.isEmpty`, `text.trim()`, `text.toUpperCase()`, `text.contains(x)` | funções de texto |
| `list.length`, `list.where(f)`, `list.map(f)`, `list.any(f)`, `list.firstWhere(f)`, `list.append(x)`, `list.removeAt(i)` | funções de lista, com lambdas Dart |
| `maxOf(a, b)`, `minOf(a, b)` | `max`, `min` |
| `invoke('sort', [list])` | qualquer função pelo nome |
| `value.cast<String?>()` | a mesma expressão com outro tipo Dart |

Regras:

- Uma constante onde se espera uma expressão é `.literal(x)`. Dentro de um
  contexto `const`, `const .literal(1)`.
- `==` em uma expressão lança erro na exportação: ele compararia objetos
  Dart. Use `.eq()`.
- Só `null` e `false` são falsos. `0`, `''` e `[]` são verdadeiros, então
  escreva `items.isNotEmpty` ou `count > const .literal(0)`.
- Uma expressão lida de um mapa tem o tipo `Object?`. Dê a ela um tipo com
  `.cast<T>()` ou `field<T>('key')` onde se espera um valor tipado.

A linguagem em si, as funções embutidas e os limites estão em
[Linguagem de expressões](./expressions.md).

## Mostrar e repetir {#showing-and-repeating}

```dart
Visibility(
  visible: items.isNotEmpty,
  replacement: const Text('The cart is empty'),
  child: const Text('Your cart'),
)

ForEach(
  items,
  (item) => CheckboxListTile(
    bind: item.field<bool>('done'),
    title: Text('${item['title']}'),
  ),
  key: (item) => item['id'],
)
```

- `Visibility` sem `replacement` escreve um `if` no filho: o nó existe só
  enquanto a condição é verdadeira.
- `ForEach` repete um nó para cada item. `key:` mantém o texto, o foco e a
  rolagem de cada linha quando a lista muda; o lint avisa quando falta.
  O item é um alias do seu caminho, então `bind: item.field<bool>('done')`
  escreve o item certo do estado.
- `ForEach.indexed(items, (item, i) => ...)` também dá o índice.
- Listas longas vão em um `ListView` lazy e carregam página por página com
  um [feed](./forms-and-lists.md#lists-in-pages).

## Funções {#functions}

Três jeitos, do mais simples:

1. **Um helper Dart.** Ele roda na exportação e embute a expressão onde é
   usado.

   ```dart
   Expr<bool> isLate(Ref<Object?> order) =>
       order['eta'].cast<num>() < const .literal(0);
   ```

2. **Uma `DocFunction`.** Ela é escrita uma vez no documento e chamada
   pelo nome, então uma expressão grande usada em muitos nós é guardada uma
   só vez.

   ```dart
   late final lineTotal = DocFunction<num>(
     'lineTotal',
     (Expr<num> price, Expr<num> quantity) => price * quantity,
   );

   Text('${lineTotal(price, quantity)}')
   ```

3. **Uma função do app**, para o que expressões não fazem: formatar
   dinheiro ou datas, traduzir. É um contrato: um `FunctionSpec` nos
   contratos, um helper para as telas e uma implementação no app.

   ```dart
   // contracts
   const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

   Expr<String> money(Value<num?> amount) =>
       invoke(formatMoney.name, [amount]);

   // screen
   Text('Total: ${money(price * quantity)}')

   // app, in buildTrama()
   ..function(FunctionDefinition(formatMoney, (args) {
     final amount = args.first;
     return amount is num ? '\$${amount.toStringAsFixed(2)}' : '';
   }))
   ```

   Funções do app devem ser puras e rápidas: elas rodam a cada rebuild dos
   nós que as usam. Liste o spec em `functions:` do `TramaCatalog`.
