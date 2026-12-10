import 'dart:async';
import 'dart:io';

import 'package:mcp_dart/mcp_dart.dart' as mcp;
import 'package:path/path.dart' as p;

import '../context.dart';
import '../mcp/authoring.dart';
import '../mcp/debugger.dart';
import '../mcp/server.dart';
import '../mcp/workspace.dart';
import 'command.dart';

/// `trama mcp`: an MCP server over stdio with the tools to write screens.
final class McpCommand extends TramaCommand {
  /// The command over [context].
  McpCommand(super.context) {
    argParser
      ..addOption(
        'vm-service',
        valueHelp: 'uri',
        help:
            'The VM service of a running app (the URI flutter run prints), '
            'for the debugger tools; by default, the app trama dev runs.',
      )
      ..addOption(
        'project',
        valueHelp: 'dir',
        help:
            'The project (default: the current folder): the root of a '
            'project of trama create, its app/ or screens/, or a screens '
            'package.',
      );
  }

  @override
  String get name => 'mcp';

  @override
  String get description =>
      'Runs an MCP server over stdio for AI agents: lists the screens, '
      'describes the catalog, checks, validates and exports screens, '
      'explains problem codes, searches the docs and debugs the running '
      'app.';

  @override
  String get invocation => 'trama mcp [--project <dir>] [--vm-service <uri>]';

  @override
  Future<int> run() {
    final results = argResults!;
    final uri = results.option('vm-service');
    final parsed = uri == null ? null : Uri.tryParse(uri);
    if (uri != null && (parsed == null || !parsed.hasScheme)) {
      usageException(
        '--vm-service expects a URI, as http://127.0.0.1:<port>/<code>=/',
      );
    }
    return runMcp(
      context,
      project: results.option('project'),
      vmService: parsed,
    );
  }
}

/// Serves the tools of `trama mcp` for the project at [project] (resolved
/// against the working directory of [context]; the working directory when
/// `null`) over [input] and [output] (`stdin` and `stdout` by default)
/// until the client closes the connection. The debugger tools reach the
/// app at [vmService], else the one `trama dev` runs. [toolsets] adds
/// groups of tools besides the authoring and debugger ones (see
/// [McpToolset]).
///
/// Nothing else is written to [output]: the commands the tools run have
/// their output captured, and problems go to the standard error of
/// [context].
Future<int> runMcp(
  CliContext context, {
  String? project,
  Uri? vmService,
  Stream<List<int>>? input,
  StreamSink<List<int>>? output,
  List<McpToolset> Function(McpWorkspace workspace)? toolsets,
}) async {
  final root = project == null ? context : context.at(project);
  if (!Directory(root.workingDirectory).existsSync()) {
    context.err.writeln(
      'trama: --project ${p.normalize(root.workingDirectory)} does not exist',
    );
    return 64;
  }
  // The MCP library logs to stderr; keep only its warnings and errors.
  mcp.setMcpLogHandler((name, level, message) {
    if (level.index >= mcp.LogLevel.warn.index) {
      context.err.writeln('trama mcp: $message');
    }
  });
  final workspace = McpWorkspace(root);
  final server = TramaMcpServer(
    toolsets: [
      AuthoringToolset(workspace),
      DebuggerToolset(
        projectRoot: root.workingDirectory,
        vmService: vmService,
        workspace: workspace,
      ),
      ...?toolsets?.call(workspace),
    ],
  );
  await server.connect(
    input == null && output == null
        ? mcp.StdioServerTransport()
        : mcp.IOStreamTransport(
            stream: input ?? stdin,
            sink: output ?? stdout,
          ),
  );
  await server.done;
  return 0;
}
