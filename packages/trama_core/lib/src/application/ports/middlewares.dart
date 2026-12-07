import '../../domain/protocol/document.dart';
import '../actions/action_invocation.dart';
import 'middleware.dart';
import 'navigator.dart';
import 'service.dart';
import 'source.dart';

/// Around the reads of a `TramaSource` (manifests and screens): CDN
/// headers, mirrors, logs, mocks.
///
/// ```dart
/// final slowCdn = SourceMiddleware.of((request, next) async {
///   await Future<void>.delayed(const Duration(milliseconds: 300));
///   return next(request);
/// });
/// ```
typedef SourceMiddleware = Middleware<SourceRequest, SourceResponse>;

/// Around the decoding of a document: decrypt, decompress, check a
/// signature, migrate keys, inject defaults.
///
/// ```dart
/// final signed = DocumentMiddleware.of((request, next) {
///   if (!signature.verify(request.bytes)) {
///     throw TramaError(kind: ErrorKind.load, message: 'bad signature');
///   }
///   return next(request);
/// });
/// ```
typedef DocumentMiddleware = Middleware<DocumentRequest, TramaDocument>;

/// Around every registered action (`CallStep`): log, analytics,
/// permission, confirmation, retry, timing. The result is normalized to
/// JSON after the outermost middleware.
///
/// ```dart
/// final trail = <String>[];
/// final audit = ActionMiddleware.of((invocation, next) async {
///   final result = await next(invocation);
///   trail.add('${invocation.screen}: ${invocation.name}');
///   return result;
/// });
/// ```
typedef ActionMiddleware = Middleware<ActionInvocation, Object?>;

/// Around the requests to a `TramaService`, global or per service: headers,
/// token refresh, retry, HTTP cache, mocks, another client.
///
/// ```dart
/// final refresh = ServiceMiddleware.of((request, next) async {
///   final response = await next(request.copyWith(
///     headers: {...request.headers, 'authorization': tokens.bearer},
///   ));
///   if (response.status != 401) return response;
///   await tokens.refresh();
///   return next(request.copyWith(
///     headers: {...request.headers, 'authorization': tokens.bearer},
///   ));
/// });
/// ```
typedef ServiceMiddleware = Middleware<TramaRequest, TramaResponse>;

/// Around every navigation (`push`, `pop`, the other methods of the
/// `Navigator`, dialogs and sheets): route guards, deep link rewriting,
/// screen analytics.
///
/// ```dart
/// final legacy = NavigationMiddleware.of((request, next) => next(
///   switch (request) {
///     Push(target: RouteTarget(name: '/old-profile', :final arguments)) =>
///       request.copyWith(
///         target: RouteTarget('/profile', arguments: arguments),
///       ),
///     _ => request,
///   },
/// ));
/// ```
typedef NavigationMiddleware = Middleware<NavigationRequest, Object?>;

/// A document to decode: the [bytes] read from [source], or the already
/// decoded [json] when a middleware produced it.
///
/// The terminal parses [json] when it is set and otherwise decodes [bytes]
/// with the registry `TramaCodec`. A middleware that migrates documents
/// decodes the bytes itself and hands the result on with [withJson].
final class DocumentRequest {
  /// Creates the request with the raw [bytes] of [source].
  const DocumentRequest(this.source, {this.bytes = const [], this.json});

  /// Where the document came from, as `shop/home.json`.
  final String source;

  /// The raw file.
  final List<int> bytes;

  /// The decoded JSON, if a middleware already decoded or migrated it.
  final Object? json;

  /// The same request with other [bytes].
  DocumentRequest withBytes(List<int> bytes) =>
      DocumentRequest(source, bytes: bytes);

  /// The same request with the decoded [json] the terminal should parse.
  DocumentRequest withJson(Object? json) =>
      DocumentRequest(source, bytes: bytes, json: json);
}
