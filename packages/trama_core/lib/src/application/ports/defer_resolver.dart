/// A request of a `defer`: the document [source] with the [params] of the
/// node.
final class DeferRequest {
  /// A request for [source] with [params].
  const DeferRequest(this.source, [this.params = const {}]);

  /// The document to load, as written in `defer.source`.
  final String source;

  /// The `params` of the `defer` node, already evaluated.
  final Map<String, Object?> params;
}

/// Resolves the pending `defer` requests of a screen, all at once.
///
/// The answer comes **by position**: item `i` answers request `i`, so two
/// requests with the same `source` and different `params` each get their
/// own document. Each item is a `TramaDocument`, its JSON (text or map),
/// `null` (not found) or an `Exception`/`Error`, which fails only that
/// request.
///
/// The default is `RepositoryDeferResolver`; implement it to batch the
/// parts of a screen in one request to a BFF:
///
/// ```dart
/// final class BffResolver implements DeferResolver {
///   @override
///   Future<List<Object?>> resolve(List<DeferRequest> requests) async {
///     final answer = await bff.parts([
///       for (final request in requests)
///         {'source': request.source, 'params': request.params},
///     ]);
///     return answer.documents;
///   }
/// }
/// ```
abstract interface class DeferResolver {
  /// Answers [requests], one item per request, in the same order.
  Future<List<Object?>> resolve(List<DeferRequest> requests);
}

/// A [DeferResolver] that loads each request with [load], in parallel. A
/// failure of [load] fails only its own request.
///
/// The default is the `RepositoryDeferResolver`, which reads `source` as a
/// screen id; this one is for those who resolve the requests themselves.
final class TramaDeferLoader implements DeferResolver {
  /// A resolver that calls [load] once per request.
  const TramaDeferLoader(this.load);

  /// Loads one request; see [DeferResolver] for what it may return.
  final Future<Object?> Function(DeferRequest request) load;

  @override
  Future<List<Object?>> resolve(List<DeferRequest> requests) => Future.wait([
    for (final request in requests)
      Future.sync(() => load(request)).then<Object?>(
        (value) => value,
        onError: (Object error) =>
            error is Exception || error is Error ? error : Exception('$error'),
      ),
  ]);
}
