---
title: Escrevendo telas
description: A DSL em Dart do trama, com widgets, estado, parâmetros, env, expressões, listas, reuso e funções.
---

# Escrevendo telas

As telas são escritas com `package:trama/widgets.dart`, uma DSL em Dart
pura com os nomes do Flutter. Rodar uma tela não desenha nada: ela monta
um documento, que o `trama export` grava como JSON e que o app renderiza
com os próprios widgets.

## A tela {#the-screen}

```dart
import 'package:trama/widgets.dart';

final orderId = param<String>('orderId');
final loading = state('loading', false);

final screen = Screen(
  id: 'shop/order',
  params: [orderId],
  onInit: Do.set(loading, true),
  on: {'refresh': Do.set(loading, true)},
  build: () => Text('Order $orderId'),
);
```

| Parâmetro do `Screen` | O que é |
|---|---|
| `id` | `namespace/caminho`, letras minúsculas, dígitos, `_` e `-` |
| `params` | os parâmetros que a tela recebe (`param<T>(...)`) |
| `state` | chaves de estado a manter no documento mesmo que o `build` nunca as leia |
| `shared` | chaves de estado que a tela aceita de um `TramaSharedState` (veja [estado compartilhado](../integrate.md#13-shared-state-between-fragments)) |
| `onInit` | a ação que roda logo depois do primeiro frame |
| `on` | handlers de eventos do app, por nome, executados por `controller.dispatch(name, data)` |
| `canPop`, `onPopRequest` | a proteção de saída (veja [Navegação](./navigation.md#exit-guard)) |
| `build` | o widget raiz |

O `trama export` lê o `final screen` de nível superior de cada arquivo de
`lib/screens/` (ou `lib/trama/screens/`). Um estado usado no `build` entra
no documento automaticamente.

## Widgets {#widgets}

As classes de widget seguem o Flutter:

- o nome da classe em lower camel case é o `type` do nó (`FilledButton`
  vira `filledButton`);
- os parâmetros do construtor são as props, com os mesmos nomes e valores
  (`mainAxisAlignment: .center`, `padding: const .all(16)`);
- um callback é um evento sem o `on` (`onPressed` vira `pressed`) e
  recebe uma `Action`;
- um construtor nomeado é uma `variant` (`FilledButton.tonal(...)` vira
  `"variant": "tonal"`);
- um parâmetro `Widget` é um slot com o mesmo nome (`leading`, `title`), e
  uma `List<Widget>` é um slot de lista (`actions`);
- `key: const Key('pay')` vira o id do nó `"id": "pay"`, usado pelos
  testes e pelos passos que chamam um método do nó.

```dart
Scaffold(
  appBar: AppBar(title: const Text('Orders')),
  body: ListView(children: [
    ListTile(
      leading: const Icon(Icons.receipt),
      title: const Text('Order #12'),
      onTap: Do.pushNamed('/orders/12'),
    ),
  ]),
  floatingActionButton: FloatingActionButton(
    onPressed: Do.emit('order.new'),
    child: const Icon(Icons.add),
  ),
)
```

A lista de componentes com props, eventos e slots está na
[referência de componentes](../reference/components.md). Os componentes
do seu app são escritos do mesmo jeito, com uma classe da DSL dos seus
contratos (veja [Criar um componente](../by-hand/component.md)).

:::tip Arquivos híbridos
A DSL e o Flutter compartilham nomes (`Text`, `Column`, `Key`). Um
arquivo do app que usa os dois importa a DSL com prefixo:
`import 'package:trama/widgets.dart' as dsl;`. A regra de lint
`dsl_import_needs_prefix` adiciona o prefixo para você.
:::

## Estado {#state}

```dart
final count = state('count', 0);
final form = state('form', {'name': '', 'email': ''});
final items = state<List<Map<String, Object?>>>('items', []);
```

`state(name, initial)` declara uma chave do estado da tela e devolve uma
referência tipada (`StateRef<T>`). O estado é a única parte do documento
em que a tela escreve:

- com uma ação: `Do.set(count, count + 1)`, ou um caminho dentro dele:
  `Do.set(form['name'], '')`;
- com `bind:` em um campo de entrada: `TextField(bind:
  form.field<String>('name'))`, `Checkbox(bind: accepted)`; digitar
  escreve no estado, e uma escrita aparece no campo (`ref['key']` lê um
  caminho como `Ref<Object?>`, `ref.field<T>('key')` como um `Ref<T>`
  tipado ao qual um campo pode se vincular);
- a partir do app: `controller.write('count', 3)`.

Uma escrita notifica só os nós que leem um caminho sobreposto. As
coleções são substituídas, nunca alteradas no lugar: `Do.set(items,
items.append(item))`.

Um estado que guarda dado pessoal ou segredo recebe `sensitive: true`:

```dart
final password = state('password', '', sensitive: true);
```

A tela lê e escreve nele normalmente. O documento o lista em
`"sensitive"`, e observers, logs e o inspector veem `[REDACTED]` em toda
escrita dentro dele (veja [Dados pessoais fora das
observações](./flutter-app.md#redaction)).

`local<T>('name')` é um valor que vive só na sequência de passos que o
preenche, como o resultado de uma requisição (`into: response`). Lê-lo
fora dessa sequência falha na geração.

## Parâmetros e env {#params-and-env}

```dart
final orderId = param<String>('orderId');     // required string
final tab = param<int?>('tab');               // optional integer
final accent = param<String?>('accent', type: PropType.color);
```

O tipo vem do `T` (`String`, `int`, `num`, `bool`, `List`, `Map`, senão
`any`), e um `T` não nulo é obrigatório. Quem abre a tela passa os
valores (`Do.push(screen, params: {...})`, `TramaScreen(id, params:
...)`); a sessão os confere ao abrir, e a exportação confere cada `push`
do pacote. Os parâmetros são somente leitura: copie um para o estado no
`onInit` quando a tela precisar alterá-lo.

`param<String>('pin', sensitive: true)` marca um parâmetro como dado
pessoal ou segredo: a declaração ganha `"sensitive": true` e os observers
veem `[REDACTED]` no lugar do valor.

O `env` são dados do app, somente leitura, que toda tela lê: o usuário, o
locale, as feature flags.

```dart
Text('Hello, ${env['user']['name']}')
```

O app o define em `TramaFlutter(env: {...})`, `TramaScreen(env: {...})`
ou `controller.setEnv(...)`, e o muda com o app rodando por
`TramaFlutter(envListenable: ...)` (o usuário depois do login): ler `env`
num nó o reconstrói quando o valor muda, como ler um estado. Uma tela
aberta por outra tela começa com o `env` da que a abriu. Veja
[`env` que muda](../integrate.md#env-that-changes).

## Expressões {#expressions}

Ler um estado, um parâmetro, o `env` ou um local dá uma `Expr<T>`: um
valor tipado que a DSL transforma em uma expressão do protocolo,
avaliada no dispositivo.

| Dart | Expressão |
|---|---|
| `count + 1`, `price * qty`, `total / 2` | aritmética com números |
| `count > 3`, `a <= b` | comparações |
| `a.eq(b)`, `a.neq(b)` | igualdade (`==` em uma `Expr` lança erro: compararia objetos Dart durante a geração) |
| `a.and(b)`, `a.or(b)`, `a.not()` | lógica |
| `a.orElse(b)` | `a ?? b` |
| `when(cond, a, b)` | `cond ? a : b` |
| `'Total: $total'` | interpolação (`'Total: ${total}'`) |
| `order['items'][0]['name']` | membro e índice; ler através de `null` dá `null` |
| `text.length`, `text.isEmpty`, `text.isNotEmpty`, `text.trim()`, `text.toUpperCase()`, `text.contains(x)` | funções de texto |
| `list.length`, `list.where(f)`, `list.map(f)`, `list.any(f)`, `list.every(f)`, `list.firstWhere(f)`, `list.append(x)`, `list.removeAt(i)` | funções de lista, com lambdas do Dart |
| `maxOf(a, b)`, `minOf(a, b)` | `max`, `min` |
| `invoke('sort', [list])` | qualquer função embutida ou função do app |
| `value.cast<String?>()` | a mesma expressão, tipada como `T` |

Só `null` e `false` são falsos: `0`, `''` e `[]` são verdadeiros, então
escreva `items.isNotEmpty` ou `count > 0`. A linguagem, suas funções
embutidas e seus limites estão em [Expressões](./expressions.md).

## Mostrar e repetir {#showing-and-repeating}

```dart
Visibility(
  visible: cart.isNotEmpty,
  child: const Text('Your cart'),
  replacement: const Text('The cart is empty'),
)

ForEach(
  orders,
  (order) => ListTile(title: Text('${order['number']}')),
  key: (order) => order['id'],
)

ForEach.indexed(steps, (step, i) => Text('${i + 1}. ${step['text']}'))
```

- `Visibility` sem `replacement` (nem as props `maintain`) escreve um
  `if` no filho: o nó só existe enquanto a condição for verdadeira. Com
  um `replacement`, é o componente `visibility`, que mostra um ou o
  outro.
- `ForEach` repete um nó para cada item; `key:` dá a cada item uma
  identidade estável, e assim as linhas mantêm texto, foco e rolagem
  quando a lista muda. Sem ele, o lint avisa (`missing_foreach_key`). O
  item é um alias do seu caminho: `Checkbox(bind:
  task.field<bool>('done'))` escreve no item certo do estado.
- Listas longas vão em um `ListView` preguiçoso (ou `GridView`,
  `SliverList`) e paginam com um [feed](./forms-and-lists.md#lists-in-pages).

## Reaproveitando partes de uma tela {#reusing-parts-of-a-screen}

**Um `StatelessWidget`** agrupa widgets, como no Flutter. Ele é expandido
no lugar onde é usado:

```dart
final class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key});

  final Object price;

  @override
  Widget build(BuildContext context) =>
      Text('\$$price', style: const TextStyle.token('titleMedium'));
}
```

**Uma função auxiliar** que devolve um widget ou uma ação funciona do
mesmo jeito. Auxiliares compartilhados por várias telas ficam em um
arquivo cujo nome começa com `_` (`lib/screens/_parts.dart`), que não é
uma tela.

**Templates.** O protocolo tem `templates` (um nó definido uma vez e
instanciado com `use`/`with`). A DSL não precisa deles: a exportação avisa
sobre subárvores repetidas de 300 bytes ou mais (`repeated-subtree`), e a
solução é um `ForEach`, uma ação nomeada ou uma função do documento.

**Slots de builder.** Um builder do Flutter vira um template com locais:
`LayoutBuilder(builder: (context, constraints) => ...)` lê `constraints`
no dispositivo.

## Componentes que um app antigo pode não ter {#components-that-an-older-app-may-lack}

```dart
Fallback(
  child: ShopRating(value: 4),
  fallback: const Text('4 / 5'),
)
```

Um app que conhece `shop.rating` o mostra; um app lançado antes dele
mostra o fallback, e a tela não exige o componente. Veja
[Compatibilidade](./compatibility.md).

## Partes carregadas depois e partes nativas {#parts-loaded-later-and-native-parts}

```dart
Defer(
  source: 'promo/banner',
  params: {'placement': 'home'},
  placeholder: const SizedBox(height: 120),
  error: const SizedBox.shrink(),
)

HostSlot(name: 'promo', child: const Text('No offers today'))
```

- `Defer` preenche um buraco com outra tela (de qualquer namespace) depois
  que a tela abre: um banner de outro time, uma seção lenta. O filho tem
  estado e parâmetros próprios, segue o `env` do pai e navega com o
  navigator dele.
- `HostSlot` é um lugar que a página Flutter que mostra a tela preenche
  com um widget próprio (`TramaScreen(hostSlots: {...})`), com um filho
  para quando ela não entrega nada.

## Funções {#functions}

Três jeitos, do mais simples:

1. **Um helper Dart que devolve uma expressão.** Ele roda na geração e
   expande a expressão onde é usado.

   ```dart
   Expr<bool> isLate(Ref<Object?> order) => order['eta'].cast<num>() < 0;
   ```

2. **Uma `DocFunction`**, escrita uma vez no documento e chamada pelo
   nome, de modo que uma expressão grande repetida em muitos nós é
   guardada uma só vez. O corpo é uma função Dart com até seis parâmetros
   tipados; ela enxerga só os próprios parâmetros, as raízes e outras
   funções.

   ```dart
   final lineTotal = DocFunction<num>(
     'lineTotal',
     (Expr<num> price, Expr<num> quantity) => price * quantity,
   );

   Text('${lineTotal(item['price'], item['quantity'])}')
   ```

3. **Uma função do app**, para o que a linguagem de expressões não
   consegue fazer: formatar dinheiro e datas, traduções. Três arquivos,
   como qualquer contrato:

   ```dart
   // contracts.dart: the spec, listed in functions: of the TramaCatalog
   const moneySpec = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

   // widgets.dart: the DSL helper
   Expr<String> money(Object amount) => invoke(moneySpec.name, [amount]);

   // app/lib/trama/host.dart: the implementation
   ..function(FunctionDefinition(moneySpec, (args) {
     final amount = args.first;
     return amount is num ? '\$${amount.toStringAsFixed(2)}' : '';
   }))
   ```

   Depois é só `Text('Total: ${money(total)}')`. As funções do app devem
   ser puras e rápidas: elas rodam a cada rebuild dos nós que as usam.

## Tokens de tema {#theme-tokens}

As cores aceitam `#RRGGBB`, `#AARRGGBB` ou um token do tema; os textos
aceitam um papel de tipografia:

```dart
Container(
  padding: const .all(16),
  decoration: const BoxDecoration(
    color: Color.token('surfaceContainer'),
    borderRadius: BorderRadius.circular(12),
  ),
  child: const Text(
    'Spring offer',
    style: TextStyle.token('headlineMedium', color: Color.token('primary')),
  ),
)
```

O `trama_components` resolve todos os tokens de `ColorScheme` e
`TextTheme` do Material 3 (no claro e no escuro); o `TramaTheme`
adiciona ou sobrescreve tokens como `brand.accent`. Veja
[Componentes](./components.md#theme-tokens).

## Eventos e ciclo de vida {#events-and-lifecycle}

- `onInit` roda uma vez, logo depois do primeiro frame em que a tela é
  mostrada (então pode navegar, emitir eventos ou usar o `BuildContext`
  em uma ação do app).
- `on: {'name': action}` trata `controller.dispatch('name', data)` vindo
  do app; os dados são o `event` dentro do handler.
- `on: {'dispose': action}` roda quando a tela sai.

## O que a DSL recusa {#what-the-dsl-refuses}

A DSL confere cada tela durante a geração e lança uma `AuthorException`
com uma mensagem para, entre outros casos: `==` em uma expressão; um
widget cujas props, eventos ou slots não batem com o spec; um `push` cujos
parâmetros não batem com a tela de destino; um local lido fora da
sequência que o preencheu; `into` em um passo sem resultado; `onError`,
`whenComplete` ou `into` duas vezes no mesmo passo; `policy` ou
`debounce` dentro de uma sequência; um `ActionError` usado fora do seu
`onError`; um id de tela inválido; um caminho de requisição que sai do
seu serviço. O `trama export` e o `trama dev` mostram o erro com o
arquivo da tela.
