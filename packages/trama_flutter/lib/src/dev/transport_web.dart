import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'messages.dart';

/// The [DevTransport] of the web, over `fetch` and `EventSource`.
DevTransport createDevTransport() => _WebTransport();

@JS('fetch')
external JSPromise<_Response> _fetch(JSString url, _FetchOptions options);

extension type _FetchOptions._(JSObject _) implements JSObject {
  external factory _FetchOptions({JSString cache});
}

extension type _Response._(JSObject _) implements JSObject {
  external int get status;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

@JS('EventSource')
extension type _EventSource._(JSObject _) implements JSObject {
  external factory _EventSource(JSString url);
  external int get readyState;
  external void addEventListener(JSString type, JSFunction listener);
  external void close();
}

extension type _MessageEvent._(JSObject _) implements JSObject {
  external JSAny? get data;
}

/// `EventSource.CLOSED`: it gave up reconnecting.
const _closed = 2;

final class _WebTransport implements DevTransport {
  final Set<_EventSource> _open = {};

  @override
  Future<DevResponse> get(Uri uri, Map<String, String> headers) async {
    // The server of trama dev reads no header.
    final response = await _fetch(
      '$uri'.toJS,
      _FetchOptions(cache: 'no-store'.toJS),
    ).toDart;
    final buffer = await response.arrayBuffer().toDart;
    return DevResponse(response.status, Uint8List.view(buffer.toDart));
  }

  @override
  Stream<DevMessage> events(Uri uri) {
    late final StreamController<DevMessage> controller;
    _EventSource? source;
    void stop() {
      final open = source;
      if (open == null) return;
      source = null;
      _open.remove(open);
      open.close();
    }

    controller = StreamController<DevMessage>(
      onListen: () {
        final open = source = _EventSource('$uri'.toJS);
        _open.add(open);
        for (final name in const ['ready', 'change', 'error', 'fixed']) {
          open.addEventListener(
            name.toJS,
            (_MessageEvent event) {
              final data = event.data.dartify();
              if (data is String) {
                controller.add(DevMessage(name, data));
              } else if (open.readyState == _closed) {
                // The `error` of the connection itself, without data: the
                // browser gave up reconnecting.
                stop();
                unawaited(controller.close());
              }
            }.toJS,
          );
        }
      },
      onCancel: stop,
    );
    return controller.stream;
  }

  @override
  void close() {
    for (final source in [..._open]) {
      source.close();
    }
    _open.clear();
  }
}
