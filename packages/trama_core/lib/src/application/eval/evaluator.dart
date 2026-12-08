import '../../domain/errors.dart';
import '../../domain/expr/ast.dart';
import '../../domain/protocol/path.dart';
import '../../domain/protocol/protocol.dart';
import '../../domain/values.dart';
import '../state/store.dart';
import 'scope.dart';

/// The limits of the expressions and of the action steps of a screen, set
/// for the whole app with `TramaRegistry.evaluationLimits`.
///
/// ```dart
/// registry.evaluationLimits(const EvaluationLimits(maxSteps: 5000000));
/// ```
final class EvaluationLimits {
  /// Limits with a budget of [maxSteps] per evaluation, values of at most
  /// [maxValueSize] and at most [maxActionSteps] action steps per firing.
  const EvaluationLimits({
    this.maxSteps = defaultMaxSteps,
    this.maxValueSize = defaultMaxValueSize,
    this.maxActionSteps = defaultMaxActionSteps,
  }) : assert(maxSteps > 0, 'maxSteps must be positive'),
       assert(maxValueSize > 0, 'maxValueSize must be positive'),
       assert(maxActionSteps > 0, 'maxActionSteps must be positive');

  /// The default budget: one million steps.
  static const defaultMaxSteps = 1000000;

  /// The default [maxValueSize]: 8,388,608 (2^23).
  static const defaultMaxValueSize = 1 << 23;

  /// The default [maxActionSteps]: one hundred thousand steps.
  static const defaultMaxActionSteps = 100000;

  /// The default limits.
  static const standard = EvaluationLimits();

  /// The budget of one evaluation: each node evaluated costs one step, and
  /// each list, map or text built by a function, by `+` or by a `${...}`
  /// text costs its length. An evaluation over budget fails with an
  /// `ExpressionException`.
  final int maxSteps;

  /// The largest value an evaluation may build. A text counts its length;
  /// a list or a map counts one for itself plus the size of every item
  /// (and the length of every key), at every level, so a value that holds
  /// the same list many times (`[a, a]`, again and again) counts every
  /// copy, as it would once written out as JSON. A larger value fails with
  /// an `ExpressionException` before anything stores, shows or encodes it.
  final int maxValueSize;

  /// The most action steps one firing may run: an event or a `run` of the
  /// app, with every `run`, `parallel` branch, `unawaited`, `onError` and
  /// `finally` it starts. The step past it fails with an `ActionException`
  /// (`error.type` `action`), so a document that multiplies its own work
  /// (a `parallel` that runs itself twice) ends instead of freezing the
  /// app.
  final int maxActionSteps;
}

/// The implementation of a function callable from expressions: it gets the
/// evaluated arguments and returns a JSON-like value. Lambdas arrive as
/// [TramaCallable]s.
///
/// ```dart
/// Object? initials(List<Object?> args) => '${args.first}'
///     .split(' ')
///     .map((word) => word.isEmpty ? '' : word[0])
///     .join();
/// ```
typedef TramaFunction = Object? Function(List<Object?> args);

/// A value callable inside expressions, such as a lambda passed to `map`.
///
/// A [TramaFunction] that takes a function argument receives one:
///
/// ```dart
/// Object? count(List<Object?> args) {
///   final list = args[0] as List<Object?>;
///   final test = args[1] as TramaCallable;
///   return list.where((item) => test.call([item]) == true).length;
/// }
/// ```
abstract interface class TramaCallable {
  /// Calls the value with [args].
  Object? call(List<Object?> args);
}

class _Closure implements TramaCallable {
  _Closure(this._evaluator, this._node, this._scope, this._tracker);

  final Evaluator _evaluator;
  final LambdaNode _node;
  final Scope _scope;
  final Tracker? _tracker;

  @override
  Object? call(List<Object?> args) => _evaluator._callClosure(this, args);
}

/// Evaluates expressions against a [TramaStore], the registered functions
/// and the functions of the document.
///
/// Every evaluation has a budget of [maxSteps]: each node evaluated costs
/// one step, and each list, map or text built by a function or by `+`
/// costs its length. An evaluation over budget fails with an
/// [ExpressionException], so an exponential function of the document or a
/// list of lists never freezes the app.
class Evaluator {
  /// Creates an evaluator over [store] and [functions], with a budget of
  /// [maxSteps] per evaluation.
  Evaluator({
    required this.store,
    required this.functions,
    Map<String, TramaExpr> documentFunctions = const {},
    this.maxSteps = EvaluationLimits.defaultMaxSteps,
    this.maxValueSize = EvaluationLimits.defaultMaxValueSize,
  }) : _documentFunctions = documentFunctions;

  /// The maximum depth of nested calls before evaluation fails.
  static const maxDepth = 64;

