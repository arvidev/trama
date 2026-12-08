import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => const Text('Welcome');
}

/// Its id is outside the namespace of the module that lists it.
final class CartScreen extends Screen {
  CartScreen() : super('purchases/cart');

  @override
  Widget build() => const Text('Cart');
}
