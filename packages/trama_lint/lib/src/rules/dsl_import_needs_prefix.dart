import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// The prefix the fix gives to the import of the DSL.
const dslPrefix = 'dsl';

/// The names the unprefixed import of the DSL [dsl] shares with an
/// unprefixed import of Flutter in [unit], such as `Text`, `Column` or
/// `Key`; empty when there is no clash.
List<String> clashesWithFlutter(CompilationUnit unit, ImportDirective dsl) {
  final names = _dslNames(dsl);
  if (names.isEmpty) return const [];
  final clashes = <String>{};
  for (final directive in unit.directives) {
    if (directive is! ImportDirective || directive.prefix != null) continue;
    if (!(directive.uri.stringValue ?? '').startsWith('package:flutter/')) {
      continue;
    }
    final flutter = directive.libraryImport?.namespace.definedNames2.keys;
    clashes.addAll(flutter?.where(names.contains) ?? const []);
  }
  return clashes.toList()..sort();
}

/// The names that [import] brings from the DSL of trama, when it is an
/// import without prefix.
Set<String> _dslNames(ImportDirective import) {
  if (import.prefix != null) return const {};
  final namespace = import.libraryImport?.namespace.definedNames2;
  if (namespace == null) return const {};
  return {
    for (final MapEntry(:key, :value) in namespace.entries)
      if (_isDsl(value)) key,
  };
}

bool _isDsl(Element element) {
  final package = packageOf(element);
  return package == corePackage || package == componentsPackage;
}

/// A file that imports Flutter and the DSL of trama without a prefix: both
/// have `Text`, `Column`, `Key` and the other names of Flutter, so the
/// shared names are ambiguous. Common in a hybrid app.
final class DslImportNeedsPrefix extends AnalysisRule {
  /// Creates the rule.
  DslImportNeedsPrefix()
    : super(
        name: 'dsl_import_needs_prefix',
        description:
            'Import the DSL with a prefix next to Flutter: they share the '
            'names of the widgets.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'dsl_import_needs_prefix',
    'The DSL and Flutter are imported without a prefix and share {0}.',
    correctionMessage: "Try importing the DSL with 'as $dslPrefix'.",
    severity: DiagnosticSeverity.WARNING,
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
    for (final directive in node.directives) {
      if (directive is! ImportDirective) continue;
      final clashes = clashesWithFlutter(node, directive);
      if (clashes.isEmpty) continue;
      final shown = clashes.take(3).map((name) => "'$name'").join(', ');
      final more = clashes.length > 3 ? ' and ${clashes.length - 3} more' : '';
      rule.reportAtNode(directive.uri, arguments: ['$shown$more']);
    }
  }
}

/// Imports the DSL `as dsl` and prefixes the names the file uses from it.
final class AddDslPrefix extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  AddDslPrefix({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.addDslPrefix',
    DartFixKindPriority.standard,
    "Import the DSL as '$dslPrefix'",
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final import = node.thisOrAncestorOfType<ImportDirective>();
    if (import == null || import.prefix != null) return;
    // Another import with the same prefix would mix the two libraries.
    for (final directive in unit.directives) {
      if (directive is ImportDirective && directive.prefix?.name == dslPrefix) {
        return;
      }
    }
    final namespace = import.libraryImport?.namespace.definedNames2;
    if (namespace == null) return;
    final elements = <Element>{
      for (final element in namespace.values)
        if (_isDsl(element)) ...[
          element,
          if (element is PropertyAccessorElement) element.variable,
        ],
    };
    final offsets = <int>[];
    final uses = _Uses(elements, offsets);
    for (final declaration in unit.declarations) {
      declaration.accept(uses);
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(import.uri.end, ' as $dslPrefix');
      for (final offset in offsets) {
        builder.addSimpleInsertion(offset, '$dslPrefix.');
      }
    });
  }
}

/// The offsets of the unprefixed uses of [elements].
final class _Uses extends RecursiveAstVisitor<void> {
  _Uses(this.elements, this.offsets);

  final Set<Element> elements;
  final List<int> offsets;

  @override
  void visitNamedType(NamedType node) {
    super.visitNamedType(node);
    if (node.importPrefix == null && elements.contains(node.element)) {
      offsets.add(node.name.offset);
    }
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.inDeclarationContext()) return;
    final parent = node.parent;
    if (parent is PrefixedIdentifier && identical(parent.identifier, node)) {
      return;
    }
    if (parent is PropertyAccess && identical(parent.propertyName, node)) {
      return;
    }
    if (parent is MethodInvocation &&
        identical(parent.methodName, node) &&
        parent.target != null) {
      return;
    }
    var element = node.element;
    if (element is PropertyAccessorElement) element = element.variable;
    if (element != null && elements.contains(element)) {
      offsets.add(node.offset);
    }
  }
}
