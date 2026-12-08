part of 'author.dart';

/// A variable prop: content or state that may change while the screen is
/// open, such as the `value` of a `Checkbox` or the `index` of an
/// `IndexedStack`. The compiler checks the type: a `Value<bool>` takes a
/// `Ref<bool>` or a `.literal(true)`, never a text.
///
/// | Written as | Gives |
/// |---|---|
/// | an `Expr<T>` (a state, a parameter, the item of a `ForEach`...) | the expression: `Checkbox(value: accepted)` |
/// | `.literal(x)` | the constant `x`: `value: .literal(true)` |
/// | `.when(condition, then: a, orElse: b)` | `condition ? a : b` |
/// | `.match(key, {k1: a, k2: b}, orElse: c)` | `key == k1 ? a : key == k2 ? b : c` |
/// | `.byState({state: a}, orElse: b)` | `a` while the widget is in `state`, else `b` ([ByState]) |
/// | a value class of the DSL (`Color`, `EdgeInsets`, `TextStyle`...) | a `Value<Color>` takes `Color(0xFF2E7D32)` as it is |
///
/// ```dart
/// final accepted = state('accepted', false);
/// final status = state('status', 'idle');
///
/// Checkbox(value: accepted, onChanged: accepted.set(event.cast()));
/// Switch(value: .literal(true));
/// Checkbox(
///   value: accepted,
///   fillColor: .match(status, {
///     'error': const Color(0xFFC62828),
///     'done': const Color(0xFF2E7D32),
///   }, orElse: const Color.token('primary')),
/// );
/// ```
///
/// A component declares a variable prop as a `Value<T>` field and takes the
/// same type in its constructor (`this.value`); `fromJson` reads it with
/// `r.value`, `r.require`, `r.boolean`... and `encode` writes it with
/// `w.value`. On the device the builder reads it with the build scope of
/// `trama_flutter` (`s.watch(node.value)`), which evaluates the expression
/// and rebuilds the node when what it read changes.
///
/// Texts are not `Value<String>`: a text prop takes a `String`, constant or
/// interpolated (`'Total $count'`). Configuration (`maxLines`, `softWrap`,
/// `clipBehavior`) takes the plain type, with no expression.
///
/// The family is sealed: its members are [Expr] (and so [Ref], [StateRef]
/// and the parameters), the value classes of the DSL and the literals of
/// [Value.literal], all written by this library, so the screen generation
/// and the build scope know how to write and read each one.
sealed class Value<T extends Object?> {
  const Value._();

  /// The constant [value], written as it is: `.literal(3)` is `3`,
  /// `.literal('Hi')` is `"Hi"`.
  const factory Value.literal(T value) = _Literal<T>;

  /// [then] when [condition] is true, else [orElse]: written as the
  /// conditional expression `condition ? then : orElse`. [condition] is
  /// true unless `null` or `false`.
  ///
  /// ```dart
  /// Opacity(opacity: .when(loading, then: .literal(0.4), orElse: .literal(1)))
  /// ```
  factory Value.when(
    Value<bool?> condition, {
    required Value<T> then,
    required Value<T> orElse,
  }) => Expr<T>._(_Cond(_toNode(condition), _toNode(then), _toNode(orElse)));

  /// The value of each state of [states] while the widget is in it, and
  /// [orElse] in the others: a [ByState], written as the map by state of
  /// the protocol (`{"default": orElse, "selected": ...}`).
  ///
  /// ```dart
  /// Checkbox(
  ///   value: accepted,
  ///   fillColor: .byState({.selected: Color(0xFF2E7D32)}, orElse: Color(0xFF9E9E9E)),
  /// )
  /// ```
  const factory Value.byState(Map<WidgetState, T> states, {T? orElse}) =
      ByState<T>;

  /// The value of [cases] whose key equals [key], else [orElse] (`null`
  /// when not given): written as the chain of conditionals
  /// `key == k1 ? v1 : key == k2 ? v2 : orElse`, keys compared with deep
  /// equality.
  ///
  /// ```dart
  /// Radio(value: .literal('ok'), fillColor: .match(status, {
  ///   'ok': const Color(0xFF2E7D32),
  ///   'late': const Color(0xFFF9A825),
  /// }, orElse: const Color(0xFFC62828)))
  /// ```
  static Value<R> match<K extends Object?, R extends Object?>(
    Expr<K> key,
    Map<K, Value<R>> cases, {
    Value<R>? orElse,
  }) {
    var node = _toNode(orElse);
    for (final entry in cases.entries.toList().reversed) {
      node = _Cond(
        _Binary('==', key._node, _toNode(entry.key)),
        _toNode(entry.value),
        node,
      );
    }
    return Expr<R>._(node);
  }

