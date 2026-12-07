import '../actions/cancel.dart';

/// A named service of the app. The screen only names the service and a
/// relative path; the app decides host, authentication and retries.
///
/// The package ships no HTTP client: the app implements this with
/// `package:http`, Dio or anything else. Return every status as a
/// [TramaResponse] (the `fetch` action turns non-2xx into an `http` error);
/// throw only for network failures. Watch [TramaRequest.cancelled] to abort.
///
/// ```dart
/// final class HttpService implements TramaService {
///   HttpService(this.client, this.base);
///
///   final http.Client client;
///   final Uri base;
///
///   @override
///   Future<TramaResponse> send(TramaRequest request) async {
///     final uri = base.replace(
///       path: '${base.path}${request.path}',
///       queryParameters: request.query.isEmpty ? null : request.query,
///     );
///     final message = http.Request(request.method, uri)
///       ..headers.addAll({'content-type': 'application/json',
///           ...request.headers});
///     if (request.body != null) message.body = jsonEncode(request.body);
///     final response =
///         await http.Response.fromStream(await client.send(message));
///     return TramaResponse(
///       response.statusCode,
///       body: response.body.isEmpty ? null : jsonDecode(response.body),
///       headers: response.headers,
///     );
///   }
/// }
/// ```
abstract interface class TramaService {
  /// Sends [request] and returns the response, whatever its status.
  Future<TramaResponse> send(TramaRequest request);
}

/// A request to a [TramaService], built by `fetch` from the document:
/// `{"do": "fetch", "service": "shop.orders", "method": "POST",
/// "path": "/orders/1/cancel", "query": {...}, "headers": {...},
/// "body": {...}}`. Query and header values are texts; `null` ones are left
/// out. Middlewares change it with [copyWith].
final class TramaRequest {
  /// Creates a request; [path] is relative to the service.
  const TramaRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.headers = const {},
    this.body,
    this.service = '',
    this.cancellation = CancelSignal.never,
  });

  /// HTTP method in upper case, as `GET` or `POST`.
  final String method;

  /// Relative to the service, as `/faturas/42`.
  final String path;

  /// Query parameters.
  final Map<String, String> query;

  /// Request headers.
  final Map<String, String> headers;

  /// JSON-like body, or `null`.
  final Object? body;

  /// Name of the target service. The registry fills it in before the
  /// service middlewares run, so a global middleware knows the target.
  final String service;

  /// Cancelled when the action that sent the request is cancelled (the
  /// screen was disposed, the event restarted) or when the service
  /// `timeout` runs out. A service may abort the request then; its answer
  /// is discarded anyway.
  final CancelSignal cancellation;

  /// Whether [cancellation] fired.
  bool get isCancelled => cancellation.isCancelled;

  /// Completes when [cancellation] fires.
  Future<void> get cancelled => cancellation.cancelled;

  /// The same request with the given fields replaced. [body] can only be
  /// replaced by another non-null value; use [withoutBody] to drop it.
  TramaRequest copyWith({
    String? method,
    String? path,
    Map<String, String>? query,
    Map<String, String>? headers,
    Object? body,
    String? service,
    CancelSignal? cancellation,
  }) => TramaRequest(
    method: method ?? this.method,
    path: path ?? this.path,
    query: query ?? this.query,
    headers: headers ?? this.headers,
    body: body ?? this.body,
    service: service ?? this.service,
    cancellation: cancellation ?? this.cancellation,
  );

  /// The same request without a body.
  TramaRequest withoutBody() => TramaRequest(
    method: method,
    path: path,
    query: query,
    headers: headers,
    service: service,
    cancellation: cancellation,
  );
}

/// The answer of a [TramaService]. For `fetch`, a 2xx answer reaches `as`
/// as `{status, body, headers}`; any other status throws
/// `ActionException(type: 'http', data: {status, body, headers})`.
final class TramaResponse {
  /// Creates a response with [status].
  const TramaResponse(this.status, {this.body, this.headers = const {}});

  /// HTTP status code.
  final int status;

  /// JSON-like body, already decoded by the service.
  final Object? body;

  /// Response headers.
  final Map<String, String> headers;

  /// Whether [status] is in the 2xx range.
  bool get isSuccess => status >= 200 && status < 300;

  /// The same response with the given fields replaced.
  TramaResponse copyWith({
    int? status,
    Object? body,
    Map<String, String>? headers,
  }) => TramaResponse(
    status ?? this.status,
    body: body ?? this.body,
    headers: headers ?? this.headers,
  );
}
