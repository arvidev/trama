---
title: Expressões
description: A linguagem de expressões do trama, seus operadores, funções embutidas, erros e limites.
---

# Expressões

Uma expressão é uma string de uma linguagem pequena e sem efeitos
colaterais, compilada uma vez quando o documento é lido e avaliada sem
`eval` nem geração de código. Ela aparece como `{"$": "..."}` em props,
valores e argumentos, e como string simples em `if`, `for.each`, `for.key`,
`bind`, `set.path`, `if.when` e `functions`.

**Literais**

| Forma | Exemplo |
|---|---|
| números | `42`, `3.14` (sem expoente, sem ponto no início) |
| strings | `'text'` ou `"text"`, escapes `\n`, `\t`, `\'`, `\\` |
| interpolação | `'Total: ${total} items'` (qualquer expressão dentro de `${}`) |
| booleanos e null | `true`, `false`, `null` |
| listas | `[1, 2, count]` |
| mapas | `{id: 1, 'full name': name}` (as chaves são nomes ou strings simples) |
| lambdas | `x => x * 2`, `(a, b) => a + b`, `() => 0` |

**Acesso**

| Forma | Significado |
|---|---|
| `name` | um local, senão `state.name` |
| `state`, `env`, `params` | as raízes |
| `a.b`, `a[0]`, `a['key']`, `a[i]` | membro e índice; ler através de `null` dá `null`, e um índice fora do intervalo dá `null` |
| `list.length`, `text.length`, `map.length` | tamanhos (uma chave de mapa chamada `length` vence) |
| `f(x)`, `shop.money(x)` | chamadas: uma lambda local, depois uma função do documento, depois uma função registrada |

**Operadores**, da menor para a maior precedência:

| Precedência | Operadores | Notas |
|---|---|---|
| 1 | `c ? a : b` | associativo à direita |
| 2 | `??` | o lado esquerdo, a menos que seja `null` |
| 3 | `\|\|` | curto-circuito, dá um booleano |
| 4 | `&&` | curto-circuito, dá um booleano |
| 5 | `==` `!=` | igualdade profunda de listas e mapas |
| 6 | `<` `<=` `>` `>=` | números ou strings |
| 7 | `+` `-` | `+` soma números, concatena quando qualquer lado é string, junta duas listas |
| 8 | `*` `/` `%` | números; dividir por zero é um erro |
| 9 | `!` `-` (prefixo) | `!` nega a veracidade |
| 10 | `.` `[]` `()` | membro, índice, chamada |

**Veracidade.** Só `null` e `false` são falsos. `0`, `''` e `[]` são
verdadeiros: escreva `items.length > 0` ou `isNotEmpty(items)`.

**Texto dos valores.** A interpolação e `str()` mostram `null` como vazio e
um double inteiro sem casas decimais (`2.0` → `2`).

**Limites.** Aninhamento de até 128 níveis na leitura, chamadas de até 64
níveis de profundidade na avaliação, `range` de até 10.000 itens.

