import 'parser.dart';

/// A node of a parsed expression, produced by [ExprParser] and walked by
/// the evaluator and by validation. Switch over it: the hierarchy is
/// sealed.
sealed class ExprNode {
  /// Base constructor for the subtypes.
  const ExprNode();
}

/// A literal: number (`3`, `2.5`), string (`'a'` or `"a"`), boolean or
/// `null`.
final class LiteralNode extends ExprNode {
  /// Creates the node.
  const LiteralNode(this.value);

  /// The literal value.
  final Object? value;
}

/// A string with `${...}` parts, as `'Hello, ${user.name}!'`; each part
/// is shown with `tramaString`.
final class InterpolationNode extends ExprNode {
  /// Creates the node.
  const InterpolationNode(this.parts);

  /// The literal and expression parts, in order.
  final List<ExprNode> parts;
}

/// An identifier, such as `count` (a state key), `state`, `env`,
/// `params`, a local (`item`, `event`, `error`, an `as` name) or a lambda
/// parameter.
final class IdentNode extends ExprNode {
  /// Creates the node.
  const IdentNode(this.name);

  /// The identifier.
  final String name;
}

/// A member access: `target.name`. On `null` it gives `null`;
/// `.length` works on texts, lists and maps.
final class MemberNode extends ExprNode {
  /// Creates the node.
  const MemberNode(this.target, this.name);

  /// The object.
  final ExprNode target;

  /// The member name.
  final String name;
}

/// An index access: `target[index]`, with an integer for lists (out of
/// range gives `null`) and any key for maps.
final class IndexNode extends ExprNode {
  /// Creates the node.
  const IndexNode(this.target, this.index);

  /// The list or map.
  final ExprNode target;

  /// The index or key.
  final ExprNode index;
}

/// A function call by name: `name(args)`, a dotted name for host
/// functions (`shop.money(x)`). Only names can be called.
final class CallNode extends ExprNode {
  /// Creates the node.
  const CallNode(this.name, this.args);

  /// The function name.
  final String name;

  /// The arguments.
  final List<ExprNode> args;
}

/// A prefix operator: `!` or `-`.
final class UnaryNode extends ExprNode {
  /// Creates the node.
  const UnaryNode(this.op, this.operand);

  /// The operator.
  final String op;

  /// The operand.
  final ExprNode operand;
}

/// A binary operator, such as `+` or `&&`. `&&`, `||` and `??` evaluate
/// the right side only when needed.
final class BinaryNode extends ExprNode {
  /// Creates the node.
  const BinaryNode(this.op, this.left, this.right);

  /// The operator.
  final String op;

  /// The left operand.
  final ExprNode left;

  /// The right operand.
  final ExprNode right;
}

/// A conditional: `test ? then : otherwise`.
final class ConditionalNode extends ExprNode {
  /// Creates the node.
  const ConditionalNode(this.test, this.then, this.otherwise);

  /// The condition.
  final ExprNode test;

  /// The value when [test] is true.
  final ExprNode then;

  /// The value otherwise.
  final ExprNode otherwise;
}

/// A list literal: `[a, b, 1]`.
final class ListNode extends ExprNode {
  /// Creates the node.
  const ListNode(this.items);

  /// The items.
  final List<ExprNode> items;
}

/// A map literal: `{id: item.id, 'full name': name}`; keys are names or
/// plain strings.
final class MapNode extends ExprNode {
  /// Creates the node.
  const MapNode(this.keys, this.values);

  /// The keys, in order.
  final List<String> keys;

  /// The values, aligned with [keys].
  final List<ExprNode> values;
}

/// A lambda: `x => body` or `(a, b) => body`, passed to `map`, `filter`,
/// `sort` and friends, or used as a document function. It closes over the
/// scope where it was written.
final class LambdaNode extends ExprNode {
  /// Creates the node.
  const LambdaNode(this.params, this.body);

  /// The parameter names.
  final List<String> params;

  /// The body.
  final ExprNode body;
}

