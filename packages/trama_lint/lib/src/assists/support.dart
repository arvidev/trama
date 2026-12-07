/// What the assists share: finding the node of the DSL under the cursor,
/// the classes of the DSL the file sees, and where a new top-level
/// declaration goes.
library;

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_provider.dart';
import 'package:analyzer/dart/element/type_system.dart';

import '../dsl.dart';

/// The priority of the assists of `trama_lint`, the default one of Dart.
const assistPriority = 30;

/// The widget of the DSL the selection is on: the cursor on the name of
/// its class (or on the `const` before it), or the whole widget selected.
InstanceCreationExpression? selectedWidget(
  AstNode node,
  int offset,
  int length,
) {
  final creation = node.thisOrAncestorOfType<InstanceCreationExpression>();
  if (creation == null || !isCoreType(creation.staticType, 'Widget')) {
    return null;
  }
  final end = offset + length;
  final onName =
      offset >= creation.offset && end <= creation.constructorName.end;
  final whole = offset == creation.offset && end == creation.end;
  return onName || whole ? creation : null;
}

/// The name of the import prefix written before the class [creation]
/// creates, or `null`.
String? prefixOf(InstanceCreationExpression creation) =>
    creation.constructorName.type.importPrefix?.name.lexeme;

/// [name] with the import [prefix], such as `dsl.Column`.
String withPrefix(String? prefix, String name) =>
    prefix == null ? name : '$prefix.$name';

/// The declaration [name] of the DSL (of `trama_core` or `trama`) as
/// [fragment] sees it with the import [prefix], or `null` when the name
/// means something else there or nothing.
Element? dslElement(LibraryFragment fragment, String? prefix, String name) {
  var scope = fragment.scope;
  if (prefix != null) {
    final element = scope.lookup(prefix).getter;
    if (element is! PrefixElement) return null;
    scope = element.scope;
  }
  final element = scope.lookup(name).getter;
  return const {corePackage, componentsPackage}.contains(packageOf(element))
      ? element
      : null;
}

/// The class [name] of the DSL as [fragment] sees it with the import
/// [prefix]; see [dslElement].
ClassElement? dslClass(LibraryFragment fragment, String? prefix, String name) =>
    switch (dslElement(fragment, prefix, name)) {
      final ClassElement element => element,
      _ => null,
    };

/// Whether the unnamed constructor of [element] has the named parameters
/// [names].
bool hasNamedParameters(ClassElement element, Set<String> names) {
  final parameters = {
    for (final parameter
        in element.unnamedConstructor?.formalParameters ??
            const <FormalParameterElement>[])
      if (parameter.isNamed) parameter.name,
  };
  return parameters.containsAll(names);
}

/// The type of [element] with `Object?` for its type parameters.
InterfaceType typeOf(ClassElement element, TypeProvider types) =>
    element.instantiate(
      typeArguments: [
        for (final _ in element.typeParameters) types.objectQuestionType,
      ],
      nullabilitySuffix: NullabilitySuffix.none,
    );

/// Whether a value of [type] can stand where [expression] is: in the
/// argument, list item, variable or function result it fills.
bool fitsWhere(Expression expression, DartType type, TypeSystem types) {
  final context = _contextType(expression);
  return context == null ||
      context is DynamicType ||
      types.isAssignableTo(type, context);
}

DartType? _contextType(Expression expression) {
  final parent = expression.parent;
  switch (parent) {
    case NamedArgument() || ArgumentList():
      return expression.correspondingParameter?.type;
    case ListLiteral(:final staticType):
      return staticType is InterfaceType && staticType.typeArguments.isNotEmpty
          ? staticType.typeArguments.first
          : null;
    case VariableDeclaration(parent: VariableDeclarationList(:final type?)):
      return type.type;
    case ExpressionFunctionBody(parent: final FunctionExpression function):
      if (function.parent case FunctionDeclaration(:final returnType)) {
        return returnType?.type;
      }
      final type = function.correspondingParameter?.type;
      return type is FunctionType ? type.returnType : null;
    case ExpressionFunctionBody(parent: MethodDeclaration(:final returnType?)):
      return returnType.type;
    case ParenthesizedExpression():
      return _contextType(parent);
  }
  return null;
}

/// The top-level declaration that [node] is in.
CompilationUnitMember? topLevelOf(AstNode node) =>
    node.thisOrAncestorOfType<CompilationUnitMember>();

/// [base], or [base] followed by a number, so that it names nothing the
/// file sees nor declares.
String freeName(LibraryFragment fragment, String base) {
  bool taken(String name) =>
      fragment.scope.lookup(name).getter != null ||
      fragment.element.topLevelVariables.any((v) => v.name == name);
  if (!taken(base)) return base;
  for (var i = 2; ; i++) {
    if (!taken('$base$i')) return '$base$i';
  }
}

/// The names of the identifiers written in [node].
Set<String> namesIn(AstNode node) {
  final names = <String>{};
  void visit(AstNode at) {
    if (at is SimpleIdentifier) names.add(at.name);
    for (final child in at.childEntities) {
      if (child is AstNode) visit(child);
    }
  }

  visit(node);
  return names;
}
