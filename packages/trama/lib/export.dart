/// Export of DSL screens to JSON files and a manifest, validating them
/// against the [basicCatalog]; what `trama export` (the executable of
/// `trama_cli`) runs for a screens package that depends on `trama`. It uses
/// `dart:io`; only the generated export script, tools and tests import it.
///
/// It re-exports `package:trama_core/export.dart` with its own [runExport],
/// which merges the catalog of the screens package with the [basicCatalog]
/// instead of the core one. An [ExportPlanner] made by hand takes
/// `base: basicCatalog` for the same result:
///
/// ```dart
/// final plan = ExportPlanner(
///   catalog: catalog,
///   base: basicCatalog,
///   package: 'shop_screens',
/// ).plan([ScreenEntry('lib/screens/home.dart', () => home.screen)]);
/// ```
library;

import 'package:trama_core/export.dart' as core;
import 'package:trama_core/trama.dart';

import 'src/catalog.dart';

export 'package:trama_core/export.dart' hide runExport;

export 'src/catalog.dart' show basicCatalog;

/// The `runExport` of `package:trama_core/export.dart` over the
/// [basicCatalog]: exports [entries] as [args] say and returns the exit
/// code (0 success, 1 output out of date with `--check`, 2 invalid screen,
/// 3 an app version lost a screen with `--require-compatible`, 64 usage
/// error). [catalog] is the catalog of the screens package.
///
/// ```dart
/// import 'dart:io';
///
/// import 'package:shop_screens/catalog.dart' as catalog;
/// import 'package:shop_screens/screens/home.dart' as home;
/// import 'package:trama/export.dart';
///
/// Future<void> main(List<String> args) async {
///   exitCode = await runExport(args, [
///     ScreenEntry('lib/screens/home.dart', () => home.screen),
///   ], package: 'shop_screens', catalog: catalog.catalog);
/// }
/// ```
Future<int> runExport(
  List<String> args,
  List<core.ScreenEntry> entries, {
  TramaCatalog? catalog,
  List<TramaValidator> validators = const [],
  String? package,
  StringSink? output,
  StringSink? diagnostics,
}) => core.runExport(
  args,
  entries,
  catalog: catalog,
  base: basicCatalog,
  validators: validators,
  package: package,
  output: output,
  diagnostics: diagnostics,
);
