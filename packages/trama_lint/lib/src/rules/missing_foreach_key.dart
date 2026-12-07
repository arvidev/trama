import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// A `ForEach` without `key:`: when the list changes, items lose their
/// state (focus, scroll, animation) to their neighbours.
final class MissingForEachKey extends AnalysisRule {
  /// Creates the rule.
  MissingForEachKey()
    : super(
        name: 'missing_foreach_key',
        description:
            'Give a ForEach a `key:` so items keep their state when the list '
            'changes.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'missing_foreach_key',
    'This ForEach has no key: items lose their state when the list changes.',
    correctionMessage: "Try adding 'key: (item) => item['id']'.",
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdCoreClass(node, {'ForEach'}) == null) return;
    if (namedArgument(node.argumentList, 'key') != null) return;
    rule.reportAtNode(node.constructorName);
  }
}

/// Adds `key: (item) => item['id']`, named after the parameter of the
/// builder.
final class AddForEachKey extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  AddForEachKey({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.addForEachKey',
    DartFixKindPriority.standard,
    "Add 'key:'",
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final creation = node.thisOrAncestorOfType<InstanceCreationExpression>();
    if (creation == null || createdCoreClass(creation, {'ForEach'}) == null) {
      return;
    }
    final arguments = creation.argumentList.arguments;
    if (arguments.isEmpty) return;
    var item = 'item';
    for (final argument in arguments) {
      if (argument case FunctionExpression(
        parameters: FormalParameterList(parameters: [final first, ...]),
      )) {
        item = first.name?.lexeme ?? item;
        break;
      }
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(
        arguments.last.end,
        ", key: ($item) => $item['id']",
      );
    });
  }
}
