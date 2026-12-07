import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'messages.dart';

/// The [DevTransport] of devices and desktop, over `dart:io`.
DevTransport createDevTransport() => _IoTransport();

final class _IoTransport implements DevTransport {
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 2);

  @override
  Future<DevResponse> get(Uri uri, Map<String, String> headers) async {
    final request = await _client.getUrl(uri);
    headers.forEach(request.headers.set);
    final response = await request.close();
    final bytes = BytesBuilder(copy: false);
    await response.forEach(bytes.add);
    return DevResponse(response.statusCode, bytes.takeBytes());
  }

  @override
  Stream<DevMessage> events(Uri uri) {
    StreamSubscription<DevMessage>? subscription;
    var cancelled = false;
    late final StreamController<DevMessage> controller;
    Future<void> open() async {
      try {
        final request = await _client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
        final response = await request.close();
        if (cancelled) {
          response.listen(null).cancel().ignore();
          return;
        }
        if (response.statusCode != HttpStatus.ok) {
          response.listen(null).cancel().ignore();
          throw HttpException('${response.statusCode}', uri: uri);
        }
        subscription =
            parseEvents(
              response.transform(utf8.decoder).transform(const LineSplitter()),
            ).listen(
              controller.add,
              onError: (Object _) {},
              onDone: () => unawaited(controller.close()),
              cancelOnError: true,
            );
      } on Object catch (error) {
        if (!cancelled) {
          controller.addError(error);
          unawaited(controller.close());
        }
      }
    }

    controller = StreamController<DevMessage>(
      onListen: () => unawaited(open()),
      onCancel: () {
        cancelled = true;
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  void close() => _client.close(force: true);
}
