import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analysis_server_plugin/edit/range_factory.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../dsl.dart';

/// A screen of `lib/screens/` (or `lib/trama/screens/`) whose id does
/// not match the package or the file: another namespace than the other
/// screens of the package (the export takes a single namespace per
/// package), or a name other than the path of the file.
final class ScreenIdMismatch extends AnalysisRule {
  /// Creates the rule.
  ScreenIdMismatch()
    : super(
        name: 'screen_id_mismatch',
        description:
            'The id of a screen is `<namespace>/<file path>`, with the '
            'namespace of the other screens of the package.',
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
    final path = source.screenPath;
    if (path == null || source.isHelper) return;
    registry.addInstanceCreationExpression(this, _Visitor(this, source, path));
  }
}

/// The id a screen of [source], at [path] inside `lib/screens/`, should
/// have, and why; `null` when [id] is right.
({String expected, String reason})? expectedScreenId(
  String id,
  SourceFile source,
  String path,
) {
  final slash = id.indexOf('/');
  if (slash <= 0) return null;
  final namespace = id.substring(0, slash);
  final name = id.substring(slash + 1);
  final main = _mainNamespace(source.root, source.screensFolder) ?? namespace;
  final reasons = [
    if (main != namespace)
      'the other screens of the package use the namespace "$main"',
    if (name != path) 'the file is ${source.screensFolder}/$path.dart',
  ];
  if (reasons.isEmpty) return null;
  return (expected: '$main/$path', reason: reasons.join(' and '));
}

final _id = RegExp(
  r'''\bScreen\s*\(\s*(?:[^()]*?,\s*)?id\s*:\s*['"]([a-z0-9_-]+)/''',
);

/// The namespace most screens of [screens] (`lib/screens`, relative to
/// [root]) use, as the export picks it: the most frequent, then the first
/// in alphabetical order.
String? _mainNamespace(Folder? root, String screens) {
  if (root == null) return null;
  var folder = root;
  for (final name in screens.split('/')) {
    folder = folder.getFolder(name);
  }
  if (!folder.exists) return null;
  final counts = <String, int>{};
  void scan(Folder folder) {
    for (final child in folder.getChildren()) {
      if (child is Folder) {
        scan(child);
      } else if (child is File &&
          child.shortName.endsWith('.dart') &&
          !child.shortName.startsWith('_')) {
        try {
          final match = _id.firstMatch(child.readAsStringSync());
          if (match != null) {
            final namespace = match.group(1)!;
            counts[namespace] = (counts[namespace] ?? 0) + 1;
          }
        } on FileSystemException {
          continue;
        }
      }
    }
  }

  scan(folder);
  if (counts.isEmpty) return null;
  final ordered = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return ordered.first;
}

final class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.source, this.path);

  final AnalysisRule rule;
  final SourceFile source;
  final String path;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdCoreClass(node, {'Screen'}) == null) return;
    final id = namedArgument(node.argumentList, 'id')?.argumentExpression;
    final value = stringValue(id);
    if (value == null) return;
    final expected = expectedScreenId(value, source, path);
    if (expected == null) return;
    rule.reportAtNode(
      id,
      arguments: [value, expected.expected, expected.reason],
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
    final path = source.screenPath;
    if (path == null) return;
    final expected = expectedScreenId(literal.value, source, path);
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
