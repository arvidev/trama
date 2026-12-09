import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:trama_core/export.dart' show ExportWatcher;

import '../context.dart';
import '../dev/project.dart';
import '../dev/server.dart';
import '../dev/target.dart';
import '../mcp/debugger.dart' show vmServiceUriFile;
import 'command.dart';
import 'export.dart';

/// The port `trama dev` serves the screens on.
const defaultDevPort = 7357;

/// `trama dev`: exports the screens on every save, serves them to the app
/// and runs `flutter run` with the address of the server.
final class DevCommand extends TramaCommand {
  /// The command over [context].
  DevCommand(super.context) {
    argParser.addOption(
      'port',
      defaultsTo: '$defaultDevPort',
      help: 'The port of the server of the screens.',
    );
    argParser.addFlag(
      'run',
      defaultsTo: true,
      help:
          'Runs flutter run in the app. --no-run only exports and serves, '
          'for an IDE that runs the app itself with '
          '--dart-define=TRAMA_DEV_URL=http://localhost:<port> (the '
          'breakpoints of the VS Code extension need its debug session).',
    );
  }

  @override
  String get name => 'dev';

  @override
  String get description =>
      'Exports the screens on every save, serves them to the app in debug '
      'and runs flutter run; the app shows each change keeping its state.';

  @override
  String get invocation =>
      'trama dev [--port <port>] [--no-run] [-- <flutter run args>]';

  @override
  Future<int> run() async {
    final results = argResults!;
    final port = int.tryParse(results.option('port')!);
    if (port == null || port < 0 || port > 65535) {
      usageException('--port takes a number from 0 to 65535');
    }
    final runApp = results.flag('run');
    if (!runApp && results.rest.isNotEmpty) {
      usageException('--no-run takes no flutter run arguments');
    }
    return runDev(
      context,
      port: port,
      flutterArgs: results.rest,
      runApp: runApp,
    );
  }
}

/// Runs `trama dev` in [context]: finds the project ([DevProject.find]),
/// exports every screens package into the `assets/trama` of the app and
/// again on every change, serves that folder on [port] ([DevServer]) and
/// runs `flutter run --dart-define=TRAMA_DEV_URL=http://<host>:<port>`
/// with [flutterArgs] in the app, sharing the terminal (`r`, `R` and `q`
/// go to Flutter). Flutter writes the VM service URI of the app to
/// [vmServiceUriFile], where the debugger tools of `trama mcp` find it. Returns the exit code of `flutter run` once it ends,
/// after stopping the watchers, the server and the compilers; 64 on a
/// usage error and 130 when interrupted before Flutter started.
///
/// Without [runApp] it does everything but `flutter run`: an IDE runs the
/// app in its own debug session with `TRAMA_DEV_URL` (the address of a
/// simulator, the desktop or the web: `localhost`), and this serves until
/// Ctrl+C or SIGTERM, then returns 0.
///
/// Ctrl+C reaches `flutter run` too (the same process group): it quits,
/// and this returns; a SIGTERM to this process is passed on to it.
/// [lanAddress] finds the IP of this computer on the local network, for a
/// phone.
Future<int> runDev(
  CliContext context, {
  int port = defaultDevPort,
  List<String> flutterArgs = const [],
  Future<String?> Function() lanAddress = localNetworkAddress,
  bool runApp = true,
  Future<void>? stop,
}) async {
  final DevProject project;
  try {
    project = DevProject.find(context.workingDirectory);
  } on FormatException catch (error) {
    context.err.writeln('trama: ${error.message}');
    return 64;
  }

  var interrupted = false;
  Process? flutter;
  final stopped = Completer<void>();
  void stopServing() {
    if (!stopped.isCompleted) stopped.complete();
  }

  final signals = [
    ProcessSignal.sigint.watch().listen((_) {
      interrupted = true;
      stopServing();
    }),
    if (!context.isWindows)
      ProcessSignal.sigterm.watch().listen((_) {
        interrupted = true;
        flutter?.kill();
        stopServing();
      }),
  ];
  if (stop != null) unawaited(stop.then((_) => stopServing()));
  DevServer? server;
  DevTarget? target;
  final exporters = <_Exporter>[];
  try {
    try {
      server = await DevServer.start(project.assets, port: port);
    } on SocketException catch (error) {
      context.err.writeln(
        'trama: could not serve on port $port (${error.message}); is '
        'another trama dev running? Pass another one with --port',
      );
      return 64;
    }
    target = runApp
        ? await devTarget(
            context,
            project.app,
            flutterArgs,
            server.port,
            lanAddress: lanAddress,
          )
        : const DevTarget('localhost');
    if (target.lan) {
      final chosen = server.port;
      await server.close();
      try {
        server = await DevServer.start(project.assets, port: chosen, lan: true);
      } on SocketException catch (error) {
        server = null;
        context.err.writeln(
          'trama: could not serve on the local network on port $chosen '
          '(${error.message}); pass another one with --port',
        );
        return 64;
      }
    }
    for (final note in target.notes) {
      context.err.writeln('trama: $note');
    }

    for (final screens in project.screens) {
      final exporter = _Exporter(context, project, screens, server);
      exporters.add(exporter);
      await exporter.start();
    }
    if (interrupted) return 130;
    final url = 'http://${target.host}:${server.port}';
    final assets = p.relative(project.assets, from: context.workingDirectory);
    context.out.writeln(
      'trama: serving $assets at http://localhost:${server.port} (the app '
      'reads $url); save a screen to see it in the app',
    );
    if (!runApp) {
      context.out.writeln(
        'trama: --no-run: start the app in debug with '
        '--dart-define=TRAMA_DEV_URL=$url (Ctrl+C stops serving)',
      );
      await stopped.future;
      return 0;
    }
    // Where `trama mcp` finds the app for its debugger tools.
    final uriFile = File(p.join(project.app, vmServiceUriFile));
    if (uriFile.existsSync()) uriFile.deleteSync();
    final ownFile = !flutterArgs.any(
      (arg) => arg.startsWith('--vmservice-out-file'),
    );
    if (ownFile) uriFile.parent.createSync(recursive: true);
    try {
      final started = flutter = await context.startProcess(
        context.flutter,
        [
          'run',
          '--dart-define=TRAMA_DEV_URL=$url',
          if (ownFile) '--vmservice-out-file=${uriFile.path}',
          ...flutterArgs,
        ],
        workingDirectory: project.app,
      );
      return await started.exitCode;
    } on ProcessException catch (error) {
      context.err.writeln(
        'trama: could not run ${context.flutter}: ${error.message}; put '
        'Flutter on the PATH (trama doctor)',
      );
      return 1;
    }
  } finally {
    for (final exporter in exporters) {
      await exporter.close();
    }
    if (server != null) {
      await server.close();
      if (target != null) await undoReverse(context, target, server.port);
    }
    for (final signal in signals) {
      await signal.cancel();
    }
  }
}

