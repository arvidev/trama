import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analysis_server_plugin/edit/range_factory.dart';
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

/// A `state('x', ...)` field of a screen class (or a public top-level one
/// of a file that declares a screen) that the library never reads nor
/// writes. Local and private top-level states are left to `unused_element`
/// and `unused_local_variable` of the analyzer.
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
    correctionMessage:
        'Try removing it, or listing it in the extraState of the screen.',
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
    correctionMessage:
        'Try removing it and its entry in the params of the screen.',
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
/// A field of a class that extends `Screen` is always checked: the
/// handles of a screen are its fields. A public top-level declaration is
/// checked only in a file that declares a screen class ([inScreenFile]),
/// which other libraries import for its screen, not for its states; a
/// public one elsewhere may be used by other libraries. Local and private
/// top-level ones are checked when [checkPrivate] is true: a state is then
/// already reported by `unused_local_variable` or `unused_element`, while
/// a parameter listed in the `params` of the screen is not.
List<VariableDeclaration> unusedDeclarations(
  CompilationUnit unit,
  Iterable<CompilationUnit> library,
  String function, {
  required bool inScreenFile,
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
      if (element is FieldElement ||
          ((local || private) ? checkPrivate : inScreenFile)) {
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
    final unused = unusedDeclarations(
      node,
      [for (final unit in context.allUnits) unit.unit],
      function,
      // A file without a screen class (a helper) holds what the screens
      // that import it share: its public states are read there, not here.
      inScreenFile: coreSubclasses(node, 'Screen').isNotEmpty,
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
    if (element is TopLevelVariableElement ||
        element is LocalVariableElement ||
        (element is FieldElement && !element.isStatic && _inScreen(node))) {
      found(node, element!);
    }
    super.visitVariableDeclaration(node);
  }
}

/// Whether [node] is declared in a class that extends `Screen`.
bool _inScreen(AstNode node) {
  final owner = node.thisOrAncestorOfType<ClassDeclaration>();
  return owner != null && extendsCore(owner, 'Screen');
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
    // A parameter listed in the params of the screen is declared, not read.
    if (function == 'param' && _inScreenParams(node)) return;
    used.add(element);
  }

  /// Whether [node] is an entry of the list the `params` getter of a
  /// screen class returns.
  static bool _inScreenParams(SimpleIdentifier node) {
    final list = node.parent;
    if (list is! ListLiteral) return false;
    final getter = switch (list.parent) {
      ExpressionFunctionBody(parent: final MethodDeclaration method) => method,
      ReturnStatement(
        parent: Block(
          parent: BlockFunctionBody(parent: final MethodDeclaration method),
        ),
      ) =>
        method,
      _ => null,
    };
    if (getter == null || !getter.isGetter || getter.name.lexeme != 'params') {
      return false;
    }
    final owner = getter.thisOrAncestorOfType<ClassDeclaration>();
    return owner != null && extendsCore(owner, 'Screen');
  }
}

/// Removes an unused state or parameter (and, for a parameter, its entries
/// in the `params` of the screen).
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
          whole is FieldDeclaration ||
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
