/// Test doubles for the ports, to test screens and extensions without a
/// network, a navigator or Flutter: [FakeService], [FakeNavigator],
/// [RecordingObserver], [MemoryStorage] and [MapSource]; and [TestModule],
/// a module made of the screens it is given, to export one screen alone.
///
/// ```dart
/// final api = FakeService()
///   ..replyJson('GET', '/orders/1', 200, {'status': 'shipped'});
/// final navigator = FakeNavigator({'shop/confirm': true});
/// final registry = (TramaRegistry<void>()
///       ..use(sdkActions)
///       ..service(const ServiceSpec('shop.orders'), api))
///     .freeze();
/// final session = TramaSession(
///   document: document,
///   actions: registry.actions,
///   extensions: registry.extensions,
/// );
/// await session.start(context: navigator.context);
/// expect(api.requests.single.path, '/orders/1');
/// ```
library;

export 'src/adapters/map_source.dart';
export 'src/adapters/memory_storage.dart';
export 'src/testing/fakes.dart';
export 'src/testing/test_module.dart';
