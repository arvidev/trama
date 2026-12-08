import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:trama_core/export.dart'
    show
        ExportOptions,
        ExportUsageException,
        ExportWatcher,
        exportUsage,
        parseExportOptions;

import '../context.dart';
import '../dependencies.dart';
import '../pubspec.dart';
import '../scan.dart';
import 'command.dart';

/// `trama export`: the options of [exportUsage], parsed by
/// `parseExportOptions` of `package:trama_core/export.dart`.
final class ExportCommand extends TramaCommand {
  /// The command over [context].
  ExportCommand(super.context);

  @override
  String get name => 'export';

  @override
  String get description =>
      'Converts the screens of the modules of the package (the modules of '
      'its TramaScreens, or else the classes of lib/ that extend '
      'TramaModule) to JSON files and a manifest.';

  @override
  final ArgParser argParser = ArgParser.allowAnything();

  @override
  String get usage => exportUsage;

  @override
  Future<int> run() => runExportCommand(context, argResults!.rest);
}

/// Runs `trama export` with [args] at the root of the screens package
/// ([CliContext.workingDirectory]): generates `.dart_tool/trama/export.dart`
/// and runs it, once or on every change with `--watch`. Returns the exit
/// code of [exportUsage].
Future<int> runExportCommand(CliContext context, List<String> args) async {
  final ExportOptions options;
  try {
    options = parseExportOptions(args);
  } on ExportUsageException catch (error) {
    context.err.writeln('trama: ${error.message}');
    return 64;
  }
  if (options.help) {
    context.out.writeln(exportUsage);
    return 0;
  }
  if (!options.watch) return (await exportOnce(context, args)).exitCode;

  final childArgs = [
    for (final arg in args)
      if (arg != '--watch') arg,
  ];
  final libDir = Directory(context.resolve('lib'));
  if (!libDir.existsSync()) {
    context.err.writeln(
      'trama: folder lib not found in ${context.workingDirectory}; run '
      'trama export --watch at the root of the screens package',
    );
    return 64;
  }

  final events = libDir
      .watch(recursive: true)
      .where((event) => event.path.endsWith('.dart'));
  final watcher = ExportWatcher(
    events: events,
    onTrigger: () async {
      context.out.writeln('trama: exporting screens…');
      await exportOnce(context, childArgs);
      context.out.writeln('trama: watching lib/ for changes (Ctrl+C to stop)');
    },
    onError: (error, _) => context.err.writeln('trama: watch error: $error'),
  );

  final done = Completer<void>();
  StreamSubscription<ProcessSignal>? sigint;
  StreamSubscription<ProcessSignal>? sigterm;
  void stop(ProcessSignal _) {
    if (!done.isCompleted) done.complete();
  }

  sigint = ProcessSignal.sigint.watch().listen(stop);
  if (!context.isWindows) {
    sigterm = ProcessSignal.sigterm.watch().listen(stop);
  }

  try {
    await watcher.start();
    await done.future;
  } finally {
    await watcher.close();
    await sigint.cancel();
    await sigterm?.cancel();
  }
  return 0;
}

/// Exports once with [args]: finds the screens, writes
/// `.dart_tool/trama/export.dart` and runs it. With [capture], what the
/// export prints (the problems found before the script runs included)
/// comes back in the [ProcessOutcome] instead of going to the terminal.
/// [runOptions] go to `dart run` before the script, as `--resident`.
Future<ProcessOutcome> exportOnce(
  CliContext context,
  List<String> args, {
  bool capture = false,
  List<String> runOptions = const [],
}) async {
  final err = capture ? StringBuffer() : context.err;
  ProcessOutcome usage(String message) {
    err.writeln(message);
    return ProcessOutcome(64, stderr: capture ? '$err' : '');
  }

  final Pubspec? pubspec;
  try {
    pubspec = Pubspec.read(context.workingDirectory);
  } on FormatException catch (error) {
    return usage('trama: ${error.message}');
  }
  if (pubspec == null) {
    return usage(
      'trama: pubspec.yaml not found in ${context.workingDirectory}; run '
      'trama export at the root of the screens package',
    );
  }
  final package = pubspec.name;
  final library = pubspec.dependencies.contains('trama')
      ? 'package:trama/export.dart'
      : pubspec.dependencies.contains('trama_core')
      ? 'package:trama_core/export.dart'
      : null;
  if (library == null) {
    return usage(
      'trama: $package does not depend on trama; add it to the dependencies '
      'of the screens package',
    );
  }

  if (!Directory(context.resolve('lib')).existsSync()) {
    return usage(
      'trama: folder lib not found in ${context.workingDirectory}; run '
      'trama export at the root of the screens package',
    );
  }
  final scan = scanPackage(context.workingDirectory);
  final problems = scan.moduleProblems;
  if (problems.isNotEmpty) {
    return usage(
      [
        'trama: the export cannot create '
            '${problems.length == 1 ? 'a module' : 'some modules'}:',
        for (final problem in problems) '  $problem',
      ].join('\n'),
    );
  }
  if (scan.entry == null && scan.modules.isEmpty) {
    final screens = scan.screens;
    return usage(
      screens.isEmpty
          ? 'trama: no module in lib/; declare a class that extends '
                'TramaModule, with its namespace and its screens (classes '
                'that extend Screen), anywhere in lib/'
          : [
              'trama: ${screens.length} '
                  '${screens.length == 1 ? 'class extends' : 'classes extend'} '
                  'Screen, but no class of lib/ extends TramaModule; declare '
                  'a module that lists them in `screens`:',
              for (final screen in screens) '  ${screen.name} (${screen.file})',
            ].join('\n'),
    );
  }

  final script = p.join('.dart_tool', 'trama', 'export.dart');
  File(context.resolve(script))
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      generateExportScript(
        package,
        scan,
        library: library,
        dependencies: scan.entry == null
            ? const []
            : [
                for (final found in scanDependencies(context.workingDirectory))
                  found.relativeTo(context.workingDirectory),
              ],
      ),
    );

  final run = await context.runProcess(
    context.dart,
    ['run', ...runOptions, script, ...args],
    workingDirectory: context.workingDirectory,
    capture: capture,
  );
  final code = run.exitCode;
  if (const {0, 1, 2, 3, 64}.contains(code)) {
    return ProcessOutcome(code, stdout: run.stdout, stderr: run.stderr);
  }
  err.writeln(
    code == 254
        ? 'trama: the generated script did not compile; fix the compile error '
              'above (run dart analyze). An error in .dart_tool/trama/export.dart '
              'means a module cannot be created with `Name()`: every '
              'TramaModule needs a constructor without arguments'
        : 'trama: the generated script failed with exit code $code; see the '
              'error above',
  );
  return ProcessOutcome(
    70,
    stdout: run.stdout,
    stderr: capture ? '${run.stderr}$err' : '',
  );
}

