import '../errors.dart';
import 'ast.dart';

enum _Kind { number, string, ident, punct, end }

class _Token {
  const _Token(this.kind, this.text, this.value, this.position);
  final _Kind kind;
  final String text;
  final Object? value;
  final int position;
}

class _Lexer {
  _Lexer(this.source, this.nesting);

  final String source;
  final int nesting;
  final List<_Token> tokens = [];
  int _i = 0;

  static const _double = ['=>', '==', '!=', '<=', '>=', '&&', '||', '??'];
  static const _single = '+-*/%!<>?:.,()[]{}';

  List<_Token> run() {
    while (_i < source.length) {
      final char = source[_i];
      if (char == ' ' || char == '\n' || char == '\t' || char == '\r') {
        _i++;
        continue;
      }
      final start = _i;
      if (_isDigit(char)) {
        tokens.add(_number(start));
      } else if (_isIdentStart(char)) {
        while (_i < source.length && _isIdentPart(source[_i])) {
          _i++;
        }
        tokens.add(
          _Token(_Kind.ident, source.substring(start, _i), null, start),
        );
      } else if (char == "'" || char == '"') {
        tokens.add(_Token(_Kind.string, '', _string(), start));
      } else {
        final pair = _i + 1 < source.length ? source.substring(_i, _i + 2) : '';
        if (_double.contains(pair)) {
          _i += 2;
          tokens.add(_Token(_Kind.punct, pair, null, start));
        } else if (_single.contains(char)) {
          _i++;
          tokens.add(_Token(_Kind.punct, char, null, start));
        } else {
          _fail('unexpected character "$char"', start);
        }
      }
    }
    tokens.add(_Token(_Kind.end, '', null, source.length));
    return tokens;
  }

  _Token _number(int start) {
    while (_i < source.length && _isDigit(source[_i])) {
      _i++;
    }
    var decimal = false;
    if (_i + 1 < source.length &&
        source[_i] == '.' &&
        _isDigit(source[_i + 1])) {
      decimal = true;
      _i++;
      while (_i < source.length && _isDigit(source[_i])) {
        _i++;
      }
    }
    final text = source.substring(start, _i);
    final Object? value = decimal ? double.parse(text) : int.tryParse(text);
    if (value == null || (value is double && !value.isFinite)) {
      _fail('number "$text" out of range', start);
    }
    return _Token(_Kind.number, text, value, start);
  }

  List<Object> _string() {
    final quote = source[_i];
    final start = _i;
    _i++;
    final parts = <Object>[];
    final buffer = StringBuffer();
    while (true) {
      if (_i >= source.length) _fail('unterminated string', start);
      final char = source[_i];
      if (char == quote) {
        _i++;
        break;
      }
      if (char == r'\') {
        if (_i + 1 >= source.length) _fail('unterminated string', start);
        final next = source[_i + 1];
        buffer.write(switch (next) {
          'n' => '\n',
          't' => '\t',
          _ => next,
        });
        _i += 2;
        continue;
      }
      if (char == r'$' && _i + 1 < source.length && source[_i + 1] == '{') {
        final end = _matchBrace(_i + 2, nesting + 1);
        if (buffer.isNotEmpty) {
          parts.add(buffer.toString());
          buffer.clear();
        }
        parts.add(
          ExprParser._nested(
            source.substring(_i + 2, end),
            nesting + 1,
          ).parse(),
        );
        _i = end + 1;
        continue;
      }
      buffer.write(char);
      _i++;
    }
    if (buffer.isNotEmpty || parts.isEmpty) parts.add(buffer.toString());
    return parts;
  }

  int _matchBrace(int from, int level) {
    if (level > ExprParser.maxNesting) {
      _fail('interpolation nested too deeply', from);
    }
    var depth = 1;
    var i = from;
    while (i < source.length) {
      final char = source[i];
      if (char == "'" || char == '"') {
        i = _skipString(i, level);
        continue;
      }
      if (char == '{') depth++;
      if (char == '}') {
        depth--;
        if (depth == 0) return i;
      }
      i++;
    }
    _fail('unterminated interpolation', from);
  }

