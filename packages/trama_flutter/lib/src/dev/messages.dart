import 'dart:async';

/// One event of the stream of the server of `trama dev`: its [event] name
/// and its [data] (JSON text).
final class DevMessage {
  /// An event [event] with [data].
  const DevMessage(this.event, this.data);

  /// As `ready`, `change`, `error` or `fixed`.
  final String event;

  /// The `data:` lines, joined by line breaks.
  final String data;
}

/// What a GET to the server answered.
final class DevResponse {
  /// A response with [status] and [bytes].
  const DevResponse(this.status, this.bytes);

  /// The HTTP status.
  final int status;

  /// The body.
  final List<int> bytes;
}

/// How the app talks to the server of `trama dev`: `dart:io` on devices
/// and desktop, `fetch` and `EventSource` on the web.
abstract interface class DevTransport {
  /// GETs [uri].
  Future<DevResponse> get(Uri uri, Map<String, String> headers);

  /// The events of [uri] (Server-Sent Events) while the connection lasts;
  /// the stream ends, or fails, when it drops.
  Stream<DevMessage> events(Uri uri);

  /// Closes every connection.
  void close();
}

/// Reads Server-Sent Events from [lines]: `event:` and `data:` fields, a
/// blank line ends an event, `:` starts a comment.
Stream<DevMessage> parseEvents(Stream<String> lines) {
  var event = 'message';
  final data = <String>[];
  return lines.transform(
    StreamTransformer.fromHandlers(
      handleData: (line, sink) {
        if (line.isEmpty) {
          if (data.isNotEmpty) sink.add(DevMessage(event, data.join('\n')));
          event = 'message';
          data.clear();
          return;
        }
        if (line.startsWith(':')) return;
        final colon = line.indexOf(':');
        final field = colon < 0 ? line : line.substring(0, colon);
        var value = colon < 0 ? '' : line.substring(colon + 1);
        if (value.startsWith(' ')) value = value.substring(1);
        switch (field) {
          case 'event':
            event = value;
          case 'data':
            data.add(value);
        }
      },
    ),
  );
}
