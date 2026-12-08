import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:trama_core/export.dart'
    show ExportOptions, ExportUsageException, parseExportOptions;

import '../context.dart';
import 'command.dart';
import 'export.dart';

const _usage = '''
usage: trama check [--format text|json] [export options]

Checks that the exported screens in --out (default: build/trama) match
the modules of lib/, as trama export --check, and writes nothing. Takes
the options of trama export (see trama export --help) except --watch.

Besides the files, it reports what the export finds in the screens: the
contracts of the catalog, ids the runtime repeats, navigation to a screen
of the namespace that is not exported, requires that grew since the
published manifest and classes that extend Screen but that no module
lists. Errors fail; warnings are only reported.

  --format text|json    text (default) prints what trama export --check
                        prints; json prints one object on stdout:
                        {"version": 1, "exitCode": <code>, "problems":
                        [{"severity", "code", "message", "source",
                        "screen", "path"}]}, the last three only when known
  --help                shows this help

Exit codes: those of trama export: 0 up to date, 1 out of date, 2 invalid
screen, 3 an app version lost a screen (--require-compatible), 64 usage
error, 70 the generated script did not compile.''';

/// `trama check`: `trama export --check`, in text or as JSON.
final class CheckCommand extends TramaCommand {
  /// The command over [context].
  CheckCommand(super.context);

  @override
  String get name => 'check';

  @override
  String get description =>
      'Checks that the exported screens are up to date, as text or JSON.';

  @override
  final ArgParser argParser = ArgParser.allowAnything();

  @override
  String get usage => _usage;

  @override
  Future<int> run() => runCheckCommand(context, argResults!.rest);
}

/// Runs `trama check` with [args]; see [CheckReport] for `--format json`.
Future<int> runCheckCommand(CliContext context, List<String> args) async {
  var json = false;
  final exportArgs = ['--check'];
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--help' || arg == '-h') {
      context.out.writeln(_usage);
      return 0;
    }
    final String format;
    if (arg.startsWith('--format=')) {
      format = arg.substring('--format='.length);
    } else if (arg == '--format') {
      if (i + 1 >= args.length) return _usageError(context, json, arg);
      format = args[++i];
    } else {
      exportArgs.add(arg);
      continue;
    }
    switch (format) {
      case 'text':
        json = false;
      case 'json':
        json = true;
      default:
        return _usageError(context, json, arg, format);
    }
  }
  final ExportOptions options;
  try {
    options = parseExportOptions(exportArgs);
  } on ExportUsageException catch (error) {
    return _finish(context, json, 64, 'trama: ${error.message}');
  }
  if (options.watch) {
    return _finish(
      context,
      json,
      64,
      'trama: --watch cannot be combined with check',
    );
  }
  if (!json) return (await exportOnce(context, exportArgs)).exitCode;

  final reportFile = File(
    context.resolve(
      options.report ?? p.join('.dart_tool', 'trama', 'check.json'),
    ),
  );
  if (reportFile.existsSync()) reportFile.deleteSync();
  final run = await exportOnce(context, [
    ...exportArgs,
    if (options.report == null) ...['--report', reportFile.path],
  ], capture: true);
  final report = reportFile.existsSync()
      ? CheckReport.read(
          run.exitCode,
          reportFile.readAsStringSync(),
          run.stderr,
        )
      : CheckReport.parse(run.exitCode, run.stderr);
  context.out.writeln(
    const JsonEncoder.withIndent('  ').convert(report.toJson()),
  );
  return report.exitCode;
}

int _usageError(
  CliContext context,
  bool json,
  String arg, [
  String? format,
]) => _finish(
  context,
  json,
  64,
  format == null
      ? 'trama: $arg needs a value: text or json'
      : 'trama: --format expects text or json and got "$format"',
);

int _finish(CliContext context, bool json, int code, String message) {
  if (json) {
    final report = CheckReport.parse(code, message);
    context.out.writeln(
      const JsonEncoder.withIndent('  ').convert(report.toJson()),
    );
  } else {
    context.err.writeln(message);
  }
  return code;
}

/// What `trama check` found: the exit code and the problems behind it.
/// `--format json` prints [toJson]; new kinds of problems are new
/// [CheckProblem.code]s, not new fields.
///
/// The problems come from the file the export writes with `--report`
/// ([CheckReport.read]); when the export did not write it (the generated
/// script did not compile, or the command stopped before running it),
/// from what it printed ([CheckReport.parse]).
final class CheckReport {
  /// A report of [exitCode] with [problems].
  const CheckReport(this.exitCode, this.problems);

  /// The report of an export that exited with [exitCode] and wrote [json]
  /// with `--report`: the problems as the export listed them. Falls back
  /// to [CheckReport.parse] of [stderr] when [json] is not a report.
  factory CheckReport.read(int exitCode, String json, String stderr) {
    final List<CheckProblem> problems;
    try {
      final decoded = jsonDecode(json);
      if (decoded is! Map || decoded['problems'] is! List) {
        throw const FormatException('not a report');
      }
      problems = [
        for (final item in decoded['problems'] as List)
          CheckProblem.fromJson(item),
      ];
    } on FormatException {
      return CheckReport.parse(exitCode, stderr);
    }
    return CheckReport(
      exitCode,
      List.unmodifiable(_explained(exitCode, problems, const [])),
    );
  }

