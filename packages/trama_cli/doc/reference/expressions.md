---
title: Expressions
description: The expression language of trama, its operators, built-in functions, errors and limits.
---

# Expressions

An expression is a string of a small, side-effect-free language, compiled
once when the document is parsed and evaluated without `eval` or code
generation. It appears as `{"$": "..."}` in props, values and arguments, and
as a plain string in `if`, `for.each`, `for.key`, `bind`, `set.path`,
`if.when` and `functions`.

**Literals**

| Form | Example |
|---|---|
| numbers | `42`, `3.14` (no exponent, no leading dot) |
| strings | `'text'` or `"text"`, escapes `\n`, `\t`, `\'`, `\\` |
| interpolation | `'Total: ${total} items'` (any expression inside `${}`) |
| booleans and null | `true`, `false`, `null` |
| lists | `[1, 2, count]` |
| maps | `{id: 1, 'full name': name}` (keys are names or plain strings) |
| lambdas | `x => x * 2`, `(a, b) => a + b`, `() => 0` |

**Access**

| Form | Meaning |
|---|---|
| `name` | a local, else `state.name` |
| `state`, `env`, `params` | the roots |
| `a.b`, `a[0]`, `a['key']`, `a[i]` | member and index; reading through `null` gives `null`, an index out of range gives `null` |
| `list.length`, `text.length`, `map.length` | sizes (a map key called `length` wins) |
| `f(x)`, `shop.money(x)` | calls: a local lambda, then a document function, then a registered function |

**Operators**, from lowest to highest precedence:

| Precedence | Operators | Notes |
|---|---|---|
| 1 | `c ? a : b` | right associative |
| 2 | `??` | the left side unless it is `null` |
| 3 | `\|\|` | short-circuit, gives a boolean |
| 4 | `&&` | short-circuit, gives a boolean |
| 5 | `==` `!=` | deep equality of lists and maps |
| 6 | `<` `<=` `>` `>=` | numbers or strings |
| 7 | `+` `-` | `+` adds numbers, concatenates when either side is a string, joins two lists |
| 8 | `*` `/` `%` | numbers; dividing by zero is an error |
| 9 | `!` `-` (prefix) | `!` negates truthiness |
| 10 | `.` `[]` `()` | member, index, call |

**Truthiness.** Only `null` and `false` are false. `0`, `''` and `[]` are
true: write `items.length > 0` or `isNotEmpty(items)`.

**Text of values.** Interpolation and `str()` show `null` as empty and an
integral double without decimals (`2.0` → `2`).

**Limits.** Nesting up to 128 levels when parsing, calls up to 64 levels
deep when evaluating, `range` up to 10,000 items.

