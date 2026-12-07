import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';
import 'unhandled_request_error.dart';

/// A request whose `onError` lets the sequence go on, followed by a `then`
/// that reads the `into` of the request without a guard: after a failure,
/// that local is `null`.
final class ResultAfterOnError extends AnalysisRule {
  /// Creates the rule.
  ResultAfterOnError()
    : super(
        name: 'result_after_on_error',
        description:
            'After a handled failure the `into` of a request is null; the '
            'steps that read it need a guard.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'result_after_on_error',
    "This step reads '{0}', which is null when the request fails: its "
        'onError lets the sequence go on.',
    correctionMessage:
        "Try guarding the step with 'Do.when({0}.neq(null), "
        "then: ...)'.",
    severity: DiagnosticSeverity.INFO,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCompilationUnit(this, _Visitor(this));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final MapEntry(key: then, value: hit) in unguardedSteps(
      node,
    ).entries) {
      rule.reportAtNode(then.methodName, arguments: [hit.target.toSource()]);
    }
  }
}

/// A `then` that reads the [target] of [request] without a guard.
typedef UnguardedStep = ({MethodInvocation request, Expression target});

/// The `then` calls of [unit] that read the `into` of a request after its
/// `onError`, unguarded.
Map<MethodInvocation, UnguardedStep> unguardedSteps(CompilationUnit unit) {
  final finder = _Finder();
  unit.accept(finder);
  return finder.found;
}

final class _Finder extends RecursiveAstVisitor<void> {
  final found = <MethodInvocation, UnguardedStep>{};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    final ({MethodInvocation request, Expression? target})? last;
    final AstNode? handler;
    if (isActionMethod(node, {'onError', 'onErrorDo'})) {
      // `onError` applies to the last step written before it.
      last = _lastRequest(node.realTarget!);
      handler = node.argumentList;
    } else if (isCoreFunctionCall(node, 'fetch')) {
      // `fetch(..., result: r, onError: ...)`, the classic form.
      final target = namedArgument(node.argumentList, 'result');
      handler = namedArgument(node.argumentList, 'onError');
      last = target == null || handler == null
          ? null
          : (request: node, target: target.argumentExpression);
    } else {
      return;
    }
    final target = last?.target;
    final element = refElement(target);
    if (last == null || target == null || element == null) return;
    // A handler that touches the local may give it a value.
    if (handler != null && _mentions(handler, element)) return;
    final hit = (request: last.request, target: target);
    for (final then in _followingThens(node, element)) {
      found.putIfAbsent(then, () => hit);
    }
  }
}

/// The request that is the last step of [action], with the target its
/// result goes to (`into:`, `.into(...)` or the `result:` of `fetch`).
({MethodInvocation request, Expression? target})? _lastRequest(
  Expression action,
) {
  switch (action) {
    case ParenthesizedExpression(:final expression):
      return _lastRequest(expression);
    case MethodInvocation() when isActionMethod(action, {'then'}):
      final next = firstPositional(action.argumentList);
      return next == null ? null : _lastRequest(next);
    case MethodInvocation() when isActionMethod(action, {'into'}):
      final last = _lastRequest(action.realTarget!);
      final target = firstPositional(action.argumentList);
      return last == null || target == null
          ? null
          : (request: last.request, target: target);
    case MethodInvocation()
        when isActionMethod(action, {'whenComplete', 'onError', 'onErrorDo'}):
      return _lastRequest(action.realTarget!);
    case MethodInvocation() when isRequest(action):
      final target =
          namedArgument(action.argumentList, 'into') ??
          namedArgument(action.argumentList, 'result');
      return (request: action, target: target?.argumentExpression);
  }
  return null;
}

