/// The back end of the Tramarket reference app.
///
/// [MarketBackend] and [ScreenStore] are pure Dart: the tests of the
/// screens and the widget tests of the app run them in memory. The Docker
/// setup puts the backend behind [MarketApiServer] and serves the screens
/// from trama_server (see `package:market_server/http.dart`).
library;

export 'src/backend.dart';
export 'src/catalog_data.dart' show categories, products;
export 'src/screen_store.dart';
