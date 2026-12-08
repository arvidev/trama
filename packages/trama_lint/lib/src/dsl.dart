/// How the rules recognize the DSL of trama: by element and library, never
/// by the text of a name, so a class of Flutter named `Key` or `Text` is
/// never taken for the one of the DSL.
library;

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/file_system/file_system.dart';

/// The package that declares the authoring DSL (`Screen`, `Expr`, `Do`).
const corePackage = 'trama_core';

/// The package with the components of the DSL and their contracts.
const componentsPackage = 'trama';

/// The package that [element] is declared in, or `null` outside a package.
String? packageOf(Element? element) {
  final uri = element?.library?.uri;
  if (uri == null || uri.scheme != 'package' || uri.pathSegments.isEmpty) {
    return null;
  }
  return uri.pathSegments.first;
}

/// Whether [element] is the declaration [name] of `package:trama_core`.
bool isCore(Element? element, String name) =>
    element != null &&
    element.name == name &&
    packageOf(element) == corePackage;

/// Whether [type] is the class [name] of `package:trama_core` or a subtype
/// of it.
bool isCoreType(DartType? type, String name) {
  if (type is! InterfaceType) return false;
  if (isCore(type.element, name)) return true;
  return type.allSupertypes.any((supertype) => isCore(supertype.element, name));
}

/// The class of `package:trama_core` that [node] creates (such as `Screen`
/// or `ForEach`), when it creates one of [names].
String? createdCoreClass(InstanceCreationExpression node, Set<String> names) {
  final element = node.constructorName.type.element;
  if (element == null) return null;
  final name = element.name;
  return names.contains(name) && packageOf(element) == corePackage
      ? name
      : null;
}

/// Whether [node] is a call of the member [name] of `Do` (a `DoActions`
/// of `package:trama_core`, or one of its extensions).
bool isDoCall(MethodInvocation node, Set<String> names) {
  if (!names.contains(node.methodName.name)) return false;
  final target = node.realTarget;
  if (target == null) return false;
  return isCoreType(target.staticType, 'DoActions');
}

/// Whether [node] is a call of the top-level function [name] of
/// `package:trama_core`, such as `state` or `fetch`.
bool isCoreFunctionCall(MethodInvocation node, String name) {
  if (node.methodName.name != name) return false;
  final element = node.methodName.element;
  return element is TopLevelFunctionElement && isCore(element, name);
}

/// Whether [node] is a call of the method [name] declared on an `Action`
/// of `package:trama_core` (such as `onError` or `then`).
bool isActionMethod(MethodInvocation node, Set<String> names) {
  if (!names.contains(node.methodName.name)) return false;
  final target = node.realTarget;
  return target != null && isCoreType(target.staticType, 'Action');
}

/// The variable that [node] names (a top-level variable, a local or a
/// parameter), through a getter and an import prefix; `null` for any
/// other expression.
Element? refElement(Expression? node) {
  final element = switch (node) {
    SimpleIdentifier(:final element) => element,
    PrefixedIdentifier(:final prefix, :final identifier)
        when prefix.element is PrefixElement =>
      identifier.element,
    _ => null,
  };
  return element is PropertyAccessorElement ? element.variable : element;
}

/// The import prefix written before the target of [node], with its dot,
/// such as `dsl.` in `dsl.Do.get(...)`; empty without a prefix.
String importPrefixOf(MethodInvocation node) => switch (node.target) {
  PrefixedIdentifier(:final prefix) => '${prefix.name}.',
  SimpleIdentifier(:final name, :final element) when element is PrefixElement =>
    '$name.',
  _ => '',
};

/// The value of [node] when it is a plain string literal (no
/// interpolation), else `null`.
String? stringValue(Expression? node) => switch (node) {
  SimpleStringLiteral(:final value) => value,
  AdjacentStrings(:final stringValue?) => stringValue,
  _ => null,
};

/// The named argument [name] of [arguments], or `null`.
NamedArgument? namedArgument(ArgumentList arguments, String name) {
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument && argument.name.lexeme == name) {
      return argument;
    }
  }
  return null;
}

/// The first positional argument of [arguments], or `null`.
Expression? firstPositional(ArgumentList arguments) {
  for (final argument in arguments.arguments) {
    if (argument is Expression) return argument;
  }
  return null;
}

/// Whether [node] declares a class that extends the class [name] of
/// `package:trama_core` (`Screen` or `TramaModule`), directly or not.
bool extendsCore(ClassDeclaration node, String name) {
  final element = node.declaredFragment?.element;
  return element != null && isCoreType(element.thisType, name);
}

