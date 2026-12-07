import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:trama_core/trama.dart';

/// [TramaSource] over an [AssetBundle]: `ns/manifest.json` is read from the
/// asset `<root>/ns/manifest.json`.
///
/// Use it as the `bundled` source of the screens shipped with the app, or
/// as the `remote` one when every screen is an asset. A missing asset
/// throws [SourceNotFound].
///
/// Copy the output of `trama export` into the app and list each
/// namespace folder in `pubspec.yaml` (the `files/` folder too: Flutter
/// does not include subfolders):
///
/// ```yaml
/// flutter:
///   assets:
///     - assets/trama/shop/
///     - assets/trama/shop/files/
/// ```
///
/// ```dart
/// TramaFlutter(
///   registry: registry,
///   remote: CdnSource(client),
///   bundled: const AssetSource('assets/trama'),
/// )
/// ```
final class AssetSource implements TramaSource {
  /// Creates the source under [root] (as `assets/trama`), in [bundle] or,
  /// when it is `null`, in [rootBundle].
  const AssetSource(this.root, {this.bundle});

  /// The asset folder that holds one folder per namespace.
  final String root;

  /// The bundle to read from; `null` means [rootBundle].
  final AssetBundle? bundle;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final key = root.isEmpty ? request.path : '$root/${request.path}';
    final ByteData data;
    try {
      data = await (bundle ?? rootBundle).load(key);
    } on FlutterError {
      throw SourceNotFound(request.path);
    }
    return SourceResponse(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      metadata: {'asset': key},
    );
  }
}
