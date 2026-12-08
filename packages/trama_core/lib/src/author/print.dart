part of 'author.dart';

const _levels = {
  '??': 1,
  '||': 2,
  '&&': 3,
  '==': 4,
  '!=': 4,
  '<': 5,
  '<=': 5,
  '>': 5,
  '>=': 5,
  '+': 6,
  '-': 6,
  '*': 7,
  '/': 7,
  '%': 7,
};

const _unaryLevel = 8;
const _primaryLevel = 9;

String _top(_N node) => _print(node).$1;

String _wrap(_N node, int min) {
  final (text, prec) = _print(node);
  return prec < min ? '($text)' : text;
}

(String, int) _print(_N node) {
  final gen = _gen!;
  switch (node) {
    case _Printed(:final text, :final prec):
      return (text, prec);
    case _Lit(:final value):
      return _literal(value);
    case _Root(:final name, :final state, :final feed):
      if (state != null) gen.addState(state);
      if (feed != null) gen.addFeed(feed);
      return (name, _primaryLevel);
    case _Bound(:final key):
      return (gen.lookup(key), _primaryLevel);
    case _Param(:final ref):
      gen.checkParam(ref);
      return ('${Protocol.paramsRoot}.${ref.name}', _primaryLevel);
    case _Compiled():
      _fail(
        'a value read from a document cannot be written into a screen; '
        'decoded nodes only render',
      );
    case _FunctionCall(:final function, :final args):
      final name = _defineFunction(function);
      return (
        '$name(${[for (final arg in args) _wrap(arg, 0)].join(', ')})',
        _primaryLevel,
      );
    case _Member(:final target, :final name):
      if (!_identifier.hasMatch(name)) {
        return _print(_Index(target, _Lit(name)));
      }
      return ('${_wrap(target, _primaryLevel)}.$name', _primaryLevel);
    case _Index(:final target, index: _Lit(value: final String key))
        when _identifier.hasMatch(key) && key != 'length':
      return _print(_Member(target, key));
    case _Index(:final target, :final index):
      return (
        '${_wrap(target, _primaryLevel)}[${_wrap(index, 0)}]',
        _primaryLevel,
      );
    case _Call(:final name, :final args):
      return (
        '$name(${[for (final arg in args) _wrap(arg, 0)].join(', ')})',
        _primaryLevel,
      );
    case _Unary(:final op, :final operand):
      return ('$op${_wrap(operand, _unaryLevel)}', _unaryLevel);
    case _Binary(:final op, :final left, :final right):
      final level = _levels[op]!;
      return ('${_wrap(left, level)} $op ${_wrap(right, level + 1)}', level);
    case _Cond(:final test, :final then, :final otherwise):
      return (
        '${_wrap(test, 1)} ? ${_wrap(then, 0)} : ${_wrap(otherwise, 0)}',
        0,
      );
    case _ListLit(:final items):
      return (
        '[${[for (final item in items) _wrap(item, 0)].join(', ')}]',
        _primaryLevel,
      );
    case _MapLit(:final keys, :final values):
      final entries = [
        for (var i = 0; i < keys.length; i++)
          '${_identifier.hasMatch(keys[i]) ? keys[i] : _quote(keys[i])}: '
              '${_wrap(values[i], 0)}',
      ];
      return ('{${entries.join(', ')}}', _primaryLevel);
    case _Lambda(:final arity, :final body):
      return gen.scoped(
        [for (var i = 0; i < arity; i++) _SymbolKey('lambda parameter')],
        (bindings) {
          final result = body([for (final b in bindings) _Bound(b.key)]);
          final text = _wrap(_toNode(result), 0);
          final names = [for (final b in bindings) b.name];
          final head = arity == 1 ? names.single : '(${names.join(', ')})';
          return ('$head => $text', 0);
        },
      );
    case _Interp(:final parts):
      final buffer = StringBuffer("'");
      for (final part in parts) {
        if (part is String) {
          buffer.write(_escape(part));
        } else {
          buffer.write('\${${_wrap(part as _N, 0)}}');
        }
      }
      buffer.write("'");
      return (buffer.toString(), _primaryLevel);
  }
}

