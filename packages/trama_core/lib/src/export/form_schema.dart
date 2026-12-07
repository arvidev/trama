import 'dart:convert';

import '../domain/contract/catalog.dart';
import '../domain/contract/prop_type.dart';
import '../domain/contract/specs.dart';
import '../domain/expr/ast.dart';
import '../domain/protocol/document.dart';

const _schemaDialect = 'https://json-schema.org/draft/2020-12/schema';

/// The JSON Schema of one form of a screen: what [formSchemas] gives.
final class FormSchema {
  /// The schema of the form [form] of [screen].
  const FormSchema({
    required this.screen,
    required this.form,
    required this.location,
    required this.schema,
  });

  /// The id of the screen, as `shop/signup`.
  final String screen;

  /// The id of the `form` node (its `Key`), or `form<n>` for the n-th form
  /// of the screen without one.
  final String form;

  /// The JSON path of the `form` node, as `root.children[0]`.
  final String location;

  /// The JSON Schema (Draft 2020-12).
  final Map<String, Object?> schema;

  /// [schema] as indented JSON with a trailing newline.
  String format() => '${const JsonEncoder.withIndent('  ').convert(schema)}\n';
}

/// The JSON Schema of the values of each `form` of [document], so a
/// backend validates the payload a screen sends with the same rules.
///
/// A field is a node under the form whose component, in [catalog], has
/// `bind` and a `validator` prop (`textFormField`, `formField`,
/// `dropdownButtonFormField`... and the form fields of a design system).
/// The schema is an object with one property per state path a field binds
/// (`address.city` becomes nested objects):
///
/// - `type` comes from the `bind` type of the spec, or from the initial
///   value of the state when the spec binds `any`; a `null` initial value
///   allows `null`.
/// - `enum` lists the constant `value`s of the items of a dropdown.
/// - `maxLength` comes from a constant `maxLength` prop.
/// - Each rule of the `validator` (a chain of `test ? 'message' : ...`)
///   becomes JSON Schema keywords when its test only reads `value`:
///   emptiness (`value == ''`, `trim(value) == ''`, `isEmpty(value)`),
///   `value == null`, lengths (`len(value) < 8`, `value.length > 20`),
///   numbers (`value < 18` on a number field), equality (`value ==
///   true`), `contains`, `startsWith` and `endsWith` with a constant text,
///   combined with `!`, `&&` and `||`. A field whose rules reject an empty
///   or `null` value is `required`.
/// - `x-trama-rules` lists every rule with its message, the test that
///   makes it fail and whether it was translated; a rule that reads other
///   state (`value != password`) or uses another function stays only
///   there, for the backend to implement. `x-trama-validator` keeps the
///   whole expression.
/// - A field under an `if` is never `required`; `x-trama-if` has the
///   condition.
///
/// Fields bound to a local (inside `for`) or under another form are not
/// part of the form; the contents of templates (`use`) are not read.
List<FormSchema> formSchemas(TramaDocument document, TramaCatalog catalog) {
  final screen = document.id ?? '';
  final forms = <FormSchema>[];
  var count = 0;
  void walk(TramaNode node) {
    if (node.type == 'form') {
      count++;
      final fields = <_Field>[];
      for (final child in _contents(node)) {
        _collect(child, catalog, fields, const []);
      }
      final form = node.id.startsWith('@') ? 'form$count' : node.id;
      forms.add(
        FormSchema(
          screen: screen,
          form: form,
          location: node.location,
          schema: _formSchema(document, screen, form, node.location, fields),
        ),
      );
    }
    _contents(node).forEach(walk);
  }

  walk(document.root);
  return forms;
}

Iterable<TramaNode> _contents(TramaNode node) => [
  ...node.children,
  ...node.slots.values,
  for (final list in node.listSlots.values) ...list,
];

final class _Field {
  _Field(this.node, this.spec, this.conditions);

  final TramaNode node;
  final ComponentSpec spec;
  final List<TramaExpr> conditions;
}

void _collect(
  TramaNode node,
  TramaCatalog catalog,
  List<_Field> fields,
  List<TramaExpr> conditions,
) {
  if (node.type == 'form') return;
  final inside = [...conditions, ?node.condition];
  final spec = node.type == null ? null : catalog.components[node.type];
  if (spec != null &&
      spec.bind != null &&
      spec.props.containsKey('validator') &&
      node.bind != null &&
      node.repeat == null) {
    fields.add(_Field(node, spec, inside));
  }
  for (final child in _contents(node)) {
    _collect(child, catalog, fields, inside);
  }
}

