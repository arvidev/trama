import 'dart:async';

import 'package:trama_flutter/trama_flutter.dart';

/// Thrown by [SimulatedRemote] while it is offline.
final class RemoteOffline implements Exception {
  /// Creates the error for [path].
  const RemoteOffline(this.path);

  /// The path that was asked for.
  final String path;

  @override
  String toString() => 'RemoteOffline: $path';
}

/// Plays the CDN of the screens over another [TramaSource] (the exported
/// `assets/trama` folder in the app): it can be slow and it can go offline,
/// so the cache and the bundled fallback can be seen working.
///
/// A real app reads the CDN with its HTTP client in a `TramaSource` of its
/// own.
final class SimulatedRemote implements TramaSource {
  /// Serves [inner] after [latency].
  SimulatedRemote(this.inner, {this.latency = Duration.zero});

  /// Where the files really come from.
  final TramaSource inner;

  /// How long every read takes.
  Duration latency;

  /// While false, every read fails with [RemoteOffline].
  bool online = true;

  /// The paths read, in order, including the failed ones.
  final List<String> reads = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    reads.add(request.path);
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!online) throw RemoteOffline(request.path);
    return inner.read(request);
  }
}
