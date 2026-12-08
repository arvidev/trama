import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// The members of `Do` that make a request.
const requestVerbs = {'get', 'post', 'put', 'patch', 'delete', 'fetch'};

/// Whether [node] makes a request: `Do.get`, `Do.post`, `Do.put`,
/// `Do.patch`, `Do.delete`, `Do.fetch` or the top-level `fetch`.
bool isRequest(MethodInvocation node) =>
    isDoCall(node, requestVerbs) || isCoreFunctionCall(node, 'fetch');

/// A request of the DSL whose failure no `onError` handles: the failure
/// stops the sequence and is only reported to the app.
final class UnhandledRequestError extends AnalysisRule {
  /// Creates the rule.
  UnhandledRequestError()
    : super(
        name: 'unhandled_request_error',
        description:
            'A request without `.onError` in its chain stops the sequence '
            'when it fails.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'unhandled_request_error',
    'This request has no onError: when it fails, the sequence stops.',
    correctionMessage: "Try adding '.onError((error) => ...)' to the request.",
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!isRequest(node)) return;
    if (isCoreFunctionCall(node, 'fetch') &&
        namedArgument(node.argumentList, 'onError') != null) {
      return;
    }
    if (_reaches(node) == _End.unhandled) rule.reportAtNode(node.methodName);
  }
}

enum _End { handled, unhandled, unknown }

/// Follows [request] up through the methods and groups of `Action` until an
/// `onError` that covers it, or the place that consumes the action.
///
/// `onError` applies to the last step written before it: in
/// `Do.get(...).then(b).onError(h)` it handles `b`, not the request; on
/// `Do.all`, `Do.parallel`, `Do.unawaited`, `Do.when` and `If` it handles
/// the whole group.
_End _reaches(Expression request, [Set<Element> seen = const {}]) {
  Expression current = request;
  var last = true;
  while (true) {
    final parent = current.parent;
    switch (parent) {
      case ParenthesizedExpression():
      case ConditionalExpression() when parent.condition != current:
        current = parent! as Expression;
      case MethodInvocation(:final target) when identical(target, current):
        if (!isCoreType(current.staticType, 'Action')) return _End.unknown;
        final name = parent.methodName.name;
        if (name == 'onError' || name == 'onErrorDo') {
          if (last) return _End.handled;
          current = parent;
        } else if (name == 'then') {
          last = false;
          current = parent;
        } else if (const {
          'whenComplete',
          'into',
          'policy',
          'debounce',
        }.contains(name)) {
          current = parent;
        } else {
          return _End.unknown;
        }
      case ListLiteral(parent: ArgumentList(parent: final MethodInvocation all))
          when isDoCall(all, {'all', 'parallel'}):
        current = all;
        last = true;
      case ArgumentList(parent: final MethodInvocation call)
          when isDoCall(call, {'unawaited'}):
        // The onError of Do.unawaited handles its background work.
        current = call;
        last = true;
      case ArgumentList(parent: final MethodInvocation call)
          when isActionMethod(call, {'then'}):
        // The argument of `then` is the last link of the chain.
        current = call;
      case ArgumentList(parent: final InstanceCreationExpression creation)
          when createdCoreClass(creation, {'Handler'}) != null:
        current = creation;
      case NamedArgument(parent: ArgumentList(parent: final invocation)):
        final name = parent.name.lexeme;
        final branch = name == 'then' || name == 'orElse';
        final isWhen =
            invocation is MethodInvocation && isDoCall(invocation, {'when'});
        final isIf =
            invocation is InstanceCreationExpression &&
            createdCoreClass(invocation, {'If'}) != null;
        if (branch && (isWhen || isIf)) {
          current = invocation as Expression;
          last = true;
        } else {
          return _End.unhandled;
        }
      case VariableDeclaration():
        // Stored for later: whoever uses the variable may add `onError`.
        return _throughUses(parent.declaredFragment?.element, current, seen);
      case ExpressionFunctionBody(parent: FunctionExpression()):
      case ReturnStatement():
        return switch (_closureOf(parent!)) {
          null => _throughFunction(parent, seen),
          final closure when _isFeedLoad(closure) => _End.handled,
          _ => _End.unhandled,
        };
      case ExpressionFunctionBody():
        // The body of a method that returns the action: its callers may
        // still add `onError`.
        return _End.unknown;
      default:
        return _End.unhandled;
    }
  }
}

/// The end of the action returned by the function whose body [node] is
/// in: a helper (`Action reload() => Do.get(...)`) is followed to the
/// places of the same file that call it. Without such a call (a method, a
/// helper used by other files) the callers may still add `onError`.
_End _throughFunction(AstNode node, Set<Element> seen) {
  final declaration = node.thisOrAncestorOfType<FunctionDeclaration>();
  if (declaration == null) return _End.unknown;
  return _throughUses(declaration.declaredFragment?.element, node, seen);
}

/// The end of an action stored in [element] (a helper function or a
/// variable), followed to every use of it in the file of [node]: unhandled
/// when one use is, handled when all are, unknown without uses.
_End _throughUses(Element? element, AstNode node, Set<Element> seen) {
  final unit = node.root;
  if (element == null || unit is! CompilationUnit || seen.contains(element)) {
    return _End.unknown;
  }
  final uses = _Uses(element);
  unit.accept(uses);
  if (uses.found.isEmpty) return _End.unknown;
  final inner = {...seen, element};
  var all = _End.handled;
  for (final use in uses.found) {
    switch (_reaches(use, inner)) {
      case _End.unhandled:
        return _End.unhandled;
      case _End.unknown:
        all = _End.unknown;
      case _End.handled:
    }
  }
  return all;
}

/// The expressions that use [element]: calls of a function, reads of a
/// variable.
final class _Uses extends RecursiveAstVisitor<void> {
  _Uses(this.element);

  final Element element;
  final List<Expression> found = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null && node.methodName.element == element) {
      found.add(node);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    var target = node.element;
    if (target is PropertyAccessorElement) target = target.variable;
    final parent = node.parent;
    final called = parent is MethodInvocation && parent.methodName == node;
    if (target == element && !node.inDeclarationContext() && !called) {
      found.add(node);
    }
  }
}

/// The closure whose body [node] is in, or `null` when it is the body of a
/// function or method declaration (whose callers may add `onError`).
FunctionExpression? _closureOf(AstNode node) {
  for (AstNode? at = node.parent; at != null; at = at.parent) {
    if (at is FunctionExpression) {
      return at.parent is FunctionDeclaration ? null : at;
    }
    if (at is MethodDeclaration || at is FunctionDeclaration) return null;
  }
  return null;
}

/// Whether [closure] is the `load:` of a `feed(...)`: the feed keeps the
/// failure of a page in its `error` and `moreError` states.
bool _isFeedLoad(FunctionExpression closure) {
  if (closure.parent case NamedArgument(
    name: Token(lexeme: 'load'),
    parent: ArgumentList(parent: final MethodInvocation call),
  )) {
    return isCoreFunctionCall(call, 'feed');
  }
  return false;
}

/// Adds `.onError((error) => Do.nothing)` right after the request, for the
/// developer to fill in.
final class AddOnError extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  AddOnError({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.addOnError',
    DartFixKindPriority.standard,
    "Add '.onError(...)'",
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final request = node.thisOrAncestorOfType<MethodInvocation>();
    if (request == null || !isRequest(request)) return;
    final prefix = importPrefixOf(request);
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(
        request.end,
        '.onError((error) => ${prefix}Do.nothing)',
      );
    });
  }
}
