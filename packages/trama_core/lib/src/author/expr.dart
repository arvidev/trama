part of 'author.dart';

sealed class _N {
  const _N();
}

final class _Lit extends _N {
  const _Lit(this.value);
  final Object? value;
}

final class _Root extends _N {
  _Root(this.name);
  final String name;
  StateRef<Object?>? state;
  Feed<Object?>? feed;
}

final class _Bound extends _N {
  const _Bound(this.key);
  final _Key key;
}

final class _Member extends _N {
  const _Member(this.target, this.name);
  final _N target;
  final String name;
}

final class _Index extends _N {
  const _Index(this.target, this.index);
  final _N target;
  final _N index;
}

final class _Call extends _N {
  const _Call(this.name, this.args);
  final String name;
  final List<_N> args;
}

final class _Unary extends _N {
  const _Unary(this.op, this.operand);
  final String op;
  final _N operand;
}

final class _Binary extends _N {
  const _Binary(this.op, this.left, this.right);
  final String op;
  final _N left;
  final _N right;
}

final class _Cond extends _N {
  const _Cond(this.test, this.then, this.otherwise);
  final _N test;
  final _N then;
  final _N otherwise;
}

final class _ListLit extends _N {
  const _ListLit(this.items);
  final List<_N> items;
}

final class _MapLit extends _N {
  const _MapLit(this.keys, this.values);
  final List<String> keys;
  final List<_N> values;
}

final class _Lambda extends _N {
  const _Lambda(this.arity, this.body);
  final int arity;
  final Object? Function(List<_N> params) body;
}

final class _Interp extends _N {
  const _Interp(this.parts);
  final List<Object> parts;
}

final class _Printed extends _N {
  const _Printed(this.text, this.prec);
  final String text;
  final int prec;
}

final class _Param extends _N {
  _Param();
  late final ParamRef<Object?> ref;
}

/// A value of a decoded node (a `CompiledProp`, or the `TramaExpr` of a
/// `bind`): it exists only on the device and is never written back.
final class _Compiled extends _N {
  const _Compiled(this.value);
  final Object value;
}

final class _FunctionCall extends _N {
  const _FunctionCall(this.function, this.args);
  final DocFunction<Object?> function;
  final List<_N> args;
}

/// An expression of the protocol built in Dart. It becomes text only when
/// the screen is generated, as `{"$": "count + 1"}`.
///
/// Expressions come from [state], [param], `env`, `event`, `error`,
/// [local], the item of a `ForEach`, [lit] and [raw], and combine with:
///
/// | Dart | expression |
/// |---|---|
/// | `a + b`, `a - b`, `a * b`, `a / b`, `a % b`, `-a` (numbers, [NumExpr], [IntExpr], [DoubleExpr]) | the same |
/// | `a < b`, `a <= b`, `a > b`, `a >= b` | the same |
/// | `a + b` on texts ([StringExpr]) | concatenation |
/// | `a.eq(b)`, `a.neq(b)` ([ExprOps]) | `a == b`, `a != b` (deep equality) |
/// | `a.isNull`, `a.isNotNull` | `a == null`, `a != null` |
/// | `a.and(b)`, `a.or(b)`, `a.not()` | `a && b`, `a \|\| b`, `!a` |
/// | `a.orElse(b)` ([NullableExpr]) | `a ?? b` |
/// | `when(c, a, b)` | `c ? a : b` |
/// | `a['key']`, `a.at(i)`, `a.field<T>('key')` | `a.key`, `a[i]` |
/// | `'Hi, $name'` | `'Hi, ${name}'` |
///
/// An expression is a [Value]: a variable prop of type `Value<T>` takes an
/// `Expr<T>` as it is (`Checkbox(value: accepted)`). The type argument `T`
/// is what the compiler checks against the prop and against the other side
/// of an operator; nothing is checked at runtime. A constant takes the
/// place of an expression as `.literal(x)` (`count + .literal(1)`,
/// `status.eq(.literal('done'))`), and [cast] retypes an expression whose
/// type the compiler does not know (`item['price'].cast<num>()`).
///
/// `==` throws: in Dart it would compare the two expression objects while
/// generating and freeze the answer into the document; use [eq]. For the
/// same reason expressions are not `bool`: `if (count > .literal(3))` does not
/// compile, use [Visibility], `If` or [when].
///
/// `toString()` returns a marker that, inside a Dart string
/// (`'Hello, $name'`), becomes an interpolation when generated. So any text
/// prop accepts interpolated expressions (`'$count taps'` becomes
/// `{"$": "'${count} taps'"}`), and [asText] gives the expression itself
/// as the whole text:
///
/// ```dart
/// final count = state('count', 0);
/// Text('$count taps');
/// Text(when(count.eq(.literal(1)), .literal('one'), .literal('many')).asText);
/// Visibility(visible: count >= .literal(3), child: const Text('Enough'));
/// ```
final class Expr<T extends Object?> extends Value<T> {
  Expr._(this._node) : super._();

