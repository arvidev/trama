import 'package:mcp_dart/mcp_dart.dart' as mcp;

/// The definition of a tool of `trama mcp`: what `tools/list` answers.
final class Tool {
  /// A tool [name] with its [description], [inputSchema] and
  /// [annotations].
  const Tool({
    required this.name,
    this.description,
    required this.inputSchema,
    this.annotations,
  });

  /// The name the agent calls.
  final String name;

  /// What the tool does, for the agent.
  final String? description;

  /// The JSON Schema of its arguments.
  final mcp.JsonObject inputSchema;

  /// Hints about what the tool changes.
  final ToolAnnotations? annotations;
}

/// What a tool changes, as the hints of MCP: a read-only tool changes
/// nothing; the others say whether they destroy and whether calling them
/// twice is the same as once.
final class ToolAnnotations {
  /// The hints of a tool.
  const ToolAnnotations({
    this.readOnlyHint = false,
    this.destructiveHint = true,
    this.idempotentHint = false,
  });

  /// It changes nothing.
  final bool readOnlyHint;

  /// It may delete or overwrite.
  final bool destructiveHint;

  /// Calling it again with the same arguments changes nothing more.
  final bool idempotentHint;

  /// The annotations of the MCP library.
  mcp.ToolAnnotations get toMcp => mcp.ToolAnnotations(
    readOnlyHint: readOnlyHint,
    destructiveHint: destructiveHint,
    idempotentHint: idempotentHint,
    openWorldHint: false,
  );
}

/// The JSON Schemas of the arguments of the tools.
abstract final class Schema {
  /// A text.
  static mcp.JsonSchema string({String? description}) =>
      mcp.JsonSchema.string(description: description);

  /// A whole number between [minimum] and [maximum].
  static mcp.JsonSchema int({
    String? description,
    num? minimum,
    num? maximum,
  }) => mcp.JsonSchema.integer(
    description: description,
    minimum: minimum?.toInt(),
    maximum: maximum?.toInt(),
  );

  /// `true` or `false`.
  static mcp.JsonSchema bool({String? description}) =>
      mcp.JsonSchema.boolean(description: description);

  /// A list of [items].
  static mcp.JsonSchema list({String? description, mcp.JsonSchema? items}) =>
      mcp.JsonSchema.array(description: description, items: items);

  /// Any JSON value.
  static mcp.JsonSchema any({String? description}) =>
      mcp.JsonSchema.fromJson({'description': ?description});

  /// [schema] with the property [name] added.
  static mcp.JsonObject withProperty(
    mcp.JsonObject schema,
    String name,
    mcp.JsonSchema property,
  ) => mcp.JsonSchema.object(
    description: schema.description,
    properties: {...?schema.properties, name: property},
    required: schema.required,
    additionalProperties: schema.additionalProperties,
  );

  /// An object with [properties], [required] ones among them.
  static mcp.JsonObject object({
    String? description,
    Map<String, mcp.JsonSchema>? properties,
    List<String>? required,
    Object? additionalProperties,
  }) => mcp.JsonSchema.object(
    description: description,
    properties: properties ?? const {},
    required: required,
    additionalProperties: additionalProperties,
  );
}
