/// Export of DSL screens to JSON files and a manifest; what `trama export`
/// (the executable of `trama_cli`) runs. It uses `dart:io`; only the
/// generated export script, tools and tests import it.
///
/// The planning is pure ([ExportPlanner] → [ExportPlan]): every screen is
/// generated twice, validated against the catalog, hashed and listed in
/// the [Manifest]. Writing goes through the [ExportOutput] port
/// ([FileSystemOutput] on disk, [MemoryExportOutput] in tests) with
/// [writeExport] or [checkExport]; [runExport] wires them to the command
/// line: `trama export` scans `lib/` for the `TramaModule`s and `Screen`s
/// of the package, generates a script that imports them and calls it. [parseExportOptions] reads the same command line into
/// [ExportOptions]. [summarize] and [compatibility] produce the reports
/// for pull requests. [formSchemas] gives the JSON Schema of each form of
/// a screen, for backends; [describeCatalog] the contracts of a catalog as
/// JSON and [diagnosticCodes] what each problem code means, for tools and
/// agents.
///
/// ```dart
/// final plan = ExportPlanner(ShopModule(), package: 'shop_screens').plan();
/// for (final diagnostic in plan.diagnostics) {
///   print(diagnostic.format());
/// }
/// final output = MemoryExportOutput();
/// writeExport(plan, output, 'memory');
/// print(output.files.keys); // files/home.<hash>.json, manifest.json
/// ```
library;

export 'src/domain/support/sha256.dart' show sha256;
export 'src/export/canonical.dart' show canonicalJson;
export 'src/export/codes.dart'
    show DiagnosticCode, diagnosticCodes, explainDiagnostic;
export 'src/export/compat_schema.dart'
    show capabilitiesJsonSchema, formatJsonSchema, manifestJsonSchema;
export 'src/export/describe.dart'
    show describeCatalog, formatCatalogDescription;
export 'src/export/file_system_output.dart' show FileSystemOutput;
export 'src/export/form_schema.dart' show FormSchema, formSchemas;
export 'src/export/options.dart'
    show ExportOptions, ExportUsageException, exportUsage, parseExportOptions;
export 'src/export/output.dart'
    show
        ExportCheck,
        ExportOutput,
        ExportWrite,
        MemoryExportOutput,
        checkExport,
        existingManifest,
        writeExport;
export 'src/export/planner.dart'
    show
        DeclaredClass,
        ExportDiagnostic,
        ExportPlan,
        ExportPlanner,
        PlannedScreen,
        RepeatedSubtree,
        SubtreeKind,
        moduleCatalog,
        packageCatalog,
        repeatedSubtreeBytes,
        repeatedSubtrees,
        screenSizeWarning,
        unlistedScreens;
export 'src/export/report.dart'
    show
        AppVersion,
        CompatibilityCell,
        CompatibilityLoss,
        ExportSummary,
        compatibility,
        compatibilityLines,
        compatibilityLosses,
        requirementLabels,
        summarize;
export 'src/export/run.dart' show runExport;
export 'src/export/schema.dart' show formatCatalogSchema, generateCatalogSchema;
export 'src/export/watch.dart' show ExportWatcher;
