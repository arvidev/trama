/// Help text of `trama export --help`.
const exportUsage = '''
usage: trama export [--out <dir>] [--previous <file>]
                   [--keep <n> | --keep-for <file.json>[,...]]
                   [--check | --dry-run] [--watch]
                   [--capabilities <file.json>[,...]]
                   [--require-compatible] [--summary <file.md>]
                   [--schema <file.json>]
                   [--manifest-schema <file.json>]
                   [--capabilities-schema <file.json>]
                   [--report <file.json>]
                   [--form-schemas <dir>] [--no-source-map]
       trama export --describe <file.json> | --validate <file.json>

Converts the screens of the modules of the package (the classes of lib/
that extend TramaModule) to JSON and writes, for each module,
  <dir>/<namespace>/manifest.json
  <dir>/<namespace>/files/<path>.<hash>.json
  <dir>/<namespace>/files/<path>.<hash>.map.json  (the source map)

  --out <dir>           output root (default: build/trama)
  --previous <file>     manifest published before; keeps the older candidates
                        (of the module of its namespace)
  --keep <n>            maximum candidates per screen (default: 5)
  --keep-for <files>    capabilities.json of the app versions still served
                        (comma separated or repeated): keeps, besides the
                        newest candidate, the newest one each version opens,
                        and nothing else; needs --previous and cannot be
                        combined with --keep
  --check               compares with what is in --out and writes nothing;
                        with --previous, compares the merged manifest
  --dry-run             plans the export and prints what it would write and
                        remove in --out, writing nothing there; fails only
                        on invalid screens
  --watch               watches lib/ for Dart changes and re-exports on save;
                        cannot be combined with --check or --dry-run
  --capabilities <files>
                        capabilities.json of released app versions (comma
                        separated or repeated): reports which candidate each
                        version opens for every screen
  --require-compatible  fails with exit code 3, writing nothing, when an app
                        version of --capabilities or --keep-for opened a
                        screen of the previous manifest (--previous, or the
                        one in --out) and opens no candidate of it now
  --summary <file>      writes the summary (new, changed and removed screens,
                        new requirements, bytes) as Markdown; the summary is
                        always printed
  --schema <file>       writes a JSON Schema (Draft 2020-12) for documents
                        validated against this package's catalog
  --manifest-schema <file>
                        writes a JSON Schema of manifest.json, for servers
                        that select candidates in another language
  --capabilities-schema <file>
                        writes a JSON Schema of the capabilities files
  --report <file>       writes every problem found as JSON, for tools:
                        {"version": 1, "exitCode": <code>, "problems":
                        [{"severity", "code", "message", "source",
                        "screen", "path"}]}, the last three only when
                        known; trama check --format json reads it
  --form-schemas <dir>  writes, for each form of each screen, a JSON Schema
                        (Draft 2020-12) of its fields and the rules of their
                        validators, for a backend to check the same payload:
                        <dir>/<screen id>/<form id>.schema.json
  --no-source-map       writes no source map: by default, next to each screen,
                        <path>.<hash>.map.json says where (file, line,
                        column) each action step and node with an id was
                        written, without any source code; the DevTools of
                        trama read it
  --describe <file>     writes the contracts of the catalog (components,
                        props, variants, events, slots, methods, actions,
                        functions, services) as JSON and exits,
                        without exporting
  --validate <file>     checks a screen JSON document against the catalog
                        and the validators, prints its problems and exits,
                        without exporting (exit code 2 when it is invalid)
  --help                shows this help

Exit codes: 0 success, 1 output out of date (--check), 2 invalid screen,
3 an app version lost a screen (--require-compatible), 64 usage error,
70 the generated script did not compile.''';

/// Parsed command line of `trama export`.
final class ExportOptions {
  /// Options with the defaults of the command line.
  const ExportOptions({
    this.out = 'build/trama',
    this.previous,
    this.keep = 5,
    this.keepFor = const [],
    this.check = false,
    this.watch = false,
    this.help = false,
    this.capabilities = const [],
    this.requireCompatible = false,
    this.summary,
    this.schema,
    this.manifestSchema,
    this.capabilitiesSchema,
    this.report,
    this.dryRun = false,
    this.sourceMaps = true,
    this.formSchemas,
    this.describe,
    this.validate,
  });

  /// Output root; the namespace folder goes inside it.
  final String out;

  /// Manifest published before, whose older candidates are kept.
  final String? previous;

  /// Maximum candidates per screen; not used with [keepFor].
  final int keep;

  /// Files with the `capabilities()` of the app versions still served:
  /// the merge keeps the newest candidate each of them opens.
  final List<String> keepFor;

  /// Compares with [out] instead of writing.
  final bool check;

  /// Watches `lib/` and re-exports whenever Dart files change.
  final bool watch;

  /// Prints [exportUsage] and exits.
  final bool help;

  /// Files with the `capabilities()` of released app versions.
  final List<String> capabilities;

  /// Fails (exit code 3) when an app version of [capabilities] or
  /// [keepFor] loses a screen it opened.
  final bool requireCompatible;

  /// Where to write the Markdown summary.
  final String? summary;

  /// Where to write the generated JSON Schema for the catalog.
  final String? schema;

  /// Where to write the JSON Schema of `manifest.json`.
  final String? manifestSchema;

  /// Where to write the JSON Schema of the capabilities files.
  final String? capabilitiesSchema;

