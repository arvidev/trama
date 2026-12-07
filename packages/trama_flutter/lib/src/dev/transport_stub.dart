import 'messages.dart';

/// No way to reach the server on this platform.
DevTransport createDevTransport() =>
    throw UnsupportedError('trama dev needs dart:io or a browser');