/// A compiled expression. It is parsed once and evaluated as many times as
/// needed.
///
/// The grammar (version `Protocol.grammarVersion`), from lowest to highest
/// precedence:
///
/// | Level | Syntax |
/// |---|---|
/// | conditional | `test ? a : b` (right associative) |
/// | null default | `a ?? b` |
/// | or | `a \|\| b` |
/// | and | `a && b` |
/// | equality | `a == b`, `a != b` (deep equality of lists and maps) |
/// | comparison | `<`, `<=`, `>`, `>=` (numbers or texts) |
/// | additive | `a + b` (numbers, text concatenation, list concatenation), `a - b` |
/// | multiplicative | `*`, `/`, `%` (division by zero fails) |
/// | prefix | `!a`, `-a` |
/// | postfix | `a.b`, `a[i]`, `f(x, y)` |
/// | primary | literals, names, `(a)`, `[...]`, `{k: v}`, `x => ...`, `(a, b) => ...` |
///
/// There is no assignment, loop or side effect: expressions only read.
/// Truthiness is `tramaTruthy` (only `null` and `false` are false).
///
/// ```dart
/// final expr = TramaExpr.parse("items[0].name ?? 'none'");
/// expr.isPath; // false
/// expr.visitIdentifiers(print); // items
/// TramaExpr.parse('cart.items').pathRoot; // cart
/// ```
class TramaExpr {
  TramaExpr._(this.source, this.root);

  /// Parses [source]; a syntax error is an `ExpressionException` with the
  /// position, as `unterminated string at position 4`.
  factory TramaExpr.parse(String source) =>
      TramaExpr._(source, ExprParser(source).parse());

  /// The expression text.
  final String source;

  /// The parsed tree.
  final ExprNode root;

  /// Whether the expression is a lambda, `(a) => ...`.
  bool get isLambda => root is LambdaNode;

  /// Whether the expression is a path, such as `items[0].name`: what
  /// `bind` and `set` accept.
  bool get isPath => _isPath(root);

  /// The first identifier of a path, such as `items`; `null` otherwise.
  String? get pathRoot => _pathRoot(root);

  static bool _isPath(ExprNode node) => switch (node) {
    IdentNode() => true,
    MemberNode(:final target) => _isPath(target),
    IndexNode(:final target) => _isPath(target),
    _ => false,
  };

  static String? _pathRoot(ExprNode node) => switch (node) {
    IdentNode(:final name) => name,
    MemberNode(:final target) => _pathRoot(target),
    IndexNode(:final target) => _pathRoot(target),
    _ => null,
  };

  /// Visits the name of each function call.
  void visitCalls(void Function(String name) onCall) =>
      visitCallArities((name, _) => onCall(name));

  /// Visits the name and argument count of each function call.
  void visitCallArities(void Function(String name, int arity) onCall) =>
      _visit(root, const {}, onCall: onCall);

  /// Visits the outside names the expression depends on: the root of each
  /// identifier that is not a parameter of a lambda of the expression.
  void visitIdentifiers(void Function(String root) onIdentifier) =>
      _visit(root, const {}, onIdentifier: onIdentifier);

  /// Visits each `root.member` access on a free identifier, such as
  /// `params.id`.
  void visitRootMembers(void Function(String root, String member) onMember) =>
      _visit(root, const {}, onMember: onMember);

  static void _visit(
    ExprNode node,
    Set<String> bound, {
    void Function(String name, int arity)? onCall,
    void Function(String root)? onIdentifier,
    void Function(String root, String member)? onMember,
  }) {
    void visit(ExprNode child) => _visit(
      child,
      bound,
      onCall: onCall,
      onIdentifier: onIdentifier,
      onMember: onMember,
    );

    switch (node) {
      case LiteralNode():
        break;
      case IdentNode(:final name):
        if (!bound.contains(name)) onIdentifier?.call(name);
      case InterpolationNode(:final parts):
        parts.forEach(visit);
      case MemberNode(:final target, :final name):
        if (onMember != null &&
            target is IdentNode &&
            !bound.contains(target.name)) {
          onMember(target.name, name);
        }
        visit(target);
      case IndexNode(:final target, :final index):
        visit(target);
        visit(index);
      case CallNode(:final name, :final args):
        if (!bound.contains(name)) onCall?.call(name, args.length);
        args.forEach(visit);
      case UnaryNode(:final operand):
        visit(operand);
      case BinaryNode(:final left, :final right):
        visit(left);
        visit(right);
      case ConditionalNode(:final test, :final then, :final otherwise):
        visit(test);
        visit(then);
        visit(otherwise);
      case ListNode(:final items):
        items.forEach(visit);
      case MapNode(:final values):
        values.forEach(visit);
      case LambdaNode(:final params, :final body):
        _visit(
          body,
          {...bound, ...params},
          onCall: onCall,
          onIdentifier: onIdentifier,
          onMember: onMember,
        );
    }
  }

  @override
  String toString() => source;
}
