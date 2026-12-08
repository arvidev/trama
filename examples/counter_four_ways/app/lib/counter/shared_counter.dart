import 'package:flutter/foundation.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The one count of the app.
///
/// It lives in a [TramaSharedState] under the key `count`. The Flutter
/// pages read and change it here; the trama screens reach the same [state]
/// through the `TramaSharedScope` of the app, because they list `count` in
/// their `shared` states. A change on either side shows on every screen.
final class SharedCounter {
  /// The state key of the count, the name the trama screens share.
  static const key = 'count';

  /// The shared state the trama screens open with.
  final TramaSharedState state = TramaSharedState({key: 0});

  /// The current count.
  int get value => switch (state.read(key)) {
    final int count => count,
    _ => 0,
  };

  /// Notifies whenever the count changes, from Flutter or from trama.
  Listenable get changes => state.watch(key);

  /// Adds one to the count.
  void increment() => state.write(key, value + 1);
}