Na DSL, as expressões são valores Dart tipados (`Expr<T>`):
`count + const .literal(1)`, `count > const .literal(3)`, `when(c, a, b)`,
`a.eq(b)`, `a.and(b)`, `a.not()`, `a.orElse(b)`,
`list.where((x) => x['done'].cast())`, e interpolação em strings Dart
(`'$count taps'`). Veja [Estado e expressões](./state-and-expressions.md#expressions-in-dart).
`==` em uma `Expr` lança erro, porque compararia objetos Dart na hora de
gerar: use `.eq()`.

## Funções embutidas {#built-in-functions}

Registradas por `registry.use(coreFunctions)` (incluído em `coreWidgets` e
`materialComponents` no Flutter). As funções que recebem uma lista ou mapa
aceitam `null` como vazio. As lambdas recebem `(item)` ou `(item, index)`
onde indicado.

| Função | Assinatura | Exemplo → resultado |
|---|---|---|
| `str` | `str(x)` | `str(2.0)` → `'2'` |
| `upper` | `upper(text)` | `upper('ab')` → `'AB'` |
| `lower` | `lower(text)` | `lower('AB')` → `'ab'` |
| `trim` | `trim(text)` | `trim('  a ')` → `'a'` |
| `startsWith` | `startsWith(text, prefix)` | `startsWith('order-1', 'order')` → `true` |
| `endsWith` | `endsWith(text, suffix)` | `endsWith('a.png', '.png')` → `true` |
| `replace` | `replace(text, from, to)` | `replace('a-b-c', '-', '/')` → `'a/b/c'` |
| `split` | `split(text, separator)` | `split('a,b', ',')` → `['a', 'b']` |
| `join` | `join(list, separator?)` | `join(['a', 'b'], ', ')` → `'a, b'` |
| `contains` | `contains(textOrListOrMap, value)` | `contains(tags, 'new')`; para um mapa, confere a chave |
| `num` | `num(x)` | `num('3,5')` → `3.5`; se não for número → `null` |
| `int` | `int(x)` | `int('7.9')` → `7` |
| `round` | `round(x, digits?)` | `round(3.14159, 2)` → `3.14`; `round(2.5)` → `3` |
| `floor` | `floor(x)` | `floor(2.7)` → `2` |
| `ceil` | `ceil(x)` | `ceil(2.1)` → `3` |
| `abs` | `abs(x)` | `abs(-3)` → `3` |
| `min` | `min(a, b, ...)` ou `min(list)` | `min(3, 1, 2)` → `1` |
| `max` | `max(a, b, ...)` ou `max(list)` | `max([3, 1, 2])` → `3` |
| `clamp` | `clamp(x, low, high)` | `clamp(12, 0, 10)` → `10` |
| `len` | `len(textOrListOrMap)` | `len('abc')` → `3` |
| `isEmpty` | `isEmpty(textOrListOrMap)` | `isEmpty('')` → `true` |
| `isNotEmpty` | `isNotEmpty(textOrListOrMap)` | `isNotEmpty(items)` |
| `map` | `map(list, (item, index) => ...)` | `map(items, x => x.price)` |
| `filter` | `filter(list, (item, index) => ...)` | `filter(items, x => !x.done)` |
| `find` | `find(list, item => ...)` | `find(items, x => x.id == id)` → item ou `null` |
| `any` | `any(list, item => ...)` | `any(items, x => x.late)` |
| `all` | `all(list, item => ...)` | `all(items, x => x.paid)` |
| `sum` | `sum(list, item => ...?)` | `sum(items, x => x.price * x.qty)`; itens `null` são pulados |
| `sort` | `sort(list, item => key?)` | `sort(items, x => x.name)`; estável, `null` por último |
| `reverse` | `reverse(list)` | `reverse([1, 2])` → `[2, 1]` |
| `first` | `first(list)` | `first([])` → `null` |
| `last` | `last(list)` | `last([1, 2])` → `2` |
| `take` | `take(list, n)` | `take(items, 3)` |
| `skip` | `skip(list, n)` | `skip(items, 3)` |
| `range` | `range(end)` ou `range(start, end)` | `range(3)` → `[0, 1, 2]` |
| `keys` | `keys(map)` | `keys({a: 1})` → `['a']` |
| `values` | `values(map)` | `values({a: 1})` → `[1]` |
| `append` | `append(list, item)` | `append(items, newItem)` (uma lista nova) |
| `removeAt` | `removeAt(list, index)` | `removeAt(items, 0)` (uma lista nova; fora do intervalo → a mesma lista) |
| `put` | `put(map, key, value)` | `put(filters, 'page', 2)` (um mapa novo) |
| `merge` | `merge(a, b)` | `merge(defaults, overrides)` (um mapa novo, `b` vence) |

Coleções no estado são substituídas, nunca alteradas:
`{"do": "set", "path": "items", "value": {"$": "append(items, item)"}}`.

A DSL mapeia várias delas para membros parecidos com os do Dart:
`text.length`, `text.isEmpty`, `text.trim()`, `text.toUpperCase()`,
`text.contains(x)`, `list.where(f)`, `list.map(f)`, `list.any(f)`,
`list.every(f)`, `list.firstWhere(f)`, `list.append(x)`, `list.removeAt(i)`,
`maxOf(a, b)`, `minOf(a, b)`; qualquer outra é `invoke('sort', [list])`.

## Erros de expressão {#expression-errors}

- Um erro de sintaxe faz `TramaDocument.parse` lançar `TramaFormatException`
  com o caminho, como `invalid expression: unexpected ")" at position 7
  (at root.children[0].text)`. A exportação o reporta como `format`.
- Um erro de avaliação lança `ExpressionException` (`division by zero`,
  `operator "-" does not apply to string and number`, `unknown function
  "x"`, `cannot read "name" of number`).
  - Numa **prop**, o valor vira `null` e um `TramaError` do tipo
    `expression` (com `nodeId` e `source`) vai para `onError` e para os
    observers; o resto da tela continua funcionando.
  - Numa **ação**, o passo falha com `error.type == 'expression'`: seu
    `onError` executa, ou o erro é reportado e a sequência para.
- `tramaValidate` pega o que dá para saber sem executar:
  `unknown-identifier`, `unknown-function`, `function-arity`, `read-only` e
  `shadowed-function`.

## Limites {#limits}

Documentos e expressões vêm de um servidor, então todo limite é um erro com
mensagem, nunca um app travado nem um estouro de pilha:

| Limite | Valor | Quando excedido |
|---|---|---|
| aninhamento de um documento (nós, passos, listas e mapas) | `Protocol.maxDocumentDepth` = 256 | `TramaFormatException` (`nested deeper than 256 levels`) |
| aninhamento de uma expressão, `${...}` incluído | `ExprParser.maxNesting` = 128 | `ExpressionException` na leitura |
| literal inteiro | cabe num `int` | `ExpressionException` (`out of range`) |
| chamadas aninhadas de lambdas e funções do documento | `Evaluator.maxDepth` = 64 | `ExpressionException` |
| trabalho de uma avaliação | `EvaluationLimits.maxSteps` = 1.000.000 | `ExpressionException` (`over its budget`) |
| `range` | 10.000 itens | `ExpressionException` |
| `round(x, digits)` | `digits` de 0 a 15 | `ExpressionException` |
| `run` aninhado | `Protocol.maxRunDepth` = 64 | o passo `run` falha (`error.type` `action`) |

Um passo de avaliação é um nó avaliado; uma lista, mapa ou texto construído
por uma função ou por `+` custa o seu tamanho, então `map(range(10000), (i)
=> range(10000))` ou uma função do documento que chama a si mesma duas
vezes por nível falha em milissegundos. Aumente o orçamento do app inteiro
com `registry.evaluationLimits(const EvaluationLimits(maxSteps: 5000000))`.
A aritmética nunca produz NaN nem infinito (`num('1e308') * 10` falha, e
`num('NaN')` é `null`), um double inteiro funciona como índice de lista
(`items[4 / 2]`), e uma lambda não pode ser guardada no estado.

Uma sequência longa de passos cede o controle ao event loop a cada 256
passos, então até uma ação recursiva que se ramifica mantém o app
responsivo, e o `dispose` a cancela.
