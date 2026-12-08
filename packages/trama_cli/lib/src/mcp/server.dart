import 'dart:async';
import 'dart:convert';

import 'package:dart_mcp/server.dart';

import '../version.dart';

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

/// Adds and removes the tools of a running [TramaMcpServer]; the client is
/// told that the list changed.
abstract interface class McpToolHost {
  /// Adds [tool]; a name already in use is a [StateError].
  void add(McpTool tool);

  /// Removes the tool [name], if it is there.
  void remove(String name);
}

/// A group of tools of `trama mcp`. The server registers [tools] when it
/// starts, calls [attach] once the client is initialized and [close] when
/// it stops.
///
/// This is the extension point of the server. The authoring tools
/// (`AuthoringToolset`) work on the files of the project; the debugger
/// (`DebuggerToolset`) on a running app, through the `ext.trama.*`
/// extensions of its VM service. Its tools are always listed and connect
/// when first called, so clients that do not follow list changes see them;
/// [attach] is there for a toolset that finds its tools later. The names
/// of the debugger are in [debuggerToolNames], so no other toolset takes
/// them.
abstract class McpToolset {
  /// A toolset.
  const McpToolset();

  /// The tools registered when the server starts.
  List<McpTool> get tools;

  /// Called once the client is initialized, with the [host] that adds and
  /// removes tools later. Does nothing by default.
  Future<void> attach(McpToolHost host) async {}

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

/// What the server tells the agent on initialization.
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
- trama_docs searches the documentation and the skills of trama.

With the app running (trama dev, or trama_connect with the VM service URI
of flutter run), the debugger tools read and change it: trama_sessions,
trama_state, trama_write, trama_tree, trama_actions, trama_load,
trama_breakpoints, trama_pause, trama_wait_pause, trama_eval,
trama_variables and trama_resume. Values come redacted by the app.

After editing a screen, run trama_check and fix every error.''';

/// The MCP server of `trama mcp`: the tools of [toolsets] over [channel]
/// (stdio for `trama mcp`, an in-memory channel in tests).
base class TramaMcpServer extends MCPServer with ToolsSupport {
  /// A server with the tools of [toolsets] over [channel].
  TramaMcpServer(super.channel, {required List<McpToolset> toolsets})
    : _toolsets = List.unmodifiable(toolsets),
      super.fromStreamChannel(
        implementation: Implementation(name: 'trama', version: packageVersion),
        instructions: mcpInstructions,
      ) {
    for (final toolset in _toolsets) {
      toolset.tools.forEach(_add);
    }
  }

  final List<McpToolset> _toolsets;

  @override
  FutureOr<InitializeResult> initialize(InitializeRequest request) async {
    final result = await super.initialize(request);
    unawaited(_attach());
    return result;
  }

  Future<void> _attach() async {
    await initialized;
    final host = _Host(this);
    for (final toolset in _toolsets) {
      await toolset.attach(host);
    }
  }

  void _add(McpTool tool) => registerTool(tool.definition, (request) async {
    try {
      final result = await tool.handler(request.arguments ?? const {});
      return CallToolResult(
        content: [
          TextContent(text: const JsonEncoder.withIndent('  ').convert(result)),
        ],
        structuredContent: result,
      );
    } on McpToolError catch (error) {
      return CallToolResult(
        isError: true,
        content: [TextContent(text: error.message)],
      );
    }
  });

  @override
  Future<void> shutdown() async {
    for (final toolset in _toolsets) {
      await toolset.close();
    }
    await super.shutdown();
  }
}

final class _Host implements McpToolHost {
  _Host(this.server);

  final TramaMcpServer server;

  @override
  void add(McpTool tool) => server._add(tool);

  @override
  void remove(String name) => server.unregisterTool(name);
}
