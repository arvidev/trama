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
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// `==` or `!=` with an `Expr`: it compares the Dart objects while the
/// screen is generated (and throws), instead of comparing the values on
/// the device.
final class AvoidExprEquality extends AnalysisRule {
  /// Creates the rule.
  AvoidExprEquality()
    : super(
        name: 'avoid_expr_equality',
        description:
            '`==` and `!=` on an `Expr` compare Dart objects at generation '
            'time and throw; use `.eq()` and `.neq()`.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'avoid_expr_equality',
    "'{0}' on a trama expression compares Dart objects while the screen is "
        'generated, and throws.',
    correctionMessage: "Try '.{1}()', which compares the values on the device.",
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

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final operator = node.operator.type;
    if (operator != TokenType.EQ_EQ && operator != TokenType.BANG_EQ) return;
    // `x == null` never calls `==`: Dart compares with `null` by identity.
    if (node.leftOperand is NullLiteral || node.rightOperand is NullLiteral) {
      return;
    }
    if (!isCoreType(node.leftOperand.staticType, 'Expr') &&
        !isCoreType(node.rightOperand.staticType, 'Expr')) {
      return;
    }
    final method = operator == TokenType.EQ_EQ ? 'eq' : 'neq';
    rule.reportAtNode(node, arguments: [node.operator.lexeme, method]);
  }
}

/// Replaces `a == b` with `a.eq(b)` and `a != b` with `a.neq(b)`.
final class UseExprEquality extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  UseExprEquality({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.useExprEquality',
    DartFixKindPriority.standard,
    "Use '.{0}()'",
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
    final isEq = node.operator.type == TokenType.EQ_EQ;
    _method = isEq ? 'eq' : 'neq';
    final leftIsExpr = isCoreType(node.leftOperand.staticType, 'Expr');
    final receiver = leftIsExpr ? node.leftOperand : node.rightOperand;
    final argument = leftIsExpr ? node.rightOperand : node.leftOperand;
    final receiverText = utils.getNodeText(receiver);
    final wrapped = receiver.precedence < Precedence.postfix
        ? '($receiverText)'
        : receiverText;
    // The other side is a `Value`: an expression as it is, a constant as
    // `.literal(x)`.
    final argumentText = utils.getNodeText(argument);
    final value = isCoreType(argument.staticType, 'Value')
        ? argumentText
        : '.literal($argumentText)';
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        range.node(node),
        '$wrapped.$_method($value)',
      );
    });
  }
}
