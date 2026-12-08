part of 'author.dart';

/// A module of screens: the [screens] of one [namespace], the [catalog]
/// they are validated against and the extra [validators] of the export.
///
/// `trama export` (and `trama dev`, `trama check` and the tools of `trama
/// mcp`) scans the whole `lib/` of the package for the classes that extend
/// [TramaModule], creates each one with its constructor without arguments
/// and exports its screens to `<out>/<namespace>/`. A package may have
/// several modules, each with its own namespace; screens and modules may
/// live in any folder.
///
/// ```dart
/// final class ShopModule extends TramaModule {
///   @override
///   String get namespace => 'shop';
///
///   @override
///   TramaCatalog get catalog => shopCatalog;
///
///   @override
///   List<Screen> get screens => [HomeScreen(), CartScreen()];
/// }
/// ```
///
/// Every screen id starts with `'$namespace/'`, and no two screens share an
/// id; the export reports both as errors. A class that extends [Screen] and
/// that no module lists is an error of `trama export` and `trama check`
/// too: add it to the [screens] of its module (or make it `abstract`).
abstract class TramaModule {
  /// A module; subclasses need a constructor without arguments, which the
  /// export calls.
  const TramaModule();

  /// The namespace of the screens, the first segment of their ids and the
  /// folder of the export (lowercase letters, digits and `_`, starting with
  /// a letter), as `shop`.
  String get namespace;

  /// The contracts the screens may use (components, actions, functions,
  /// services), merged by the export with the basic catalog. Empty by
  /// default: only the basic components.
  TramaCatalog get catalog => TramaCatalog();

  /// Extra rules that run after the protocol validation of each screen of
  /// the module. None by default.
  List<TramaValidator> get validators => const [];

  /// The screens of the module, a new instance of each class:
  /// `[HomeScreen(), CartScreen()]`.
  List<Screen> get screens;

  /// Whether [value] is a valid [namespace].
  static bool isValidNamespace(String value) => _namespace.hasMatch(value);

  static final _namespace = RegExp(r'^[a-z][a-z0-9_]*$');
}
