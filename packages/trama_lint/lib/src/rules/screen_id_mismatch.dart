import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analysis_server_plugin/edit/range_factory.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// A screen class whose id (the literal it passes to `super(...)`) has a
/// namespace that no module of the package declares: the export reports
/// it as `namespace` once a module lists the screen. The namespaces are
/// the literal `namespace` of the classes of `lib/` that extend
/// `TramaModule`, in any folder.
final class ScreenIdMismatch extends AnalysisRule {
  /// Creates the rule.
  ScreenIdMismatch()
    : super(
        name: 'screen_id_mismatch',
        description:
            'The id of a screen starts with the namespace of a module of the '
            'package.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'screen_id_mismatch',
    "The id '{0}' should be '{1}': {2}.",
    correctionMessage: "Try the id '{1}'.",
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
    registry.addSuperConstructorInvocation(this, _Visitor(this, source));
  }
}

/// The id a screen of [source] should have instead of [id], and why;
/// `null` when [id] is right or the namespaces of the modules are not
/// known.
({String expected, String reason})? expectedScreenId(
  String id,
  SourceFile source,
) {
  final slash = id.indexOf('/');
  if (slash <= 0) return null;
  final namespace = id.substring(0, slash);
  final namespaces = source.moduleNamespaces.toList()..sort();
  if (namespaces.isEmpty || namespaces.contains(namespace)) return null;
  final quoted = namespaces.map((name) => '"$name"').join(', ');
  return (
    expected: '${namespaces.first}/${id.substring(slash + 1)}',
    reason: namespaces.length == 1
        ? 'the module of the package has the namespace $quoted'
        : 'the modules of the package have the namespaces $quoted',
  );
}

/// The literal id of [node], a `super(...)` in the constructor of a class
/// that extends `Screen`; `null` for anything else.
SimpleStringLiteral? screenIdOf(SuperConstructorInvocation node) {
  final declaration = node.thisOrAncestorOfType<ClassDeclaration>();
  if (declaration == null || !extendsCore(declaration, 'Screen')) return null;
  final id = firstPositional(node.argumentList);
  return id is SimpleStringLiteral ? id : null;
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.source);

  final AnalysisRule rule;
  final SourceFile source;

  @override
  void visitSuperConstructorInvocation(SuperConstructorInvocation node) {
    final id = screenIdOf(node);
    if (id == null) return;
    final expected = expectedScreenId(id.value, source);
    if (expected == null) return;
    rule.reportAtNode(
      id,
      arguments: [id.value, expected.expected, expected.reason],
    );
  }
}

/// Replaces the id with the expected one.
final class FixScreenId extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  FixScreenId({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.fixScreenId',
    DartFixKindPriority.standard,
    "Change the id to '{0}'",
  );

  String _id = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  List<String> get fixArguments => [_id];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final literal = node;
    if (literal is! SimpleStringLiteral) return;
    final source = SourceFile.at(resourceProvider.getFile(file));
    final expected = expectedScreenId(literal.value, source);
    if (expected == null) return;
    _id = expected.expected;
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        range.startOffsetEndOffset(literal.contentsOffset, literal.contentsEnd),
        _id,
      );
    });
  }
}
