import 'specs.dart';

/// The contracts of the built-in expression functions, one constant per
/// function; `coreFunctions` registers them with their implementations.
///
/// Text functions take `null` as empty text; list and map functions take
/// `null` as an empty list or map; number functions need numbers. Lambdas are written `x => ...` or
/// `(a, b) => ...`. A wrong argument type fails the expression with an
/// `ExpressionException` (reported as an `expression` error).
///
/// ```json
/// {"$": "join(map(filter(items, it => it.qty > 0), it => upper(it.name)), ', ')"}
/// ```
abstract final class CoreFunctionSpecs {
  /// Text of a value, as interpolation shows it (`null` is empty):
  /// `str(x)`. `str(2.0)` → `'2'`.
  static const str = FunctionSpec('str', minArgs: 1, maxArgs: 1);

  /// Upper case: `upper(text)`. `upper('ok')` → `'OK'`.
  static const upper = FunctionSpec('upper', minArgs: 1, maxArgs: 1);

  /// Lower case: `lower(text)`. `lower('OK')` → `'ok'`.
  static const lower = FunctionSpec('lower', minArgs: 1, maxArgs: 1);

  /// Text without surrounding whitespace: `trim(text)`.
  /// `trim(' a ')` → `'a'`.
  static const trim = FunctionSpec('trim', minArgs: 1, maxArgs: 1);

  /// Whether a text starts with another: `startsWith(text, prefix)`.
  /// `startsWith('shop/home', 'shop/')` → `true`.
  static const startsWith = FunctionSpec('startsWith', minArgs: 2, maxArgs: 2);

  /// Whether a text ends with another: `endsWith(text, suffix)`.
  /// `endsWith('a.png', '.png')` → `true`.
  static const endsWith = FunctionSpec('endsWith', minArgs: 2, maxArgs: 2);

  /// Replaces every occurrence: `replace(text, from, to)`.
  /// `replace('a-b-c', '-', ' ')` → `'a b c'`.
  static const replace = FunctionSpec('replace', minArgs: 3, maxArgs: 3);

  /// Splits a text into a list: `split(text, separator)`.
  /// `split('a,b', ',')` → `['a', 'b']`.
  static const split = FunctionSpec('split', minArgs: 2, maxArgs: 2);

  /// Joins a list into a text: `join(list, separator?)`.
  /// `join(['a', 'b'], ', ')` → `'a, b'`.
  static const join = FunctionSpec('join', minArgs: 1, maxArgs: 2);

  /// Whether a text contains a substring, a list an item or a map a key:
  /// `contains(target, value)`. `contains(tags, 'new')`; `null` is `false`.
  static const contains = FunctionSpec('contains', minArgs: 2, maxArgs: 2);

  /// Parses a number (a comma counts as the decimal point); `null` when it
  /// is not one: `num(x)`. `num('2,5')` → `2.5`.
  static const num = FunctionSpec('num', minArgs: 1, maxArgs: 1);

  /// Parses or truncates to an integer; `null` when it is not a number:
  /// `int(x)`. `int(2.9)` → `2`, `int('7')` → `7`.
  static const int = FunctionSpec('int', minArgs: 1, maxArgs: 1);

  /// Rounds, optionally to some decimals: `round(x, digits?)`, with
  /// `digits` from 0 to 15. `round(2.567, 2)` → `2.57`, `round(2.5)` → `3`.
  static const round = FunctionSpec('round', minArgs: 1, maxArgs: 2);

  /// Rounds down: `floor(x)`. `floor(2.7)` → `2`.
  static const floor = FunctionSpec('floor', minArgs: 1, maxArgs: 1);

  /// Rounds up: `ceil(x)`. `ceil(2.1)` → `3`.
  static const ceil = FunctionSpec('ceil', minArgs: 1, maxArgs: 1);

  /// Absolute value: `abs(x)`. `abs(-3)` → `3`.
  static const abs = FunctionSpec('abs', minArgs: 1, maxArgs: 1);

  /// The smallest argument, or of a single list: `min(a, b, ...)` or
  /// `min(list)`. `min(3, 1, 2)` → `1`.
  static const min = FunctionSpec('min', minArgs: 1);

  /// The largest argument, or of a single list: `max(a, b, ...)` or
  /// `max(list)`. `max(prices)`.
  static const max = FunctionSpec('max', minArgs: 1);

  /// Limits a number to a range: `clamp(x, low, high)`.
  /// `clamp(qty, 1, 10)`.
  static const clamp = FunctionSpec('clamp', minArgs: 3, maxArgs: 3);

  /// Length of a text, list or map (`0` for `null`): `len(x)`.
  /// `len(items)`. `x.length` works too.
  static const len = FunctionSpec('len', minArgs: 1, maxArgs: 1);

  /// Whether a text, list or map is empty (`null` is): `isEmpty(x)`.
  /// `isEmpty(query)`.
  static const isEmpty = FunctionSpec('isEmpty', minArgs: 1, maxArgs: 1);

  /// Whether a text, list or map is not empty: `isNotEmpty(x)`.
  /// `isNotEmpty(cart)`.
  static const isNotEmpty = FunctionSpec('isNotEmpty', minArgs: 1, maxArgs: 1);

  /// Transforms each item; the lambda also gets the index:
  /// `map(list, (x, i) => ...)`. `map(items, it => it.name)`.
  static const map = FunctionSpec('map', minArgs: 2, maxArgs: 2);

