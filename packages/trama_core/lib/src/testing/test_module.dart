import '../author/author.dart';
import '../domain/contract/catalog.dart';
import '../domain/contract/validator.dart';

/// A [TramaModule] made of the [screens] it is given, for tests that
/// export or check a single screen (or a few) without writing a module
/// class:
///
/// ```dart
/// final plan = ExportPlanner(
///   TestModule('shop', [CounterScreen()]),
///   base: basicCatalog,
/// ).plan();
/// expect(plan.diagnostics, isEmpty);
/// ```
///
/// The screens are created before the export runs, so their source maps
/// have no line for the screen itself; a module class has.
final class TestModule extends TramaModule {
  /// A module of [namespace] with [screens], validated against [catalog]
  /// (empty by default) and [validators].
  TestModule(
    this.namespace,
    this.screens, {
    TramaCatalog? catalog,
    this.validators = const [],
  }) : catalog = catalog ?? TramaCatalog();

  @override
  final String namespace;

  @override
  final List<Screen> screens;

  @override
  final TramaCatalog catalog;

  @override
  final List<TramaValidator> validators;
}
