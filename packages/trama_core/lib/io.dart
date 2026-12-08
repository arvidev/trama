/// Ready-to-use `dart:io` adapters for trama on mobile, desktop and server
/// platforms (Android, iOS, macOS, Linux, Windows and Dart VM).
///
/// This library is intentionally separate from `package:trama_core/trama.dart` so
/// the core package remains 100% Web/WASM compatible.
///
/// - [FileStorage]: disk-backed `TramaStorage` with atomic writes, ready to
///   pass to `StorageCache` or `PersistedState`.
/// - [HttpTramaSource]: CDN/HTTP `TramaSource` with ETag (`304 Not Modified`)
///   support, `404` → `SourceNotFound` and `401` → `SourceUnauthorized`
///   mapping.
/// - [HttpTramaService]: JSON HTTP `TramaService` with cooperative
///   cancellation wired to `TramaRequest.cancelled`.
///
/// ```dart
/// import 'dart:io';
/// import 'package:trama_core/io.dart';
/// import 'package:trama_core/trama.dart';
///
/// final storage = FileStorage(Directory('/tmp/trama_cache'));
/// final cache = StorageCache(storage, key: keyFromTheKeystore);
/// final cdn = HttpTramaSource(Uri.parse('https://cdn.example.com/trama'));
/// final api = HttpTramaService(Uri.parse('https://api.example.com/v1'));
/// ```
library;

export 'src/io/file_storage.dart' show FileStorage;
export 'src/io/http_service.dart' show HttpTramaService;
export 'src/io/http_source.dart' show HttpTramaSource;
