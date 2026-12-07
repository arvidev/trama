import '../application/ports/source.dart';
import '../domain/manifest/capabilities.dart';

/// A [TramaSource] that tells the server what the app opens: every
/// manifest read carries the [Capabilities.hash] of the app in the
/// [header] metadata, which an HTTP source sends as a request header.
///
/// For apps whose back end chooses the screens: the server keeps the
/// capabilities file of each released version indexed by its hash, finds
/// the one the app sent and answers with `manifest.select(capabilities)`,
/// so each app version only sees the candidates it opens. A hash the
/// server does not know gets the whole manifest, and the app picks the
/// candidate itself, as without the header.
///
/// ```dart
/// final registry = (TramaWidgets()..use(coreWidgets)).freeze();
/// final trama = TramaFlutter(
///   registry: registry,
///   remote: CapabilitiesHeader(
///     HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
///     registry.capabilities,
///   ),
/// );
/// ```
///
/// Screen files keep their requests untouched: they are named by their
/// content hash and are the same for every app, so a CDN caches them once.
final class CapabilitiesHeader implements TramaSource {
  /// Reads from [source], adding the hash of [capabilities] to each
  /// manifest request under [header].
  CapabilitiesHeader(
    this.source,
    this.capabilities, {
    this.header = defaultHeader,
  });

  /// The header name used when none is given.
  static const defaultHeader = 'x-trama-capabilities';

  /// Where the reads go.
  final TramaSource source;

  /// What the app opens; usually `registry.capabilities`.
  final Capabilities capabilities;

  /// The metadata key (the request header) that carries the hash.
  final String header;

  @override
  Future<SourceResponse> read(SourceRequest request) {
    if (!request.path.endsWith('manifest.json')) return source.read(request);
    return source.read(
      request.copyWith(
        metadata: {...request.metadata, header: capabilities.hash},
      ),
    );
  }
}
