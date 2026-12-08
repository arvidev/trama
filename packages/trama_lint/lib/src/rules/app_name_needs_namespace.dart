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

/// The specs whose names need a namespace outside the packages of trama.
const namespacedSpecs = {'FunctionSpec'};

/// The classes of the components and actions, by the getter that names
/// them: `type` of a `TramaWidget`, `name` of a `TramaAction`.
const _namedClasses = {'TramaWidget': 'type', 'TramaAction': 'name'};

/// The packages that own the names without a namespace: the core catalog
/// and the basic catalog.
const _reservedOwners = {corePackage, componentsPackage};

/// A component, action or function of the app named without a namespace,
/// such as `String get type => 'card'` in a `TramaWidget`, `String get
/// name => 'toast'` in a `TramaAction` or `FunctionSpec('money')`: the
/// registry refuses it when the app registers it.
final class AppNameNeedsNamespace extends AnalysisRule {
  /// Creates the rule.
  AppNameNeedsNamespace()
    : super(
        name: 'app_name_needs_namespace',
        description:
            'Names without a dot belong to trama; the components, actions '
            'and functions of an app are named `namespace.name`.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'app_name_needs_namespace',
    "The name '{0}' has no namespace; the registry refuses it.",
    correctionMessage: "Try a name with a namespace, such as 'shop.{0}'.",
    severity: DiagnosticSeverity.ERROR,
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (_reservedOwners.contains(SourceFile.of(context).packageName)) return;
    final visitor = _Visitor(this);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addMethodDeclaration(this, visitor);
  }
}

/// The string literal [getter] returns, when it is a getter that names
/// the class it is in, a `TramaWidget` (`type`) or a `TramaAction`
/// (`name`).
SimpleStringLiteral? classNameLiteral(MethodDeclaration getter) {
  if (!getter.isGetter) return null;
  final declaration = getter.parent?.thisOrAncestorOfType<ClassDeclaration>();
  if (declaration == null) return null;
  final named = _namedClasses.entries.where(
    (entry) =>
        entry.value == getter.name.lexeme &&
        extendsCore(declaration, entry.key),
  );
  if (named.isEmpty) return null;
  final body = getter.body;
  final Expression? value = switch (body) {
    ExpressionFunctionBody(:final expression) => expression,
    BlockFunctionBody(:final block) => switch (block.statements) {
      [ReturnStatement(:final expression)] => expression,
      _ => null,
    },
    _ => null,
  };
  return value is SimpleStringLiteral ? value : null;
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdCoreClass(node, namespacedSpecs) == null) return;
    final name = firstPositional(node.argumentList);
    final value = stringValue(name);
    if (value == null || value.contains('.')) return;
    rule.reportAtNode(name, arguments: [value]);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final literal = classNameLiteral(node);
    if (literal == null || literal.value.contains('.')) return;
    rule.reportAtNode(literal, arguments: [literal.value]);
  }
}

/// The namespace most used in [unit]: by the components, actions and
/// specs with a dot and by the screen ids; `null` when there is none.
String? namespaceIn(CompilationUnit unit) {
  final counts = <String, int>{};
  unit.accept(_Namespaces(counts));
  if (counts.isEmpty) return null;
  final ordered = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return ordered.first;
}

final class _Namespaces extends RecursiveAstVisitor<void> {
  _Namespaces(this.counts);

  final Map<String, int> counts;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    super.visitMethodDeclaration(node);
    final value = classNameLiteral(node)?.value;
    final dot = value?.indexOf('.') ?? -1;
    if (dot > 0) {
      final namespace = value!.substring(0, dot);
      counts[namespace] = (counts[namespace] ?? 0) + 1;
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    final created = createdCoreClass(node, {
      ...namespacedSpecs,
      'ServiceSpec',
      'Screen',
    });
    if (created == null) return;
    final String? namespace;
    if (created == 'Screen') {
      final id = namedArgument(node.argumentList, 'id');
      final value = stringValue(id?.argumentExpression);
      final slash = value?.indexOf('/') ?? -1;
      namespace = slash > 0 ? value!.substring(0, slash) : null;
    } else {
      final value = stringValue(firstPositional(node.argumentList));
      final dot = value?.indexOf('.') ?? -1;
      namespace = dot > 0 ? value!.substring(0, dot) : null;
    }
    if (namespace != null) counts[namespace] = (counts[namespace] ?? 0) + 1;
  }
}

/// Prefixes the name with the namespace used by the other specs and
/// screens of the file, or the first word of the package name.
final class AddNamespace extends ResolvedCorrectionProducer {
  /// Creates the fix for [context].
  AddNamespace({required super.context});

  static const _kind = FixKind(
    'trama_lint.fix.addNamespace',
    DartFixKindPriority.standard,
    "Name it '{0}'",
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
    final literal = node;
    if (literal is! SimpleStringLiteral) return;
    final namespace = namespaceIn(unit) ?? _fromPackage();
    if (namespace == null) return;
    _name = '$namespace.${literal.value}';
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(literal.contentsOffset, '$namespace.');
    });
  }

  String? _fromPackage() {
    final uri = libraryResult.element.uri;
    if (uri.scheme != 'package' || uri.pathSegments.isEmpty) return null;
    final word = uri.pathSegments.first.split('_').first;
    return RegExp(r'^[a-z][a-z0-9]*$').hasMatch(word) ? word : null;
  }
}