  final _N _node;

  /// The text of the expression, as written in the JSON, such as
  /// `count + 1`. Handy in tests of helpers that build expressions.
  String get source => _withGen((_) => _top(_node));

  /// `this && other`. Values count as true unless `null` or `false`.
  Expr<bool> and(Value<bool?> other) =>
      Expr._(_Binary('&&', _node, _toNode(other)));

  /// `this || other`.
  Expr<bool> or(Value<bool?> other) =>
      Expr._(_Binary('||', _node, _toNode(other)));

  /// `!this`.
  Expr<bool> not() => Expr._(_Unary('!', _node));

  /// The same expression typed as [R]; nothing changes in the JSON. Use it
  /// to reach the operators of another type, as
  /// `item['price'].cast<num>() * .literal(2)`, or where a prop expects a
  /// type the compiler does not know the expression has
  /// (`Text(item['name'].cast<String>().asText)`).
  Expr<R> cast<R extends Object?>() => Expr._(_node);

  /// `this.key` when [key] is an identifier, else `this['key']`. A text
  /// with an interpolated expression (`'$field'`) is a computed key.
  /// Reading a missing key or a field of `null` gives `null`.
  Expr<Object?> operator [](String key) => Expr._(_access(_node, key));

  /// `this[key]`: [key] is an index of a list (`.literal(0)`, an
  /// `Expr<int>`) or a key of a map computed by an expression. An index
  /// out of range gives `null`.
  ///
  /// ```dart
  /// Text(rows.at(.literal(0))['name'].cast<String>().asText)
  /// ```
  Expr<Object?> at(Value<Object?> key) => Expr._(_Index(_node, _toNode(key)));

  /// `this.key`, typed as [R]: `order.field<List<Object?>>('items')` can
  /// feed a `ForEach`.
  Expr<R> field<R extends Object?>(String key) =>
      Expr._(_access(_node, _plain(key, 'field')));

  @override
  bool operator ==(Object other) => throw StateError(
    '"==" on a trama expression compares Dart objects at generation time and '
    'freezes the result; use .eq(): a.eq(b)',
  );

  @override
  int get hashCode => identityHashCode(this);

  /// This expression as the whole of a text prop: `Text(name.asText)` is
  /// written as `{"$": "name"}`, where `Text('$name')` is the
  /// interpolation `{"$": "'${name}'"}`. Both show the same text; this one
  /// keeps the value of the expression as it is until the component turns
  /// it into text. Inside a longer text it is an interpolation as any
  /// other.
  String get asText => '$_wholeTag${_mark(this)}';

  @override
  String toString() => _mark(this);
}

/// An expression that is a readable and writable path: a state, a
/// `ForEach` item, a field of them, a [local] result.
///
/// Fields and indexes of a `Ref` are `Ref`s too, so a nested value can be
/// written in place:
///
/// ```dart
/// final cart = state<Map<String, Object?>>('cart', {'items': []});
/// cart['coupon'].set(.literal('WELCOME'));
/// ForEach(cart.field<List<Object?>>('items'), (item) => Checkbox(
///   bind: item.field<bool?>('selected'),
/// ));
/// ```
///
/// Writing to the item of a `ForEach` writes the list item it came from.
/// `env` and parameters are read-only; locals are read-only at runtime.
final class Ref<T extends Object?> extends Expr<T> {
  Ref._(super._node) : super._();

