/// The DSL of the contracts of Tramarket: the components and actions of
/// `contracts.dart` and the functions the screens write with.
library;

import 'package:trama/widgets.dart';

import 'contracts.dart';

export 'contracts.dart';

/// [cents] formatted as a price.
Expr<String> money(Value<num?> cents) => invoke(formatMoney.name, [cents]);