Map<String, Object?> _formSchema(
  TramaDocument document,
  String screen,
  String form,
  String location,
  List<_Field> fields,
) {
  final root = _ObjectSchema();
  for (final field in fields) {
    final path = _path(field.node.bind!.root);
    if (path == null || !document.initialState.containsKey(path.first)) {
      continue;
    }
    var object = root;
    for (final key in path.take(path.length - 1)) {
      object = object.objects[key] ??= _ObjectSchema();
    }
    final name = path.last;
    if (object.properties.containsKey(name)) continue;
    final (schema, required) = _fieldSchema(field, _initial(document, path));
    object.properties[name] = schema;
    if (required && field.conditions.isEmpty) object.required.add(name);
  }
  return {
    r'$schema': _schemaDialect,
    'title': 'Form "$form" of $screen',
    'description':
        'The values of the fields of the form "$form" of the screen $screen, '
        'by the state path each field binds. x-trama-rules lists the rules '
        'of the validators; those with "translated": false read other state '
        'or functions JSON Schema cannot express, and the backend checks '
        'them itself.',
    ...root.toJson(),
    'x-trama-screen': screen,
    'x-trama-form': form,
    'x-trama-location': location,
  };
}

final class _ObjectSchema {
  final Map<String, Map<String, Object?>> properties = {};
  final Map<String, _ObjectSchema> objects = {};
  final List<String> required = [];

  Map<String, Object?> toJson() => {
    'type': 'object',
    'properties': {
      ...properties,
      for (final MapEntry(:key, :value) in objects.entries) key: value.toJson(),
    },
    if (required.isNotEmpty) 'required': required,
  };
}

/// The keys of a path of names, as `address.city`; `null` with an index.
List<String>? _path(ExprNode node) => switch (node) {
  IdentNode(:final name) => [name],
  MemberNode(:final target, :final name) => switch (_path(target)) {
    final List<String> keys => [...keys, name],
    null => null,
  },
  _ => null,
};

Object? _initial(TramaDocument document, List<String> path) {
  Object? value = document.initialState;
  for (final key in path) {
    value = value is Map ? value[key] : null;
  }
  return value;
}

/// The JSON type of a field: `string`, `boolean`, `number`, `integer`,
/// `array`, `object` or `null` when unknown.
String? _jsonType(PropType bind, Object? initial) => switch (bind) {
  StringType() => 'string',
  BooleanType() => 'boolean',
  IntegerType() => 'integer',
  NumberType() => 'number',
  ListType() => 'array',
  MapType() => 'object',
  ValueType(:final jsonTypes) when jsonTypes.length == 1 => jsonTypes.single,
  _ => switch (initial) {
    String() => 'string',
    bool() => 'boolean',
    int() => 'integer',
    num() => 'number',
    List<Object?>() => 'array',
    Map<Object?, Object?>() => 'object',
    _ => null,
  },
};

(Map<String, Object?>, bool) _fieldSchema(_Field field, Object? initial) {
  final node = field.node;
  final type = _jsonType(field.spec.bind!, initial);
  final keywords = <Map<String, Object?>>[];
  final values = _enumValues(node);
  if (values != null) keywords.add({'enum': values});
  if (node.props['maxLength'] case TramaConstant(value: final int max)
      when type == 'string' && max > 0) {
    keywords.add({'maxLength': max});
  }

  final rules = <Map<String, Object?>>[];
  var required = false;
  final validator = node.props['validator'];
  if (validator is TramaExprValue) {
    for (final rule in _rules(validator.expr.root, type)) {
      final valid = rule.valid;
      rules.add({
        'message': rule.message,
        'invalidWhen': rule.invalidWhen,
        'translated': valid != null,
      });
      if (valid == null) continue;
      keywords.add(valid.schema);
      if (valid.excludesEmpty) required = true;
    }
  }

  final nullable = initial == null && !required && type != null;
  final schema = <String, Object?>{
    if (type != null) 'type': nullable ? [type, 'null'] : type,
    ..._merge(keywords),
    'x-trama-field': {
      'type': node.type,
      if (!node.id.startsWith('@')) 'id': node.id,
      'location': node.location,
    },
    if (field.conditions.isNotEmpty)
      'x-trama-if': field.conditions.map((c) => c.source).join(' && '),
    if (validator is TramaExprValue) 'x-trama-validator': validator.expr.source,
    if (rules.isNotEmpty) 'x-trama-rules': rules,
  };
  return (schema, required);
}

