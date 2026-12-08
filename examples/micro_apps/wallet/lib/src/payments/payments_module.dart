import 'package:trama/widgets.dart';

import 'send_screen.dart';

/// Payments, a second module of the wallet package, in the namespace
/// `payments`. It lives under `src/`, away from the other module: a
/// package may have any number of modules, anywhere in `lib/`.
final class PaymentsModule extends TramaModule {
  @override
  String get namespace => 'payments';

  @override
  List<Screen> get screens => [SendScreen()];
}
