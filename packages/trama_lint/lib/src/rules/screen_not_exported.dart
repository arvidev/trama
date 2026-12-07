import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../dsl.dart';

/// The top-level `screen` that `trama export` reads, declared where the
/// export does not look: outside `lib/screens/` (`lib/trama/screens/` in a
/// package without `lib/screens/`), or in a file whose name starts with
/// `_`.
final class ScreenNotExported extends AnalysisRule {
  /// Creates the rule.
  ScreenNotExported()
    : super(
        name: 'screen_not_exported',
        description:
            '`trama export` reads `final screen = Screen(...)` only from the '
            'files of lib/screens/ whose names do not start with `_`.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'screen_not_exported',
    '`trama export` does not read this screen: {0}.',
    correctionMessage: 'Try moving the file to lib/screens/<name>.dart.',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final source = SourceFile.of(context);
    if (!source.inLib) return;
    final String reason;
    if (source.screenPath == null) {
      reason = 'the file is outside ${source.screensFolder}/';
    } else if (source.isHelper) {
      reason = 'the name of the file starts with "_"';
    } else {
      return;
    }
    registry.addTopLevelVariableDeclaration(this, _Visitor(this, reason));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.reason);

  final AnalysisRule rule;
  final String reason;

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) {
    for (final variable in node.variables.variables) {
      if (variable.name.lexeme != 'screen') continue;
      final initializer = variable.initializer;
      if (initializer is InstanceCreationExpression &&
          createdCoreClass(initializer, {'Screen'}) != null) {
        rule.reportAtToken(variable.name, arguments: [reason]);
      }
    }
  }
}
