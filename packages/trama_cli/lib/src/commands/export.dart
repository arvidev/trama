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
import '../pubspec.dart';
import 'command.dart';

final _partOf = RegExp(r'^\s*part\s+of\b', multiLine: true);
final _screen = RegExp(r'^final\s+(?:Screen\s+)?screen\s*=', multiLine: true);
final _catalog = RegExp(
  r'^final\s+(?:TramaCatalog\s+)?catalog\s*=',
  multiLine: true,
);
final _validators = RegExp(
  r'^final\s+(?:List<TramaValidator>\s+)?validators\s*=',
  multiLine: true,
);

/// `trama export`: the options of [exportUsage], parsed by
/// `parseExportOptions` of `package:trama_core/export.dart`.
final class ExportCommand extends TramaCommand {
  /// The command over [context].
  ExportCommand(super.context);

  @override
  String get name => 'export';

  @override
  String get description =>
      'Converts the screens in lib/screens (or lib/trama/screens) to JSON '
      'files and a manifest.';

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

  final folder = screensFolder(context.workingDirectory);
  final screensDir = Directory(context.resolve(folder));
  if (!screensDir.existsSync()) {
    return usage(
      'trama: folder lib/screens not found; create '
      'lib/screens/<name>.dart with `final screen = Screen(...)`',
    );
  }
  final screens = <String>[];
  final missing = <String>[];
  for (final relative in _dartFiles(screensDir)) {
    if (relative.split('/').last.startsWith('_')) continue;
    final text = File(
      p.joinAll([screensDir.path, ...relative.split('/')]),
    ).readAsStringSync();
    if (_partOf.hasMatch(text)) continue;
    if (_screen.hasMatch(text)) {
      screens.add(relative);
    } else {
      missing.add('$folder/$relative');
    }
  }
  if (missing.isNotEmpty) {
    return usage(
      [
        'trama: every file in $folder must declare '
            '`final screen = Screen(...)` (helper files start with "_"):',
        for (final path in missing) '  $path',
      ].join('\n'),
    );
  }
  if (screens.isEmpty) {
    return usage(
      'trama: no screen in $folder; create $folder/<name>.dart with '
      '`final screen = Screen(...)`',
    );
  }

  final catalogPath = p.posix.join(p.posix.dirname(folder), 'catalog.dart');
  final catalogFile = File(context.resolve(catalogPath));
  final hasCatalog = catalogFile.existsSync();
  final catalogText = hasCatalog ? catalogFile.readAsStringSync() : '';
  if (hasCatalog && !_catalog.hasMatch(catalogText)) {
    return usage(
      'trama: $catalogPath must declare '
      '`final catalog = TramaCatalog(...)` at the top level',
    );
  }

  final script = p.join('.dart_tool', 'trama', 'export.dart');
  File(context.resolve(script))
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      generateExportScript(
        package,
        screens,
        catalog: hasCatalog,
        validators: _validators.hasMatch(catalogText),
        library: library,
        folder: folder,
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
              'above (run dart analyze)'
        : 'trama: the generated script failed with exit code $code; see the '
              'error above',
  );
  return ProcessOutcome(
    70,
    stdout: run.stdout,
    stderr: capture ? '${run.stderr}$err' : '',
  );
}

/// Source of `.dart_tool/trama/export.dart` for the screens in [screens]
/// (paths relative to [folder], `lib/screens` or `lib/trama/screens`, with
/// `/`). With [catalog], the `catalog` of the `catalog.dart` next to
/// [folder] validates them, and with [validators], its `validators` list
/// runs in the export. The script
/// calls the `runExport` of [library]: `package:trama/export.dart`, over
/// the basic components, or `package:trama_core/export.dart`, over the
/// core ones.
String generateExportScript(
  String package,
  List<String> screens, {
  required bool catalog,
  bool validators = false,
  String library = 'package:trama/export.dart',
  String folder = 'lib/screens',
}) {
  final inLib = folder.substring('lib/'.length);
  final base = p.posix.dirname(inLib);
  final prefix = base == '.' ? '' : '$base/';
  final buffer = StringBuffer()
    ..writeln("import 'dart:io';")
    ..writeln()
    ..writeln("import '$library';");
  if (catalog) {
    buffer.writeln(
      "import 'package:$package/${prefix}catalog.dart' as catalog;",
    );
  }
  for (var i = 0; i < screens.length; i++) {
    buffer.writeln("import 'package:$package/$inLib/${screens[i]}' as s$i;");
  }
  buffer
    ..writeln()
    ..writeln('Future<void> main(List<String> args) async {')
    ..writeln('  exitCode = await runExport(args, [');
  for (var i = 0; i < screens.length; i++) {
    buffer.writeln(
      "    ScreenEntry('$folder/${screens[i]}', () => s$i.screen),",
    );
  }
  buffer
    ..writeln(
      "  ], package: '$package'"
      "${catalog ? ', catalog: catalog.catalog' : ''}"
      "${validators ? ', validators: catalog.validators' : ''});",
    )
    ..writeln('}');
  return buffer.toString();
}

/// The folder of the screens in the package at [root], relative to it with
/// `/`: `lib/screens`, or `lib/trama/screens` when only that one exists,
/// as an app with a single package keeps them next to its host.
String screensFolder(String root) {
  if (!Directory(p.join(root, 'lib', 'screens')).existsSync() &&
      Directory(p.join(root, 'lib', 'trama', 'screens')).existsSync()) {
    return 'lib/trama/screens';
  }
  return 'lib/screens';
}

List<String> _dartFiles(Directory root) {
  final prefix = root.path.length + 1;
  return [
    for (final entity in root.listSync(recursive: true, followLinks: false))
      if (entity is File && entity.path.endsWith('.dart'))
        entity.path.substring(prefix).replaceAll(Platform.pathSeparator, '/'),
  ]..sort();
}
