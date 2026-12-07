/// The rest of a [Pipeline] after the current middleware: call it to go
/// on, call it again to retry, or skip it to short-circuit.
typedef Next<I, O> = Future<O> Function(I input);

/// A step around one extension point of the SDK.
///
/// A middleware may change the input before calling [next], change the
/// output it returns, short-circuit (return without calling [next]), call
/// [next] again (retry) or throw. Every extension point of the SDK has this
/// shape; the typedefs `ActionMiddleware`, `DocumentMiddleware`,
/// `SourceMiddleware`, `ServiceMiddleware` and `NavigationMiddleware` fix
/// [I] and [O]. The first middleware registered is the outermost.
///
/// ```dart
/// final class Retry implements Middleware<TramaRequest, TramaResponse> {
///   const Retry(this.times);
///
///   final int times;
///
///   @override
///   Future<TramaResponse> handle(
///     TramaRequest input,
///     Next<TramaRequest, TramaResponse> next,
///   ) async {
///     for (var attempt = 1; ; attempt++) {
///       final response = await next(input);
///       if (response.status < 500 || attempt > times) return response;
///     }
///   }
/// }
/// ```
abstract interface class Middleware<I, O> {
  /// Middleware from a function, for small cases and tests.
  ///
  /// ```dart
  /// final cached = Middleware<SourceRequest, SourceResponse>.of(
  ///   (request, next) async => memo[request.path] ??= await next(request),
  /// );
  /// ```
  const factory Middleware.of(
    Future<O> Function(I input, Next<I, O> next) handle,
  ) = _FunctionMiddleware<I, O>;

  /// Handles [input]; [next] runs the inner middlewares and the terminal.
  Future<O> handle(I input, Next<I, O> next);
}

final class _FunctionMiddleware<I, O> implements Middleware<I, O> {
  const _FunctionMiddleware(this._handle);

  final Future<O> Function(I input, Next<I, O> next) _handle;

  @override
  Future<O> handle(I input, Next<I, O> next) => _handle(input, next);
}

/// Middlewares composed once around a [terminal].
///
/// The first middleware in the list is the outermost one. Without
/// middlewares, [call] goes straight to the terminal. The registry builds
/// its pipelines once in `freeze`; build your own for a custom extension
/// point.
///
/// ```dart
/// final pipeline = Pipeline<int, int>([
///   Middleware.of((input, next) async => await next(input + 1) * 10),
///   Middleware.of((input, next) => next(input * 2)),
/// ], (input) async => input);
/// await pipeline(1);
/// ```
///
/// gives `40`: the outer one adds 1, the inner one doubles, the terminal
/// returns 4 and the outer one multiplies it by 10.
final class Pipeline<I, O> {
  /// Composes [middlewares] around [terminal]; the list is copied.
  Pipeline(List<Middleware<I, O>> middlewares, Next<I, O> terminal)
    : length = middlewares.length,
      _entry = _compose(List.of(middlewares), terminal);

  /// How many middlewares run before the terminal.
  final int length;

  final Next<I, O> _entry;

  /// Whether [call] goes straight to the terminal.
  bool get isEmpty => length == 0;

  /// Runs [input] through the middlewares and the terminal. A synchronous
  /// throw becomes an error of the returned future.
  Future<O> call(I input) {
    try {
      return _entry(input);
    } catch (error, stackTrace) {
      return Future<O>.error(error, stackTrace);
    }
  }

  static Next<I, O> _compose<I, O>(
    List<Middleware<I, O>> middlewares,
    Next<I, O> terminal,
  ) {
    var next = terminal;
    for (final middleware in middlewares.reversed) {
      final inner = next;
      next = (input) => middleware.handle(input, inner);
    }
    return next;
  }
}
