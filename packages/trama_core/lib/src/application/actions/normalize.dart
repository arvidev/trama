import '../../domain/errors.dart';

const _maxDepth = 64;

/// Converts the result of a host action into JSON before `as`: JSON types
/// pass; an enum becomes its `name`; a `DateTime`, ISO-8601; an object with
/// `toJson()`, its result, also normalized; maps and lists, recursively. Any
/// other type throws an [ActionException].
Object? normalizeActionResult(Object? value) => _normalize(value, 0);

Object? _normalize(Object? value, int depth) {
  if (value == null || value is String || value is bool || value is num) {
    return value;
  }
  if (depth >= _maxDepth) {
    throw ActionException(
      'the result is deeper than $_maxDepth levels; is there a cycle?',
    );
  }
  switch (value) {
    case Enum(:final name):
      return name;
    case DateTime():
      return value.toIso8601String();
    case Map():
      return _map(value, depth + 1);
    case Iterable():
      return _list(value, depth + 1);
  }
  return _normalize(_toJson(value), depth + 1);
}

Object? _toJson(Object value) {
  final Function method;
  try {
    if (value case dynamic(toJson: final Function found)) {
      method = found;
    } else {
      throw ActionException(
        'the result (${value.runtimeType}) has a toJson that is not a method',
      );
    }
  } on NoSuchMethodError {
    throw ActionException(
      'the result (${value.runtimeType}) is not JSON and has no toJson()',
    );
  }
  return Function.apply(method, const []);
}

Object _map(Map<Object?, Object?> map, int depth) {
  var changed = map is! Map<String, Object?>;
  final out = <String, Object?>{};
  for (final MapEntry(:key, :value) in map.entries) {
    final normalized = _normalize(value, depth);
    if (!identical(normalized, value)) changed = true;
    out[_key(key)] = normalized;
  }
  return changed ? out : map;
}

String _key(Object? key) => switch (key) {
  String() => key,
  Enum(:final name) => name,
  num() || bool() => '$key',
  _ => throw ActionException(
    'map key ${key.runtimeType} in the result is not a text',
  ),
};

Object _list(Iterable<Object?> items, int depth) {
  var changed = items is! List<Object?>;
  final out = <Object?>[];
  for (final item in items) {
    final normalized = _normalize(item, depth);
    if (!identical(normalized, item)) changed = true;
    out.add(normalized);
  }
  return changed ? out : items;
}