/// The constant `value`s of the items in the list slots of [node] (the
/// `items` of a `dropdownButtonFormField`), or `null` when one of them is
/// not a constant.
List<Object?>? _enumValues(TramaNode node) {
  final values = <Object?>[];
  for (final list in node.listSlots.values) {
    for (final item in list) {
      final value = item.props['value'];
      if (value == null) continue;
      if (value is! TramaConstant || item.repeat != null) return null;
      if (!values.contains(value.value)) values.add(value.value);
    }
  }
  return values.isEmpty ? null : values;
}

/// [schemas] in one map when their keys do not overlap; otherwise the
/// first ones merged and the rest in `allOf`.
Map<String, Object?> _merge(List<Map<String, Object?>> schemas) {
  final merged = <String, Object?>{};
  final rest = <Map<String, Object?>>[];
  for (final schema in schemas) {
    if (schema.keys.any(merged.containsKey)) {
      rest.add(schema);
    } else {
      merged.addAll(schema);
    }
  }
  return {...merged, if (rest.isNotEmpty) 'allOf': rest};
}

// The rules of a validator.

final class _Rule {
  _Rule(this.message, this.invalidWhen, this.valid);

  final String message;
  final String invalidWhen;

  /// What a valid value is, or `null` when the rule was not translated.
  final _Side? valid;
}

/// A guard on the way to a message: [test] is [holds].
typedef _Guard = ({ExprNode test, bool holds});

/// One side of a test: the values for which it is true (or false).
final class _Side {
  const _Side(this.schema, {this.excludesEmpty = false});

  final Map<String, Object?> schema;

  /// Whether no value of this side is empty or `null`.
  final bool excludesEmpty;

  static _Side all(List<_Side> sides) => sides.length == 1
      ? sides.single
      : _Side({
          'allOf': [for (final side in sides) side.schema],
        }, excludesEmpty: sides.any((side) => side.excludesEmpty));

  static _Side any(List<_Side> sides) => sides.length == 1
      ? sides.single
      : _Side({
          'anyOf': [for (final side in sides) side.schema],
        }, excludesEmpty: sides.every((side) => side.excludesEmpty));

  static _Side not(Map<String, Object?> schema) => _Side({'not': schema});
}

/// A test translated: the values for which it is true and false.
typedef _Test = ({_Side whenTrue, _Side whenFalse});

List<_Rule> _rules(ExprNode body, String? type) {
  final rules = <_Rule>[];
  final known = <_Guard>[];
  void walk(ExprNode node, List<_Guard> guards) {
    switch (node) {
      case LiteralNode(value: null):
        return;
      case ConditionalNode(:final test, :final then, :final otherwise):
        walk(then, [...guards, (test: test, holds: true)]);
        walk(otherwise, [...guards, (test: test, holds: false)]);
        return;
      default:
        // A message: the value is invalid when every guard holds. Guards an
        // earlier rule already makes true for a valid value are dropped.
        final active = [
          for (final guard in guards)
            if (!known.any(
              (fact) =>
                  identical(fact.test, guard.test) && fact.holds == guard.holds,
            ))
              guard,
        ];
        final message = switch (node) {
          LiteralNode(:final String value) => value,
          _ => _source(node),
        };
        final invalidWhen = active.isEmpty
            ? 'true'
            : active
                  .map(
                    (g) =>
                        g.holds ? _source(g.test, 3) : '!(${_source(g.test)})',
                  )
                  .join(' && ');
        _Side? valid;
        if (active.isNotEmpty) {
          final negated = <_Side>[];
          for (final guard in active) {
            final test = _test(guard.test, type);
            if (test == null) {
              negated.clear();
              break;
            }
            negated.add(guard.holds ? test.whenFalse : test.whenTrue);
          }
          if (negated.isNotEmpty) valid = _Side.any(negated);
        }
        rules.add(_Rule(message, invalidWhen, valid));
        if (active.length == 1) {
          known.add((test: active.single.test, holds: !active.single.holds));
        }
    }
  }

  walk(body, const []);
  return rules;
}

bool _isValue(ExprNode node) => node is IdentNode && node.name == 'value';

bool _isTrimmed(ExprNode node) =>
    node is CallNode &&
    node.name == 'trim' &&
    node.args.length == 1 &&
    _isValue(node.args.single);

