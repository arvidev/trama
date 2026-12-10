import 'dart:async';
import 'dart:convert';

import 'package:mcp_dart/mcp_dart.dart' as mcp;

import '../version.dart';
import 'schema.dart';

export 'schema.dart';

/// What a tool of [McpTool] answers: a JSON object, sent as text and as
/// structured content.
typedef McpToolHandler = FutureOr<Map<String, Object?>> Function(
  Map<String, Object?> arguments,
);

/// One tool of `trama mcp`: its definition (name, description, input
/// schema) and what runs when an agent calls it.
///
/// A handler returns a JSON object; an [McpToolError] it throws becomes a
/// result with `isError: true` and the message, so the agent reads why.
final class McpTool {
  /// The tool [definition], answered by [handler].
  const McpTool(this.definition, this.handler);

  /// The name, description and input schema the client lists.
  final Tool definition;

  /// Runs a call with its arguments.
  final McpToolHandler handler;

  /// The name of the tool.
  String get name => definition.name;
}

/// A failure a tool explains to the agent: `isError: true` with
/// [message], instead of a protocol error.
final class McpToolError implements Exception {
  /// The failure with [message].
  const McpToolError(this.message);

  /// What went wrong and, when known, how to fix it.
  final String message;

  @override
  String toString() => message;
}

/// A group of tools of `trama mcp`. The server lists [tools] from the start
/// (the list never changes: MCP 2026-07-28 has no per-connection tool
/// lists) and calls [close] when it stops.
///
/// This is the extension point of the server. The authoring tools
/// (`AuthoringToolset`) work on the files of the project; the debugger
/// (`DebuggerToolset`) on a running app, through the `ext.trama.*`
/// extensions of its VM service. The names of the debugger are in
/// [debuggerToolNames], so no other toolset takes them.
abstract class McpToolset {
  /// A toolset.
  const McpToolset();

  /// The tools of the toolset.
  List<McpTool> get tools;

  /// Releases what the toolset holds (connections, caches). Does nothing
  /// by default.
  Future<void> close() async {}
}

/// The names of the debugger tools of chapter 4 of the DevTools spec, the
/// tools of `DebuggerToolset`.
const debuggerToolNames = {
  'trama_connect',
  'trama_sessions',
  'trama_load',
  'trama_actions',
  'trama_state',
  'trama_write',
  'trama_tree',
  'trama_breakpoints',
  'trama_pause',
  'trama_resume',
  'trama_eval',
  'trama_variables',
  'trama_wait_pause',
};

/// What the server tells the agent.
const mcpInstructions = '''
Tools of trama, a server-driven UI SDK for Flutter: screens are written in a
Dart DSL (classes that extend Screen, listed by a TramaModule, anywhere in
the lib/ of the screens package), exported to JSON by trama export and
rendered by the app.

- trama_screens lists the screens packages and their screens.
- trama_catalog shows the contracts the screens may use: components (props,
  variants, events, slots, methods, bind), actions, functions and services.
  Look a component up before using it.
- trama_check checks the screens as CI does; trama_explain explains a code.
- trama_validate checks a screen JSON document against the catalog.
- trama_export exports the screens (dry run by default).
- trama_docs searches the documentation of trama written for agents.

With the app running (trama dev, or trama_connect with the VM service URI
of flutter run), the debugger tools read and change it: trama_sessions,
trama_state, trama_write, trama_tree, trama_actions, trama_load,
trama_breakpoints, trama_pause, trama_wait_pause, trama_eval,
trama_variables and trama_resume. Every one takes the "app" handle that
trama_connect returns (or connects to the app of trama dev without it).
Values come redacted by the app.

After editing a screen, run trama_check and fix every error.''';

/// The MCP server of `trama mcp`: the tools of [toolsets] for MCP clients of
/// every protocol version, from 2024-11-05 to the stateless 2026-07-28
/// (each request carries its own version and capabilities).
final class TramaMcpServer {
  /// A server with the tools of [toolsets].
  TramaMcpServer({required List<McpToolset> toolsets})
    : _toolsets = List.unmodifiable(toolsets),
      _server = mcp.McpServer(
        const mcp.Implementation(name: 'trama', version: packageVersion),
        options: const mcp.McpServerOptions(
          capabilities: mcp.ServerCapabilities(
            tools: mcp.ServerCapabilitiesTools(),
          ),
          instructions: mcpInstructions,
        ),
      ) {
    for (final toolset in _toolsets) {
      toolset.tools.forEach(_add);
    }
  }

  final List<McpToolset> _toolsets;
  final mcp.McpServer _server;
  final _done = Completer<void>();

  /// Completes when the client closes the connection.
  Future<void> get done => _done.future;

  /// Serves the tools over [transport] until it closes.
  Future<void> connect(mcp.Transport transport) async {
    await _server.connect(transport);
    final previous = _server.server.onclose;
    _server.server.onclose = () {
      previous?.call();
      unawaited(_close());
    };
  }

  var _closing = false;

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    for (final toolset in _toolsets) {
      await toolset.close();
    }
    _done.complete();
  }

  /// Stops serving and releases the toolsets.
  Future<void> close() async {
    await _server.close();
    await _close();
  }

  void _add(McpTool tool) => _server.registerTool(
    tool.name,
    description: tool.definition.description,
    inputSchema: tool.definition.inputSchema,
    annotations: tool.definition.annotations?.toMcp,
    callback: (args, extra) async {
      try {
        final result = await tool.handler(Map<String, Object?>.from(args));
        return mcp.CallToolResult(
          content: [
            mcp.TextContent(
              text: const JsonEncoder.withIndent('  ').convert(result),
            ),
          ],
          structuredContent: result,
        );
      } on McpToolError catch (error) {
        return mcp.CallToolResult(
          isError: true,
          content: [mcp.TextContent(text: error.message)],
        );
      }
    },
  );
}