  /// The report of an export that exited with [exitCode] and wrote
  /// [stderr]: one [CheckProblem] per diagnostic, file out of date and
  /// screen lost by an app version. When the export failed and none of
  /// those explains why, one problem with the message it printed.
  factory CheckReport.parse(int exitCode, String stderr) {
    final problems = <CheckProblem>[];
    String? outOfDate;
    var lost = false;
    final unexplained = <String>[];
    for (final line in const LineSplitter().convert(stderr)) {
      if (line.startsWith('  ') && (outOfDate != null || lost)) {
        final item = line.trim();
        if (outOfDate != null) {
          final match = _difference.firstMatch(item);
          problems.add(
            CheckProblem(
              code: 'out-of-date',
              source: '$outOfDate/${match?.group(1) ?? item}',
              message: match == null
                  ? item
                  : '${match.group(1)} is ${match.group(2)}',
            ),
          );
        } else {
          problems.add(
            CheckProblem(
              code: 'lost-screen',
              screen: _loss.firstMatch(item)?.group(1),
              message: item,
            ),
          );
        }
        continue;
      }
      outOfDate = null;
      lost = false;
      if (_diagnostic.firstMatch(line) case final match?) {
        problems.add(
          CheckProblem(
            severity: match.group(3)!,
            code: match.group(4)!,
            source: match.group(1),
            screen: match.group(2),
            path: match.group(5),
            message: match.group(6)!,
          ),
        );
      } else if (_outOfDate.firstMatch(line) case final match?) {
        outOfDate = match.group(1);
      } else if (_lost.hasMatch(line)) {
        lost = true;
      } else if (line.trim().isNotEmpty) {
        unexplained.add(line.replaceFirst(RegExp('^trama: '), ''));
      }
    }
    return CheckReport(
      exitCode,
      List.unmodifiable(_explained(exitCode, problems, unexplained)),
    );
  }

  /// [problems] plus, when the export failed and no error explains it, one
  /// problem of its exit code with the [unexplained] lines.
  static List<CheckProblem> _explained(
    int exitCode,
    List<CheckProblem> problems,
    List<String> unexplained,
  ) => [
    ...problems,
    if (exitCode != 0 && !problems.any((problem) => problem.isError))
      CheckProblem(
        code: switch (exitCode) {
          64 => 'usage',
          70 => 'compile-error',
          _ => 'export-failed',
        },
        message: unexplained.isEmpty
            ? 'the export exited with code $exitCode'
            : unexplained.join('\n'),
      ),
  ];

  /// The exit code of the check.
  final int exitCode;

  /// What is wrong, errors and warnings.
  final List<CheckProblem> problems;

  /// `{"version": 1, "exitCode": ..., "problems": [...]}`.
  Map<String, Object?> toJson() => {
    'version': 1,
    'exitCode': exitCode,
    'problems': [for (final problem in problems) problem.toJson()],
  };
}

/// One problem of a [CheckReport].
final class CheckProblem {
  /// A problem of [code]; an error unless [severity] says `warning`.
  const CheckProblem({
    required this.code,
    required this.message,
    this.severity = 'error',
    this.source,
    this.screen,
    this.path,
  });

  /// Reads the form of [toJson]; throws [FormatException] when [json] is
  /// not one.
  factory CheckProblem.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('a problem is an object');
    String? text(String key, {bool required = false}) {
      final value = json[key];
      if (value is String) return value;
      if (value == null && !required) return null;
      throw FormatException('"$key" of a problem must be a text');
    }

    return CheckProblem(
      severity: text('severity', required: true)!,
      code: text('code', required: true)!,
      message: text('message', required: true)!,
      source: text('source'),
      screen: text('screen'),
      path: text('path'),
    );
  }

  /// `error` (the check fails) or `warning`.
  final String severity;

  /// Stable code: a diagnostic of the export (`unknown-component`,
  /// `duplicate-node-id`, `unknown-screen`, `requires-grew`,
  /// `repeated-subtree`...), `out-of-date`, `lost-screen`, `usage`,
  /// `compile-error` or `export-failed`.
  final String code;

  /// What is wrong.
  final String message;

  /// The file: the screen (`lib/home/home_screen.dart`) or the exported file
  /// that is out of date.
  final String? source;

  /// The screen id, as `shop/home`.
  final String? screen;

  /// The JSON path inside the screen document.
  final String? path;

  /// Whether [severity] is `error`.
  bool get isError => severity == 'error';

  /// The fields that are known, as one JSON object.
  Map<String, Object?> toJson() => {
    'severity': severity,
    'code': code,
    'message': message,
    'source': ?source,
    'screen': ?screen,
    'path': ?path,
  };
}

final _diagnostic = RegExp(
  r'^trama: (.+?)(?: \(([^()]+)\))?: (error|warning) ([\w.-]+)'
  r'(?: at (\S+))?: (.*)$',
);
final _outOfDate = RegExp(r'^trama: output out of date in (.+):$');
final _difference = RegExp(r'^(\S+) \((missing|different|left over)\)$');
final _lost = RegExp(r'^trama: \d+ screens? (?:was|were) lost\b');
final _loss = RegExp(r'^[^:]+: (\S+) ');