  @override
  Ref<Object?> operator [](String key) => Ref._(_access(_node, key));

  @override
  Ref<Object?> at(Value<Object?> key) => Ref._(_Index(_node, _toNode(key)));

  @override
  Ref<R> field<R extends Object?>(String key) =>
      Ref._(_access(_node, _plain(key, 'field')));

  @override
  Ref<R> cast<R extends Object?>() => Ref._(_node);
}

/// Writing to a [Ref]: `ref.set(value)`. An extension, so the type of the
/// value is checked against the type the reference has where it is written
/// (a `Ref<int>` takes a `Value<int>`, never a text).
extension RefSet<T extends Object?> on Ref<T> {
  /// `{"do": "set", "path": ..., "value": ...}`: writes [value] (a constant
  /// as `.literal(x)`, or an expression evaluated when the step runs) at
  /// this path. The write is visible to the next step and rebuilds what
  /// reads the path.
  ///
  /// ```dart
  /// FilledButton(onPressed: count.set(count + .literal(1)), child: Text('+'))
  /// FilledButton(onPressed: query.set(.literal('')), child: Text('Clear'))
  /// ```
  Action set(Value<T> value) => _SetAction(this, value);
}

/// Equality on any expression, typed by the expression: the other side of
/// `a.eq(b)` is a `Value` of the type of `a`.
extension ExprOps<T extends Object?> on Expr<T> {
  /// `this == other`: deep equality, so lists and maps compare by content.
  /// [isNull] and [isNotNull] test for `null`.
  ///
  /// ```dart
  /// Visibility(visible: status.eq(.literal('done')), child: ...)
  /// ```
  Expr<bool> eq(Value<T?> other) =>
      Expr._(_Binary('==', _node, _toNode(other)));

  /// `this != other`.
  Expr<bool> neq(Value<T?> other) =>
      Expr._(_Binary('!=', _node, _toNode(other)));

  /// `this == null`.
  Expr<bool> get isNull => Expr._(_Binary('==', _node, const _Lit(null)));

  /// `this != null`: a state that is loaded, a local that a step filled.
  ///
  /// ```dart
  /// Visibility(visible: failure.isNotNull, child: Text(failure.asText))
  /// ```
  Expr<bool> get isNotNull => Expr._(_Binary('!=', _node, const _Lit(null)));
}

/// `??` on an expression that may be `null`.
extension NullableExpr<T extends Object> on Expr<T?> {
  /// `this ?? other`: [other] when this is `null`, as a default for state
  /// that is not loaded yet (`failure.orElse(.literal(''))`).
  Expr<T> orElse(Value<T> other) =>
      Expr._(_Binary('??', _node, _toNode(other)));
}

/// A state of the screen, created with [state]. It is collected
/// automatically by the [Screen] that uses it: the document `state` lists
/// every state read or written while the screen is generated, with its
/// [initial] value.
final class StateRef<T extends Object?> extends Ref<T> {
  StateRef._(this.name, this.initial, this._json, {this.sensitive = false})
    : super._(_Root(name)) {
    (_node as _Root).state = this;
    _born(this);
  }

  /// The top-level state key.
  final String name;

  /// The initial value.
  final T initial;
  final Object? _json;

  /// Whether the value is personal data or a secret, listed in the
  /// `"sensitive"` of the document.
  final bool sensitive;
}

