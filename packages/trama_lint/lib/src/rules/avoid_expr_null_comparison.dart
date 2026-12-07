import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analysis_server_plugin/edit/range_factory.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/precedence.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// `==` or `!=` between an `Expr` and `null`: Dart compares with `null`
/// by identity, without calling `==`, so the comparison is a constant
/// (`false` or `true`) frozen while the screen is generated, never a test
/// of the value on the device.
final class AvoidExprNullComparison extends AnalysisRule {
  /// Creates the rule.
  AvoidExprNullComparison()
    : super(
        name: 'avoid_expr_null_comparison',
        description:
            '`== null` and `!= null` on an `Expr` are constants at '
            'generation time; use `.eq(null)` and `.neq(null)`.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'avoid_expr_null_comparison',
    "'{0} null' on a trama expression is always {1}: Dart compares the "
        'Dart object with null while the screen is generated.',
    correctionMessage:
        "Try '.{2}(null)', which compares the value on the device.",
    severity: DiagnosticSeverity.ERROR,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addBinaryExpression(this, _Visitor(this));
  }
}

/// The operand of [node] that is a non-nullable `Expr` compared with a
/// `null` literal, or `null` when [node] is not such a comparison.
Expression? _exprComparedWithNull(BinaryExpression node) {
  final operator = node.operator.type;
  if (operator != TokenType.EQ_EQ && operator != TokenType.BANG_EQ) {
    return null;
  }
  final Expression other;
  if (node.rightOperand is NullLiteral) {
    other = node.leftOperand;
  } else if (node.leftOperand is NullLiteral) {
    other = node.rightOperand;
  } else {
    return null;
  }
  final type = other.staticType;
  // `Expr?` compared with null is a Dart null check, which is fine.
  if (type is! InterfaceType ||
      type.nullabilitySuffix == NullabilitySuffix.question) {
    return null;
  }
  return isCoreType(type, 'Expr') ? other : null;
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (_exprComparedWithNull(node) == null) return;
    final isEq = node.operator.type == TokenType.EQ_EQ;
    rule.reportAtNode(
      node,
      arguments: [
        node.operator.lexeme,
        isEq ? 'false' : 'true',
        isEq ? 'eq' : 'neq',
      ],
    );
  }
}

/// Replaces `a == null` with `a.eq(null)` and `a != null` with
/// `a.neq(null)`.
final class UseExprNullComparison extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  UseExprNullComparison({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.useExprNullComparison',
    DartFixKindPriority.standard,
    "Use '.{0}(null)'",
  );

  String _method = 'eq';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  List<String> get fixArguments => [_method];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final node = this.node;
    if (node is! BinaryExpression) return;
    final receiver = _exprComparedWithNull(node);
    if (receiver == null) return;
    _method = node.operator.type == TokenType.EQ_EQ ? 'eq' : 'neq';
    final receiverText = utils.getNodeText(receiver);
    final wrapped = receiver.precedence < Precedence.postfix
        ? '($receiverText)'
        : receiverText;
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(range.node(node), '$wrapped.$_method(null)');
    });
  }
}
