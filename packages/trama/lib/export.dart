/// Export of DSL screens to JSON files and a manifest, validating them
/// against the [basicCatalog]; what `trama export` (the executable of
/// `trama_cli`) runs for a screens package that depends on `trama`. It uses
/// `dart:io`; only the generated export script, tools and tests import it.
///
/// It re-exports `package:trama_core/export.dart` with its own [runExport],
/// which merges the catalog of each module with the [basicCatalog] instead
/// of the core one, and adds [planModule], the same planning in memory.
/// An [ExportPlanner] made by hand takes `base: basicCatalog` for the same
/// result:
///
/// ```dart
/// final plan = ExportPlanner(
///   ShopModule(),
///   base: basicCatalog,
///   package: 'shop_screens',
/// ).plan();
/// ```
library;

import 'package:trama_core/export.dart' as core;
import 'package:trama_core/trama.dart';
import 'package:trama_core/widgets.dart' show TramaModule;

import 'src/catalog.dart';

export 'package:trama_core/export.dart' hide runExport;

export 'src/catalog.dart' show basicCatalog;

/// The `runExport` of `package:trama_core/export.dart` over the
/// [basicCatalog]: exports the screens of [modules] as [args] say and
/// returns the exit code (0 success, 1 output out of date with `--check`,
/// 2 invalid screen, 3 an app version lost a screen with
/// `--require-compatible`, 64 usage error). [declared] are the classes
/// `trama export` found in `lib/` (see [core.DeclaredClass]).
///
/// ```dart
/// import 'dart:io';
///
/// import 'package:shop_screens/shop_module.dart' as i0;
/// import 'package:trama/export.dart';
///
/// Future<void> main(List<String> args) async {
///   exitCode = await runExport(args, [i0.ShopModule()], declared: [
///     DeclaredClass.module('lib/shop_module.dart', 'ShopModule',
///         type: i0.ShopModule),
///   ], package: 'shop_screens');
/// }
/// ```
Future<int> runExport(
  List<String> args,
  List<TramaModule> modules, {
  List<core.DeclaredClass> declared = const [],
  String? package,
  Map<String, String> packages = const {},
  StringSink? output,
  StringSink? diagnostics,
}) => core.runExport(
  args,
  modules,
  declared: declared,
  base: basicCatalog,
  package: package,
  packages: packages,
  output: output,
  diagnostics: diagnostics,
);

/// Plans the export of [module] over the [basicCatalog], in memory, as
/// `trama export` does: every screen generated, validated and hashed. For
/// tests of a screens package:
///
/// ```dart
/// final plan = planModule(ShopModule());
/// expect(plan.diagnostics, isEmpty);
///
/// // One screen alone, with the TestModule of package:trama/testing.dart:
/// final one = planModule(TestModule('shop', [CounterScreen()]));
/// ```
core.ExportPlan planModule(
  TramaModule module, {
  List<core.DeclaredClass> declared = const [],
  String? package,
  Manifest? previous,
  bool sourceMaps = false,
}) => core.ExportPlanner(
  module,
  base: basicCatalog,
  declared: declared,
  package: package,
).plan(previous: previous, sourceMaps: sourceMaps);
