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

/// The specs whose declaration makes a file a contract file.
const _contractSpecs = {'FunctionSpec', 'ServiceSpec'};

/// The classes whose subclasses make a file a contract file: the
/// components and the app actions.
const _contractClasses = {'TramaWidget', 'TramaAction'};

/// Whether [uri] is a library that only exists in Flutter or that the
/// export cannot use: `package:flutter/...`, `dart:ui` or `dart:io`.
bool isFlutterOrIo(String uri) =>
    uri.startsWith('package:flutter/') ||
    uri == 'dart:ui' ||
    uri.startsWith('dart:ui/') ||
    uri == 'dart:io';

/// A screen or a module (a library of `lib/` that declares a class that
/// extends `Screen` or `TramaModule`, in any folder) or a contract (a
/// library of `lib/` that declares a component or an action class, or a
/// function or service spec) importing Flutter, `dart:ui` or
/// `dart:io`: `trama export` runs them on the Dart VM, without Flutter,
/// and screens also run on the web.
final class ScreenImportsFlutter extends AnalysisRule {
  /// Creates the rule.
  ScreenImportsFlutter()
    : super(
        name: 'screen_imports_flutter',
        description:
            'Screens, modules and contracts are exported on the Dart VM: '
            'they cannot import Flutter, dart:ui or dart:io.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'screen_imports_flutter',
    "A {0} cannot import '{1}': the export runs on the Dart VM.",
    correctionMessage: 'Try removing the import.',
    severity: DiagnosticSeverity.ERROR,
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
    registry.addCompilationUnit(this, _Visitor(this));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final imports = [
      for (final directive in node.directives)
        if (directive is ImportDirective &&
            isFlutterOrIo(directive.uri.stringValue ?? ''))
          directive,
    ];
    if (imports.isEmpty) return;
    final kind = coreSubclasses(node, 'Screen').isNotEmpty
        ? 'screen'
        : coreSubclasses(node, 'TramaModule').isNotEmpty
        ? 'module'
        : _declaresSpecs(node)
        ? 'contract'
        : null;
    if (kind == null) return;
    for (final import in imports) {
      rule.reportAtNode(import.uri, arguments: [kind, import.uri.stringValue!]);
    }
  }

  static bool _declaresSpecs(CompilationUnit unit) {
    for (final name in _contractClasses) {
      if (coreSubclasses(unit, name).isNotEmpty) return true;
    }
    for (final declaration in unit.declarations) {
      if (declaration is! TopLevelVariableDeclaration) continue;
      for (final variable in declaration.variables.variables) {
        final initializer = variable.initializer;
        if (initializer is InstanceCreationExpression &&
            createdCoreClass(initializer, _contractSpecs) != null) {
          return true;
        }
      }
    }
    return false;
  }
}

/// Removes the import.
final class RemoveFlutterImport extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  RemoveFlutterImport({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.removeFlutterImport',
    DartFixKindPriority.standard,
    'Remove the import',
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final import = node.thisOrAncestorOfType<ImportDirective>();
    if (import == null) return;
    await builder.addDartFileEdit(file, (builder) {
      builder.addDeletion(utils.getLinesRange(range.node(import)));
    });
  }
}
