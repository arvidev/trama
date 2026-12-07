/// The back end of the Tramarket reference app.
///
/// [MarketBackend] and [ScreenStore] are pure Dart: the tests of the
/// screens and the widget tests of the app run them in memory.
/// [MarketServer] puts them behind `dart:io` for the Docker image.
library;

export 'src/backend.dart';
export 'src/catalog_data.dart' show categories, products;
export 'src/negotiation.dart';
export 'src/screen_store.dart';