  int _skipString(int from, int level) {
    final quote = source[from];
    var i = from + 1;
    while (i < source.length) {
      final char = source[i];
      if (char == r'\') {
        i += 2;
        continue;
      }
      if (char == quote) return i + 1;
      if (char == r'$' && i + 1 < source.length && source[i + 1] == '{') {
        i = _matchBrace(i + 2, level + 1) + 1;
        continue;
      }
      i++;
    }
    _fail('unterminated string', from);
  }

  Never _fail(String message, int position) => throw ExpressionException(
    '$message at position $position',
    source: source,
  );

  static bool _isDigit(String c) {
    final u = c.codeUnitAt(0);
    return u >= 48 && u <= 57;
  }

  static bool _isIdentStart(String c) {
    final u = c.codeUnitAt(0);
    return (u >= 65 && u <= 90) || (u >= 97 && u <= 122) || u == 95;
  }

  static bool _isIdentPart(String c) => _isIdentStart(c) || _isDigit(c);
}

/// Parses an expression into an [ExprNode] tree; most code uses
/// `TramaExpr.parse`, which keeps the source too.
///
/// It is a hand-written recursive descent parser, without code generation
/// or `eval`. Strings take `'` or `"`, the escapes `\n`, `\t` and `\x`
/// (the character itself) and `${...}` interpolation; numbers are decimal
/// (`3`, `2.5`); an integer too large for `int` is an error. Nesting is limited
/// to [maxNesting] levels, counting the `${...}` inside strings.
///
/// ```dart
/// final node = ExprParser('a + b * 2').parse();
/// node is BinaryNode; // true, with op '+'
/// ```
class ExprParser {
  /// Tokenizes [source]; a lexical error is an [ExpressionException].
  ExprParser(String source) : this._nested(source, 0);

  ExprParser._nested(this.source, int nesting)
    : _nesting = nesting,
      _tokens = _Lexer(source, nesting).run();

  /// The deepest nesting accepted, to keep recursion bounded.
  static const maxNesting = 128;

  /// The expression text.
  final String source;
  final List<_Token> _tokens;
  int _pos = 0;
  int _nesting;

  /// Parses the whole source; a syntax error is an [ExpressionException].
  ExprNode parse() {
    if (_peek.kind == _Kind.end) _fail('empty expression');
    final node = _expr();
    if (_peek.kind != _Kind.end) _fail('unexpected "${_describe(_peek)}"');
    return node;
  }

  _Token get _peek => _tokens[_pos];

  _Token _advance() => _tokens[_pos++];

  bool _check(String punct, [int offset = 0]) {
    final index = _pos + offset;
    if (index >= _tokens.length) return false;
    final token = _tokens[index];
    return token.kind == _Kind.punct && token.text == punct;
  }

  bool _match(String punct) {
    if (_check(punct)) {
      _pos++;
      return true;
    }
    return false;
  }

  void _expect(String punct) {
    if (!_match(punct)) {
      _fail('expected "$punct" and found "${_describe(_peek)}"');
    }
  }

  String _describe(_Token token) => switch (token.kind) {
    _Kind.end => 'end of expression',
    _Kind.string => 'string',
    _ => token.text,
  };

  Never _fail(String message) => throw ExpressionException(
    '$message at position ${_peek.position}',
    source: source,
  );

  ExprNode _expr() {
    if (_nesting >= maxNesting) _fail('expression nested too deeply');
    _nesting++;
    try {
      return _conditional();
    } finally {
      _nesting--;
    }
  }

  ExprNode _conditional() {
    final test = _binary(0);
    if (!_match('?')) return test;
    final then = _expr();
    _expect(':');
    final otherwise = _expr();
    return ConditionalNode(test, then, otherwise);
  }

  static const _levels = <List<String>>[
    ['??'],
    ['||'],
    ['&&'],
    ['==', '!='],
    ['<', '<=', '>', '>='],
    ['+', '-'],
    ['*', '/', '%'],
  ];

  ExprNode _binary(int level) {
    if (level == _levels.length) return _unary();
    var left = _binary(level + 1);
    while (true) {
      final token = _peek;
      if (token.kind != _Kind.punct || !_levels[level].contains(token.text)) {
        return left;
      }
      _pos++;
      left = BinaryNode(token.text, left, _binary(level + 1));
    }
  }