/// The `then` calls chained after [start] that read [local] without a
/// guard, up to a step that writes it again.
List<MethodInvocation> _followingThens(Expression start, Element local) {
  final thens = <MethodInvocation>[];
  Expression current = start;
  while (true) {
    final parent = current.parent;
    switch (parent) {
      case ParenthesizedExpression():
        current = parent;
      case MethodInvocation(:final target?)
          when identical(target, current) &&
              isCoreType(current.staticType, 'Action'):
        switch (parent.methodName.name) {
          case 'then':
            final step = firstPositional(parent.argumentList);
            if (step != null) {
              if (_writes(step, local)) return thens;
              if (_readsUnguarded(step, local)) thens.add(parent);
            }
            current = parent;
          case 'whenComplete' || 'onError' || 'onErrorDo' || 'into':
            current = parent;
          default:
            return thens;
        }
      case ArgumentList(parent: final MethodInvocation call)
          when isActionMethod(call, {'then'}):
        // The argument of `then` is the last link of its chain.
        current = call;
      default:
        return thens;
    }
  }
}

/// Whether [node] has an identifier of [element].
bool _mentions(AstNode node, Element element) {
  final finder = _Reads(element, guarded: false);
  node.accept(finder);
  return finder.found;
}

/// Whether [step] reads [element] outside a `Do.when`, `If` or `when` whose
/// condition reads it, and not as the receiver of an `orElse`.
bool _readsUnguarded(Expression step, Element element) {
  final finder = _Reads(element, guarded: true);
  step.accept(finder);
  return finder.found;
}

/// Whether [step] gives [element] a value again: `into:`, `.into(...)`,
/// `result:` or `Do.set`.
bool _writes(Expression step, Element element) {
  final finder = _Writes(element);
  step.accept(finder);
  return finder.found;
}

final class _Reads extends RecursiveAstVisitor<void> {
  _Reads(this.element, {required this.guarded});

  final Element element;
  final bool guarded;
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (refElement(node) == element) found = true;
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (found) return;
    if (guarded &&
        (isDoCall(node, {'when'}) || isCoreFunctionCall(node, 'when')) &&
        _guards(firstPositional(node.argumentList))) {
      return;
    }
    // `response.body.orElse(fallback)` gives the fallback for `null`.
    if (guarded &&
        node.methodName.name == 'orElse' &&
        isCoreType(node.realTarget?.staticType, 'Expr')) {
      node.argumentList.accept(this);
      return;
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (found) return;
    if (guarded &&
        createdCoreClass(node, {'If'}) != null &&
        _guards(firstPositional(node.argumentList))) {
      return;
    }
    super.visitInstanceCreationExpression(node);
  }

  bool _guards(Expression? condition) =>
      condition != null && _mentions(condition, element);
}

final class _Writes extends RecursiveAstVisitor<void> {
  _Writes(this.element);

  final Element element;
  bool found = false;

  @override
  void visitNamedArgument(NamedArgument node) {
    super.visitNamedArgument(node);
    if ((node.name.lexeme == 'into' || node.name.lexeme == 'result') &&
        refElement(node.argumentExpression) == element) {
      found = true;
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    final written = isActionMethod(node, {'into'}) || isDoCall(node, {'set'})
        ? firstPositional(node.argumentList)
        : null;
    if (written != null && refElement(written) == element) found = true;
  }
}

/// Wraps the step in `Do.when(<target>.neq(null), then: ...)`.
final class GuardResult extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  GuardResult({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.guardResult',
    DartFixKindPriority.standard,
    "Wrap in 'Do.when({0}.neq(null), ...)'",
  );

  String _target = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  List<String> get fixArguments => [_target];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final then = node.parent;
    if (then is! MethodInvocation || !identical(then.methodName, node)) return;
    final hit = unguardedSteps(unit)[then];
    final step = firstPositional(then.argumentList);
    if (hit == null || step == null) return;
    _target = hit.target.toSource();
    final prefix = importPrefixOf(hit.request);
    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addSimpleInsertion(
          step.offset,
          '${prefix}Do.when($_target.neq(null), then: ',
        )
        ..addSimpleInsertion(step.end, ')');
    });
  }
}
