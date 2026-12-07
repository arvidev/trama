import 'specs.dart';

/// The contracts of the components, actions, functions and services one
/// side knows: the app (what it registered) or the screens (what they may
/// use).
///
/// - **Screens side.** The `lib/catalog.dart` of a screens package declares
///   `final catalog = TramaCatalog(...)` with the specs of its design
///   system; the export merges it with `basicCatalog`, validates every
///   screen against it and writes the versions into `requires`.
/// - **App side.** `TramaRegistry.catalog` holds what the app registered;
///   `Capabilities.of(catalog)` is what the app can open.
///
/// ```dart
/// final catalog = TramaCatalog.merge([
///   basicCatalog,
///   TramaCatalog(
///     components: const [productCard],
///     actions: const [pay],
///     functions: const [money],
///     services: const [orders],
///   ),
/// ]);
/// tramaValidate(document, catalog);
/// ```
final class TramaCatalog {
  /// Creates a catalog; a name that appears twice is an [ArgumentError].
  TramaCatalog({
    List<ComponentSpec> components = const [],
    List<ActionSpec> actions = const [],
    List<FunctionSpec> functions = const [],
    List<ServiceSpec> services = const [],
    Iterable<String> icons = const [],
  }) : components = _index('component', components, (spec) => spec.name),
       actions = _index('action', actions, (spec) => spec.name),
       functions = _index('function', functions, (spec) => spec.name),
       services = _index('service', services, (spec) => spec.name),
       icons = Set.unmodifiable(icons);

  /// One catalog with the specs of all [parts]; a repeated name is an
  /// [ArgumentError].
  factory TramaCatalog.merge(List<TramaCatalog> parts) => TramaCatalog(
    components: [for (final part in parts) ...part.components.values],
    actions: [for (final part in parts) ...part.actions.values],
    functions: [for (final part in parts) ...part.functions.values],
    services: [for (final part in parts) ...part.services.values],
    icons: [for (final part in parts) ...part.icons],
  );

  /// Component specs by name.
  final Map<String, ComponentSpec> components;

  /// Action specs by name.
  final Map<String, ActionSpec> actions;

  /// Function specs by name.
  final Map<String, FunctionSpec> functions;

  /// Service specs by name.
  final Map<String, ServiceSpec> services;

  /// The names of the icons of the registered icon sets, such as
  /// `refresh` or `brand.logo`. A constant icon prop with another name is
  /// a warning (`unknown-icon`); with no icons at all, names are not
  /// checked.
  final Set<String> icons;

  static Map<String, T> _index<T>(
    String kind,
    List<T> specs,
    String Function(T spec) nameOf,
  ) {
    final index = <String, T>{};
    for (final spec in specs) {
      final name = nameOf(spec);
      if (index.containsKey(name)) {
        throw ArgumentError.value(
          name,
          'name',
          '$kind "$name" appears twice in the catalog',
        );
      }
      index[name] = spec;
    }
    return Map.unmodifiable(index);
  }
}
