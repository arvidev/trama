// The rules of the plugin over the code of this repository, run here and
// not through the analysis server.
//
// `flutter analyze` at the root of the workspace prints what the plugin
// has published when the server answers "analysis complete". The plugin
// resolves every context of the workspace on its own, and in a cold run it
// had published the libraries of a few contexts only (the ones of
// `integration/` it walks first) when the server answered: a finding of
// the plugin in `packages/` showed up on some runs and not on others. This
// test walks every library of every member of the workspace with every
// rule, so a finding fails on every run.

import 'dart:io';

import 'package:analysis_server_plugin/registry.dart';
import 'package:analysis_server_plugin/src/correction/fix_generators.dart'; // ignore: implementation_imports
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/src/analysis_rule/rule_context.dart'; // ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart'; // ignore: implementation_imports
import 'package:analyzer/src/ignore_comments/ignore_info.dart'; // ignore: implementation_imports
import 'package:analyzer/src/lint/linter_visitor.dart'; // ignore: implementation_imports
import 'package:analyzer/src/lint/config.dart'; // ignore: implementation_imports
import 'package:test/test.dart';
import 'package:trama_lint/main.dart';

/// The rules the plugin registers, collected without the analysis server.
final class _Rules extends PluginRegistry {
  final rules = <AbstractAnalysisRule>[];

  @override
  void registerWarningRule(AbstractAnalysisRule rule) => rules.add(rule);

  @override
  void registerLintRule(AbstractAnalysisRule rule) => rules.add(rule);

  @override
  void registerFixForRule(DiagnosticCode code, ProducerGenerator generator) {}

  @override
  void registerAssist(ProducerGenerator generator) {}

  @override
  Iterable<AbstractAnalysisRule> enabled(Map<String, RuleConfig> configs) =>
      rules;
}

/// The members of the workspace, from the `workspace:` of its pubspec.
List<String> _members(Directory root) {
  final pubspec = File('${root.path}/pubspec.yaml').readAsLinesSync();
  final start = pubspec.indexOf('workspace:');
  return [
    for (final line in pubspec.skip(start + 1))
      if (line.startsWith('  - '))
        Directory('${root.path}/${line.substring(4).trim()}').absolute.path
      else if (line.trim().isNotEmpty)
        '',
  ].takeWhile((member) => member.isNotEmpty).toList();
}

void main() {
  test('no rule of the plugin finds anything in the workspace', () async {
    final root = Directory.current.parent.parent.absolute;
    final members = [
      for (final member in _members(root))
        Directory(member).uri.normalizePath().toFilePath(),
    ];
    expect(members, contains(endsWith('packages/trama_core/')));
    final registry = _Rules();
    TramaLintPlugin().register(registry);
    final rules = registry.rules.whereType<AnalysisRule>().toList();
    expect(rules, isNotEmpty);

    final collection = AnalysisContextCollection(
      includedPaths: [
        for (final member in members)
          member.endsWith('/')
              ? member.substring(0, member.length - 1)
              : member,
      ],
    );
    final findings = <String>[];
    var libraries = 0;
    for (final context in collection.contexts) {
      if (context is! DriverBasedAnalysisContext) continue;
      for (final path in context.contextRoot.analyzedFiles()) {
        if (!path.endsWith('.dart')) continue;
        final result = await context.currentSession.getResolvedLibrary(path);
        if (result is! ResolvedLibraryResult) continue;
        libraries++;
        final recorded = <RuleContextUnit, RecordingDiagnosticListener>{};
        final reporters = <RuleContextUnit>[];
        for (final unit in result.units) {
          final listener = RecordingDiagnosticListener();
          final contextUnit = RuleContextUnit(
            file: unit.file,
            content: unit.content,
            diagnosticReporter: DiagnosticReporter(
              listener,
              unit.libraryElement.firstFragment.source,
            ),
            unit: unit.unit,
          );
          recorded[contextUnit] = listener;
          reporters.add(contextUnit);
        }
        final ruleContext = RuleContextWithResolvedResults(
          reporters,
          reporters.first,
          result.element.typeProvider,
          result.element.typeSystem,
          context.contextRoot.workspace.findPackageFor(path),
        );
        final visitors = RuleVisitorRegistryImpl(enableTiming: false);
        for (final rule in rules) {
          rule.registerNodeProcessors(visitors, ruleContext);
        }
        for (final unit in reporters) {
          if (!context.contextRoot.isAnalyzed(unit.file.path)) continue;
          for (final rule in rules) {
            rule.reporter = unit.diagnosticReporter;
          }
          ruleContext.currentUnit = unit;
          unit.unit.accept(
            AnalysisRuleVisitor(visitors, shouldPropagateExceptions: true),
          );
        }
        ruleContext.currentUnit = ruleContext.definingUnit;
        AnalysisRuleVisitor(visitors).afterLibrary();
        recorded.forEach((unit, listener) {
          final ignores = IgnoreInfo.forDart(unit.unit, unit.content);
          for (final diagnostic in listener.diagnostics) {
            if (ignores.ignored(diagnostic, pluginName: 'trama_lint')) continue;
            final line = unit.unit.lineInfo
                .getLocation(diagnostic.offset)
                .lineNumber;
            findings.add(
              '${unit.file.path.substring(root.path.length)}:$line '
              '${diagnostic.diagnosticCode.lowerCaseName}: '
              '${diagnostic.message}',
            );
          }
        });
      }
    }
    expect(libraries, greaterThan(300));
    expect(findings, isEmpty, reason: findings.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