/// Declares a state. With a `null` initial value, give the type:
/// `state<String?>('error', null)`.
///
/// With [sensitive], the value is personal data or a secret: the document
/// lists the key in `"sensitive"`, and observers, logs and the inspector
/// see `[REDACTED]` for every write under it. The screen itself reads it
/// as usual.
///
/// State is the only writable root of a screen: it starts at [initial]
/// (any JSON value) when the screen opens, changes with `set`, `bind` and
/// actions of the app, and every node that reads it rebuilds on change.
/// It lives as long as the screen; to keep it across sessions register a
/// `PersistedState` in the app.
///
/// Declare states as `late final` fields of the screen class; the same
/// object may be passed to helper widgets. Two states with the same name
/// and different initial values in one screen are an [AuthorException].
///
/// ```dart
/// late final query = state('query', '');
/// late final items = state<List<Object?>>('items', []);
/// late final selected = state<Map<String, Object?>?>('selected', null);
/// late final password = state('password', '', sensitive: true);
/// ```
StateRef<T> state<T extends Object?>(
  String name,
  T initial, {
  bool sensitive = false,
}) {
  _checkName(name, 'state name');
  if (initial == null && <T>[] is List<Null>) {
    _fail(
      "state('$name', null) needs an explicit type, as "
      "state<String?>('$name', null)",
    );
  }
  return StateRef._(
    name,
    initial,
    _constant(initial, 'initial value of "$name"'),
    sensitive: sensitive,
  );
}

/// A variable filled by the `into:` of an action ([Do.run], [Do.get] and
/// the other HTTP verbs, [Do.push], an app action, [Action.into]) or the
/// `result:` of the classic forms; valid in the following steps of the same
/// sequence. It becomes `as` in the JSON. Type it with what the step
/// produces: [HttpResult] for requests, the `T` of a [NamedAction].
///
/// When the step fails and its `onError` handles it, the sequence goes on
/// with the local set to `null`; guard what follows with [Do.when]:
///
/// ```dart
/// final response = local<HttpResult>('response');
/// Do.get(api, '/orders', into: response)
///     .onError((e) => Do.set(failure, e.message))
///     .then(Do.when(response.ok, then: Do.set(orders, response.body)))
/// ```
///
/// Using a local outside its sequence, or naming it like a state, is an
/// [AuthorException].
Ref<T> local<T extends Object?>(String name) =>
    Ref._(_Bound(_LocalKey(_checkName(name, 'result name'))));

/// The environment of the host app (read-only), the `env` root: what the
/// app passes to every screen, such as the user, the locale or feature
/// flags. The app changes it with `setEnv`, and the nodes that read it
/// rebuild.
///
/// ```dart
/// Text('Hi, ${env['user']['name']}')
/// ```
final Ref<Map<String, Object?>> env = Ref._(_Root(Protocol.envRoot));

/// The data of the event, inside the actions of a node event: the text of
/// `TextField(onChanged:)`, the value of a `Checkbox`, or the `data` the
/// app passes to `dispatch(name, data)` for a `Screen.on` handler.
/// Outside an event handler it is an [AuthorException]; pass it as an
/// argument to a [NamedAction] or [DocFunction].
final Ref<Object?> event = Ref._(_Bound(_eventKey));

/// The caught error, inside `onError`: `{type, message, data}`. The
/// handler of [Action.onError] receives the same error typed, as
/// [ActionError].
///
/// - `type`: `action` (default), `http` (status outside 2xx; `data` is
///   `{status, body, headers}`), `network`, `timeout`, `expression` or the
///   type the app gives to its `ActionException`.
/// - `message`: a human readable text.
/// - `data`: extra JSON from the action, or `null`.
///
/// ```dart
/// fetch(api, path: '/orders', onError: failure.set(when(
///     error['type'].eq(const .literal('http')),
///     'Server said ${error['data']['status']}', error['message'])))
/// ```
final Ref<Map<String, Object?>> error = Ref._(_Bound(_errorKey));

/// Arithmetic and comparison operators on number expressions. The other
/// side is a number expression or a constant as `.literal(x)`. Division by
/// zero fails at runtime with an expression error. [IntExpr] and
/// [DoubleExpr] keep the type of integers and doubles.
///
/// ```dart
/// final total = price * quantity + shipping;
/// Visibility(visible: total > .literal(100), child: const Text('Free shipping'));
/// ```
extension NumExpr on Expr<num?> {
  /// `this + other`.
  Expr<num> operator +(Value<num?> other) => _numOp(this, '+', other);

