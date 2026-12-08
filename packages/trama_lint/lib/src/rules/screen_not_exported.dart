import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../dsl.dart';

/// A class of `lib/` that extends `Screen` and that no `TramaModule` of
/// the package lists in its `screens`: `trama export` and `trama check`
/// fail with `unlisted-screen` until a module lists it. Abstract classes
/// (bases of other screens) are left out.
///
/// It reads the modules of `lib/` as `trama export` finds them, in any
/// folder, and looks for `Name(` in their bodies. A package without
/// modules is not exported, so its screens are left alone.
final class ScreenNotExported extends AnalysisRule {
  /// Creates the rule.
  ScreenNotExported()
    : super(
        name: 'screen_not_exported',
        description:
            '`trama export` exports only the screens a TramaModule lists in '
            '`screens`; a screen class that no module lists fails it.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'screen_not_exported',
    'No TramaModule of the package lists {0}, so `trama export` fails with '
        'unlisted-screen.',
    correctionMessage:
        'Try adding {0}() to the `screens` of a module, or making the class '
        'abstract.',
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
    // Without modules the package is not exported (an app that builds its
    // screens on the device): nothing to list them in.
    if (!source.inLib || source.moduleBodies.isEmpty) return;
    registry.addClassDeclaration(this, _Visitor(this, source));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.source);

  final AnalysisRule rule;
  final SourceFile source;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (node.abstractKeyword != null || node.sealedKeyword != null) return;
    if (!extendsCore(node, 'Screen')) return;
    final name = node.namePart.typeName.lexeme;
    if (source.listedByModule(name)) return;
    rule.reportAtToken(node.namePart.typeName, arguments: [name]);
  }
}
