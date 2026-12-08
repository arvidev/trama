# trama_lint example

Add the plugin to a package of trama screens:

```yaml
# pubspec.yaml
dev_dependencies:
  trama_lint: ^0.0.3
```

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Restart the analysis server. In this screen, `count == 0` compares the Dart
objects while the screen is generated instead of the values on the device,
so `avoid_expr_equality` reports it, and its quick fix writes `.eq(...)`:

```dart
import 'package:trama/widgets.dart';

final class CartScreen extends Screen {
  CartScreen() : super('shop/cart');

  late final count = state('count', 0);

  @override
  Widget build() => Visibility(
    visible: count == 0, // avoid_expr_equality
    child: const Text('Your cart is empty'),
  );
}
```

After the fix:

```dart
  @override
  Widget build() => Visibility(
    visible: count.eq(const .literal(0)),
    child: const Text('Your cart is empty'),
  );
```

Every rule, with a bad and a good example, is in the
[lint reference](https://trama.arvidev.com/docs/tools/lint/).
