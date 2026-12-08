/// Planning the export of screens in memory, without `dart:io`: what a
/// base_app linked to its base_sdui runs in debug (`TramaDev.link` of
/// `trama_flutter`) to show the screens as they are saved, with no
/// `trama dev` server.
///
/// It is the pure part of `package:trama_core/export.dart`: [ExportPlanner]
/// turns each [TramaModule] of a [TramaScreens] into an [ExportPlan] (the
/// manifest, the files and the diagnostics), the same way `trama export`
/// does before it writes anything.
///
/// ```dart
/// for (final module in AcmeScreens().modules) {
///   final plan = ExportPlanner(module, base: basicCatalog).plan();
///   print('${plan.namespace}: ${plan.files.keys}');
/// }
/// ```
library;

export 'src/author/author.dart' show TramaModule, TramaScreens;
export 'src/export/planner.dart'
    show ExportDiagnostic, ExportPlan, ExportPlanner, PlannedScreen;