/// `len(value)` or `value.length`.
bool _isLength(ExprNode node) => switch (node) {
  CallNode(name: 'len', :final args) => args.length == 1 && _isValue(args[0]),
  MemberNode(:final target, name: 'length') => _isValue(target),
  _ => false,
};

/// `num(value)`, `int(value)` or `value`, on a number field.
bool _isNumber(ExprNode node, String? type) =>
    (type == 'number' || type == 'integer') &&
    (_isValue(node) ||
        (node is CallNode &&
            (node.name == 'num' || node.name == 'int') &&
            node.args.length == 1 &&
            _isValue(node.args.single)));

_Test? _test(ExprNode node, String? type) {
  switch (node) {
    case UnaryNode(op: '!', :final operand):
      final inner = _test(operand, type);
      return inner == null
          ? null
          : (whenTrue: inner.whenFalse, whenFalse: inner.whenTrue);
    case BinaryNode(:final op, :final left, :final right)
        when op == '&&' || op == '||':
      final a = _test(left, type);
      final b = _test(right, type);
      if (a == null || b == null) return null;
      return op == '&&'
          ? (
              whenTrue: _Side.all([a.whenTrue, b.whenTrue]),
              whenFalse: _Side.any([a.whenFalse, b.whenFalse]),
            )
          : (
              whenTrue: _Side.any([a.whenTrue, b.whenTrue]),
              whenFalse: _Side.all([a.whenFalse, b.whenFalse]),
            );
    case BinaryNode(:final op, :final left, :final right)
        when const {'==', '!=', '<', '<=', '>', '>='}.contains(op):
      // The literal on the right: `'' == value` is `value == ''`.
      final swap = left is LiteralNode && right is! LiteralNode;
      final subject = swap ? right : left;
      final other = swap ? left : right;
      final operator = swap ? _mirror[op]! : op;
      if (other is! LiteralNode) return null;
      return _compare(subject, operator, other.value, type);
    case CallNode(:final name, :final args)
        when (name == 'isEmpty' || name == 'isNotEmpty') && args.length == 1:
      final empty = _empty(args.single, type);
      if (empty == null) return null;
      return name == 'isEmpty'
          ? empty
          : (whenTrue: empty.whenFalse, whenFalse: empty.whenTrue);
    case CallNode(:final name, :final args)
        when const {'contains', 'startsWith', 'endsWith'}.contains(name) &&
            args.length == 2 &&
            _isValue(args[0]) &&
            type == 'string' &&
            args[1] is LiteralNode &&
            (args[1] as LiteralNode).value is String:
      final text = RegExp.escape((args[1] as LiteralNode).value! as String);
      final pattern = switch (name) {
        'startsWith' => '^$text',
        'endsWith' => '$text\$',
        _ => text,
      };
      return (
        whenTrue: _Side({'pattern': pattern}, excludesEmpty: text.isNotEmpty),
        whenFalse: _Side.not({'pattern': pattern}),
      );
    case IdentNode(name: 'value') when type == 'boolean':
      return (
        whenTrue: const _Side({'const': true}, excludesEmpty: true),
        whenFalse: _Side.not(const {'const': true}),
      );
    default:
      return null;
  }
}

const _mirror = {
  '==': '==',
  '!=': '!=',
  '<': '>',
  '<=': '>=',
  '>': '<',
  '>=': '<=',
};