  /// The value itself, when it is known without evaluating anything: in a
  /// `TramaActionHandler` (the arguments of a step are evaluated before the
  /// handler runs), for the constants of a decoded node and for
  /// [Value.literal]. Throws a [StateError] for an expression: builders
  /// read values with the build scope (`s.watch(node.value)`), which
  /// evaluates and tracks them.
  ///
  /// A value class of the DSL gives itself (`const Color(0xFF2E7D32)`, or
  /// the `Color` a decoded node holds, which writes the same JSON). A
  /// constant of a decoded node that is JSON with no Dart value of `T`
  /// (the map by state of a `Value<Color>`, `{"default": "#FF2E7D32",
  /// "selected": "@primary"}`, or the text of a color read as a
  /// `Value<Color>`) throws a [StateError]: builders read it with
  /// `s.raw(node.color)` and convert it with `TramaStyle`/`TramaValues`.
  /// It is `null` only when the prop is absent or holds `null`.
  T? get value => _valueOf<T>(this);
}

final class _Literal<T extends Object?> extends Value<T> {
  const _Literal(this.literal) : super._();

  /// The `T` given to [Value.literal], kept untyped so the generation and
  /// the build scope read every literal the same way.
  final Object? literal;

  @override
  String toString() => 'Value.literal($literal)';
}

T? _valueOf<T extends Object?>(Object raw) {
  final compiled = _compiledOf(raw);
  if (compiled != null) {
    final value = compiled.value;
    if (value is! TramaConstant) {
      throw StateError(
        'the value is an expression; read it with the build scope '
        '(s.watch), which evaluates it and rebuilds the node when it changes',
      );
    }
    if (raw is _Wire && raw is T) return raw as T;
    final result = compiled.coerce(value.value);
    if (result == null || result is T) return result as T?;
    if (result is num && result.toDouble() is T) return result.toDouble() as T;
    throw StateError(
      'the value is JSON with no Dart value of $T ($result): read it with '
      'the build scope (s.raw) and convert it with TramaStyle or TramaValues',
    );
  }
  final Object? literal = raw is _Literal ? raw.literal : raw;
  if (literal is Expr<Object?> ||
      (literal is _Wire && literal._dynamic != null) ||
      (literal is String && _hasMarker(literal))) {
    throw StateError('the value is an expression of the DSL: $literal');
  }
  if (literal is _Literal) return _valueOf<T>(literal);
  return literal is T ? literal : null;
}

/// The marker that [Expr.asText] puts before the marker of the expression:
/// a text made only of it is written as the expression itself.
const _wholeTag = '\u{E004}';

/// The tag of the markers of decoded texts (`_decodedText`).
const _decodedTag = '\u{E005}';

/// A text of a decoded node that holds an expression: a marker that the
/// build scope turns back into the prop ([compiledPropOf]). The prop lives
/// as long as [anchor] (the node of the document), which also keeps the
/// decoded widget that holds the text.
String _decodedText(CompiledProp prop, Object anchor) {
  final marker = '$_open$_decodedTag${_digits(++_decodedSerial)}$_close';
  _decodedTexts[marker] = WeakReference(prop);
  (_decodedTextAnchors[anchor] ??= []).add(prop);
  _decodedTextsReleased.attach(prop, marker);
  return marker;
}

var _decodedSerial = 0;
final _decodedTexts = <String, WeakReference<CompiledProp>>{};
final _decodedTextAnchors = Expando<List<CompiledProp>>('decoded texts');
final _decodedTextsReleased = Finalizer<String>(_decodedTexts.remove);

CompiledProp? _decodedTextProp(String text) =>
    text.startsWith('$_open$_decodedTag') ? _decodedTexts[text]?.target : null;

/// [text] with the tags of [Expr.asText] removed: a text that is only the
/// tag and one marker is the expression itself, given back as its node.
(String, _N?) _wholeText(String text) {
  if (!text.contains(_wholeTag)) return (text, null);
  final plain = text.replaceAll(_wholeTag, '');
  if (text.startsWith(_wholeTag) &&
      text.length == plain.length + 1 &&
      (_markerPattern.matchAsPrefix(plain)?.end ?? -1) == plain.length) {
    return (plain, _resolveMarker(plain, plain)._node);
  }
  return (plain, null);
}
