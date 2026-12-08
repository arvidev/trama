import 'package:dart_mcp/server.dart';
import 'package:trama_core/export.dart' show diagnosticCodes, explainDiagnostic;

import 'docs.dart';
import 'server.dart';
import 'workspace.dart';

final _package = Schema.string(
  description:
      'The name of the screens package; needed only when the project has '
      'more than one (trama_screens lists them).',
);

final _out = Schema.string(
  description:
      'The export folder, relative to the screens package (default: the '
      'assets/trama of the app in a project of trama create, build/trama '
      'otherwise).',
);

/// The tools to write screens, over the files of the project of
/// [workspace]: `trama_screens`, `trama_catalog`, `trama_check`,
/// `trama_export`, `trama_validate`, `trama_explain` and `trama_docs`.
final class AuthoringToolset extends McpToolset {
  /// The tools over [workspace], searching [docs] (the pages of the
  /// `trama_cli` package by default).
  AuthoringToolset(this.workspace, {DocsIndex? docs})
    : docs = docs ?? DocsIndex.packaged();

  /// The project the tools read and run commands in.
  final McpWorkspace workspace;

  /// The pages `trama_docs` searches.
  final DocsIndex docs;

  @override
  List<McpTool> get tools => [
    McpTool(
      Tool(
        name: 'trama_screens',
        description:
            'Lists the screens packages of the project, their modules (the '
            'classes that extend TramaModule, with the namespace) and their '
            'screens (the classes that extend Screen): the class, the file, '
            'the screen id and whether the export has it.',
        inputSchema: Schema.object(),
        annotations: ToolAnnotations(readOnlyHint: true),
      ),
      (_) => {
        'project': workspace.context.workingDirectory,
        'packages': [
          for (final package in workspace.packages())
            {
              ...package.toJson(),
              'modules': workspace.modules(package),
              'screens': workspace.screens(package),
            },
        ],
      },
    ),
    McpTool(
      Tool(
        name: 'trama_catalog',
        description:
            'The contracts the screens may use, from the catalog of the '
            'screens package merged with the basic one. Without "name", '
            'the names of the components, actions, functions and services '
            '(filtered by "query"); with "name", the whole contract: props '
            'and their types, variants (named constructors), events, '
            'slots, locals, methods, bind; or the arguments of an action. '
            'Compiles the package the first time (a few seconds).',
        inputSchema: Schema.object(
          properties: {
            'name': Schema.string(
              description:
                  'A component, action, function or service, as '
                  '"textFormField" or "shop.pay".',
            ),
            'query': Schema.string(
              description: 'Only the names that contain this text.',
            ),
            'package': _package,
          },
        ),
        annotations: ToolAnnotations(readOnlyHint: true),
      ),
      _catalog,
    ),
    McpTool(
      Tool(
        name: 'trama_check',
        description:
            'Checks the screens as CI does (trama check --format json): '
            'every problem of the contracts, the protocol and the package, '
            'and whether the exported files are up to date. Returns '
            '{"exitCode", "problems": [{"severity", "code", "message", '
            '"source", "screen", "path"}]}; exit code 0 is clean. '
            'trama_explain explains a code.',
        inputSchema: Schema.object(
          properties: {'package': _package, 'out': _out},
        ),
        annotations: ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) => workspace.check(
        workspace.package(arguments['package'] as String?),
        arguments['out'] as String?,
      ),
    ),
    McpTool(
      Tool(
        name: 'trama_export',
        description:
            'Exports the screens to JSON (trama export). By default a dry '
            'run: says what it would write and remove, writing nothing; '
            'pass "dryRun": false to write. "formSchemas" also writes a '
            'JSON Schema per form, for a backend to check the payload.',
        inputSchema: Schema.object(
          properties: {
            'dryRun': Schema.bool(
              description: 'Write nothing (default true).',
            ),
            'formSchemas': Schema.string(
              description:
                  'A folder, relative to the screens package, for '
                  '<screen id>/<form id>.schema.json.',
            ),
            'package': _package,
            'out': _out,
          },
        ),
        annotations: ToolAnnotations(
          readOnlyHint: false,
          destructiveHint: false,
          idempotentHint: true,
        ),
      ),
      (arguments) {
        final package = workspace.package(arguments['package'] as String?);
        return workspace.export(package, [
          if (arguments['dryRun'] != false) '--dry-run',
          '--out',
          (arguments['out'] as String?) ?? package.out,
          if (arguments['formSchemas'] case final String folder) ...[
            '--form-schemas',
            folder,
          ],
        ]);
      },
    ),
    McpTool(
      Tool(
        name: 'trama_validate',
        description:
            'Checks one screen JSON document (the "sdui": 1 format the '
            'export writes) against the catalog of the screens package '
            'and its validators. Returns {"valid", "problems"}.',
        inputSchema: Schema.object(
          properties: {
            'document': Schema.object(
              description:
                  'The document, as {"sdui": 1, "id": ..., "root": ...}.',
              additionalProperties: true,
            ),
            'package': _package,
          },
          required: ['document'],
        ),
        annotations: ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) => workspace.validate(
        workspace.package(arguments['package'] as String?),
        arguments['document'],
      ),
    ),
    McpTool(
      Tool(
        name: 'trama_explain',
        description:
            'Explains a problem code of trama check (as '
            '"unknown-identifier"): what it means, its severity and how '
            'to fix it.',
        inputSchema: Schema.object(
          properties: {'code': Schema.string()},
          required: ['code'],
        ),
        annotations: ToolAnnotations(readOnlyHint: true),
      ),
      (arguments) {
        final code = arguments['code']! as String;
        final explained = explainDiagnostic(code.trim());
        if (explained != null) return explained.toJson();
        throw McpToolError(
          '"$code" is not a code of trama; a TramaValidator of the project '
          'may report it (see the validators of its modules). The codes of '
          'trama: '
          '${diagnosticCodes.map((entry) => entry.code).join(', ')}',
        );
      },
    ),
    McpTool(
      Tool(
        name: 'trama_docs',
        description:
            'Searches the documentation and the skills of trama (the DSL, '
            'actions, services, forms, lists, navigation, testing, the '
            'protocol, the CLI). With "query", the best sections; with '
            '"page", the whole page.',
        inputSchema: Schema.object(
          properties: {
            'query': Schema.string(description: 'What to look for.'),
            'page': Schema.string(
              description:
                  'A page of a previous answer, as '
                  '"docs/reference/forms-and-lists.md".',
            ),
            'limit': Schema.int(
              description: 'At most this many sections (default 5).',
              minimum: 1,
              maximum: 20,
            ),
          },
        ),
        annotations: ToolAnnotations(readOnlyHint: true),
      ),
      _docs,
    ),
  ];