_Test? _compare(ExprNode subject, String op, Object? literal, String? type) {
  _Test? negate(_Test? test) => test == null || op != '!='
      ? test
      : (whenTrue: test.whenFalse, whenFalse: test.whenTrue);

  final equality = op == '==' || op == '!=';
  if (equality && (literal == '' || (literal == 0 && _isLength(subject)))) {
    final target = _isLength(subject)
        ? (subject is CallNode
              ? subject.args.single
              : (subject as MemberNode).target)
        : subject;
    return negate(_empty(target, type));
  }
  if (equality && literal == null && _isValue(subject)) {
    return negate((
      whenTrue: const _Side({'type': 'null'}),
      whenFalse: const _Side({
        'not': {'type': 'null'},
      }, excludesEmpty: true),
    ));
  }
  if (_isLength(subject) && literal is int) {
    final (min, max) = type == 'array'
        ? ('minItems', 'maxItems')
        : type == 'string'
        ? ('minLength', 'maxLength')
        : (null, null);
    if (min == null || max == null) return null;
    _Side atLeast(int n) => _Side({min: n}, excludesEmpty: n > 0);
    _Side atMost(int n) => _Side({max: n});
    return switch (op) {
      '<' => (whenTrue: atMost(literal - 1), whenFalse: atLeast(literal)),
      '<=' => (whenTrue: atMost(literal), whenFalse: atLeast(literal + 1)),
      '>' => (whenTrue: atLeast(literal + 1), whenFalse: atMost(literal)),
      '>=' => (whenTrue: atLeast(literal), whenFalse: atMost(literal - 1)),
      _ => negate((
        whenTrue: _Side({
          min: literal,
          max: literal,
        }, excludesEmpty: literal > 0),
        whenFalse: _Side.not({min: literal, max: literal}),
      )),
    };
  }
  if (_isNumber(subject, type) && literal is num) {
    _Side side(String keyword) => _Side({keyword: literal});
    return switch (op) {
      '<' => (
        whenTrue: side('exclusiveMaximum'),
        whenFalse: side('minimum'),
      ),
      '<=' => (whenTrue: side('maximum'), whenFalse: side('exclusiveMinimum')),
      '>' => (whenTrue: side('exclusiveMinimum'), whenFalse: side('maximum')),
      '>=' => (whenTrue: side('minimum'), whenFalse: side('exclusiveMaximum')),
      _ => negate((
        whenTrue: _Side({'const': literal}, excludesEmpty: true),
        whenFalse: _Side.not({'const': literal}),
      )),
    };
  }
  if (equality && _isValue(subject) && literal != null) {
    return negate((
      whenTrue: _Side({'const': literal}, excludesEmpty: true),
      whenFalse: _Side.not({'const': literal}),
    ));
  }
  return null;
}

/// The test that [subject] (`value` or `trim(value)`) is empty.
_Test? _empty(ExprNode subject, String? type) {
  if (_isTrimmed(subject) && type == 'string') {
    return (
      whenTrue: const _Side({'pattern': r'^\s*$'}),
      whenFalse: const _Side({'pattern': r'\S'}, excludesEmpty: true),
    );
  }
  if (!_isValue(subject)) return null;
  return switch (type) {
    'string' => (
      whenTrue: const _Side({'maxLength': 0}),
      whenFalse: const _Side({'minLength': 1}, excludesEmpty: true),
    ),
    'array' => (
      whenTrue: const _Side({'maxItems': 0}),
      whenFalse: const _Side({'minItems': 1}, excludesEmpty: true),
    ),
    'object' => (
      whenTrue: const _Side({'maxProperties': 0}),
      whenFalse: const _Side({'minProperties': 1}, excludesEmpty: true),
    ),
    _ => null,
  };
}

/// The text of [node], in the grammar of expressions. [level] is the
/// precedence of the context: a binary operator of a lower one gets
/// parentheses.
String _source(ExprNode node, [int level = 0]) {
  String wrap(int own, String text) => own < level ? '($text)' : text;
  return switch (node) {
    LiteralNode(:final value) => switch (value) {
      String() => "'${value.replaceAll(r'\', r'\\').replaceAll("'", r"\'")}'",
      _ => '$value',
    },
    InterpolationNode(:final parts) =>
      "'${parts.map((part) => part is LiteralNode && part.value is String ? part.value : '\${${_source(part)}}').join()}'",
    IdentNode(:final name) => name,
    MemberNode(:final target, :final name) => '${_source(target, 9)}.$name',
    IndexNode(:final target, :final index) =>
      '${_source(target, 9)}[${_source(index)}]',
    CallNode(:final name, :final args) =>
      '$name(${args.map(_source).join(', ')})',
    UnaryNode(:final op, :final operand) => '$op${_source(operand, 8)}',
    BinaryNode(:final op, :final left, :final right) => wrap(
      _precedence[op] ?? 0,
      '${_source(left, _precedence[op] ?? 0)} $op '
      '${_source(right, (_precedence[op] ?? 0) + 1)}',
    ),
    ConditionalNode(:final test, :final then, :final otherwise) => wrap(
      0,
      '${_source(test, 1)} ? ${_source(then)} : ${_source(otherwise)}',
    ),
    ListNode(:final items) => '[${items.map(_source).join(', ')}]',
    MapNode(:final keys, :final values) =>
      '{${[for (var i = 0; i < keys.length; i++) '${keys[i]}: ${_source(values[i])}'].join(', ')}}',
    LambdaNode(:final params, :final body) => wrap(
      0,
      '(${params.join(', ')}) => ${_source(body)}',
    ),
  };
}

const _precedence = {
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