  /// `this - other`.
  Expr<num> operator -(Value<num?> other) => _numOp(this, '-', other);

  /// `this * other`.
  Expr<num> operator *(Value<num?> other) => _numOp(this, '*', other);

  /// `this % other`.
  Expr<num> operator %(Value<num?> other) => _numOp(this, '%', other);

  /// `this / other`.
  Expr<double> operator /(Value<num?> other) => _numOp(this, '/', other);

  /// `-this`.
  Expr<num> operator -() => Expr._(_Unary('-', _node));

  /// `this < other`.
  Expr<bool> operator <(Value<num?> other) => _numOp(this, '<', other);

  /// `this <= other`.
  Expr<bool> operator <=(Value<num?> other) => _numOp(this, '<=', other);

  /// `this > other`.
  Expr<bool> operator >(Value<num?> other) => _numOp(this, '>', other);

  /// `this >= other`.
  Expr<bool> operator >=(Value<num?> other) => _numOp(this, '>=', other);
}

/// The operators of [NumExpr] on integers that give an integer:
/// `count + .literal(1)` is an `Expr<int>`, so it can be written back to
/// a `Ref<int>`.
///
/// ```dart
/// count.set(count + .literal(1))
/// ```
extension IntExpr on Expr<int?> {
  /// `this + other`.
  Expr<int> operator +(Value<int?> other) => _numOp(this, '+', other);

  /// `this - other`.
  Expr<int> operator -(Value<int?> other) => _numOp(this, '-', other);

  /// `this * other`.
  Expr<int> operator *(Value<int?> other) => _numOp(this, '*', other);

  /// `this % other`.
  Expr<int> operator %(Value<int?> other) => _numOp(this, '%', other);

  /// `-this`.
  Expr<int> operator -() => Expr._(_Unary('-', _node));
}

/// The operators of [NumExpr] on doubles, which give a double whatever
/// number is on the other side.
///
/// ```dart
/// final total = price * quantity; // price: Expr<double>, quantity: Expr<int>
/// ```
extension DoubleExpr on Expr<double?> {
  /// `this + other`.
  Expr<double> operator +(Value<num?> other) => _numOp(this, '+', other);

  /// `this - other`.
  Expr<double> operator -(Value<num?> other) => _numOp(this, '-', other);

  /// `this * other`.
  Expr<double> operator *(Value<num?> other) => _numOp(this, '*', other);

  /// `this % other`.
  Expr<double> operator %(Value<num?> other) => _numOp(this, '%', other);

  /// `-this`.
  Expr<double> operator -() => Expr._(_Unary('-', _node));
}

Expr<R> _numOp<R extends Object?>(
  Expr<Object?> left,
  String op,
  Value<Object?> right,
) => Expr._(_Binary(op, left._node, _toNode(right)));

/// Text operations on string expressions, mapped to the built-in functions
/// (`len`, `isEmpty`, `isNotEmpty`, `trim`, `upper`, `lower`, `contains`).
/// Other built-ins, such as `replace` or `startsWith`, are reached with
/// [invoke].
///
/// ```dart
/// Visibility(visible: name.trim().isNotEmpty, child: ...)
/// Text((first + .literal(' ') + last).asText)
/// ```
extension StringExpr on Expr<String?> {
  /// `this + other`, concatenation.
  Expr<String> operator +(Value<String?> other) =>
      Expr._(_Binary('+', _node, _toNode(other)));

  /// `len(this)`.
  Expr<int> get length => Expr._(_Call('len', [_node]));

  /// `isEmpty(this)`.
  Expr<bool> get isEmpty => Expr._(_Call('isEmpty', [_node]));

  /// `isNotEmpty(this)`.
  Expr<bool> get isNotEmpty => Expr._(_Call('isNotEmpty', [_node]));

