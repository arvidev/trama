import 'catalog.dart';
import 'core_function_specs.dart';
import 'prop_type.dart';
import 'sdk_action_specs.dart';
import 'specs.dart';

/// `defer`: a part of the screen loaded later, from the screen id in
/// `source`, opened with `params`; slots `placeholder` (while loading) and
/// `error`. The app resolves it with a `DeferResolver` (by default the
/// `RepositoryDeferResolver`).
///
/// ```json
/// {"type": "defer", "source": "promo/banner", "params": {"user": {"$": "env.user"}}}
/// ```
const deferSpec = ComponentSpec(
  'defer',
  props: {
    'source': Prop(PropType.string, required: true),
    'params': Prop(PropType.map),
  },
  slots: {'placeholder', 'error'},
);

/// `builderChild`: inside a slot filled by a builder of Flutter (the
/// `loading` of `image`, from its `loadingBuilder`), the `child` widget the
/// builder got. Outside such a slot it shows nothing.
///
/// ```json
/// {"type": "image", "variant": "network", "src": "https://cdn.example.com/p.png",
///  "slots": {"loading": {"type": "builderChild", "if": "loadingProgress == null"}}}
/// ```
const builderChildSpec = ComponentSpec('builderChild');

/// `hostSlot`: a place of the screen the page that shows it fills with a
/// widget of its own, by `name` (`TramaView(hostSlots: {'promo': ...})` in
/// Flutter). The child is shown when the page does not fill the slot, so
/// the screen still works alone and in other apps.
///
/// ```json
/// {"type": "hostSlot", "name": "promo",
///  "children": [{"type": "text", "data": "No offers today"}]}
/// ```
const hostSlotSpec = ComponentSpec(
  'hostSlot',
  props: {'name': Prop(PropType.string, required: true)},
  children: ChildPolicy.one,
);

/// What the core itself offers to every screen: `defer`, `builderChild`,
/// `hostSlot`, the built-in functions and the SDK effects (`fetch`,
/// navigation and the feeds).
///
/// Its names have no dot, and the default `NamePolicy` reserves them for
/// these very specs. The `basicCatalog` of `package:trama` adds the basic
/// components to it.
final TramaCatalog coreCatalog = TramaCatalog(
  components: const [deferSpec, builderChildSpec, hostSlotSpec],
  actions: sdkActionSpecs,
  functions: coreFunctionSpecs,
);
