part of 'author.dart';

/// A function of the document: written once in `functions` and called by
/// name wherever it is used, instead of repeating the same expression.
///
/// The body is a Dart function whose parameters are typed expressions; it
/// runs once per generation to build the lambda of the document:
///
/// ```dart
/// final label = DocFunction<String>(
///   'label',
///   (Expr<num> n) => when(n.eq(.literal(1)), .literal('1 click'), .literal('$n clicks')),
/// );
///
/// Text(labelcounter.asText)
/// ```
///
/// generates `"functions": {"label": "_1 => _1 == 1 ? '1 click' : ..."}` and
/// `{"$": "label(counter)"}`. Like a [NamedAction], the body sees only its
/// parameters, the state, `env`, `params` and other functions: a `ForEach`
/// item or `event` must be passed as an argument. Type every parameter
/// (`Expr<num> n`, `Ref<Map<String, Object?>> item` or an extension type over
/// them); up to six are accepted.
///
/// ## Three ways to reuse a computation
///
/// - **A Dart helper** that returns an [Expr], such as
///   `Expr<num> withTax(Value<num> v) => lit(1.1) * v;`, is expanded inline at
///   every use: the JSON repeats the expression. Fine for small things.
/// - **A `DocFunction`** is written once in the document and called by name:
///   smaller JSON for an expression used in many places or inside a
///   `ForEach`. It still runs in the expression language, on the device.
/// - **A function of the app** (a `FunctionSpec` registered with a Dart
///   implementation, called with [invoke]) runs native code: formatting
///   money or dates, anything the expression language cannot do. Screens
///   that use it require it in the manifest.
///
/// The name must be a plain identifier (letters, digits, `_`), must not be
/// reserved (`state`, `env`, `params`, `event`, `error`, literals) and must
/// not hide a built-in function. Two `DocFunction`s with the same name and
/// different bodies in one screen are an [AuthorException].
final class DocFunction<R extends Object?> {
  /// Declares the function [name] with [body], a Dart function of up to six
  /// typed expression parameters. Throws [AuthorException] for an invalid
  /// name or body.
  DocFunction(this.name, Function body) : _body = body, arity = _arity(body) {
    _born(this);
    _plain(name, 'DocFunction name');
    if (!_name.hasMatch(name) || _reservedNames.contains(name)) {
      _fail(
        'DocFunction name "$name" is invalid: use letters, digits and "_", '
        'start with a letter and avoid ${_reservedNames.join(', ')}',
      );
    }
    if (coreCatalog.functions.containsKey(name)) {
      _fail(
        'DocFunction "$name" would hide the built-in function of the same '
        'name; pick another name',
      );
    }
  }

  /// Name of the function in the document.
  final String name;

  /// How many parameters the body takes.
  final int arity;

  final Function _body;

  static int _arity(Function body) => switch (body) {
    Object? Function() _ => 0,
    Object? Function(Never) _ => 1,
    Object? Function(Never, Never) _ => 2,
    Object? Function(Never, Never, Never) _ => 3,
    Object? Function(Never, Never, Never, Never) _ => 4,
    Object? Function(Never, Never, Never, Never, Never) _ => 5,
    Object? Function(Never, Never, Never, Never, Never, Never) _ => 6,
    _ => _fail(
      'the body of a DocFunction takes up to six positional parameters, '
      'as (Expr<num> a, Expr<num> b) => a + b',
    ),
  };

  /// Calls the function: `total(price, quantity)` in Dart becomes
  /// `total(price, quantity)` in the expression, and the definition is
  /// added to the document the first time it is used. The number of
  /// arguments must match [arity]; each one is a [Value]: an [Expr] or a
  /// constant as `.literal(x)`.
  Expr<R> call([
    Value<Object?>? a,
    Value<Object?>? b,
    Value<Object?>? c,
    Value<Object?>? d,
    Value<Object?>? e,
    Value<Object?>? f,
  ]) {
    final args = [?a, ?b, ?c, ?d, ?e, ?f];
    if (args.length != arity) {
      _fail(
        'DocFunction "$name" takes $arity '
        '${arity == 1 ? 'argument' : 'arguments'} and got ${args.length}',
      );
    }
    return Expr._(_FunctionCall(this, [for (final arg in args) _toNode(arg)]));
  }

