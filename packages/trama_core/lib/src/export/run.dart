import 'dart:convert';
import 'dart:io';

import '../application/ports/validator.dart';
import '../application/validation/validate.dart';
import '../domain/contract/catalog.dart';
import '../domain/contract/issue.dart';
import '../domain/errors.dart';
import '../domain/manifest/capabilities.dart';
import '../domain/manifest/manifest.dart';
import '../domain/protocol/document.dart';
import 'compat_schema.dart';
import 'describe.dart';
import 'file_system_output.dart';
import 'form_schema.dart';
import 'options.dart';
import 'output.dart';
import 'planner.dart';
import 'report.dart';
import 'schema.dart';
import 'semantic.dart';

/// Exports [entries] as [args] say (see `exportUsage`) and returns the exit
/// code: 0 success, 1 output out of date with `--check`, 2 invalid screen, 3
/// an app version lost a screen with `--require-compatible`, 64 usage
/// error. Errors fail and warnings are only printed, in `--check` and
/// when writing alike; `--report <file>` also writes them as JSON. [package] goes into the manifest; without it, the namespace is
/// used. [validators] add rules to the protocol ones. [catalog] is merged
/// with [base], by default the `coreCatalog`; the `runExport` of
/// `package:trama/export.dart` passes the `basicCatalog`.
///
/// It only wires the pieces: the options, the files it reads, the
/// [ExportPlanner], [checkExport] or [writeExport] over a
/// [FileSystemOutput] and the reports.
///
/// `trama export` generates `.dart_tool/trama/export.dart`, which
/// imports every `lib/screens/**.dart` (except files starting with `_` and
/// `part of` files) and calls this function. Call it yourself only for a
/// custom layout:
///
/// ```dart
/// import 'dart:io';
///
/// import 'package:shop_screens/catalog.dart' as catalog;
/// import 'package:shop_screens/screens/home.dart' as home;
/// import 'package:trama_core/export.dart';
///
/// Future<void> main(List<String> args) async {
///   exitCode = await runExport(args, [
///     ScreenEntry('lib/screens/home.dart', () => home.screen),
///   ], package: 'shop_screens', catalog: catalog.catalog);
/// }
/// ```
Future<int> runExport(
  List<String> args,
  List<ScreenEntry> entries, {
  TramaCatalog? catalog,
  TramaCatalog? base,
  List<TramaValidator> validators = const [],
  String? package,
  StringSink? output,
  StringSink? diagnostics,
}) async {
  final out = output ?? stdout;
  final err = diagnostics ?? stderr;
  final ExportOptions options;
  try {
    options = parseExportOptions(args);
  } on ExportUsageException catch (error) {
    err.writeln('trama: ${error.message}');
    return 64;
  }
  if (options.help) {
    out.writeln(exportUsage);
    return 0;
  }
  final report = _Report(err);
  final code = options.inspects
      ? _inspect(
          options,
          report,
          out,
          ExportPlanner(
            catalog: catalog,
            base: base,
            validators: validators,
            package: package,
          ),
        )
      : await _export(
          options,
          entries,
          report,
          out,
          catalog: catalog,
          base: base,
          validators: validators,
          package: package,
        );
  final reportPath = options.report;
  if (reportPath != null) {
    final file = File(reportPath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode(report.toJson(code)));
  }
  return code;
}

