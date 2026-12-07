import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../dsl.dart';

/// Two `Key('x')` of the DSL with the same value in one build: the
/// document would have two nodes with the same `id`.
final class DuplicateNodeKey extends AnalysisRule {
  /// Creates the rule.
  DuplicateNodeKey()
    : super(
        name: 'duplicate_node_key',
        description:
            'Node ids must be unique in the document; two equal keys in one '
            'build collide.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'duplicate_node_key',
    "The key '{0}' is already used in this build.",
    correctionMessage: 'Try giving each node its own key.',
    severity: DiagnosticSeverity.ERROR,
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
    final keys = _Keys();
    node.accept(keys);
    for (final byValue in keys.found.values) {
      for (final repeated in byValue.values) {
        for (final key in repeated.skip(1)) {
          final value = stringValue(firstPositional(key.argumentList))!;
          rule.reportAtNode(key, arguments: [value]);
        }
      }
    }
  }
}

final class _Keys extends RecursiveAstVisitor<void> {
  /// The keys by build and then by value, in source order.
  final found = <AstNode, Map<String, List<InstanceCreationExpression>>>{};

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    if (createdCoreClass(node, {'Key'}) == null) return;
    // Only the `key:` of a widget names a node; `Do.method(Key('x'), ...)`
    // points at one.
    if (node.parent case NamedArgument(name: Token(lexeme: 'key'))) {
      final value = stringValue(firstPositional(node.argumentList));
      if (value == null) return;
      final build = _buildOf(node);
      if (build == null) return;
      ((found[build] ??= {})[value] ??= []).add(node);
    }
  }

  /// The build that [node] belongs to: the `build:` of a `Screen`, the
  /// `build` method of a `StatelessWidget` of the DSL, or else the
  /// outermost widget of the DSL around it.
  static AstNode? _buildOf(AstNode node) {
    AstNode? outermost;
    for (AstNode? at = node.parent; at != null; at = at.parent) {
      if (at
          case NamedArgument(
            name: Token(lexeme: 'build'),
            parent: ArgumentList(
              parent: final InstanceCreationExpression screen,
            ),
          )
          when createdCoreClass(screen, {'Screen'}) != null) {
        return at;
      }
      if (at is MethodDeclaration && at.name.lexeme == 'build') {
        final owner = at.declaredFragment?.element.enclosingElement;
        if (owner is InterfaceElement &&
            isCoreType(owner.thisType, 'StatelessWidget')) {
          return at;
        }
      }
      if (at is InstanceCreationExpression &&
          isCoreType(at.staticType, 'Widget')) {
        outermost = at;
      }
    }
    return outermost;
  }
}