  Object? _invoke(List<_N> params) {
    try {
      return Function.apply(_body, [
        for (final param in params) Ref<Never>._(param),
      ]);
    } on NoSuchMethodError catch (error) {
      _fail(
        'the body of DocFunction "$name" failed ($error); type each '
        'parameter, as (Expr<num> n) => ..., so the operators of Expr apply',
      );
    }
  }
}

String _defineFunction(DocFunction<Object?> function) {
  final gen = _gen!;
  final name = function.name;
  if (gen.definedFunctions.containsKey(function)) return name;
  gen.definedFunctions[function] = true;
  final text = gen.barrier(name, kind: _OwnerKind.function, () {
    gen.where.add('DocFunction "$name"');
    return gen.scoped(
      [
        for (var i = 0; i < function.arity; i++)
          _SymbolKey('parameter of DocFunction "$name"'),
      ],
      (bindings) {
        final result = function._invoke([
          for (final binding in bindings) _Bound(binding.key),
        ]);
        final body = _wrap(_toNode(result), 0);
        final names = [for (final binding in bindings) binding.name];
        final head = names.length == 1 ? names.single : '(${names.join(', ')})';
        return '$head => $body';
      },
    );
  });
  final existing = gen.functions[name];
  if (existing == null) {
    gen.functions[name] = text;
  } else if (existing != text) {
    _fail(
      'there are two DocFunction "$name" with different bodies; use '
      'different names or the same instance',
    );
  }
  return name;
}

/// A parameter of the screen, read as `params.<name>` and declared in
/// [Screen.params]. Read-only.
///
/// It is an [Expr], so it works anywhere an expression does (texts,
/// conditions, `fetch` paths, arguments), but not a `Ref`: writing to it does
/// not compile. Using a parameter the [Screen] does not declare is an
/// [AuthorException].
final class ParamRef<T extends Object?> extends Expr<T> {
  ParamRef._(this.name, this.prop) : super._(_Param()) {
    (_node as _Param).ref = this;
    _born(this);
  }

  /// Name of the parameter.
  final String name;

  /// Type and whether whoever opens the screen must pass it.
  final Prop prop;
}

/// Declares a screen parameter, typed by [T]: `String`, `int`, `num`,
/// `bool`, `List` and `Map` become the protocol types; anything else is
/// `any`. A nullable [T] is optional; otherwise the screen requires it.
/// [type] overrides the inferred type (for `color` or `oneOf`).
///
/// Parameters are what whoever opens the screen passes: `Do.push(screen,
/// params:)` from another screen, `TramaScreen(params:)` in Flutter or
/// `TramaSession(params:)`. They are checked when the session opens (a
/// missing required one or a wrong type is an `ArgumentError`) and listed
/// in the manifest. Unlike state, they never change while the screen is
/// open; unlike `env`, they belong to one screen.
///
/// ```dart
/// final class ProductScreen extends Screen {
///   ProductScreen() : super('shop/product');
///
///   late final productId = param<String>('id');
///   late final tab = param<int?>('tab');
///
///   @override
///   List<ParamRef<Object?>> get params => [productId, tab];
///
///   @override
///   Widget build() => Text('Product $productId');
/// }
/// ```
///
/// With [sensitive], the value is personal data or a secret (a document
/// number, a one-time code): the declaration gets `"sensitive": true` and
/// observers, logs and the inspector see `[REDACTED]` instead of it.
ParamRef<T> param<T extends Object?>(
  String name, {
  PropType? type,
  bool sensitive = false,
}) {
  _checkName(name, 'parameter name');
  final inferred =
      type ??
      switch (<T>[]) {
        List<String?>() => PropType.string,
        List<int?>() => PropType.integer,
        List<num?>() => PropType.number,
        List<bool?>() => PropType.boolean,
        List<List<Object?>?>() => PropType.list,
        List<Map<Object?, Object?>?>() => PropType.map,
        _ => PropType.any,
      };
  return ParamRef._(
    name,
    Prop(inferred, required: null is! T, sensitive: sensitive),
  );
}
