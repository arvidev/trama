/// The text of [value] as the protocol shows it: `null` is empty and an
/// integral double has no decimal part. Interpolation (`'${x}'`), `str(x)`
/// and `+` with a string all use it.
///
/// ```dart
/// tramaString(null); // ''
/// tramaString(2.0); // '2'
/// tramaString(2.5); // '2.5'
/// ```
String tramaString(Object? value) {
  if (value == null) return '';
  if (value is double && value.isFinite && value == value.truncateToDouble()) {
    return value.toInt().toString();
  }
  return value.toString();
}

/// Whether [value] counts as true in a condition (`if`, `when`, `&&`,
/// `||`, `!`, `canPop`): anything but `null` and `false`. Note that `0` and
/// `''` are true.
///
/// ```dart
/// tramaTruthy(0); // true
/// tramaTruthy(null); // false
/// ```
bool tramaTruthy(Object? value) => value != null && value != false;

/// Deep equality of JSON values: lists and maps compare by content. It is
/// what `==` and `!=` mean inside expressions.
///
/// ```dart
/// tramaEquals([1, {'a': 2}], [1, {'a': 2}]); // true
/// ```
bool tramaEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!tramaEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !tramaEquals(a[key], b[key])) return false;
    }
    return true;
  }
  return a == b;
}

/// Whether [value] is `null`, a number, a string or a boolean.
bool tramaIsPrimitive(Object? value) =>
    value == null || value is num || value is String || value is bool;

/// The protocol name of the type of [value], used in error messages:
/// `null`, `boolean`, `number`, `string`, `list`, `map` or `function` (a
/// lambda).
String tramaTypeName(Object? value) => switch (value) {
  null => 'null',
  bool() => 'boolean',
  num() => 'number',
  String() => 'string',
  List() => 'list',
  Map() => 'map',
  _ => 'function',
};
