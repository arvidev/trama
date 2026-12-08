import '../../domain/contract/core_function_specs.dart';
import '../../domain/errors.dart';
import '../../domain/values.dart';
import '../registry/definitions.dart';
import '../registry/registry.dart';
import 'evaluator.dart';

const _maxRange = 10000;
const _powers = [
  1.0,
  1e1,
  1e2,
  1e3,
  1e4,
  1e5,
  1e6,
  1e7,
  1e8,
  1e9,
  1e10,
  1e11,
  1e12,
  1e13,
  1e14,
  1e15,
];
const _maxDigits = 15;

num? _finiteOrNull(num? value) =>
    value == null || (value is double && !value.isFinite) ? null : value;

Never _bad(String fn, String message) =>
    throw ExpressionException('$fn: $message');

Object? _at(List<Object?> args, int index) =>
    index < args.length ? args[index] : null;

String _text(List<Object?> args, int index) => tramaString(_at(args, index));

num _number(List<Object?> args, int index, String fn) {
  final value = _at(args, index);
  if (value is num) return value;
  _bad(fn, 'argument ${index + 1} must be a number');
}

int _integer(List<Object?> args, int index, String fn) {
  final value = _at(args, index);
  if (value is int) return value;
  if (value is double && value == value.truncateToDouble()) {
    return value.toInt();
  }
  _bad(fn, 'argument ${index + 1} must be an integer');
}

int _count(List<Object?> args, int index, String fn) {
  final value = _integer(args, index, fn);
  return value < 0 ? 0 : value;
}

List<Object?> _list(List<Object?> args, int index, String fn) {
  final value = _at(args, index);
  if (value == null) return const [];
  if (value is List) return value;
  _bad(fn, 'argument ${index + 1} must be a list');
}

Map<Object?, Object?> _map(List<Object?> args, int index, String fn) {
  final value = _at(args, index);
  if (value == null) return const {};
  if (value is Map) return value;
  _bad(fn, 'argument ${index + 1} must be a map');
}

TramaCallable _callable(List<Object?> args, int index, String fn) {
  final value = _at(args, index);
  if (value is TramaCallable) return value;
  _bad(fn, 'argument ${index + 1} must be a function');
}

int _length(Object? value, String fn) => switch (value) {
  null => 0,
  String() => value.length,
  List() => value.length,
  Map() => value.length,
  _ => _bad(fn, 'expected a text, a list or a map'),
};

int _compare(Object? a, Object? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  if (a is num && b is num) return a.compareTo(b);
  if (a is String && b is String) return a.compareTo(b);
  if (a is bool && b is bool) return a == b ? 0 : (a ? 1 : -1);
  _bad('sort', 'values are not comparable');
}

/// How many times [pattern] occurs in [text] without overlapping, as
/// `replaceAll` replaces it; an empty [pattern] occurs between every two
/// characters and at both ends.
int _occurrences(String text, String pattern) {
  if (pattern.isEmpty) return text.length + 1;
  var count = 0;
  for (
    var at = text.indexOf(pattern);
    at >= 0;
    at = text.indexOf(pattern, at + pattern.length)
  ) {
    count++;
  }
  return count;
}

List<num> _numbers(List<Object?> args, String fn) {
  final source = args.length == 1 && args[0] is List
      ? args[0]! as List<Object?>
      : args;
  return [
    for (final value in source)
      if (value is num) value else _bad(fn, 'expected numbers'),
  ];
}