  Future<Map<String, Object?>> _catalog(Map<String, Object?> arguments) async {
    final catalog = await workspace.catalog(
      workspace.package(arguments['package'] as String?),
    );
    const kinds = {
      'components': 'component',
      'actions': 'action',
      'functions': 'function',
      'services': 'service',
    };
    final name = arguments['name'] as String?;
    if (name != null) {
      for (final MapEntry(key: group, value: kind) in kinds.entries) {
        final specs = catalog[group]! as Map<String, Object?>;
        if (specs[name] case final Map<String, Object?> spec) {
          return {'kind': kind, 'name': name, ...spec};
        }
      }
      final lower = name.toLowerCase();
      final similar = [
        for (final group in kinds.keys)
          for (final other in (catalog[group]! as Map<String, Object?>).keys)
            if (other.toLowerCase().contains(lower) ||
                lower.contains(other.toLowerCase()))
              other,
      ];
      throw McpToolError(
        '"$name" is not in the catalog'
        '${similar.isEmpty ? '' : '; similar: ${similar.join(', ')}'}',
      );
    }
    final query = (arguments['query'] as String?)?.toLowerCase();
    List<String> names(String group) => [
      for (final key in (catalog[group]! as Map<String, Object?>).keys)
        if (query == null || key.toLowerCase().contains(query)) key,
    ];
    return {
      for (final group in kinds.keys) group: names(group),
      'icons':
          'by code point: Icons.search of the DSL, or IconData(0xe5d5, '
          "fontFamily: 'MaterialIcons') for any other glyph",
      'hint': 'pass "name" for the contract of one of them',
    };
  }

  Map<String, Object?> _docs(Map<String, Object?> arguments) {
    final page = arguments['page'] as String?;
    if (page != null) {
      final text = docs.pages[page];
      if (text == null) {
        throw McpToolError(
          'no page "$page"; the pages: ${docs.pages.keys.join(', ')}',
        );
      }
      return {'page': page, 'text': text};
    }
    final query = arguments['query'] as String?;
    if (query == null || query.trim().isEmpty) {
      return {'pages': docs.pages.keys.toList()};
    }
    final limit = (arguments['limit'] as int?) ?? 5;
    return {
      'results': [
        for (final section in docs.search(query, limit: limit))
          {
            'page': section.page,
            'title': section.title,
            'section': section.heading,
            'text': section.text,
          },
      ],
    };
  }
}