(String, int) _literal(Object? value) {
  switch (value) {
    case null || bool():
      return ('$value', _primaryLevel);
    case num():
      final normalized = _normalize(value);
      if (normalized < 0) return ('-${_numberText(-normalized)}', _unaryLevel);
      return (_numberText(normalized), _primaryLevel);
    case String():
      return (_quote(value), _primaryLevel);
    default:
      _fail(
        'a literal of type ${value.runtimeType} does not exist in the grammar',
      );
  }
}

String _numberText(num value) {
  if (value is int) return '$value';
  final number = value as double;
  if (number == number.truncateToDouble()) {
    if (number.abs() <= 9007199254740992) return '${number.toInt()}';
    return '${BigInt.from(number)}.0';
  }
  final text = number.toString();
  final e = text.indexOf('e');
  if (e < 0) return text;
  final mantissa = text.substring(0, e);
  final exponent = int.parse(text.substring(e + 1));
  final dot = mantissa.indexOf('.');
  final digits = mantissa.replaceAll('.', '');
  final point = (dot < 0 ? mantissa.length : dot) + exponent;
  if (point <= 0) return '0.${'0' * -point}$digits';
  if (point >= digits.length) {
    return '$digits${'0' * (point - digits.length)}.0';
  }
  return '${digits.substring(0, point)}.${digits.substring(point)}';
}

String _escape(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    buffer.write(switch (rune) {
      0x5C => r'\\',
      0x27 => r"\'",
      0x24 => r'\$',
      0x0A => r'\n',
      0x09 => r'\t',
      _ => String.fromCharCode(rune),
    });
  }
  return buffer.toString();
}

String _quote(String text) => "'${_escape(text)}'";

Object? _json(Object? value) {
  switch (value) {
    case Expr<Object?>():
      return {r'$': _top(value._node)};
    case _Wire():
      final expr = value._dynamic;
      return expr != null ? {r'$': _top(expr._node)} : _json(value._constant);
    case _Literal(:final literal):
      return _json(literal);
    case null || bool():
      return value;
    case num():
      return _normalize(value);
    case Enum(:final name):
      return name;
    case Duration(:final inMilliseconds):
      return inMilliseconds;
    case String():
      final (text, whole) = _wholeText(value);
      if (whole != null) return {r'$': _top(whole)};
      return _hasMarker(text) ? {r'$': _top(_interpolation(text))} : text;
    case List<Object?>():
      return [for (final item in value) _json(item)];
    case Map<Object?, Object?>():
      if (value.length == 1 && value.containsKey(r'$')) {
        return {r'$': _top(_toNode(value))};
      }
      return <String, Object?>{
        for (final entry in value.entries)
          _mapKey(entry.key): _json(entry.value),
      };
    case ExprTemplate():
      return _exprTemplate(value);
    case Feed<Object?>():
      _gen!.addFeed(value);
      return value.name;
    case Widget():
      _fail('widget used as a value; widgets go in child:, children: or slots');
    case Action():
      _fail('action used as a value; actions go in event lists');
    default:
      _fail('a value of type ${value.runtimeType} does not fit in JSON');
  }
}

bool _isDynamic(Object? json) => json is Map && json.containsKey(r'$');

(String, int) _condition(Object? value) {
  if (value is bool) return (_literal(value).$1, _primaryLevel);
  if (value is Expr<Object?>) return _print(value._node);
  _fail('a condition must be an Expr or a bool, not ${value.runtimeType}');
}

String _path(Ref<Object?> ref, String what) {
  var node = ref._node;
  while (true) {
    switch (node) {
      case _Member(:final target) || _Index(:final target):
        node = target;
        continue;
      case _Param(:final ref):
        _fail(
          '$what: the screen parameter "${ref.name}" is read-only; copy it '
          'to a state in onInit if the screen needs to change it',
        );
      case _Root(:final name, :final state):
        if (name == Protocol.envRoot) _fail('$what: "env" is read-only');
        if (name == Protocol.paramsRoot) {
          _fail('$what: "params" is read-only');
        }
        if (state == null && name != Protocol.stateRoot) {
          _fail('$what: "$name" is not a state declared with state()');
        }
      case _Bound(:final key):
        if (!key.writable) {
          _fail('$what: ${key.description} cannot be written');
        }
      default:
        _fail('$what must be a path of a state or of a ForEach item');
    }
    break;
  }
  return _top(ref._node);
}