  /// The budget of one evaluation (see [EvaluationLimits.maxSteps]).
  final int maxSteps;

  /// The largest value an evaluation may build (see
  /// [EvaluationLimits.maxValueSize]).
  final int maxValueSize;

  /// The [maxValueSize] of the evaluation running now, for [reserve].
  static int _runningLimit = EvaluationLimits.defaultMaxValueSize;

  static final _sizes = Expando<int>('trama value size');

  /// Fails with an [ExpressionException] when the function [name] would
  /// build a value of [size], over the [EvaluationLimits.maxValueSize] of
  /// the evaluation running now. The functions whose result can be much
  /// larger than their arguments (`replace`, `join`) call it before
  /// building the result.
  static void reserve(int size, String name) {
    if (size > _runningLimit) {
      throw ExpressionException(
        '$name: the result would have size $size, over the limit of '
        '$_runningLimit (EvaluationLimits.maxValueSize)',
      );
    }
  }

  /// The empty scope.
  static const rootScope = Scope.root();

  /// The state that expressions read.
  final TramaStore store;

  /// The registered functions, by name.
  final Map<String, TramaFunction> functions;
  Map<String, TramaExpr> _documentFunctions;
  int _depth = 0;
  int _steps = 0;
  int _active = 0;
  int _closures = 0;

  /// How many lambdas evaluations have created so far; a caller compares
  /// it before and after an evaluation to know whether the result may hold
  /// one.
  int get closures => _closures;

  /// Replaces the functions of the document, as when it is replaced.
  set documentFunctions(Map<String, TramaExpr> value) =>
      _documentFunctions = value;

  /// Evaluates [expr] in [scope]; paths read go to [tracker]. Failures
  /// throw [ExpressionException].
  Object? eval(TramaExpr expr, Scope scope, [Tracker? tracker]) {
    final depth = _depth;
    final limit = _runningLimit;
    _runningLimit = maxValueSize;
    if (_active++ == 0) _steps = 0;
    try {
      return _eval(expr.root, scope, tracker);
    } on ExpressionException catch (error) {
      throw ExpressionException(
        error.message,
        source: error.source ?? expr.source,
      );
    } catch (error) {
      throw ExpressionException('$error', source: expr.source);
    } finally {
      _depth = depth;
      _active--;
      _runningLimit = limit;
    }
  }

  /// The state path [expr] points to, resolving aliases of [scope].
  TramaPath path(TramaExpr expr, Scope scope) {
    if (_active++ == 0) _steps = 0;
    try {
      return _path(expr.root, scope);
    } on ExpressionException catch (error) {
      throw ExpressionException(
        error.message,
        source: error.source ?? expr.source,
      );
    } finally {
      _active--;
    }
  }

  /// Like [path], but `null` when [expr] is not a valid path.
  TramaPath? tryPath(TramaExpr expr, Scope scope) {
    if (!expr.isPath) return null;
    if (_active++ == 0) _steps = 0;
    try {
      return _path(expr.root, scope);
    } on ExpressionException {
      return null;
    } finally {
      _active--;
    }
  }

  Object? _callClosure(_Closure closure, List<Object?> args) {
    if (_active > 0) {
      return _invoke(closure._node, closure._scope, args, closure._tracker);
    }
    final depth = _depth;
    final limit = _runningLimit;
    _runningLimit = maxValueSize;
    _active++;
    _steps = 0;
    try {
      return _invoke(closure._node, closure._scope, args, closure._tracker);
    } finally {
      _depth = depth;
      _active--;
      _runningLimit = limit;
    }
  }

  void _spend(int cost) {
    _steps += cost;
    if (_steps > maxSteps) {
      throw ExpressionException(
        'the evaluation went over its budget of $maxSteps steps; simplify '
        'the expression (an exponential function, a list of lists) or raise '
        'EvaluationLimits.maxSteps',
      );
    }
  }

  Object? _charged(Object? value) {
    switch (value) {
      case List():
        _spend(value.length);
      case String():
        _spend(value.length);
      case Map():
        _spend(value.length);
    }
    return _sized(value);
  }

  /// [value], after checking that its size (see
  /// [EvaluationLimits.maxValueSize]) is within [maxValueSize]; an
  /// [ExpressionException] otherwise. For the lists and maps built outside
  /// an expression, such as the JSON list of a step argument whose items
  /// are expressions.
  Object? checkSize(Object? value) => _sized(value);

  Object? _sized(Object? value) {
    if (value is List || value is Map || value is String) {
      final size = _size(value);
      if (size > maxValueSize) {
        throw ExpressionException(
          'the evaluation built a value of size $size, over the limit of '
          '$maxValueSize; a list or a map that holds the same value many '
          'times counts every copy (raise EvaluationLimits.maxValueSize for '
          'larger data)',
        );
      }
    }
    return value;
  }