  /// `trim(this)`.
  Expr<String> trim() => Expr._(_Call('trim', [_node]));

  /// `upper(this)`.
  Expr<String> toUpperCase() => Expr._(_Call('upper', [_node]));

  /// `lower(this)`.
  Expr<String> toLowerCase() => Expr._(_Call('lower', [_node]));

  /// `contains(this, other)`.
  Expr<bool> contains(Value<String> other) =>
      Expr._(_Call('contains', [_node, _toNode(other)]));
}

/// List operations on list expressions, mapped to the built-in functions;
/// callbacks become lambdas of the document.
///
/// The callback runs once, while generating, with a symbolic item: it
/// builds the body of the lambda (`it => it.done`), it does not see the
/// real items. None of these change the state: `append` and `removeAt`
/// return a new list to `set`.
///
/// ```dart
/// final tasks = state<List<Object?>>('tasks', []);
/// Text('${tasks.where((t) => t['done'].not()).length} left');
/// tasks.set(tasks.append(.literal({'title': title, 'done': false})));
/// ```
extension ListExpr<E extends Object?> on Expr<List<E>?> {
  /// `len(this)`.
  Expr<int> get length => Expr._(_Call('len', [_node]));

  /// `isEmpty(this)`.
  Expr<bool> get isEmpty => Expr._(_Call('isEmpty', [_node]));

  /// `isNotEmpty(this)`.
  Expr<bool> get isNotEmpty => Expr._(_Call('isNotEmpty', [_node]));

  /// `filter(this, it => test)`.
  Expr<List<E>> where(Value<bool?> Function(Ref<E> it) test) =>
      Expr._(_Call('filter', [_node, _lambda(test)]));

  /// `map(this, it => f)`.
  Expr<List<R>> map<R extends Object?>(Value<R> Function(Ref<E> it) f) =>
      Expr._(_Call('map', [_node, _lambda(f)]));

  /// `any(this, it => test)`.
  Expr<bool> any(Value<bool?> Function(Ref<E> it) test) =>
      Expr._(_Call('any', [_node, _lambda(test)]));

  /// `all(this, it => test)`.
  Expr<bool> every(Value<bool?> Function(Ref<E> it) test) =>
      Expr._(_Call('all', [_node, _lambda(test)]));

  /// `find(this, it => test)`: the first match or `null`.
  Expr<E> firstWhere(Value<bool?> Function(Ref<E> it) test) =>
      Expr._(_Call('find', [_node, _lambda(test)]));

  /// `append(this, item)`: a new list with [item] at the end.
  Expr<List<E>> append(Value<E> item) =>
      Expr._(_Call('append', [_node, _toNode(item)]));

  /// `removeAt(this, index)`: a new list without the item at [index].
  Expr<List<E>> removeAt(Value<int> index) =>
      Expr._(_Call('removeAt', [_node, _toNode(index)]));

  _N _lambda(Value<Object?> Function(Ref<E> it) body) =>
      _Lambda(1, (params) => body(Ref<E>._(params[0])));
}

/// `test ? then : otherwise`, the same as [Value.when] with positional
/// arguments. The branches are values of the same type: expressions,
/// constants as `.literal(x)` or value classes of the DSL.
///
/// The Dart `?:` cannot be used on an expression (it is not a `bool`);
/// `when` is its replacement. [test] is true unless `null` or `false`.
///
/// ```dart
/// Text(when(count.eq(.literal(1)), .literal('1 item'), .literal('$count items')).asText)
/// ```
Expr<R> when<R extends Object?>(
  Value<bool?> test,
  Value<R> then,
  Value<R> otherwise,
) => Expr._(_Cond(_toNode(test), _toNode(then), _toNode(otherwise)));

