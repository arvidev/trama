import 'package:trama_core/trama.dart';

import 'hub.dart';
import 'transport.dart';

/// The [TramaSource] of `TramaDev.sourceOr` in debug: reads from the
/// server of `trama dev` and, when the server does not have the path (a
/// namespace of another package) or cannot be reached (`trama dev`
/// stopped), from [fallback].
final class DevSource implements TramaSource {
  /// A source over the server at [server], connecting the [DevHub] to it.
  DevSource(this.server, this.fallback, {DevTransport? transport, DevHub? hub})
    : _transport = transport ?? createDevTransport() {
    (hub ?? DevHub.instance).connect(server, _transport);
  }

  /// The server, as `http://localhost:7357`.
  final Uri server;

  /// Where reads go when the server does not answer them.
  final TramaSource fallback;

  final DevTransport _transport;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final DevResponse response;
    try {
      response = await _transport.get(
        devUri(server, request.path),
        request.metadata,
      );
    } on Object {
      return fallback.read(request);
    }
    if (response.status == 200) {
      return SourceResponse(
        response.bytes,
        metadata: {'trama-dev': '$server'},
      );
    }
    return fallback.read(request);
  }
}