In the DSL, expressions are typed Dart values (`Expr<T>`):
`count + const .literal(1)`, `count > const .literal(3)`, `when(c, a, b)`,
`a.eq(b)`, `a.and(b)`, `a.not()`, `a.orElse(b)`,
`list.where((x) => x['done'].cast())`, and interpolation in Dart strings
(`'$count taps'`). See [State and expressions](./state-and-expressions.md#expressions-in-dart). `==` on an `Expr` throws, because it would compare
Dart objects at generation time: use `.eq()`.

## Built-in functions {#built-in-functions}

Registered by `registry.use(coreFunctions)` (included in `coreWidgets` and
`materialComponents` in Flutter). Functions that take a list or map accept
`null` as empty. Lambdas receive `(item)` or `(item, index)` where noted.

| Function | Signature | Example → result |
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
| `contains` | `contains(textOrListOrMap, value)` | `contains(tags, 'new')`; for a map, checks the key |
| `num` | `num(x)` | `num('3,5')` → `3.5`; not a number → `null` |
| `int` | `int(x)` | `int('7.9')` → `7` |
| `round` | `round(x, digits?)` | `round(3.14159, 2)` → `3.14`; `round(2.5)` → `3` |
| `floor` | `floor(x)` | `floor(2.7)` → `2` |
| `ceil` | `ceil(x)` | `ceil(2.1)` → `3` |
| `abs` | `abs(x)` | `abs(-3)` → `3` |
| `min` | `min(a, b, ...)` or `min(list)` | `min(3, 1, 2)` → `1` |
| `max` | `max(a, b, ...)` or `max(list)` | `max([3, 1, 2])` → `3` |
| `clamp` | `clamp(x, low, high)` | `clamp(12, 0, 10)` → `10` |
| `len` | `len(textOrListOrMap)` | `len('abc')` → `3` |
| `isEmpty` | `isEmpty(textOrListOrMap)` | `isEmpty('')` → `true` |
| `isNotEmpty` | `isNotEmpty(textOrListOrMap)` | `isNotEmpty(items)` |
| `map` | `map(list, (item, index) => ...)` | `map(items, x => x.price)` |
| `filter` | `filter(list, (item, index) => ...)` | `filter(items, x => !x.done)` |
| `find` | `find(list, item => ...)` | `find(items, x => x.id == id)` → item or `null` |
| `any` | `any(list, item => ...)` | `any(items, x => x.late)` |
| `all` | `all(list, item => ...)` | `all(items, x => x.paid)` |
| `sum` | `sum(list, item => ...?)` | `sum(items, x => x.price * x.qty)`; `null` items are skipped |
| `sort` | `sort(list, item => key?)` | `sort(items, x => x.name)`; stable, `null` last |
| `reverse` | `reverse(list)` | `reverse([1, 2])` → `[2, 1]` |
| `first` | `first(list)` | `first([])` → `null` |
| `last` | `last(list)` | `last([1, 2])` → `2` |
| `take` | `take(list, n)` | `take(items, 3)` |
| `skip` | `skip(list, n)` | `skip(items, 3)` |
| `range` | `range(end)` or `range(start, end)` | `range(3)` → `[0, 1, 2]` |
| `keys` | `keys(map)` | `keys({a: 1})` → `['a']` |
| `values` | `values(map)` | `values({a: 1})` → `[1]` |
| `append` | `append(list, item)` | `append(items, newItem)` (a new list) |
| `removeAt` | `removeAt(list, index)` | `removeAt(items, 0)` (a new list; out of range → the same list) |
| `put` | `put(map, key, value)` | `put(filters, 'page', 2)` (a new map) |
| `merge` | `merge(a, b)` | `merge(defaults, overrides)` (a new map, `b` wins) |

Collections in state are replaced, never mutated:
`{"do": "set", "path": "items", "value": {"$": "append(items, item)"}}`.

The DSL maps several of them to Dart-like members: `text.length`,
`text.isEmpty`, `text.trim()`, `text.toUpperCase()`, `text.contains(x)`,
`list.where(f)`, `list.map(f)`, `list.any(f)`, `list.every(f)`,
`list.firstWhere(f)`, `list.append(x)`, `list.removeAt(i)`,
`maxOf(a, b)`, `minOf(a, b)`; any other is `invoke('sort', [list])`.

## Expression errors {#expression-errors}

- A syntax error makes `TramaDocument.parse` throw `TramaFormatException`
  with the path, such as `invalid expression: unexpected ")" at position 7
  (at root.children[0].text)`. The export reports it as `format`.
- An evaluation error throws `ExpressionException` (`division by zero`,
  `operator "-" does not apply to string and number`, `unknown function
  "x"`, `cannot read "name" of number`).
  - In a **prop**, the value becomes `null` and a `TramaError` of kind
    `expression` (with `nodeId` and `source`) goes to `onError` and to the
    observers; the rest of the screen keeps working.
  - In an **action**, the step fails with `error.type == 'expression'`: its
    `onError` runs, or the error is reported and the sequence stops.
- `tramaValidate` catches what can be known without running:
  `unknown-identifier`, `unknown-function`, `function-arity`, `read-only`
  and `shadowed-function`.

## Limits {#limits}

Documents and expressions come from a server, so every limit is an error
with a message, never a frozen app or a stack overflow:

| Limit | Value | When exceeded |
|---|---|---|
| nesting of a document (nodes, steps, lists and maps) | `Protocol.maxDocumentDepth` = 256 | `TramaFormatException` (`nested deeper than 256 levels`) |
| nesting of an expression, `${...}` included | `ExprParser.maxNesting` = 128 | `ExpressionException` at parse |
| integer literal | fits an `int` | `ExpressionException` (`out of range`) |
| nested calls of lambdas and document functions | `Evaluator.maxDepth` = 64 | `ExpressionException` |
| work of one evaluation | `EvaluationLimits.maxSteps` = 1,000,000 | `ExpressionException` (`over its budget`) |
| `range` | 10,000 items | `ExpressionException` |
| `round(x, digits)` | `digits` from 0 to 15 | `ExpressionException` |
| nested `run` | `Protocol.maxRunDepth` = 64 | the `run` step fails (`error.type` `action`) |

One evaluation step is one node evaluated; a list, map or text built by a
function or by `+` costs its length, so `map(range(10000), (i) =>
range(10000))` or a document function that calls itself twice per level
fails in milliseconds. Raise the budget for the whole app with
`registry.evaluationLimits(const EvaluationLimits(maxSteps: 5000000))`.
Arithmetic never produces NaN or infinity (`num('1e308') * 10` fails, and
`num('NaN')` is `null`), an integral double works as a list index
(`items[4 / 2]`), and a lambda cannot be stored in the state.

A long sequence of steps yields to the event loop every 256 steps, so even a
recursive action that branches keeps the app responsive and `dispose`
cancels it.
