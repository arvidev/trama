import 'dart:io';
import 'dart:typed_data';

/// Reads the whole body of [response], failing with an [HttpException] as
/// soon as it is known to be larger than [maxBytes]: from its
/// `Content-Length` before reading anything, or while counting the bytes
/// as they arrive. The connection is dropped then, so the rest of the body
/// is never downloaded. `null` reads without limit.
Future<Uint8List> readLimited(
  HttpClientResponse response, {
  required int? maxBytes,
  required Uri uri,
}) async {
  if (maxBytes != null && response.contentLength > maxBytes) {
    await response.listen(null).cancel();
    throw _tooLarge(maxBytes, uri);
  }
  final builder = BytesBuilder(copy: false);
  // Leaving the loop by the throw cancels the subscription.
  await for (final chunk in response) {
    builder.add(chunk);
    if (maxBytes != null && builder.length > maxBytes) {
      throw _tooLarge(maxBytes, uri);
    }
  }
  return builder.takeBytes();
}

HttpException _tooLarge(int maxBytes, Uri uri) => HttpException(
  'the response is larger than the limit of $maxBytes bytes '
  '(maxResponseBytes)',
  uri: uri,
);
