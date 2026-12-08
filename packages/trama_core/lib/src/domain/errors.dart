/// The category of a [TramaError]: where in the flow it happened.
enum ErrorKind {
  /// The JSON does not follow the protocol: a missing `root`, a wrong
  /// type, a repeated id. Comes from [TramaFormatException].
  format,

  /// The document or a screen needs a protocol, grammar or contract version
  /// the app does not have; `TramaLoadError` lists what is `missing`.
  version,

  /// An expression failed to parse or to evaluate while rendering (a prop,
  /// `if`, `for`); the value becomes `null` and the screen goes on.
  expression,

  /// The document uses a component the app did not register and the node
  /// has no `fallback`.
  unknownComponent,

  /// A component builder of the renderer threw.
  build,

  /// An action failed and the step had no `onError`; the sequence
  /// stopped.
  action,

  /// A deferred part (`defer`) could not be resolved.
  defer,

  /// Failure of an app extension: an observer that threw, a session hook
  /// that failed.
  extension,

  /// A screen could not be loaded from any origin: sources that failed,
  /// files whose SHA-256 did not match, a screen missing from the manifest.
  load,
}

/// An error of the SDK, reported to `onError` and to the observers. It is
/// also thrown, for instance by `TramaRepository.load`.
///
/// The screen keeps running after a reported error: errors are for logs,
/// crash reporting and error views, not for control flow.
///
/// ```dart
/// final session = TramaSession(
///   document: document,
///   onError: (error) {
///     if (error.kind == ErrorKind.action) report(error.message);
///     print(error); // TramaError(action): ... [screen shop/home · root.on.tap[0]]
///   },
/// );
/// ```
class TramaError implements Exception {
  /// Creates an error of [kind].
  const TramaError({
    required this.kind,
    required this.message,
    this.documentId,
    this.nodeId,
    this.source,
    this.cause,
    this.stackTrace,
  });

  /// The category of the error.
  final ErrorKind kind;

  /// A human readable description.
  final String message;

  /// The id of the screen where the error happened, when known.
  final String? documentId;

  /// The id of the node where the error happened, when known.
  final String? nodeId;

  /// The expression, path or source that failed, when known.
  final String? source;

  /// The underlying exception, when there is one.
  final Object? cause;

  /// The stack trace of [cause], when there is one.
  final StackTrace? stackTrace;

  /// The same error with [documentId] filled in, unless it already has one.
  TramaError withDocumentId(String? id) => documentId != null || id == null
      ? this
      : TramaError(
          kind: kind,
          message: message,
          documentId: id,
          nodeId: nodeId,
          source: source,
          cause: cause,
          stackTrace: stackTrace,
        );

  @override
  String toString() {
    final where = [
      if (documentId != null) 'screen $documentId',
      if (nodeId != null) 'node $nodeId',
      if (source != null) source,
    ].join(' · ');
    return where.isEmpty
        ? 'TramaError(${kind.name}): $message'
        : 'TramaError(${kind.name}): $message [$where]';
  }
}

/// A JSON value that does not follow the protocol, found at [path].
///
/// Thrown by `TramaDocument.parse`, `Manifest.parse`, `Prop.fromJson`,
/// `Capabilities.fromJson` and the other readers of the protocol.
///
/// ```dart
/// try {
///   TramaDocument.parse({'sdui': 1});
/// } on TramaFormatException catch (error) {
///   print(error.path); // root
/// }
/// ```
class TramaFormatException implements Exception {
  /// Creates a format error at [path].
  TramaFormatException(
    this.message, {
    this.path = '',
    this.kind = ErrorKind.format,
  });

  /// What is wrong.
  final String message;

  /// The JSON path of the offending value, such as `root.children[2]`.
  final String path;

  /// The category reported when this exception becomes a [TramaError].
  final ErrorKind kind;

  @override
  String toString() => path.isEmpty
      ? 'TramaFormatException: $message'
      : 'TramaFormatException: $message (at $path)';
}

/// An expression that failed to parse or to evaluate: a syntax error
/// (`unterminated string at position 7`), an unknown function, an operator
/// on the wrong types, a division by zero, a write to a read-only root.
///
/// Inside actions it becomes `error.type` `expression` in `onError`; while
/// rendering it is reported as an `ErrorKind.expression` error. Host
/// functions may throw it to fail with a clear message.
class ExpressionException implements Exception {
  /// Creates an expression error, optionally with the expression [source].
  ExpressionException(this.message, {this.source});

  /// What went wrong.
  final String message;

  /// The text of the expression, when known.
  final String? source;

  @override
  String toString() => source == null
      ? 'ExpressionException: $message'
      : 'ExpressionException: $message (in "$source")';
}

/// An action failure the document can handle in `onError`, where it
/// becomes `error = {type, message, data}`.
///
/// Throw it from an action handler (or a `TramaService`) to give the
/// document a stable [type] and JSON [data]; any other exception becomes
/// `type: action` with its text as the message.
///
/// ```dart
/// @override
/// Future<Object?> handle(Pay action, ActionCall call) async {
///   final result = await gateway.pay(action.amount.value!);
///   if (!result.ok) {
///     throw ActionException('card declined', type: 'declined',
///         data: {'code': result.code});
///   }
///   return result.receipt;
/// }
/// ```
///
/// ```json
/// "onError": [{"do": "if", "when": "error.type == 'declined'",
///              "then": [{"do": "set", "path": "code", "value": {"$": "error.data.code"}}]}]
/// ```
///
/// Types the SDK uses: `action` (default), `expression`, `timeout` (the
/// spec deadline), `http` (`fetch` got a non-2xx status, with
/// `data = {status, body, headers}`), `network` (the service threw),
/// `cancelled` (a client that aborts on `request.cancelled`). A cancelled
/// sequence never runs `onError`.
class ActionException implements Exception {
  /// Creates an action failure of [type] with optional JSON [data].
  ActionException(this.message, {this.type = 'action', this.data});

  /// What went wrong; the document reads it as `error.message`.
  final String message;

  /// A stable category, such as `action`, `timeout` or `http`; the
  /// document reads it as `error.type`.
  final String type;

  /// Extra JSON data for the document, read as `error.data`, such as
  /// `{status, body, headers}` of `http`.
  final Object? data;

  @override
  String toString() => 'ActionException: $message';
}