/// The classes of [unit] that extend the class [name] of
/// `package:trama_core`.
List<ClassDeclaration> coreSubclasses(CompilationUnit unit, String name) => [
  for (final declaration in unit.declarations)
    if (declaration is ClassDeclaration && extendsCore(declaration, name))
      declaration,
];

/// Where the file being analyzed sits in its package.
final class SourceFile {
  /// Reads the location of the defining unit of [context].
  factory SourceFile.of(RuleContext context) =>
      SourceFile.at(context.definingUnit.file, context.package?.root);

  /// The location of [file] in the package whose root is [root], or in the
  /// nearest folder above it with a `pubspec.yaml`.
  factory SourceFile.at(File file, [Folder? root]) {
    if (root == null) {
      for (var folder = file.parent; ; folder = folder.parent) {
        if (folder.getFile('pubspec.yaml').exists) {
          root = folder;
          break;
        }
        if (folder.isRoot) break;
      }
    }
    final separator = file.provider.pathContext.separator;
    String? relative;
    if (root != null && file.path.startsWith('${root.path}$separator')) {
      relative = file.path
          .substring(root.path.length + 1)
          .split(separator)
          .join('/');
    }
    return SourceFile._(file, root, relative);
  }

  SourceFile._(this.file, this.root, this.relative);

  /// The file.
  final File file;

  /// The root folder of the package, or `null` outside a package.
  final Folder? root;

  /// The path from the root of the package, with `/`, such as
  /// `lib/home/home_screen.dart`; `null` outside a package.
  final String? relative;

  /// Whether the file is in `lib/` of its package.
  bool get inLib => relative?.startsWith('lib/') ?? false;

  /// The texts of the `.dart` files of `lib/`, by path, read once per
  /// file object.
  Map<String, String> get _libTexts {
    final lib = root?.getFolder('lib');
    final texts = <String, String>{};
    if (lib == null || !lib.exists) return texts;
    void scan(Folder folder) {
      for (final child in folder.getChildren()) {
        if (child is Folder) {
          scan(child);
        } else if (child is File && child.shortName.endsWith('.dart')) {
          try {
            texts[child.path] = child.readAsStringSync();
          } on FileSystemException {
            continue;
          }
        }
      }
    }

    scan(lib);
    return texts;
  }

  /// The bodies (from `{` to `}`) of the classes of `lib/` that extend
  /// `TramaModule`, as `trama export` finds them: in any folder.
  List<String> get moduleBodies => [
    for (final text in _libTexts.values)
      for (final match in _moduleHeader.allMatches(text))
        _body(text, match.end),
  ];

  /// The namespaces the modules of the package declare with a literal, as
  /// `String get namespace => 'shop'`.
  Set<String> get moduleNamespaces => {
    for (final body in moduleBodies)
      if (_namespace.firstMatch(body) case final match?) match.group(1)!,
  };

  /// Whether a module of the package creates the class [name] (lists it in
  /// its `screens`).
  bool listedByModule(String name) {
    final created = RegExp('(?<![\\w\$.])${RegExp.escape(name)}\\s*\\(');
    return moduleBodies.any(created.hasMatch);
  }

  static final _moduleHeader = RegExp(
    r'\bclass\s+[A-Za-z_$][\w$]*(?:<[^{]*?>)?\s+extends\s+'
    r'(?:[A-Za-z_$][\w$]*\.)?TramaModule\b[^{]*',
  );
  static final _namespace = RegExp(
    r'''\bnamespace\s*(?:=>|=)\s*['"]([a-z][a-z0-9_]*)['"]''',
  );

  static String _body(String text, int from) {
    final open = text.indexOf('{', from);
    if (open < 0) return '';
    var depth = 0;
    for (var i = open; i < text.length; i++) {
      if (text[i] == '{') depth++;
      if (text[i] == '}' && --depth == 0) return text.substring(open, i + 1);
    }
    return text.substring(open);
  }

  /// The `name` of the `pubspec.yaml` of the package, or `null`.
  String? get packageName {
    final pubspec = root?.getFile('pubspec.yaml');
    if (pubspec == null || !pubspec.exists) return null;
    try {
      return _name.firstMatch(pubspec.readAsStringSync())?.group(1);
    } on FileSystemException {
      return null;
    }
  }

  static final _name = RegExp(r'^name:\s*([A-Za-z_][\w]*)', multiLine: true);
}
