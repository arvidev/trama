import 'dart:io';

import 'package:path/path.dart' as p;

/// What a finished process gave back. [stdout] and [stderr] are empty
/// unless the process ran with `capture: true`.
final class ProcessOutcome {
  /// The outcome of a process that exited with [exitCode].
  const ProcessOutcome(this.exitCode, {this.stdout = '', this.stderr = ''});

  /// The exit code of the process.
  final int exitCode;

  /// What it wrote to its standard output, when captured.
  final String stdout;

  /// What it wrote to its standard error, when captured.
  final String stderr;
}

/// Starts [executable] with [arguments] in [workingDirectory] and waits
/// for it. [environment] is added to the one of this process. With
/// [capture], the output is collected in the [ProcessOutcome]; without
/// it, the process shares the terminal of this one.
typedef ProcessRunner = Future<ProcessOutcome> Function(
  String executable,
  List<String> arguments, {
  required String workingDirectory,
  Map<String, String> environment,
  bool capture,
});

/// Starts [executable] with [arguments] in [workingDirectory], sharing the
/// terminal of this process, and hands the process back without waiting
/// for it: for a command that has to stop it, as `trama dev` does with
/// `flutter run`.
typedef ProcessStarter = Future<Process> Function(
  String executable,
  List<String> arguments, {
  required String workingDirectory,
});

/// Where a command runs: its folder, the environment, the input, the output
/// and how it starts other processes. [CliContext.system] is the real one;
/// tests build their own.
final class CliContext {
  /// A context over the given parts.
  CliContext({
    required this.workingDirectory,
    required this.environment,
    required this.out,
    required this.err,
    required this.runProcess,
    required this.dart,
    required this.flutter,
    this.isWindows = false,
    this.hasTerminal = false,
    this.readLine = _noInput,
    this.startProcess = _start,
  });

  /// The context of this process: its folder, environment, `stdout`,
  /// `stderr`, the Dart that runs it and the Flutter of the same SDK (or
  /// the one on the `PATH`).
  factory CliContext.system() {
    final executable = Platform.resolvedExecutable;
    final isDart = p.basenameWithoutExtension(executable) == 'dart';
    return CliContext(
      workingDirectory: Directory.current.path,
      environment: Platform.environment,
      out: stdout,
      err: stderr,
      runProcess: _run,
      dart: isDart ? executable : 'dart',
      flutter: _flutterOf(isDart ? executable : null),
      isWindows: Platform.isWindows,
      // Dart takes /dev/null for a terminal; the output is not one in a CI,
      // a script or an editor.
      hasTerminal: stdin.hasTerminal && stdout.hasTerminal,
      readLine: stdin.readLineSync,
    );
  }

  /// The folder the command runs in; relative paths start here.
  final String workingDirectory;

  /// The environment variables.
  final Map<String, String> environment;

  /// Standard output.
  final StringSink out;

  /// Standard error: problems and progress.
  final StringSink err;

  /// Starts other processes (`dart`, `flutter`).
  final ProcessRunner runProcess;

  /// Starts a process that shares the terminal without waiting for it.
  final ProcessStarter startProcess;

  /// The `dart` executable.
  final String dart;

  /// The `flutter` executable.
  final String flutter;

  /// Whether paths and the `PATH` follow Windows.
  final bool isWindows;

  /// Whether the standard input and output are an interactive terminal,
  /// where a command may ask questions.
  final bool hasTerminal;

  /// Reads a line of the standard input, without the line break; `null`
  /// at its end.
  final String? Function() readLine;

  /// [path] resolved against [workingDirectory].
  String resolve(String path) => p.normalize(p.join(workingDirectory, path));

  /// This context in [directory] (resolved against [workingDirectory]).
  CliContext at(String directory) => CliContext(
    workingDirectory: resolve(directory),
    environment: environment,
    out: out,
    err: err,
    runProcess: runProcess,
    dart: dart,
    flutter: flutter,
    isWindows: isWindows,
    hasTerminal: hasTerminal,
    readLine: readLine,
    startProcess: startProcess,
  );
}

String? _noInput() => null;

/// The `flutter` of the SDK whose Dart is [dart]
/// (`<flutter>/bin/cache/dart-sdk/bin/dart`), or `flutter` from the
/// `PATH` when [dart] is not inside a Flutter SDK.
String _flutterOf(String? dart) {
  if (dart != null) {
    final root = p.dirname(p.dirname(p.dirname(p.dirname(p.dirname(dart)))));
    for (final name in Platform.isWindows ? ['flutter.bat'] : ['flutter']) {
      final flutter = p.join(root, 'bin', name);
      if (File(flutter).existsSync()) return flutter;
    }
  }
  return 'flutter';
}

Future<ProcessOutcome> _run(
  String executable,
  List<String> arguments, {
  required String workingDirectory,
  Map<String, String> environment = const {},
  bool capture = false,
}) async {
  if (capture) {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      runInShell: Platform.isWindows,
    );
    return ProcessOutcome(
      result.exitCode,
      stdout: '${result.stdout}',
      stderr: '${result.stderr}',
    );
  }
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    environment: environment,
    runInShell: Platform.isWindows,
    mode: ProcessStartMode.inheritStdio,
  );
  return ProcessOutcome(await process.exitCode);
}

Future<Process> _start(
  String executable,
  List<String> arguments, {
  required String workingDirectory,
}) => Process.start(
  executable,
  arguments,
  workingDirectory: workingDirectory,
  runInShell: Platform.isWindows,
  mode: ProcessStartMode.inheritStdio,
);
