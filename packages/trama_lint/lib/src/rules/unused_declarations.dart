import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analysis_server_plugin/edit/range_factory.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// A public `state('x', ...)` of a screen file that the file never reads
/// nor writes. Local and private states are left to `unused_element` and
/// `unused_local_variable` of the analyzer.
final class UnusedState extends AnalysisRule {
  /// Creates the rule.
  UnusedState()
    : super(
        name: 'unused_state',
        description:
            'A state that is never read nor written is left out of the '
            'document.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'unused_state',
    "The state '{0}' is never read nor written.",
    correctionMessage: 'Try removing it, or listing it in Screen(state: ...).',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCompilationUnit(this, _Visitor(this, context, 'state'));
  }
}

/// `param<T>('x')` that the library never reads.
final class UnusedParam extends AnalysisRule {
  /// Creates the rule.
  UnusedParam()
    : super(
        name: 'unused_param',
        description:
            'A screen parameter that is never read still has to be passed by '
            'whoever opens the screen.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'unused_param',
    "The parameter '{0}' is never read.",
    correctionMessage: 'Try removing it and its entry in Screen(params: ...).',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCompilationUnit(this, _Visitor(this, context, 'param'));
  }
}

/// The declarations made with the function [function] (`state` or
/// `param`) in [unit] that [library] does not use.
///
/// A public declaration is checked only in a screen file (`lib/screens/`
/// or `lib/trama/screens/`, not a `_*.dart` helper), which other libraries
/// import for its `screen`, not for its states; a public one elsewhere may be used by
/// other libraries. Local and private ones are checked when
/// [checkPrivate] is true: a state is then already reported by
/// `unused_local_variable` or `unused_element`, while a parameter listed
/// in `Screen(params: ...)` is not.
List<VariableDeclaration> unusedDeclarations(
  CompilationUnit unit,
  Iterable<CompilationUnit> library,
  String function, {
  required bool inScreensFolder,
  required bool checkPrivate,
}) {
  final candidates = <Element, VariableDeclaration>{};
  unit.accept(
    _Declarations((declaration, element) {
      final initializer = declaration.initializer;
      if (initializer is! MethodInvocation ||
          !isCoreFunctionCall(initializer, function)) {
        return;
      }
      final private = declaration.name.lexeme.startsWith('_');
      final local = element is LocalVariableElement;
      if ((local || private) ? checkPrivate : inScreensFolder) {
        candidates[element] = declaration;
      }
    }),
  );
  if (candidates.isEmpty) return const [];
  final used = <Element>{};
  final references = _References(candidates.keys.toSet(), used, function);
  for (final unit in library) {
    unit.accept(references);
  }
  return [
    for (final MapEntry(:key, :value) in candidates.entries)
      if (!used.contains(key)) value,
  ];
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context, this.function);

  final AnalysisRule rule;
  final RuleContext context;
  final String function;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final source = SourceFile.of(context);
    final unused = unusedDeclarations(
      node,
      [for (final unit in context.allUnits) unit.unit],
      function,
      // A helper file (`_*.dart`) holds what the screens that import it
      // share: its public states are read there, not here.
      inScreensFolder: source.screenPath != null && !source.isHelper,
      checkPrivate: function == 'param',
    );
    for (final declaration in unused) {
      rule.reportAtToken(
        declaration.name,
        arguments: [declaration.name.lexeme],
      );
    }
  }
}

final class _Declarations extends RecursiveAstVisitor<void> {
  _Declarations(this.found);

  final void Function(VariableDeclaration declaration, Element element) found;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element is TopLevelVariableElement || element is LocalVariableElement) {
      found(node, element!);
    }
    super.visitVariableDeclaration(node);
  }
}

final class _References extends RecursiveAstVisitor<void> {
  _References(this.candidates, this.used, this.function);

  final Set<Element> candidates;
  final Set<Element> used;
  final String function;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    var element = node.element;
    if (element is PropertyAccessorElement) element = element.variable;
    if (element == null || !candidates.contains(element)) return;
    if (node.inDeclarationContext()) return;
    // A parameter listed in Screen(params: ...) is declared, not read.
    if (function == 'param' && _inScreenParams(node)) return;
    used.add(element);
  }

  static bool _inScreenParams(SimpleIdentifier node) {
    if (node.parent case ListLiteral(
      parent: NamedArgument(
        name: Token(lexeme: 'params'),
        parent: ArgumentList(parent: final InstanceCreationExpression screen),
      ),
    )) {
      return createdCoreClass(screen, {'Screen'}) != null;
    }
    return false;
  }
}

/// Removes an unused state or parameter (and, for a parameter, its entries
/// in `Screen(params: ...)`).
final class RemoveUnusedDeclaration extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  RemoveUnusedDeclaration({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.removeUnusedDeclaration',
    DartFixKindPriority.standard,
    "Remove '{0}'",
  );

  String _name = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  List<String> get fixArguments => [_name];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final declaration = node.thisOrAncestorOfType<VariableDeclaration>();
    final element = declaration?.declaredFragment?.element;
    final list = declaration?.parent;
    if (declaration == null ||
        element == null ||
        list is! VariableDeclarationList) {
      return;
    }
    _name = declaration.name.lexeme;
    final entries = <Expression>[];
    unit.accept(_ParamEntries(element, entries));
    final whole = list.parent;
    await builder.addDartFileEdit(file, (builder) {
      if (list.variables.length > 1) {
        builder.addDeletion(range.nodeInList(list.variables, declaration));
      } else if (whole is TopLevelVariableDeclaration ||
          whole is VariableDeclarationStatement) {
        builder.addDeletion(utils.getLinesRange(range.node(whole!)));
      }
      for (final entry in entries) {
        final elements = (entry.parent! as ListLiteral).elements;
        builder.addDeletion(range.nodeInList(elements, entry));
      }
    });
  }
}

final class _ParamEntries extends RecursiveAstVisitor<void> {
  _ParamEntries(this.element, this.entries);

  final Element element;
  final List<Expression> entries;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    var element = node.element;
    if (element is PropertyAccessorElement) element = element.variable;
    if (element == this.element &&
        node.parent is ListLiteral &&
        _References._inScreenParams(node)) {
      entries.add(node);
    }
  }
}
