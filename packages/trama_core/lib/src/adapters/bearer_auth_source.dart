import 'dart:async';

import '../application/ports/source.dart';

/// A [TramaSource] for a back end that requires a token: every read asks
/// [token] for the current one and sends it as
/// `authorization: Bearer <token>` in the request metadata, which an HTTP
/// source sends as a request header.
///
/// When the server answers `401` ([SourceUnauthorized], or whatever
/// [isUnauthorized] accepts), [onUnauthorized] runs once (refresh the
/// token, or sign the user out) and the read is tried once more with the
/// token [token] gives then. A second `401` reaches the repository as any
/// other failed read: the cache, then the bundled copy, answer instead,
/// and the error is in `LoadAttempt.error`. Concurrent reads that get a
/// `401` share a single [onUnauthorized] call.
///
/// ```dart
/// final registry = (TramaWidgets()..use(coreWidgets)).freeze();
/// final trama = TramaFlutter(
///   registry: registry,
///   remote: BearerAuthSource(
///     CapabilitiesHeader(
///       HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
///       registry.capabilities,
///     ),
///     token: () => auth.accessToken,
///     onUnauthorized: auth.refresh,
///   ),
/// );
/// ```
///
/// It composes with `CapabilitiesHeader` in either order: each adds its
/// own entry to the metadata and keeps the others.
///
/// The token only goes into the metadata of the request handed to
/// [source]: it never reaches the observers, the logs, the errors
/// ([SourceUnauthorized] carries only the path) or the cache, which keeps
/// the bytes and the `ETag` of the response. Without a token ([token]
/// gives `null` or an empty string), the request goes without the header.
///
/// The token goes with the reads of the screen files too. When they are
/// served by a public CDN, which caches them once for every user, let the
/// back end redirect those reads, or use a source that sends the files to
/// the CDN without the token.
final class BearerAuthSource implements TramaSource {
  /// Reads from [source], adding the token [token] gives to every request.
  BearerAuthSource(
    this.source, {
    required this.token,
    this.onUnauthorized,
    this.header = defaultHeader,
    this.scheme = defaultScheme,
    bool Function(Object error)? isUnauthorized,
  }) : isUnauthorized = isUnauthorized ?? _isSourceUnauthorized;

  /// The header name used when none is given.
  static const defaultHeader = 'authorization';

  /// The scheme used when none is given.
  static const defaultScheme = 'Bearer';

  /// Where the reads go.
  final TramaSource source;

  /// The current token, asked before every read; `null` or empty sends no
  /// header.
  final FutureOr<String?> Function() token;

  /// Runs after a read answered `401` and before it is tried again: refresh
  /// the token here. When it throws, the read fails with the `401`.
  final FutureOr<void> Function()? onUnauthorized;

  /// The metadata key (the request header) that carries the token.
  final String header;

  /// What goes before the token in the header value, followed by a space;
  /// an empty scheme sends the token alone.
  final String scheme;

  /// Whether an error thrown by [source] is a `401`; by default, whether
  /// it is a [SourceUnauthorized].
  final bool Function(Object error) isUnauthorized;

  Future<void>? _refreshing;

  static bool _isSourceUnauthorized(Object error) =>
      error is SourceUnauthorized;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    try {
      return await source.read(await _authorized(request));
    } catch (error, stackTrace) {
      if (!isUnauthorized(error)) rethrow;
      try {
        await _refresh();
      } catch (_) {
        // The refresh failed: the read fails with the 401 it got.
        Error.throwWithStackTrace(error, stackTrace);
      }
    }
    return source.read(await _authorized(request));
  }

  Future<SourceRequest> _authorized(SourceRequest request) async {
    final current = await token();
    final metadata = {
      for (final MapEntry(:key, :value) in request.metadata.entries)
        if (key.toLowerCase() != header.toLowerCase()) key: value,
    };
    if (current != null && current.isNotEmpty) {
      metadata[header] = scheme.isEmpty ? current : '$scheme $current';
    }
    return request.copyWith(metadata: metadata);
  }

  /// Runs [onUnauthorized], one call for every read waiting on it.
  Future<void> _refresh() {
    final hook = onUnauthorized;
    if (hook == null) return Future.value();
    return _refreshing ??= Future.sync(hook).whenComplete(() {
      _refreshing = null;
    });
  }
}
