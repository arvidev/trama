import 'dart:io';

import 'package:args/command_runner.dart';

import 'commands/capabilities.dart';
import 'commands/check.dart';
import 'commands/create.dart';
import 'commands/deploy.dart';
import 'commands/dev.dart';
import 'commands/doctor.dart';
import 'commands/export.dart';
import 'commands/link.dart';
import 'commands/mcp.dart';
import 'commands/server.dart';
import 'context.dart';
import 'pubspec.dart';
import 'version.dart';

/// Set on the process `trama` hands a command to, so that one runs it
/// instead of handing it on again.
const delegatedVariable = 'TRAMA_CLI_DELEGATED';

/// The `trama` executable: runs [args] in [context] (the real process
/// when `null`) and returns the exit code.
///
/// Inside a project whose `pubspec.lock` (in the folder or a parent) has
/// `trama_cli` at another version than [packageVersion], it runs
/// `dart run trama_cli:trama <args>` there instead, so every command
/// matches the trama packages of the project, and returns its exit code.
/// `create` always runs here: the new project takes the version of this
/// `trama`.
Future<int> runTrama(List<String> args, {CliContext? context}) async {
  final cli = context ?? CliContext.system();
  if (!cli.environment.containsKey(delegatedVariable) &&
      args.firstOrNull != 'create') {
    final locked = lockedVersion(cli.workingDirectory, 'trama_cli');
    if (locked != null && locked != packageVersion) {
      // Ctrl+C reaches that process too; this one waits for it to end.
      final sigint = ProcessSignal.sigint.watch().listen((_) {});
      try {
        final run = await cli.runProcess(
          cli.dart,
          ['run', 'trama_cli:trama', ...args],
          workingDirectory: cli.workingDirectory,
          environment: {delegatedVariable: packageVersion},
        );
        return run.exitCode;
      } finally {
        await sigint.cancel();
      }
    }
  }
  try {
    return await TramaCommandRunner(cli).run(args) ?? 0;
  } on UsageException catch (error) {
    cli.err.writeln(error);
    return 64;
  }
}

/// The commands of `trama`.
final class TramaCommandRunner extends CommandRunner<int> {
  /// The runner over [context].
  TramaCommandRunner(this.context)
    : super(
        'trama',
        'Creates projects, exports and checks trama screens, serves them '
            'to the app while you edit, writes the capabilities of an app, '
            'checks the setup and serves tools to AI agents over MCP.',
      ) {
    addCommand(CreateCommand(context));
    addCommand(DevCommand(context));
    addCommand(LinkCommand(context));
    addCommand(UnlinkCommand(context));
    addCommand(ExportCommand(context));
    addCommand(CheckCommand(context));
    addCommand(CapabilitiesCommand(context));
    addCommand(DoctorCommand(context));
    addCommand(McpCommand(context));
    addCommand(ServerCommand(context));
    addCommand(DeployCommand(context));
  }

  /// Where the commands run and write.
  final CliContext context;

  @override
  void printUsage() => context.out.writeln(usage);
}