  /// The size of [value]: the length of a text; one plus the sizes of the
  /// items (and the lengths of the keys) of a list or a map. It is kept for
  /// each list and map, so a value made of the same list many times costs
  /// one measure per list, not one per copy.
  static int _size(Object? value) {
    switch (value) {
      case String():
        return value.length;
      case List():
        final known = _sizes[value];
        if (known != null) return known;
        var size = 1;
        for (final item in value) {
          size = _add(size, _size(item));
        }
        return _sizes[value] = size;
      case Map():
        final known = _sizes[value];
        if (known != null) return known;
        var size = 1;
        for (final MapEntry(:key, value: item) in value.entries) {
          size = _add(_add(size, key is String ? key.length : 1), _size(item));
        }
        return _sizes[value] = size;
      default:
        return 1;
    }
  }

  /// [a] + [b], saturated far below the overflow of an `int`.
  static int _add(int a, int b) {
    const cap = 1 << 50;
    final sum = a + b;
    return sum > cap ? cap : sum;
  }

  static int? _index(Object? key) {
    if (key is int) return key;
    if (key is double && key.isFinite && key == key.truncateToDouble()) {
      return key.toInt();
    }
    return null;
  }

  static num _finite(num value) {
    if (value is double && !value.isFinite) {
      throw ExpressionException(
        'number out of range: the protocol has no NaN or infinity',
      );
    }
    return value;
  }

  TramaPath _path(ExprNode node, Scope scope) {
    switch (node) {
      case IdentNode(:final name):
        final alias = scope.alias(name);
        if (alias != null) return alias;
        if (scope.has(name)) {
          throw ExpressionException(
            'the local variable "$name" cannot be written',
          );
        }
        if (name == Protocol.envRoot || name == Protocol.paramsRoot) {
          throw ExpressionException('"$name" is read-only');
        }
        if (name == Protocol.stateRoot) return const [Protocol.stateRoot];
        return [Protocol.stateRoot, name];
      case MemberNode(:final target, :final name):
        return [..._path(target, scope), name];
      case IndexNode(:final target, :final index):
        final key = _eval(index, scope, null);
        final segment = key is String ? key : _index(key);
        if (segment != null) return [..._path(target, scope), segment];
        throw ExpressionException('a path index must be an integer or a text');
      default:
        throw ExpressionException('the expression is not a path');
    }
  }

  Object? _invoke(
    LambdaNode lambda,
    Scope closure,
    List<Object?> args,
    Tracker? tracker,
  ) {
    if (_depth >= maxDepth) {
      throw ExpressionException('maximum call depth ($maxDepth) exceeded');
    }
    final locals = <String, Object?>{};
    for (var i = 0; i < lambda.params.length; i++) {
      locals[lambda.params[i]] = i < args.length ? args[i] : null;
    }
    _depth++;
    try {
      return _eval(lambda.body, closure.child(locals), tracker);
    } finally {
      _depth--;
    }
  }

  (Object?, TramaPath?) _ref(ExprNode node, Scope scope, Tracker? tracker) {
    switch (node) {
      case IdentNode(:final name):
        if (scope.has(name)) return (scope.lookup(name), null);
        if (name == Protocol.stateRoot) {
          return (store.state, const [Protocol.stateRoot]);
        }
        if (name == Protocol.envRoot) {
          return (store.env, const [Protocol.envRoot]);
        }
        if (name == Protocol.paramsRoot) {
          return (store.params, const [Protocol.paramsRoot]);
        }
        return (store.stateValue(name), [Protocol.stateRoot, name]);
      case MemberNode(:final target, :final name):
        final (value, path) = _ref(target, scope, tracker);
        if (value is Map) {
          if (name == 'length' && !value.containsKey('length')) {
            _track(path, tracker);
            return (value.length, null);
          }
          return (value[name], _extend(path, name));
        }
        if (value == null) return (null, _extend(path, name));
        _track(path, tracker);
        if (name == 'length') {
          if (value is List) return (value.length, null);
          if (value is String) return (value.length, null);
        }
        throw ExpressionException(
          'cannot read "$name" of ${tramaTypeName(value)}',
        );
      case IndexNode(:final target, :final index):
        final (value, path) = _ref(target, scope, tracker);
        final key = _eval(index, scope, tracker);
        if (value is List) {
          final at = _index(key);
          if (at != null) {
            final item = at >= 0 && at < value.length ? value[at] : null;
            return (item, _extend(path, at));
          }
          _track(path, tracker);
          throw ExpressionException('a list index must be an integer');
        }
        if (value is Map) {
          final name = key is String ? key : tramaString(key);
          return (value[name], _extend(path, name));
        }
        if (value == null) {
          final segment = key is String ? key : _index(key);
          if (segment != null) return (null, _extend(path, segment));
          _track(path, tracker);
          return (null, null);
        }
        _track(path, tracker);
        final at = _index(key);
        if (value is String && at != null) {
          return (at >= 0 && at < value.length ? value[at] : null, null);
        }
        throw ExpressionException('cannot index ${tramaTypeName(value)}');
      default:
        return (_eval(node, scope, tracker), null);
    }
  }