/// Source of `.dart_tool/trama/export.dart` for the classes [scan] found
/// in the package [package]: it imports the libraries of the modules and
/// of the screens, takes the modules and calls the `runExport` of
/// [library] (`package:trama/export.dart`, over the basic components, or
/// `package:trama_core/export.dart`, over the core ones) with the classes
/// and their files, so the export writes where each screen is and reports
/// the screens that no module lists. A private class is passed by name.
///
/// When the package declares a `TramaScreens` ([PackageScan.entry]), the
/// modules are its `modules`, those of the micro_sdui [dependencies]
/// included, and the classes of those packages are declared too (their
/// source is their `package:` URI). Otherwise every module of `lib/` is
/// created with its constructor without arguments.
String generateExportScript(
  String package,
  PackageScan scan, {
  String library = 'package:trama/export.dart',
  List<DependencyScan> dependencies = const [],
}) {
  final entry = scan.entry;
  final declared = <(String, ScannedClass)>[
    for (final found in [...scan.modules, ...scan.screens]) (package, found),
    if (entry != null)
      for (final dependency in dependencies)
        for (final found in [
          ...dependency.scan.modules,
          ...dependency.scan.screens,
        ])
          (dependency.package, found),
  ];
  String uri(String owner, String file) =>
      'package:$owner/${file.substring('lib/'.length)}';
  final prefixes = <String, String>{};
  for (final (owner, found) in [
    if (entry != null) (package, entry),
    ...declared,
  ]) {
    if (!found.isImportable) continue;
    prefixes.putIfAbsent(
      uri(owner, found.library!),
      () => 'i${prefixes.length}',
    );
  }
  String? type(String owner, ScannedClass found) => found.isImportable
      ? '${prefixes[uri(owner, found.library!)]}.${found.name}'
      : null;
  final buffer = StringBuffer()
    ..writeln('// Generated by trama export; do not edit.')
    ..writeln("import 'dart:io';")
    ..writeln()
    ..writeln("import '$library';");
  for (final MapEntry(key: file, value: prefix) in prefixes.entries) {
    buffer.writeln("import '$file' as $prefix;");
  }
  buffer
    ..writeln()
    ..writeln('Future<void> main(List<String> args) async {')
    ..writeln('  exitCode = await runExport(')
    ..writeln('    args,');
  if (entry != null) {
    buffer.writeln('    ${type(package, entry)}().modules,');
  } else {
    buffer.writeln('    [');
    for (final module in scan.modules) {
      buffer.writeln('      ${type(package, module)}(),');
    }
    buffer.writeln('    ],');
  }
  buffer.writeln('    declared: [');
  for (final (owner, found) in declared) {
    final kind = found.isModule ? 'module' : 'screen';
    final typed = type(owner, found);
    final source = owner == package ? found.file : uri(owner, found.file);
    buffer.writeln(
      "      DeclaredClass.$kind('$source', '${found.name}'"
      "${typed == null ? '' : ', type: $typed'}),",
    );
  }
  buffer.writeln('    ],');
  if (entry != null && dependencies.isNotEmpty) {
    buffer.writeln('    packages: {');
    for (final dependency in dependencies) {
      buffer.writeln(
        "      '${dependency.package}': '${dependency.folder}',",
      );
    }
    buffer.writeln('    },');
  }
  buffer
    ..writeln("    package: '$package',")
    ..writeln('  );')
    ..writeln('}');
  return buffer.toString();
}