/// Exports one screens package on every change of its folders and tells
/// the server.
final class _Exporter {
  _Exporter(this.context, this.project, this.screens, this.server);

  final CliContext context;
  final DevProject project;
  final DevScreens screens;
  final DevServer server;
  ExportWatcher? _watcher;

  CliContext get _here => context.at(screens.root);

  String get _compiler =>
      p.join(screens.root, '.dart_tool', 'trama', 'dev_compiler.json');

  String get _report =>
      p.join(screens.root, '.dart_tool', 'trama', 'dev_report.json');

  /// Watches the folders of the package and exports it once now.
  Future<void> start() async {
    final events = _merge([
      for (final folder in screens.watched)
        if (Directory(folder).existsSync())
          Directory(folder).watch(recursive: true),
    ]).where((event) => event.path.endsWith('.dart'));
    final watcher = _watcher = ExportWatcher(
      events: events,
      onTrigger: _export,
      onError: (error, _) => context.err.writeln('trama: watch error: $error'),
    );
    await watcher.start();
  }

  Future<void> _export() async {
    final watch = Stopwatch()..start();
    final report = File(_report);
    if (report.existsSync()) report.deleteSync();
    final run = await exportOnce(
      _here,
      [
        '--out',
        p.relative(project.assets, from: screens.root),
        '--report',
        _report,
      ],
      capture: true,
      runOptions: [
        '--resident',
        '--resident-compiler-info-file=$_compiler',
      ],
    );
    final time = '${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1)} s';
    if (run.exitCode == 0) {
      final changes = server.refresh(package: screens.name);
      for (final change in changes) {
        final what = [
          ...change.screens,
          for (final id in change.removed) '$id (removed)',
        ];
        context.out.writeln('trama: ${what.join(', ')} ($time)');
      }
      return;
    }
    context.err
      ..write(run.stderr)
      ..writeln(
        'trama: ${screens.name} was not exported (exit code ${run.exitCode}); '
        'the app keeps the last good version',
      );
    server.fail(
      DevFailure(
        package: screens.name,
        namespace: server.namespaceOf(screens.name),
        exitCode: run.exitCode,
        message: _summary(run),
        problems: _problems(report),
      ),
    );
  }

  /// Stops watching and the compiler of the package.
  Future<void> close() async {
    await _watcher?.close();
    if (File(_compiler).existsSync()) {
      try {
        await context.runProcess(
          context.dart,
          [
            'compilation-server',
            'shutdown',
            '--resident-compiler-info-file=$_compiler',
          ],
          workingDirectory: screens.root,
          capture: true,
        );
      } on ProcessException {
        // The compiler stops with the machine anyway.
      }
    }
  }

  static String _summary(ProcessOutcome run) {
    final lines = const LineSplitter()
        .convert('${run.stderr}\n${run.stdout}')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    for (final line in lines) {
      if (line.contains('Error:') || line.contains('error')) return line;
    }
    return lines.isEmpty ? 'the export failed' : lines.first;
  }

  static List<Map<String, Object?>> _problems(File report) {
    if (!report.existsSync()) return const [];
    try {
      if (jsonDecode(report.readAsStringSync()) case {
        'problems': final List<Object?> problems,
      }) {
        return [
          for (final problem in problems)
            if (problem is Map<String, Object?>) problem,
        ];
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }
}

/// [streams] as one, closed when all of them are.
Stream<T> _merge<T>(List<Stream<T>> streams) {
  final subscriptions = <StreamSubscription<T>>[];
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () {
      var open = streams.length;
      if (open == 0) unawaited(controller.close());
      for (final stream in streams) {
        subscriptions.add(
          stream.listen(
            controller.add,
            onError: controller.addError,
            onDone: () {
              if (--open == 0) unawaited(controller.close());
            },
          ),
        );
      }
    },
    onCancel: () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    },
  );
  return controller.stream;
}