/// A text with interpolation: `concat(['Hello, ', '$name'])` →
/// `'Hello, ${name}'`.
///
/// Usually a Dart string with `$` does the same (`'Hello, $name'`); `concat`
/// is for parts built in a loop. An expression that is `null` becomes an
/// empty text.
Expr<String> concat(List<String> parts) {
  final out = <Object>[];
  void text(String value) {
    if (out.isNotEmpty && out.last is String) {
      out[out.length - 1] = '${out.last}$value';
    } else {
      out.add(value);
    }
  }

  for (final part in parts) {
    switch (_toNode(part)) {
      case _Lit(value: final String value):
        text(value);
      case _Lit(:final value):
        text(value == null ? '' : _numberOrBool(value));
      case _Interp(parts: final inner):
        for (final piece in inner) {
          piece is String ? text(piece) : out.add(piece);
        }
      case final node:
        out.add(node);
    }
  }
  return Expr._(_Interp(out));
}

/// A call to a host or built-in function: `invoke('app.brl', [value])`.
///
/// Host functions are declared with a `FunctionSpec` in the catalog and
/// implemented by the app; wrap them in a typed helper of the design
/// system:
///
/// ```dart
/// const moneySpec = FunctionSpec('shop.money', minArgs: 1, maxArgs: 2);
/// Expr<String> money(Value<num> amount, [Value<String>? currency]) =>
///     invoke(moneySpec.name, [amount, ?currency]);
///
/// Text('Total: ${money(total, env['currency'])}')
/// ```
///
/// The name and the number of arguments are checked at export against the
/// catalog (`unknown-function`, `function-arity`).
Expr<R> invoke<R extends Object?>(
  String function, [
  List<Value<Object?>> args = const [],
]) {
  _plain(function, 'function name');
  if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*$')
      .hasMatch(function)) {
    _fail('invalid function name: "$function"');
  }
  return Expr._(_Call(function, [for (final arg in args) _toNode(arg)]));
}

/// A constant value as an expression, to start a chain of operators
/// from a constant: `lit(100) - discount`. Where a [Value] is expected,
/// `.literal(x)` does the same.
Expr<T> lit<T extends Object?>(T value) => Expr._(_toNode(value));

/// An expression written by hand. It is parsed by the real grammar right
/// away, so a syntax error is an [AuthorException] at generation.
///
/// An escape hatch for what the typed API does not cover; names in it are
/// state keys, `env`, `params`, `event` or `error`:
///
/// ```dart
/// Text(raw<String>("replace(title, '-', ' ')"))
/// ```
Expr<T> raw<T extends Object?>(String source) {
  final TramaExpr parsed;
  try {
    parsed = TramaExpr.parse(_plain(source, 'raw'));
  } on ExpressionException catch (error) {
    _fail('raw("$source"): ${error.message}');
  }
  return Expr._(_fromAst(parsed.root, const {}));
}

/// `max(a, b)`: the larger of two numbers.
Expr<num> maxOf(Value<num?> a, Value<num?> b) =>
    Expr._(_Call('max', [_toNode(a), _toNode(b)]));

/// `min(a, b)`: the smaller of two numbers.
Expr<num> minOf(Value<num?> a, Value<num?> b) =>
    Expr._(_Call('min', [_toNode(a), _toNode(b)]));

String _mapKey(Object? key) {
  if (key is! String) _fail('a map key must be a String: $key');
  return _plain(key, 'map key');
}

String _numberOrBool(Object value) =>
    value is num ? _numberText(value) : '$value';

_N _access(_N target, Object key) {
  if (key is String && !_hasMarker(key)) {
    return _identifier.hasMatch(key) && key != 'length'
        ? _Member(target, key)
        : _Index(target, _Lit(key));
  }
  return _Index(target, _toNode(key));
}

