/// Test doubles for the ports, re-exported from
/// `package:trama_core/testing.dart`: [FakeService], [FakeNavigator],
/// [RecordingObserver], [MemoryStorage] and [MapSource]; and
/// [materialPresentations], the Material actions of `package:trama` for a
/// screen opened in a `TramaSession` without Flutter.
///
/// ```dart
/// import 'package:trama/testing.dart';
///
/// final api = FakeService()
///   ..replyJson('GET', '/orders/1', 200, {'status': 'shipped'});
/// ```
library;

export 'package:trama_core/testing.dart';

export 'src/testing/material_presentations.dart' show materialPresentations;
