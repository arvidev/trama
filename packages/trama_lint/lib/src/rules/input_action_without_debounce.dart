import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/precedence.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';
import 'unhandled_request_error.dart';

/// The wait the fix writes.
const defaultDebounce = 'const Duration(milliseconds: 300)';

/// An `onChanged:` of a widget of the DSL whose action makes a request and
/// has no debounce: one request per key typed.
final class InputActionWithoutDebounce extends AnalysisRule {
  /// Creates the rule.
  InputActionWithoutDebounce()
    : super(
        name: 'input_action_without_debounce',
        description:
            'An `onChanged:` that makes a request runs it on every change; '
            'debounce it.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'input_action_without_debounce',
    'This onChanged makes a request on every change.',
    correctionMessage: "Try adding '.debounce($defaultDebounce)'.",
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addNamedArgument(this, _Visitor(this, context));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitNamedArgument(NamedArgument node) {
    if (node.name.lexeme != 'onChanged') return;
    if (node.parent?.parent case final InstanceCreationExpression creation
        when isCoreType(creation.staticType, 'Widget')) {
      final action = node.argumentExpression;
      if (_debounced(action)) return;
      final declarations = _NamedActions(context);
      if (!declarations.makesRequest(action)) return;
      rule.reportAtNode(action);
    }
  }
}

/// Whether [action] is debounced as a whole: `.debounce(...)`,
/// `.policy(..., debounce: ...)` or `Handler(..., debounce: ...)`, maybe
/// followed by the methods that keep the handler.
bool _debounced(Expression action) {
  switch (action) {
    case ParenthesizedExpression(:final expression):
      return _debounced(expression);
    case ConditionalExpression(:final thenExpression, :final elseExpression):
      return _debounced(thenExpression) && _debounced(elseExpression);
    case MethodInvocation(:final methodName, :final target?)
        when isCoreType(target.staticType, 'Action'):
      switch (methodName.name) {
        case 'debounce':
          return true;
        case 'policy':
          return namedArgument(action.argumentList, 'debounce') != null;
        case 'then' || 'onError' || 'onErrorDo' || 'whenComplete' || 'into':
          return _debounced(target);
      }
      return false;
    case InstanceCreationExpression()
        when createdCoreClass(action, {'Handler'}) != null:
      return namedArgument(action.argumentList, 'debounce') != null;
  }
  return false;
}

/// The `NamedAction`s declared in the library, to look inside a
/// `Do.run(search)`.
final class _NamedActions {
  _NamedActions(this.context);

  final RuleContext context;
  Map<Element, Expression>? _bodies;

  Map<Element, Expression> get bodies => _bodies ??= _collect();

  Map<Element, Expression> _collect() {
    final found = <Element, Expression>{};
    for (final unit in context.allUnits) {
      unit.unit.accept(_Declarations(found));
    }
    return found;
  }

  /// Whether [action] makes a request, directly or through a named action
  /// of this library.
  bool makesRequest(Expression action, [Set<Element>? seen]) {
    final finder = _Requests(this, seen ?? {});
    action.accept(finder);
    return finder.found;
  }
}

final class _Declarations extends RecursiveAstVisitor<void> {
  _Declarations(this.found);

  final Map<Element, Expression> found;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    super.visitVariableDeclaration(node);
    final element = node.declaredFragment?.element;
    final initializer = node.initializer;
    if (element != null &&
        initializer is InstanceCreationExpression &&
        createdCoreClass(initializer, {'NamedAction'}) != null) {
      found[element] = initializer;
    }
  }
}

final class _Requests extends RecursiveAstVisitor<void> {
  _Requests(this.actions, this.seen);

  final _NamedActions actions;
  final Set<Element> seen;
  bool found = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (found) return;
    if (isRequest(node)) {
      found = true;
      return;
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (found) return;
    var element = node.element;
    if (element is PropertyAccessorElement) element = element.variable;
    if (element == null || !isCoreType(node.staticType, 'NamedAction')) return;
    if (!seen.add(element)) return;
    final body = actions.bodies[element];
    if (body != null && actions.makesRequest(body, seen)) found = true;
  }
}

/// Adds a debounce to the action of `onChanged:`.
final class AddDebounce extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  AddDebounce({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.addDebounce',
    DartFixKindPriority.standard,
    "Add '.debounce(...)'",
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final argument = node.thisOrAncestorOfType<NamedArgument>();
    if (argument == null) return;
    final action = argument.argumentExpression;
    final ArgumentList? withPolicy = switch (action) {
      MethodInvocation(methodName: SimpleIdentifier(name: 'policy')) =>
        action.argumentList,
      InstanceCreationExpression()
          when createdCoreClass(action, {'Handler'}) != null =>
        action.argumentList,
      _ => null,
    };
    if (withPolicy == null && isCoreType(action.staticType, 'Handler')) {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      if (withPolicy != null) {
        final last = withPolicy.arguments.last;
        builder.addSimpleInsertion(last.end, ', debounce: $defaultDebounce');
      } else if (action.precedence < Precedence.postfix) {
        builder.addSimpleInsertion(action.offset, '(');
        builder.addSimpleInsertion(
          action.end,
          ').debounce($defaultDebounce)',
        );
      } else {
        builder.addSimpleInsertion(action.end, '.debounce($defaultDebounce)');
      }
    });
  }
}
