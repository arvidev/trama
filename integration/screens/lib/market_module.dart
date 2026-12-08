import 'package:market_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'account/login_screen.dart';
import 'account/profile_card_screen.dart';
import 'cart/cart_screen.dart';
import 'cart/checkout_screen.dart';
import 'catalog/catalog_screen.dart';
import 'catalog/product_screen.dart';
import 'feedback/feedback_screen.dart';
import 'home/home_banner_screen.dart';
import 'home/home_recommendations_screen.dart';
import 'home/home_screen.dart';
import 'orders/order_detail_screen.dart';
import 'orders/orders_screen.dart';

/// The screens of Tramarket, in the namespace `market`, checked against the
/// contracts of the app. They live in the folders of their features
/// (`account/`, `cart/`, `catalog/`, `home/`, `orders/`, `feedback/`);
/// `trama export` finds this module anywhere in `lib/`.
final class MarketModule extends TramaModule {
  @override
  String get namespace => 'market';

  @override
  TramaCatalog get catalog => marketCatalog;

  @override
  List<Screen> get screens => [
    CartScreen(),
    CatalogScreen(),
    CheckoutScreen(),
    FeedbackScreen(),
    HomeScreen(),
    HomeBannerScreen(),
    HomeRecommendationsScreen(),
    LoginScreen(),
    OrderDetailScreen(),
    OrdersScreen(),
    ProductScreen(),
    ProfileCardScreen(),
  ];
}