/// The built-in functions: each spec of [CoreFunctionSpecs] with its
/// implementation. Text (`str`, `upper`, `lower`, `trim`, `startsWith`,
/// `endsWith`, `replace`, `split`, `join`, `contains`), numbers (`num`,
/// `int`, `round`, `floor`, `ceil`, `abs`, `min`, `max`, `clamp`),
/// collections (`len`, `isEmpty`, `isNotEmpty`, `map`, `filter`, `find`,
/// `any`, `all`, `sum`, `sort`, `reverse`, `first`, `last`, `take`, `skip`,
/// `range`, `keys`, `values`, `append`, `removeAt`, `put`, `merge`).
///
/// Use [coreFunctions] to register them; this list is for tools that need
/// the definitions themselves.
final List<FunctionDefinition> coreFunctionDefinitions = List.unmodifiable([
  FunctionDefinition(CoreFunctionSpecs.str, (a) => _text(a, 0)),
  FunctionDefinition(CoreFunctionSpecs.upper, (a) => _text(a, 0).toUpperCase()),
  FunctionDefinition(CoreFunctionSpecs.lower, (a) => _text(a, 0).toLowerCase()),
  FunctionDefinition(CoreFunctionSpecs.trim, (a) => _text(a, 0).trim()),
  FunctionDefinition(
    CoreFunctionSpecs.startsWith,
    (a) => _text(a, 0).startsWith(_text(a, 1)),
  ),
  FunctionDefinition(
    CoreFunctionSpecs.endsWith,
    (a) => _text(a, 0).endsWith(_text(a, 1)),
  ),
  FunctionDefinition(CoreFunctionSpecs.replace, (a) {
    final text = _text(a, 0);
    final from = _text(a, 1);
    final to = _text(a, 2);
    if (to.length > from.length) {
      Evaluator.reserve(
        text.length + _occurrences(text, from) * (to.length - from.length),
        'replace',
      );
    }
    return text.replaceAll(from, to);
  }),
  FunctionDefinition(
    CoreFunctionSpecs.split,
    (a) => _text(a, 0).split(_text(a, 1)),
  ),
  FunctionDefinition(CoreFunctionSpecs.join, (a) {
    final parts = _list(a, 0, 'join').map(tramaString).toList();
    final separator = a.length > 1 ? _text(a, 1) : '';
    var size = parts.isEmpty ? 0 : (parts.length - 1) * separator.length;
    for (final part in parts) {
      size += part.length;
    }
    Evaluator.reserve(size, 'join');
    return parts.join(separator);
  }),
  FunctionDefinition(CoreFunctionSpecs.contains, (a) {
    final target = _at(a, 0);
    final needle = _at(a, 1);
    if (target == null) return false;
    if (target is String) return target.contains(tramaString(needle));
    if (target is List) return target.any((item) => tramaEquals(item, needle));
    if (target is Map) return target.containsKey(needle);
    _bad('contains', 'expected a text, a list or a map');
  }),
  FunctionDefinition(CoreFunctionSpecs.num, (a) {
    final value = _at(a, 0);
    if (value is num) return value;
    if (value is String) {
      return _finiteOrNull(num.tryParse(value.trim().replaceAll(',', '.')));
    }
    return null;
  }),
  FunctionDefinition(CoreFunctionSpecs.int, (a) {
    final value = _at(a, 0);
    if (value is num) return value.isFinite ? value.truncate() : null;
    if (value is String) {
      return _finiteOrNull(
        num.tryParse(value.trim().replaceAll(',', '.')),
      )?.truncate();
    }
    return null;
  }),
  FunctionDefinition(CoreFunctionSpecs.round, (a) {
    final value = _number(a, 0, 'round');
    if (a.length < 2) return value.round();
    final digits = _integer(a, 1, 'round');
    if (digits < 0 || digits > _maxDigits) {
      _bad('round', 'the decimal places must be from 0 to $_maxDigits');
    }
    final factor = _powers[digits];
    final scaled = value * factor;
    if (!scaled.isFinite) return value.toDouble();
    return scaled.roundToDouble() / factor;
  }),
  FunctionDefinition(
    CoreFunctionSpecs.floor,
    (a) => _number(a, 0, 'floor').floor(),
  ),
  FunctionDefinition(
    CoreFunctionSpecs.ceil,
    (a) => _number(a, 0, 'ceil').ceil(),
  ),
  FunctionDefinition(CoreFunctionSpecs.abs, (a) => _number(a, 0, 'abs').abs()),
  FunctionDefinition(CoreFunctionSpecs.min, (a) {
    final values = _numbers(a, 'min');
    if (values.isEmpty) return null;
    return values.reduce((x, y) => x < y ? x : y);
  }),
  FunctionDefinition(CoreFunctionSpecs.max, (a) {
    final values = _numbers(a, 'max');
    if (values.isEmpty) return null;
    return values.reduce((x, y) => x > y ? x : y);
  }),
  FunctionDefinition(
    CoreFunctionSpecs.clamp,
    (a) => _number(
      a,
      0,
      'clamp',
    ).clamp(_number(a, 1, 'clamp'), _number(a, 2, 'clamp')),
  ),
  FunctionDefinition(CoreFunctionSpecs.len, (a) => _length(_at(a, 0), 'len')),
  FunctionDefinition(
    CoreFunctionSpecs.isEmpty,
    (a) => _length(_at(a, 0), 'isEmpty') == 0,
  ),
  FunctionDefinition(
    CoreFunctionSpecs.isNotEmpty,
    (a) => _length(_at(a, 0), 'isNotEmpty') != 0,
  ),
  FunctionDefinition(CoreFunctionSpecs.map, (a) {
    final fn = _callable(a, 1, 'map');
    final source = _list(a, 0, 'map');
    return <Object?>[
      for (var i = 0; i < source.length; i++) fn.call([source[i], i]),
    ];
  }),
  FunctionDefinition(CoreFunctionSpecs.filter, (a) {
    final fn = _callable(a, 1, 'filter');
    final source = _list(a, 0, 'filter');
    return <Object?>[
      for (var i = 0; i < source.length; i++)
        if (tramaTruthy(fn.call([source[i], i]))) source[i],
    ];
  }),
  FunctionDefinition(CoreFunctionSpecs.find, (a) {
    final fn = _callable(a, 1, 'find');
    for (final item in _list(a, 0, 'find')) {
      if (tramaTruthy(fn.call([item]))) return item;
    }
    return null;
  }),
  FunctionDefinition(CoreFunctionSpecs.any, (a) {
    final fn = _callable(a, 1, 'any');
    return _list(a, 0, 'any').any((item) => tramaTruthy(fn.call([item])));
  }),
  FunctionDefinition(CoreFunctionSpecs.all, (a) {
    final fn = _callable(a, 1, 'all');
    return _list(a, 0, 'all').every((item) => tramaTruthy(fn.call([item])));
  }),
  FunctionDefinition(CoreFunctionSpecs.sum, (a) {
    final fn = a.length > 1 ? _callable(a, 1, 'sum') : null;
    num total = 0;
    for (final item in _list(a, 0, 'sum')) {
      final value = fn == null ? item : fn.call([item]);
      if (value == null) continue;
      if (value is! num) _bad('sum', 'expected numbers');
      total += value;
    }
    return total;
  }),
  FunctionDefinition(CoreFunctionSpecs.sort, (a) {
    final source = _list(a, 0, 'sort');
    final fn = a.length > 1 ? _callable(a, 1, 'sort') : null;
    final keyed = [
      for (var i = 0; i < source.length; i++)
        (fn == null ? source[i] : fn.call([source[i]]), i, source[i]),
    ];
    keyed.sort((x, y) {
      final order = _compare(x.$1, y.$1);
      return order != 0 ? order : x.$2.compareTo(y.$2);
    });
    return <Object?>[for (final entry in keyed) entry.$3];
  }),
  FunctionDefinition(
    CoreFunctionSpecs.reverse,
    (a) => _list(a, 0, 'reverse').reversed.toList(),
  ),
  FunctionDefinition(CoreFunctionSpecs.first, (a) {
    final source = _list(a, 0, 'first');
    return source.isEmpty ? null : source.first;
  }),
  FunctionDefinition(CoreFunctionSpecs.last, (a) {
    final source = _list(a, 0, 'last');
    return source.isEmpty ? null : source.last;
  }),
  FunctionDefinition(
    CoreFunctionSpecs.take,
    (a) => _list(a, 0, 'take').take(_count(a, 1, 'take')).toList(),
  ),
  FunctionDefinition(
    CoreFunctionSpecs.skip,
    (a) => _list(a, 0, 'skip').skip(_count(a, 1, 'skip')).toList(),
  ),
  FunctionDefinition(CoreFunctionSpecs.range, (a) {
    final start = a.length > 1 ? _integer(a, 0, 'range') : 0;
    final end = _integer(a, a.length > 1 ? 1 : 0, 'range');
    if (end > start && (end - start < 0 || end - start > _maxRange)) {
      _bad('range', 'limit of $_maxRange items');
    }
    return <Object?>[for (var i = start; i < end; i++) i];
  }),
  FunctionDefinition(
    CoreFunctionSpecs.keys,
    (a) => _map(a, 0, 'keys').keys.toList(),
  ),
  FunctionDefinition(
    CoreFunctionSpecs.values,
    (a) => _map(a, 0, 'values').values.toList(),
  ),
  FunctionDefinition(
    CoreFunctionSpecs.append,
    (a) => <Object?>[..._list(a, 0, 'append'), _at(a, 1)],
  ),
  FunctionDefinition(CoreFunctionSpecs.removeAt, (a) {
    final source = _list(a, 0, 'removeAt');
    final index = _integer(a, 1, 'removeAt');
    if (index < 0 || index >= source.length) return source;
    return List<Object?>.of(source)..removeAt(index);
  }),
  FunctionDefinition(
    CoreFunctionSpecs.put,
    (a) => <String, Object?>{
      for (final entry in _map(a, 0, 'put').entries)
        tramaString(entry.key): entry.value,
      _text(a, 1): _at(a, 2),
    },
  ),
  FunctionDefinition(
    CoreFunctionSpecs.merge,
    (a) => <String, Object?>{
      for (final entry in _map(a, 0, 'merge').entries)
        tramaString(entry.key): entry.value,
      for (final entry in _map(a, 1, 'merge').entries)
        tramaString(entry.key): entry.value,
    },
  ),
]);

/// The module of the built-in functions: `registry.use(coreFunctions)`.
///
/// Every registry that runs documents needs it (`coreWidgets` of
/// `trama_flutter` includes it):
///
/// ```dart
/// final registry = TramaRegistry<void>()
///   ..use(coreFunctions)
///   ..use(sdkActions);
/// ```
void coreFunctions<B>(TramaRegistry<B> registry) {
  for (final definition in coreFunctionDefinitions) {
    registry.function(definition);
  }
}
