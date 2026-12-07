/// How the app reaches the server of `trama dev`: [createDevTransport] for
/// this platform and the types of `messages.dart`.
library;

export 'messages.dart';
export 'transport_stub.dart'
    if (dart.library.io) 'transport_io.dart'
    if (dart.library.js_interop) 'transport_web.dart';
