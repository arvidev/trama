import 'package:trama_core/trama.dart';

import 'catalog/icons.g.dart';
import 'catalog/specs.g.dart';
import 'material_actions.dart';

/// Every component of `package:trama` in a list: the specs written by the
/// generator (`textSpec`, `containerSpec`, `filledButtonSpec`...) plus the
/// core `deferSpec`, `builderChildSpec` and `hostSlotSpec`. An app without
/// `trama_components` registers them with builders of its own:
///
/// ```dart
/// for (final spec in basicComponentSpecs) {
///   registry.component(ComponentDefinition(spec, builders[spec.name]!));
/// }
/// ```
const basicComponentSpecs = <ComponentSpec>[
  ...generatedSpecs,
  deferSpec,
  builderChildSpec,
  hostSlotSpec,
];

/// The components of `package:trama`, `defer`, `builderChild`,
/// `hostSlot`, the built-in functions, the SDK effects (`fetch` and the
/// navigation), the Material actions ([materialActionSpecs]: `showDialog`,
/// `showModalBottomSheet`, the snack bar ones and the date and time
/// pickers) and the
/// names of the Material icons ([materialIconNames]): what every screen may
/// use without declaring it.
///
/// Its names have no dot, and the `NamePolicy` reserves them for these
/// very specs. Merge it with the catalog of your design system to validate
/// documents:
///
/// ```dart
/// tramaValidate(document, TramaCatalog.merge([basicCatalog, catalog]));
/// ```
final TramaCatalog basicCatalog = TramaCatalog(
  components: basicComponentSpecs,
  actions: [...sdkActionSpecs, ...materialActionSpecs],
  functions: coreFunctionSpecs,
  icons: materialIconNames,
);