  ExprNode _unary() {
    var prefixes = 0;
    final ops = <String>[];
    while (_check('!') || _check('-')) {
      if (++prefixes > maxNesting) _fail('expression nested too deeply');
      ops.add(_advance().text);
    }
    var node = _postfix();
    for (final op in ops.reversed) {
      node = UnaryNode(op, node);
    }
    return node;
  }

  ExprNode _postfix() {
    var node = _primary();
    while (true) {
      if (_match('.')) {
        final token = _advance();
        if (token.kind != _Kind.ident) {
          _pos--;
          _fail('expected a name after "."');
        }
        node = MemberNode(node, token.text);
      } else if (_match('[')) {
        final index = _expr();
        _expect(']');
        node = IndexNode(node, index);
      } else if (_check('(')) {
        final name = _calleeName(node);
        if (name == null) {
          _fail('a function can only be called by its name');
        }
        _pos++;
        node = CallNode(name, _arguments(')'));
      } else {
        return node;
      }
    }
  }

  static String? _calleeName(ExprNode node) => switch (node) {
    IdentNode(:final name) => name,
    MemberNode(:final target, :final name) => switch (_calleeName(target)) {
      final String prefix => '$prefix.$name',
      null => null,
    },
    _ => null,
  };

  List<ExprNode> _arguments(String close) {
    final args = <ExprNode>[];
    if (_match(close)) return args;
    do {
      args.add(_expr());
    } while (_match(','));
    _expect(close);
    return args;
  }

  ExprNode _primary() {
    final token = _peek;
    switch (token.kind) {
      case _Kind.number:
        _pos++;
        return LiteralNode(token.value);
      case _Kind.string:
        _pos++;
        final parts = token.value! as List<Object>;
        if (parts.length == 1 && parts[0] is String) {
          return LiteralNode(parts[0]);
        }
        return InterpolationNode([
          for (final part in parts) part is ExprNode ? part : LiteralNode(part),
        ]);
      case _Kind.ident:
        if (_check('=>', 1)) {
          _pos += 2;
          return LambdaNode([token.text], _expr());
        }
        _pos++;
        return switch (token.text) {
          'true' => const LiteralNode(true),
          'false' => const LiteralNode(false),
          'null' => const LiteralNode(null),
          _ => IdentNode(token.text),
        };
      case _Kind.punct:
        if (token.text == '(') {
          final params = _lambdaParams();
          if (params != null) return LambdaNode(params, _expr());
          _pos++;
          final inner = _expr();
          _expect(')');
          return inner;
        }
        if (token.text == '[') {
          _pos++;
          return ListNode(_arguments(']'));
        }
        if (token.text == '{') {
          _pos++;
          return _map();
        }
        _fail('unexpected "${token.text}"');
      case _Kind.end:
        _fail('incomplete expression');
    }
  }

  List<String>? _lambdaParams() {
    var index = _pos + 1;
    final params = <String>[];
    if (_tokens[index].kind == _Kind.ident) {
      params.add(_tokens[index].text);
      index++;
      while (_isPunct(index, ',') && _tokens[index + 1].kind == _Kind.ident) {
        params.add(_tokens[index + 1].text);
        index += 2;
      }
    }
    if (!_isPunct(index, ')') || !_isPunct(index + 1, '=>')) return null;
    _pos = index + 2;
    return params;
  }

  bool _isPunct(int index, String text) =>
      index < _tokens.length &&
      _tokens[index].kind == _Kind.punct &&
      _tokens[index].text == text;

  ExprNode _map() {
    final keys = <String>[];
    final values = <ExprNode>[];
    if (_match('}')) return MapNode(keys, values);
    do {
      final token = _advance();
      if (token.kind == _Kind.ident) {
        keys.add(token.text);
      } else if (token.kind == _Kind.string) {
        final parts = token.value! as List<Object>;
        if (parts.length != 1 || parts[0] is! String) {
          _pos--;
          _fail('a map key does not accept interpolation');
        }
        keys.add(parts[0] as String);
      } else {
        _pos--;
        _fail('invalid map key');
      }
      _expect(':');
      values.add(_expr());
    } while (_match(','));
    _expect('}');
    return MapNode(keys, values);
  }
}