  TramaPath? _extend(TramaPath? path, Object segment) =>
      path == null ? null : [...path, segment];

  void _track(TramaPath? path, Tracker? tracker) {
    if (path != null) tracker?.add(path);
  }

  Object? _eval(ExprNode node, Scope scope, Tracker? tracker) {
    if (++_steps > maxSteps) _spend(0);
    switch (node) {
      case LiteralNode(:final value):
        return value;
      case InterpolationNode(:final parts):
        final buffer = StringBuffer();
        for (final part in parts) {
          buffer.write(tramaString(_eval(part, scope, tracker)));
          if (buffer.length > maxValueSize) _sized(buffer.toString());
        }
        return _charged(buffer.toString());
      case IdentNode() || MemberNode() || IndexNode():
        final (value, path) = _ref(node, scope, tracker);
        _track(path, tracker);
        return value;
      case CallNode(:final name, :final args):
        return _call(name, args, scope, tracker);
      case UnaryNode(:final op, :final operand):
        final value = _eval(operand, scope, tracker);
        if (op == '!') return !tramaTruthy(value);
        if (value is num) return -value;
        throw ExpressionException(
          'operator "-" does not apply to ${tramaTypeName(value)}',
        );
      case BinaryNode():
        return _binary(node, scope, tracker);
      case ConditionalNode(:final test, :final then, :final otherwise):
        return tramaTruthy(_eval(test, scope, tracker))
            ? _eval(then, scope, tracker)
            : _eval(otherwise, scope, tracker);
      case ListNode(:final items):
        return _sized(<Object?>[
          for (final item in items) _eval(item, scope, tracker),
        ]);
      case MapNode(:final keys, :final values):
        return _sized(<String, Object?>{
          for (var i = 0; i < keys.length; i++)
            keys[i]: _eval(values[i], scope, tracker),
        });
      case LambdaNode():
        _closures++;
        return _Closure(this, node, scope, tracker);
    }
  }

  Object? _call(
    String name,
    List<ExprNode> argNodes,
    Scope scope,
    Tracker? tracker,
  ) {
    final args = <Object?>[
      for (final arg in argNodes) _eval(arg, scope, tracker),
    ];
    if (!name.contains('.') && scope.has(name)) {
      final local = scope.lookup(name);
      if (local is TramaCallable) return local.call(args);
    }
    final declared = _documentFunctions[name];
    if (declared != null) {
      return _invoke(declared.root as LambdaNode, rootScope, args, tracker);
    }
    final registered = functions[name];
    if (registered != null) return _charged(registered(args));
    throw ExpressionException('unknown function "$name"');
  }

  Object? _binary(BinaryNode node, Scope scope, Tracker? tracker) {
    final op = node.op;
    final left = _eval(node.left, scope, tracker);
    switch (op) {
      case '&&':
        return tramaTruthy(left) &&
            tramaTruthy(_eval(node.right, scope, tracker));
      case '||':
        return tramaTruthy(left) ||
            tramaTruthy(_eval(node.right, scope, tracker));
      case '??':
        return left ?? _eval(node.right, scope, tracker);
    }
    final right = _eval(node.right, scope, tracker);
    switch (op) {
      case '==':
        return tramaEquals(left, right);
      case '!=':
        return !tramaEquals(left, right);
      case '+':
        if (left is num && right is num) return _finite(left + right);
        if (left is String || right is String) {
          return _charged(tramaString(left) + tramaString(right));
        }
        if (left is List && right is List) {
          _spend(left.length + right.length);
          return _sized(<Object?>[...left, ...right]);
        }
    }
    if (left is num && right is num) {
      switch (op) {
        case '-':
          return _finite(left - right);
        case '*':
          return _finite(left * right);
        case '/':
          if (right == 0) throw ExpressionException('division by zero');
          return _finite(left / right);
        case '%':
          if (right == 0) throw ExpressionException('division by zero');
          return left % right;
        case '<':
          return left < right;
        case '<=':
          return left <= right;
        case '>':
          return left > right;
        case '>=':
          return left >= right;
      }
    }
    if (left is String && right is String) {
      final order = left.compareTo(right);
      switch (op) {
        case '<':
          return order < 0;
        case '<=':
          return order <= 0;
        case '>':
          return order > 0;
        case '>=':
          return order >= 0;
      }
    }
    throw ExpressionException(
      'operator "$op" does not apply to ${tramaTypeName(left)} and ${tramaTypeName(right)}',
    );
  }
}