_N _toNode(Object? value) {
  switch (value) {
    case Expr<Object?>():
      return value._node;
    case _Wire():
      final expr = value._dynamic;
      return expr != null ? expr._node : _toNode(value._constant);
    case _Literal(:final literal):
      return _toNode(literal);
    case null || bool():
      return _Lit(value);
    case num():
      return _Lit(_normalize(value));
    case Enum(:final name):
      return _Lit(name);
    case Duration(:final inMilliseconds):
      return _Lit(inMilliseconds);
    case String():
      final (text, whole) = _wholeText(value);
      if (whole != null) return whole;
      return _hasMarker(text) ? _interpolation(text) : _Lit(text);
    case List<Object?>():
      return _ListLit([for (final item in value) _toNode(item)]);
    case Map<Object?, Object?>():
      final keys = <String>[];
      final values = <_N>[];
      for (final entry in value.entries) {
        keys.add(_mapKey(entry.key));
        values.add(_toNode(entry.value));
      }
      return _MapLit(keys, values);
    case Widget():
      _fail(
        'widget used as an expression value; to repeat widgets over a list '
        'use ForEach(list, (item) => ...)',
      );
    case Action():
      _fail('action used as an expression value; actions go in event lists');
    default:
      _fail('a value of type ${value.runtimeType} cannot become an expression');
  }
}

_N _interpolation(String text) {
  text = text.replaceAll(_wholeTag, '');
  final parts = <Object>[];
  var index = 0;
  for (final match in _markerPattern.allMatches(text)) {
    if (match.start > index) parts.add(text.substring(index, match.start));
    parts.add(_resolveMarker(match[0]!, text)._node);
    index = match.end;
  }
  if (index < text.length) parts.add(text.substring(index));
  return _Interp(parts);
}

num _normalize(num value) {
  if (!value.isFinite) {
    _fail(
      'the number $value is not accepted: the protocol has no NaN or infinity',
    );
  }
  if (value is double &&
      value == value.truncateToDouble() &&
      value.abs() <= 9007199254740992) {
    return value.toInt();
  }
  return value;
}

Object? _constant(Object? value, String what) {
  switch (value) {
    case null || bool():
      return value;
    case num():
      return _normalize(value);
    case String():
      return _plain(value, what);
    case List<Object?>():
      return [for (final item in value) _constant(item, what)];
    case Map<Object?, Object?>():
      return <String, Object?>{
        for (final entry in value.entries)
          _mapKey(entry.key): _constant(entry.value, what),
      };
    default:
      _fail('$what must be a constant JSON value, not ${value.runtimeType}');
  }
}

_N _fromAst(ExprNode node, Map<String, _N> bound) {
  _N from(ExprNode child) => _fromAst(child, bound);
  switch (node) {
    case LiteralNode(:final value):
      return _Lit(value);
    case IdentNode(:final name):
      final local = bound[name];
      if (local != null) return local;
      if (name == 'event') return _Bound(_eventKey);
      if (name == 'error') return _Bound(_errorKey);
      if (name.startsWith('_')) {
        _fail(
          'raw: "$name" looks like a symbolic parameter; use the Ref of the '
          'ForEach or of the lambda instead of writing the name',
        );
      }
      return _Root(name);
    case InterpolationNode(:final parts):
      return _Interp([
        for (final part in parts)
          if (part is LiteralNode && part.value is String)
            part.value! as String
          else
            from(part),
      ]);
    case MemberNode(:final target, :final name):
      return _Member(from(target), name);
    case IndexNode(:final target, :final index):
      return _Index(from(target), from(index));
    case CallNode(:final name, :final args):
      return _Call(name, [for (final arg in args) from(arg)]);
    case UnaryNode(:final op, :final operand):
      return _Unary(op, from(operand));
    case BinaryNode(:final op, :final left, :final right):
      return _Binary(op, from(left), from(right));
    case ConditionalNode(:final test, :final then, :final otherwise):
      return _Cond(from(test), from(then), from(otherwise));
    case ListNode(:final items):
      return _ListLit([for (final item in items) from(item)]);
    case MapNode(:final keys, :final values):
      return _MapLit(keys, [for (final value in values) from(value)]);
    case LambdaNode(:final params, :final body):
      return _Lambda(
        params.length,
        (symbols) => Expr<Object?>._(
          _fromAst(body, {
            ...bound,
            for (var i = 0; i < params.length; i++) params[i]: symbols[i],
          }),
        ),
      );
  }
}
