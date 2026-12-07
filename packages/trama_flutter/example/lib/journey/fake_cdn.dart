import 'dart:async';

import 'package:trama_flutter/trama_flutter.dart';

/// A pretend CDN: serves the exported screens with a visible delay, as a
/// download would take.
///
/// trama reads screens through a [TramaSource], a single `read(path)`
/// method. The repository asks it first for `journey/manifest.json` (which
/// screens exist and which file holds each one) and then for the screen
/// file, such as `journey/files/offer.<hash>.json`.
///
/// Here the bytes come from [files], the `assets/trama` folder written by
/// `trama export`, so the example runs offline. A real app
/// replaces this class with a [TramaSource] over its HTTP client; the
/// README of the example shows one over `package:http`.
final class FakeCdn implements TramaSource {
  /// Serves [files] after [latency] on every read. [files] defaults to
  /// `assets/trama`, or to the server of `trama dev` when it runs the app
  /// (`TramaDev.sourceOr`).
  FakeCdn({
    TramaSource? files,
    this.latency = const Duration(milliseconds: 700),
  }) : files = files ?? TramaDev.sourceOr(const AssetSource('assets/trama'));

  /// Where the bytes really come from.
  final TramaSource files;

  /// How long every read takes. Long enough to see the placeholder of the
  /// server screen while it "downloads".
  final Duration latency;

  /// Every path asked for, in order: shows what was downloaded and what
  /// came from the cache instead.
  final List<String> downloads = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    downloads.add(request.path);
    await Future<void>.delayed(latency);
    return files.read(request);
  }
}
