/// Contracts of Tramarket, an invented grocery delivery marketplace: what
/// its screens may use from the app besides the basic catalog of trama.
///
/// The screens package exports against [marketCatalog]; the app registers
/// one implementation for every spec here.
library;

import 'package:trama/trama.dart';

/// The product tile of the design system: a colored thumbnail, the name,
/// the price and an add button. Built by the app with its own widgets.
const productCard = ComponentSpec(
  'market.productCard',
  props: {
    'title': Prop(PropType.string, required: true),
    'price': Prop(PropType.integer, required: true),
    'unit': Prop(PropType.string),
    'badge': Prop(PropType.string),
    'color': Prop(PropType.color),
  },
  events: {'tap', 'add'},
);

/// How long a delivery takes, as a chip with a clock. App 2.0 added it, so
/// app 1.0 opens the older candidate of the screens that use it.
const deliveryEta = ComponentSpec(
  'market.deliveryEta',
  props: {
    'minutes': Prop(PropType.integer, required: true),
    'express': Prop(PropType.boolean),
  },
);

/// A native map of the store and the delivery address, painted by the
/// app. A trama screen hosting a native component.
const mapPreview = ComponentSpec(
  'market.mapPreview',
  props: {
    'label': Prop(PropType.string, required: true),
    'distanceKm': Prop(PropType.number),
  },
  events: {'tap'},
);

/// Shows a short message at the bottom of the screen.
const showToast = ActionSpec(
  'market.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

/// Keeps the session of the signed-in user in the app. The screen hands the
/// token over; from then on the app adds it to every request.
const signIn = ActionSpec(
  'market.signIn',
  args: {
    'token': Prop(PropType.string, required: true),
    'user': Prop(PropType.map, required: true),
  },
);

/// Forgets the session and goes back to the login screen.
const signOut = ActionSpec('market.signOut');

/// Formats an amount in cents as a price, as `$12.50`.
const formatMoney = FunctionSpec('market.money', minArgs: 1, maxArgs: 1);

/// The REST API of the marketplace. Screens name relative paths only.
const marketApi = ServiceSpec('market.api', timeout: Duration(seconds: 8));

/// Everything above, for the export of the screens.
final marketCatalog = TramaCatalog(
  components: const [productCard, deliveryEta, mapPreview],
  actions: const [showToast, signIn, signOut],
  functions: const [formatMoney],
  services: const [marketApi],
);
