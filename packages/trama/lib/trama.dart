/// The component contracts of trama, on top of `package:trama_core`.
///
/// This library re-exports `package:trama_core/trama.dart` (documents,
/// contracts, registry, session, loading, validation, manifest, ports and
/// adapters) and adds the [basicCatalog]: the [ComponentSpec] of each
/// component, with the names of Flutter (`textSpec`, `containerSpec`,
/// `filledButtonSpec`, `textFieldSpec`...), plus what the core offers
/// (`defer`, `builderChild`, the built-in functions and the SDK effects),
/// the Material actions ([MaterialActionSpecs]: `showDialog`,
/// `showModalBottomSheet`, the snack bar ones and the date and time
/// pickers) and the names of the Material icons ([materialIconNames]).
///
/// The specs and the DSL classes are written by `tool/catalog_gen` from
/// the constructors of the Flutter SDK, so types, props and events keep
/// the names of Flutter: `Container` is `container`, `mainAxisAlignment`
/// keeps its name and `onPressed` is the event `pressed`.
///
/// The same specs are used on both sides: the screens package writes nodes
/// against them (`package:trama/widgets.dart`) and the app registers them
/// with its builders (`trama_components`, or a design system of its own):
///
/// ```dart
/// final registry = (TramaRegistry<void>()
///       ..use(coreFunctions)
///       ..use(sdkActions)
///       ..reserve(basicCatalog)
///       ..component(const ComponentDefinition(textSpec, null)))
///     .freeze();
/// tramaValidate(document, TramaCatalog.merge([basicCatalog, catalog]));
/// ```
///
/// ## Which library
///
/// | Library | For |
/// |---|---|
/// | `package:trama/trama.dart` | apps and servers: everything of `package:trama_core/trama.dart` plus the basic catalog |
/// | `package:trama/widgets.dart` | screens packages: the authoring DSL with the basic components |
/// | `package:trama/export.dart` | the export script and tools, validating against the basic catalog |
/// | `package:trama/testing.dart` | tests: the fakes of `package:trama_core/testing.dart` |
library;

export 'package:trama_core/trama.dart';

export 'src/catalog.dart';
export 'src/catalog/icons.g.dart' show materialIconNames;
export 'src/catalog/specs.g.dart';
export 'src/material_actions.dart';
