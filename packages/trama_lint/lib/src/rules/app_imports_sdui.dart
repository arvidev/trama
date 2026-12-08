import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../dsl.dart';

/// The classes whose subclasses make a package a base_sdui or a micro_sdui.
const _sduiClasses = ['TramaScreens', 'TramaModule', 'Screen'];

/// A Flutter package (a base_app, a micro_app, a micro_module) importing a
/// library of another package that exports screens, modules or a
/// `TramaScreens`: a base_sdui or a micro_sdui. The app never ships the
/// screens; it reads them as files. Only `lib/main_dev.dart`, which
/// `trama link` writes out of git for debug, may import a base_sdui, and
/// it ignores this rule.
final class AppImportsSdui extends AnalysisRule {
  /// Creates the rule.
  AppImportsSdui()
    : super(
        name: 'app_imports_sdui',
        description:
            'An app never imports a base_sdui or a micro_sdui: it reads the '
            'exported screens as files. Link one in debug with trama link.',
      );

  /// The diagnostic of the rule.
  static const code = LintCode(
    'app_imports_sdui',
    "The app cannot import '{0}': it declares {1}, and the screens reach "
        'the app as exported files.',
    correctionMessage:
        'Try removing the import; to see the screens while you edit them, '
        'run trama link (lib/main_dev.dart, out of git).',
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
    if (!source.inLib || !_isFlutterPackage(source)) return;
    registry.addCompilationUnit(this, _Visitor(this));
  }

  static bool _isFlutterPackage(SourceFile source) {
    final pubspec = source.root?.getFile('pubspec.yaml');
    if (pubspec == null || !pubspec.exists) return false;
    try {
      return _flutterSdk.hasMatch(pubspec.readAsStringSync());
    } on Exception {
      return false;
    }
  }

  static final _flutterSdk = RegExp(r'^\s+sdk:\s*flutter\s*$', multiLine: true);
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final own = node.declaredFragment?.element.uri;
    final ownPackage = own != null && own.scheme == 'package'
        ? own.pathSegments.first
        : null;
    for (final directive in node.directives) {
      if (directive is! ImportDirective) continue;
      final library = directive.libraryImport?.importedLibrary;
      final uri = library?.uri;
      if (library == null || uri == null || uri.scheme != 'package') continue;
      final package = uri.pathSegments.first;
      if (package == ownPackage || package == corePackage) continue;
      if (package == 'trama' || package.startsWith('trama_')) continue;
      final declared = _declared(library);
      if (declared == null) continue;
      rule.reportAtNode(
        directive.uri,
        arguments: [directive.uri.stringValue ?? '$uri', declared],
      );
    }
  }

  /// What [library] exports that belongs to a base_sdui or a micro_sdui, as
  /// `the TramaScreens AcmeScreens`, or `null`.
  static String? _declared(LibraryElement library) {
    final classes = library.exportNamespace.definedNames2.values
        .whereType<ClassElement>()
        .toList();
    for (final kind in _sduiClasses) {
      for (final element in classes) {
        if (isCore(element, kind)) continue;
        if (isCoreType(element.thisType, kind)) {
          final what = kind == 'Screen' ? 'the screen' : 'the $kind';
          return '$what ${element.name}';
        }
      }
    }
    return null;
  }
}