Future<int> _export(
  ExportOptions options,
  List<ScreenEntry> entries,
  _Report report,
  StringSink out, {
  required TramaCatalog? catalog,
  required TramaCatalog? base,
  required List<TramaValidator> validators,
  required String? package,
}) async {
  if (entries.isEmpty) {
    return report.usage(
      'no screen found; create lib/screens/<name>.dart with '
      '`final screen = Screen(...)`',
    );
  }

  Manifest? previous;
  final previousPath = options.previous;
  if (previousPath != null) {
    final file = File(previousPath);
    if (!file.existsSync()) {
      return report.usage(
        '--previous $previousPath does not exist; on the first '
        'publication run without --previous',
      );
    }
    try {
      previous = Manifest.parse(file.readAsStringSync());
    } on TramaFormatException catch (error) {
      return report.usage(
        '--previous $previousPath is not a trama manifest: '
        '${error.message}${error.path.isEmpty ? '' : ' (at ${error.path})'}',
      );
    }
  }

  final read = <(String, AppVersion)>[];
  for (final path in options.capabilities) {
    final app = _readCapabilities(path, '--capabilities', report);
    if (app == null) return 64;
    read.add((path, app));
  }
  final keepFor = <Capabilities>[];
  for (final path in options.keepFor) {
    final app = _readCapabilities(path, '--keep-for', report);
    if (app == null) return 64;
    keepFor.add(app.capabilities);
    if (!options.capabilities.contains(path)) read.add((path, app));
  }
  final apps = _distinctNames(read);

  final planner = ExportPlanner(
    catalog: catalog,
    base: base,
    validators: validators,
    package: package,
  );
  final ExportPlan plan;
  try {
    plan = planner.plan(
      entries,
      previous: previous,
      keep: options.keep,
      keepFor: keepFor,
      sourceMaps: options.sourceMaps,
      root: Directory.current.path,
      readSource: _readSource,
    );
  } on ArgumentError catch (error) {
    return report.usage(
      '--previous $previousPath is of another namespace '
      '(${error.invalidValue}); download the manifest of the namespace of the '
      'screens',
    );
  }

  final err = report.err;
  plan.warnings.forEach(report.diagnostic);
  final errors = plan.errors;
  if (errors.isNotEmpty) {
    errors.forEach(report.diagnostic);
    err.writeln(
      'trama: ${errors.length} '
      '${errors.length == 1 ? 'problem' : 'problems'}; nothing was written',
    );
    return 2;
  }

  final manifest = plan.manifest!;
  final namespace = plan.namespace!;
  final target = FileSystemOutput(Directory(_join(options.out, namespace)));
  final shown = '${options.out}/$namespace';
  final published = previous ?? existingManifest(target);
  final summary = summarize(manifest, published);

  // With app versions at hand (--capabilities, --keep-for), what each one
  // loses is known; without them, requires-grew guesses with an app that
  // has exactly what the published candidate asked for.
  final known = published != null && apps.isNotEmpty
      ? compatibilityLosses(published, manifest, apps)
      : const <CompatibilityLoss>[];
  final losses = options.requireCompatible
      ? known
      : const <CompatibilityLoss>[];
  if (published != null && !options.requireCompatible && apps.isNotEmpty) {
    for (final loss in known) {
      report.diagnostic(
        ExportDiagnostic(
          source: published.entry(loss.screen)!.source,
          screen: loss.screen,
          severity: Severity.warning,
          code: 'requires-grew',
          message: loss.removed
              ? 'app ${loss.app} opened the screen and it left the manifest'
              : 'app ${loss.app} opened the screen and opens no candidate of '
                    'it once this is published: the newest needs '
                    '${loss.missing.join(', ')}. Keep the older candidate '
                    'with --previous and --keep-for, or stop serving that '
                    'version',
        ),
      );
    }
  } else if (published != null && apps.isEmpty) {
    for (final (screen, before, missing) in requirementGrowth(
      published,
      manifest,
    )) {
      report.diagnostic(
        ExportDiagnostic(
          source: screen.source,
          screen: screen.id,
          severity: Severity.warning,
          code: 'requires-grew',
          message:
              'the newest candidate needs ${missing.join(', ')}, which the '
              'published one (${before.hash.substring(0, 12)}) did not, and '
              'no candidate kept covers it: app versions that opened the '
              'screen will not open it once this is published. Keep the '
              'older candidate with --previous (and --keep-for), or release '
              'an app version that has it first; --capabilities with the '
              'files of the released versions reports only real losses',
        ),
      );
    }
  }
  if (losses.isNotEmpty) {
    err.writeln(
      'trama: ${losses.length} '
      '${losses.length == 1 ? 'screen was' : 'screens were'} lost by app '
      'versions that opened them; nothing was written:',
    );
    for (final loss in losses) {
      err.writeln('  $loss');
      report.add('lost-screen', '$loss', screen: loss.screen);
    }
    err.writeln(
      'keep the older candidates with --previous and --keep-for, keep the '
      'screen in the package, or stop serving that version (remove its '
      'capabilities file)',
    );
    return 3;
  }

  final int code;
  if (options.check) {
    final check = checkExport(plan, target);
    if (check.upToDate) {
      out.writeln(
        'trama: output up to date in $shown (${manifest.screens.length} '
        '${manifest.screens.length == 1 ? 'screen' : 'screens'})',
      );
      code = 0;
    } else {
      err.writeln('trama: output out of date in $shown:');
      for (final line in check.differences) {
        err.writeln('  $line');
        final match = _difference.firstMatch(line);
        report.add(
          'out-of-date',
          match == null ? line : '${match.group(1)} is ${match.group(2)}',
          source: '$shown/${match?.group(1) ?? line}',
        );
      }
      for (final line in summary.lines()) {
        err.writeln(line);
      }
      err.writeln('run: trama export --out ${options.out}');
      code = 1;
    }
  } else if (options.dryRun) {
    final dry = _DryRunOutput(target);
    final result = writeExport(plan, dry, shown);
    final refused = result.refused;
    if (refused != null) {
      return report.usage(refused.replaceFirst(RegExp('^trama: '), ''));
    }
    out.writeln(
      'trama: dry run, nothing written; the export to $shown would write '
      '${result.written} ${result.written == 1 ? 'file' : 'files'} and '
      'remove ${result.removed.length}${dry.changes.isEmpty ? '' : ':'}',
    );
    for (final line in dry.changes) {
      out.writeln('  $line');
    }
    for (final line in summary.lines()) {
      out.writeln(line);
    }
    code = 0;
  } else {
    final result = writeExport(plan, target, shown);
    final refused = result.refused;
    if (refused != null) {
      return report.usage(refused.replaceFirst(RegExp('^trama: '), ''));
    }
    final count = manifest.screens.length;
    final removed = result.removed.length;
    out.writeln(
      'trama: $count ${count == 1 ? 'screen' : 'screens'} exported '
      'to $shown (${result.written} '
      '${result.written == 1 ? 'file' : 'files'} written, '
      '$removed removed)',
    );
    for (final line in summary.lines()) {
      out.writeln(line);
    }
    code = 0;
  }

  final summaryPath = options.summary;
  if (summaryPath != null) {
    final file = File(summaryPath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(summary.markdown());
  }
  final schemaPath = options.schema;
  if (schemaPath != null) {
    final file = File(schemaPath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      formatCatalogSchema(
        planner.catalog,
        title: '${package ?? namespace} SDUI document',
      ),
    );
    out.writeln('trama: wrote JSON Schema to $schemaPath');
  }
  final formsPath = options.formSchemas;
  if (formsPath != null) {
    var count = 0;
    for (final screen in plan.screens) {
      for (final form in formSchemas(screen.document, planner.catalog)) {
        final name = form.form.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
        File(_join(_join(formsPath, screen.id), '$name.schema.json'))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(form.format());
        count++;
      }
    }
    out.writeln(
      'trama: wrote $count form ${count == 1 ? 'schema' : 'schemas'} to '
      '$formsPath',
    );
  }
  for (final (path, schema) in [
    (options.manifestSchema, manifestJsonSchema),
    (options.capabilitiesSchema, capabilitiesJsonSchema),
  ]) {
    if (path == null) continue;
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(formatJsonSchema(schema()));
    out.writeln('trama: wrote JSON Schema to $path');
  }
  if (apps.isNotEmpty) {
    for (final line in compatibilityLines(
      compatibility(manifest, apps),
      apps,
    )) {
      out.writeln(line);
    }
  }
  return code;
}

/// `--describe` and `--validate`: the catalog of [planner], without
/// exporting.
int _inspect(
  ExportOptions options,
  _Report report,
  StringSink out,
  ExportPlanner planner,
) {
  final describe = options.describe;
  if (describe != null) {
    File(describe)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(formatCatalogDescription(planner.catalog));
    out.writeln('trama: wrote the contracts of the catalog to $describe');
  }
  final path = options.validate;
  if (path == null) return 0;
  final file = File(path);
  if (!file.existsSync()) {
    return report.usage('--validate $path does not exist');
  }
  final TramaDocument document;
  try {
    document = TramaDocument.parse(file.readAsStringSync());
  } on TramaFormatException catch (error) {
    report.diagnostic(
      ExportDiagnostic(
        source: path,
        code: 'format',
        path: error.path,
        message: error.message,
      ),
    );
    report.err.writeln('trama: $path is not a trama document');
    return 2;
  }
  final issues = [
    ...tramaValidate(
      document,
      planner.catalog,
      validators: planner.validators,
    ),
    ...semanticIssues(document, planner.catalog),
  ];
  var errors = 0;
  for (final issue in issues) {
    if (issue.severity == Severity.error) errors++;
    report.diagnostic(
      ExportDiagnostic(
        source: path,
        screen: document.id,
        severity: issue.severity,
        code: issue.code,
        path: issue.path,
        message: issue.message,
      ),
    );
  }
  if (errors > 0) {
    report.err.writeln(
      'trama: $errors ${errors == 1 ? 'problem' : 'problems'} in $path',
    );
    return 2;
  }
  final warnings = issues.length;
  out.writeln(
    'trama: $path is valid'
    '${warnings == 0 ? '' : ' ($warnings ${warnings == 1 ? 'warning' : 'warnings'})'}',
  );
  return 0;
}

/// An [ExportOutput] that reads [target] and keeps writes and deletes as
/// lines of [changes] instead of doing them.
final class _DryRunOutput implements ExportOutput {
  _DryRunOutput(this.target);

  final ExportOutput target;
  final List<String> changes = [];

  @override
  Set<String> list() => target.list();

  @override
  List<int>? read(String path) => target.read(path);

  @override
  void write(String path, List<int> bytes) => changes.add(
    '$path (${target.read(path) == null ? 'new' : 'changed'})',
  );

  @override
  void delete(String path) => changes.add('$path (removed)');
}

List<AppVersion> _distinctNames(List<(String, AppVersion)> read) {
  final counts = <String, int>{};
  for (final (_, app) in read) {
    counts[app.name] = (counts[app.name] ?? 0) + 1;
  }
  final used = <String>{};
  return [
    for (final (path, app) in read)
      AppVersion(
        _unique(
          counts[app.name]! > 1
              ? path.replaceFirst(RegExp(r'\.json$'), '')
              : app.name,
          used,
        ),
        app.capabilities,
      ),
  ];
}

String _unique(String name, Set<String> used) {
  var candidate = name;
  for (var i = 2; !used.add(candidate); i++) {
    candidate = '$name ($i)';
  }
  return candidate;
}

AppVersion? _readCapabilities(String path, String option, _Report report) {
  final file = File(path);
  if (!file.existsSync()) {
    report.usage('$option $path does not exist');
    return null;
  }
  try {
    final json = jsonDecode(file.readAsStringSync());
    if (json is! Map) throw const FormatException('expected an object');
    final name = file.uri.pathSegments.last.replaceFirst(
      RegExp(r'\.json$'),
      '',
    );
    return AppVersion(
      name,
      Capabilities.fromJson({
        for (final MapEntry(:key, :value) in json.entries) '$key': value,
      }),
    );
  } on FormatException catch (error) {
    report.usage(
      '$option $path is not a capabilities JSON: '
      '${error.message}',
    );
  } on TramaFormatException catch (error) {
    report.usage(
      '$option $path is not a capabilities JSON: '
      '${error.message}${error.path.isEmpty ? '' : ' (at ${error.path})'}',
    );
  }
  return null;
}

final _difference = RegExp(r'^(\S+) \((missing|different|left over)\)$');

/// What `--report` writes: the problems behind the exit code, as the
/// stderr lines say them.
final class _Report {
  _Report(this.err);

  final StringSink err;
  final List<Map<String, Object?>> _problems = [];

  /// Prints [diagnostic] and keeps it.
  void diagnostic(ExportDiagnostic diagnostic) {
    err.writeln(diagnostic.format());
    _problems.add({
      'severity': diagnostic.isError ? 'error' : 'warning',
      'code': diagnostic.code,
      'message': diagnostic.message.replaceAll(RegExp(r'\s*\n\s*'), ' '),
      'source': diagnostic.source,
      'screen': ?diagnostic.screen,
      if (diagnostic.path.isNotEmpty) 'path': diagnostic.path,
    });
  }

  /// Keeps an error of [code] that was already printed.
  void add(String code, String message, {String? source, String? screen}) =>
      _problems.add({
        'severity': 'error',
        'code': code,
        'message': message,
        'source': ?source,
        'screen': ?screen,
      });

  /// Prints and keeps a usage error; returns its exit code, 64.
  int usage(String message) {
    err.writeln('trama: $message');
    add('usage', message);
    return 64;
  }

  Map<String, Object?> toJson(int exitCode) => {
    'version': 1,
    'exitCode': exitCode,
    'problems': _problems,
  };
}

String _join(String parent, String child) =>
    parent.endsWith('/') || parent.endsWith(Platform.pathSeparator)
    ? '$parent$child'
    : '$parent${Platform.pathSeparator}$child';

/// The bytes of [file], relative to the screens package (the working
/// folder of the export), for the `sourceHash` of the source maps.
List<int>? _readSource(String file) {
  final source = File(file);
  return source.existsSync() ? source.readAsBytesSync() : null;
}
