/// Contracts shared by the screen packages and the app: what the screens may
/// use from the host besides the basic catalog.
library;

import 'package:trama/trama.dart';

/// The product card of the design system, built by the app with its own
/// Material widgets.
const shopCard = ComponentSpec(
  'shop.card',
  props: {
    'title': Prop(PropType.string, required: true),
    'subtitle': Prop(PropType.string),
    'badge': Prop(PropType.string),
  },
  events: {'tap'},
);

/// Shows a short message at the bottom of the screen.
const showToast = ActionSpec(
  'shop.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

/// Formats a number as a price, as `$12.50`.
const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

/// The REST API of the shop. The app registers a `TramaService` under this
/// name; screens only name relative paths such as `/products`.
const shopApi = ServiceSpec('shop.api');

/// Everything above, for the export of the screen packages.
final shopCatalog = TramaCatalog(
  components: const [shopCard],
  actions: const [showToast],
  functions: const [formatMoney],
  services: const [shopApi],
);
