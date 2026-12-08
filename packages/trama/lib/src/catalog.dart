import 'package:trama_core/trama.dart';

import 'material_actions.dart';
import 'nodes/nodes.dart';

/// Every component of `package:trama` in a list: the specs derived from
/// the components written as classes ([basicNodes], with [specOf], as
/// `specOf(Container.fromJson)` and `specOf(Row.fromJson)`) plus the core
/// `deferSpec`, `builderChildSpec` and `hostSlotSpec`. An app without
/// `trama_components` registers each class of [basicNodes] with a builder
/// of its own (`registry.node(t.Text.fromJson, const BrandTextBuilder())`).
final List<ComponentSpec> basicComponentSpecs = List.unmodifiable(
  <ComponentSpec>[
    for (final decode in basicNodes) specOf(decode),
    deferSpec,
    builderChildSpec,
    hostSlotSpec,
  ],
);

/// The components of `package:trama`, `defer`, `builderChild`,
/// `hostSlot`, the built-in functions, the SDK effects (`fetch` and the
/// navigation), the Material actions ([materialActionSpecs]: `showDialog`,
/// `showModalBottomSheet`, the snack bar ones and the date and time
/// pickers): what every screen may use without declaring it.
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
);
