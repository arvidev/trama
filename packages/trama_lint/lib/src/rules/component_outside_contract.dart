import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../dsl.dart';

/// A `Node` whose spec is written in place, `Node(ComponentSpec('shop.x'))`,
/// with a name that no `ComponentSpec` visible to the file declares: no
/// catalog lists the component, so the export reports `unknown-component`.
final class ComponentOutsideContract extends AnalysisRule {
  /// Creates the rule.
  ComponentOutsideContract()
    : super(
        name: 'component_outside_contract',
        description:
            'A `Node` needs a component that a `ComponentSpec` of the '
            'catalog declares.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'component_outside_contract',
    "No ComponentSpec visible here declares the component '{0}'.",
    correctionMessage:
        "Try declaring it in a top-level 'const' ComponentSpec listed in the "
        'catalog, or using the widget of the component.',
    severity: DiagnosticSeverity.WARNING,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final library = context.libraryElement;
    if (library == null) return;
    registry.addInstanceCreationExpression(this, _Visitor(this, library));
  }
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.library);

  final AnalysisRule rule;
  final LibraryElement library;
  Set<String>? _visible;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final spec = inlineSpecOf(node);
    if (spec == null) return;
    final name = stringValue(firstPositional(spec.argumentList));
    // Names without a namespace belong to the basic catalog, or are
    // reported by `app_name_needs_namespace`.
    if (name == null || !name.contains('.')) return;
    final visible = _visible ??= visibleComponents(library);
    if (visible.contains(name)) return;
    rule.reportAtNode(spec, arguments: [name]);
  }
}

/// The `ComponentSpec(...)` written in place as the spec of the `Node`
/// that [node] creates, or `null`.
InstanceCreationExpression? inlineSpecOf(InstanceCreationExpression node) {
  if (createdCoreClass(node, {'Node'}) == null) return null;
  var spec = firstPositional(node.argumentList);
  while (spec is ParenthesizedExpression) {
    spec = spec.expression;
  }
  return spec is InstanceCreationExpression &&
          createdCoreClass(spec, {'ComponentSpec'}) != null
      ? spec
      : null;
}

/// The names of the components declared by the top-level `ComponentSpec`s
/// of [library] and of every library it imports or exports, transitively
/// (the packages it depends on included, the basic catalog of `trama`
/// among them).
Set<String> visibleComponents(LibraryElement library) {
  final names = <String>{};
  final seen = <LibraryElement>{};
  final pending = [library];
  while (pending.isNotEmpty) {
    final next = pending.removeLast();
    if (next.uri.isScheme('dart') || !seen.add(next)) continue;
    names.addAll(_declared[next] ??= _declaredIn(next));
    for (final fragment in next.fragments) {
      for (final import in fragment.libraryImports) {
        if (import.importedLibrary case final imported?) pending.add(imported);
      }
      for (final export in fragment.libraryExports) {
        if (export.exportedLibrary case final exported?) pending.add(exported);
      }
    }
  }
  return names;
}

/// The components declared by each library already read.
final _declared = Expando<Set<String>>();

Set<String> _declaredIn(LibraryElement library) {
  final names = <String>{};
  ParsedLibraryResult? parsed;
  for (final variable in library.topLevelVariables) {
    if (!isCoreType(variable.type, 'ComponentSpec')) continue;
    if (variable.isConst) {
      final value = variable.computeConstantValue()?.getField('name');
      if (value?.toStringValue() case final name?) names.add(name);
      continue;
    }
    // A `final` spec has no constant value: read its initializer.
    parsed ??= switch (library.session.getParsedLibraryByElement(library)) {
      final ParsedLibraryResult result => result,
      _ => null,
    };
    if (parsed == null) continue;
    for (final unit in parsed.units) {
      for (final declaration
          in unit.unit.declarations.whereType<TopLevelVariableDeclaration>()) {
        for (final declared in declaration.variables.variables) {
          if (declared.name.lexeme != variable.name) continue;
          final arguments = switch (declared.initializer) {
            InstanceCreationExpression(:final argumentList) ||
            MethodInvocation(:final argumentList) => argumentList,
            _ => null,
          };
          if (arguments == null) continue;
          if (stringValue(firstPositional(arguments)) case final name?) {
            names.add(name);
          }
        }
      }
    }
  }
  return names;
}