  /// Where to write the problems found as JSON, as `trama check --format
  /// json` prints them.
  final String? report;

  /// Plans the export and reports what it would write in [out], writing
  /// nothing there.
  final bool dryRun;

  /// Whether a source map is written next to each screen; `--no-source-map`
  /// turns it off.
  final bool sourceMaps;

  /// The folder of the JSON Schema of each form (`formSchemas`), as
  /// `<dir>/<screen id>/<form id>.schema.json`.
  final String? formSchemas;

  /// Where to write the contracts of the catalog as JSON
  /// (`describeCatalog`) instead of exporting.
  final String? describe;

  /// A screen JSON document to check against the catalog instead of
  /// exporting.
  final String? validate;

  /// Whether the command only describes the catalog or validates a
  /// document ([describe], [validate]), without exporting the screens.
  bool get inspects => describe != null || validate != null;
}

/// Invalid command line; the CLI prints [message] and exits with 64.
final class ExportUsageException implements Exception {
  /// Creates the exception with [message].
  ExportUsageException(this.message);

  /// What is wrong with the command line.
  final String message;

  @override
  String toString() => message;
}

/// Parses [args]; throws [ExportUsageException] on an invalid command line.
ExportOptions parseExportOptions(List<String> args) {
  var out = 'build/trama';
  String? previous;
  int? keep;
  final keepFor = <String>[];
  var requireCompatible = false;
  var check = false;
  var watch = false;
  var help = false;
  final capabilities = <String>[];
  String? summary;
  String? schema;
  String? manifestSchema;
  String? capabilitiesSchema;
  String? report;
  var dryRun = false;
  var sourceMaps = true;
  String? formSchemas;
  String? describe;
  String? validate;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    final equals = arg.indexOf('=');
    final name = arg.startsWith('--') && equals > 0
        ? arg.substring(0, equals)
        : arg;
    final inline = name == arg ? null : arg.substring(equals + 1);
    String value() {
      if (inline != null) {
        if (inline.isEmpty) {
          throw ExportUsageException('$name needs a value');
        }
        return inline;
      }
      if (i + 1 >= args.length || args[i + 1].startsWith('--')) {
        throw ExportUsageException('$name needs a value');
      }
      return args[++i];
    }

    List<String> files() {
      final files = [
        for (final part in value().split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];
      if (files.isEmpty) throw ExportUsageException('$name needs a value');
      return files;
    }

    switch (name) {
      case '--out':
        out = value();
      case '--previous':
        previous = value();
      case '--keep':
        final text = value();
        final parsed = int.tryParse(text);
        if (parsed == null || parsed < 1) {
          throw ExportUsageException(
            '--keep expects an integer greater than zero and got "$text"',
          );
        }
        keep = parsed;
      case '--keep-for':
        keepFor.addAll(files());
      case '--capabilities':
        capabilities.addAll(files());
      case '--summary':
        summary = value();
      case '--schema':
        schema = value();
      case '--manifest-schema':
        manifestSchema = value();
      case '--capabilities-schema':
        capabilitiesSchema = value();
      case '--report':
        report = value();
      case '--form-schemas':
        formSchemas = value();
      case '--describe':
        describe = value();
      case '--validate':
        validate = value();
      case '--dry-run' when inline == null:
        dryRun = true;
      case '--no-source-map' when inline == null:
        sourceMaps = false;
      case '--require-compatible' when inline == null:
        requireCompatible = true;
      case '--check' when inline == null:
        check = true;
      case '--watch' when inline == null:
        watch = true;
      case '--help' || '-h' when inline == null:
        help = true;
      default:
        throw ExportUsageException(
          'unknown option "$arg"; see trama export --help',
        );
    }
  }
  if (watch && check) {
    throw ExportUsageException('--watch cannot be combined with --check');
  }
  if (dryRun && (check || watch)) {
    throw ExportUsageException(
      '--dry-run cannot be combined with ${check ? '--check' : '--watch'}',
    );
  }
  if ((describe != null || validate != null) && (check || watch || dryRun)) {
    throw ExportUsageException(
      '${describe != null ? '--describe' : '--validate'} does not export; '
      'it cannot be combined with --check, --dry-run or --watch',
    );
  }
  if (keep != null && keepFor.isNotEmpty) {
    throw ExportUsageException(
      '--keep cannot be combined with --keep-for, which keeps exactly the '
      'candidates the listed app versions open',
    );
  }
  if (keepFor.isNotEmpty && previous == null) {
    throw ExportUsageException(
      '--keep-for needs --previous, the manifest whose candidates it keeps',
    );
  }
  if (requireCompatible && capabilities.isEmpty && keepFor.isEmpty) {
    throw ExportUsageException(
      '--require-compatible needs the app versions in --capabilities or '
      '--keep-for',
    );
  }
  return ExportOptions(
    out: out,
    previous: previous,
    keep: keep ?? 5,
    keepFor: keepFor,
    check: check,
    watch: watch,
    help: help,
    capabilities: capabilities,
    requireCompatible: requireCompatible,
    summary: summary,
    schema: schema,
    manifestSchema: manifestSchema,
    capabilitiesSchema: capabilitiesSchema,
    report: report,
    dryRun: dryRun,
    sourceMaps: sourceMaps,
    formSchemas: formSchemas,
    describe: describe,
    validate: validate,
  );
}