  /// Keeps the matching items; the lambda also gets the index:
  /// `filter(list, (x, i) => ...)`. `filter(todos, t => !t.done)`.
  static const filter = FunctionSpec('filter', minArgs: 2, maxArgs: 2);

  /// The first matching item, or `null`: `find(list, (x) => ...)`.
  /// `find(items, it => it.id == params.id)`.
  static const find = FunctionSpec('find', minArgs: 2, maxArgs: 2);

  /// Whether some item matches: `any(list, (x) => ...)`.
  /// `any(items, it => it.qty > 9)`.
  static const any = FunctionSpec('any', minArgs: 2, maxArgs: 2);

  /// Whether every item matches: `all(list, (x) => ...)`.
  /// `all(todos, t => t.done)`.
  static const all = FunctionSpec('all', minArgs: 2, maxArgs: 2);

  /// Sum of the items, optionally of a projection (`null`s are skipped):
  /// `sum(list, (x) => ...)`. `sum(items, it => it.price * it.qty)`.
  static const sum = FunctionSpec('sum', minArgs: 1, maxArgs: 2);

  /// Sorted copy (stable; `null` last), optionally by a key:
  /// `sort(list, (x) => ...)`. `sort(items, it => it.name)`.
  static const sort = FunctionSpec('sort', minArgs: 1, maxArgs: 2);

  /// Reversed copy: `reverse(list)`. `reverse([1, 2])` → `[2, 1]`.
  static const reverse = FunctionSpec('reverse', minArgs: 1, maxArgs: 1);

  /// The first item, or `null`: `first(list)`. `first(items).name`.
  static const first = FunctionSpec('first', minArgs: 1, maxArgs: 1);

  /// The last item, or `null`: `last(list)`. `last(history)`.
  static const last = FunctionSpec('last', minArgs: 1, maxArgs: 1);

  /// The first `n` items: `take(list, n)`. `take(news, 3)`.
  static const take = FunctionSpec('take', minArgs: 2, maxArgs: 2);

  /// All but the first `n` items: `skip(list, n)`. `skip(news, 3)`.
  static const skip = FunctionSpec('skip', minArgs: 2, maxArgs: 2);

  /// Integers from 0 (or `start`) up to `end`, exclusive, at most 10000:
  /// `range(end)` or `range(start, end)`. `range(3)` → `[0, 1, 2]`.
  static const range = FunctionSpec('range', minArgs: 1, maxArgs: 2);

  /// The keys of a map: `keys(map)`. `keys({'a': 1})` → `['a']`.
  static const keys = FunctionSpec('keys', minArgs: 1, maxArgs: 1);

  /// The values of a map: `values(map)`. `values(totals)`.
  static const values = FunctionSpec('values', minArgs: 1, maxArgs: 1);

  /// Copy of a list with one more item: `append(list, item)`.
  /// `{"do": "set", "path": "todos", "value": {"$": "append(todos, draft)"}}`.
  static const append = FunctionSpec('append', minArgs: 2, maxArgs: 2);

  /// Copy of a list without the item at an index (out of range keeps the
  /// list): `removeAt(list, index)`. `removeAt(todos, i)`.
  static const removeAt = FunctionSpec('removeAt', minArgs: 2, maxArgs: 2);

  /// Copy of a map with one more entry: `put(map, key, value)`.
  /// `put(filters, 'size', 'M')`.
  static const put = FunctionSpec('put', minArgs: 3, maxArgs: 3);

  /// Copy of a map with the entries of another (the second wins):
  /// `merge(a, b)`. `merge(defaults, choices)`.
  static const merge = FunctionSpec('merge', minArgs: 2, maxArgs: 2);
}

/// All the built-in functions, in the order of [CoreFunctionSpecs].
const coreFunctionSpecs = <FunctionSpec>[
  CoreFunctionSpecs.str,
  CoreFunctionSpecs.upper,
  CoreFunctionSpecs.lower,
  CoreFunctionSpecs.trim,
  CoreFunctionSpecs.startsWith,
  CoreFunctionSpecs.endsWith,
  CoreFunctionSpecs.replace,
  CoreFunctionSpecs.split,
  CoreFunctionSpecs.join,
  CoreFunctionSpecs.contains,
  CoreFunctionSpecs.num,
  CoreFunctionSpecs.int,
  CoreFunctionSpecs.round,
  CoreFunctionSpecs.floor,
  CoreFunctionSpecs.ceil,
  CoreFunctionSpecs.abs,
  CoreFunctionSpecs.min,
  CoreFunctionSpecs.max,
  CoreFunctionSpecs.clamp,
  CoreFunctionSpecs.len,
  CoreFunctionSpecs.isEmpty,
  CoreFunctionSpecs.isNotEmpty,
  CoreFunctionSpecs.map,
  CoreFunctionSpecs.filter,
  CoreFunctionSpecs.find,
  CoreFunctionSpecs.any,
  CoreFunctionSpecs.all,
  CoreFunctionSpecs.sum,
  CoreFunctionSpecs.sort,
  CoreFunctionSpecs.reverse,
  CoreFunctionSpecs.first,
  CoreFunctionSpecs.last,
  CoreFunctionSpecs.take,
  CoreFunctionSpecs.skip,
  CoreFunctionSpecs.range,
  CoreFunctionSpecs.keys,
  CoreFunctionSpecs.values,
  CoreFunctionSpecs.append,
  CoreFunctionSpecs.removeAt,
  CoreFunctionSpecs.put,
  CoreFunctionSpecs.merge,
];
