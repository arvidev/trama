import 'dart:async';

import '../domain/errors.dart';
import '../application/ports/navigator.dart';
import '../application/ports/observer.dart';
import '../application/ports/service.dart';

/// [TramaService] with programmed answers that records every request.
///
/// Answers are matched by `"METHOD path"` (the query is ignored). Several
/// answers for the same request are used in order and the last one
/// repeats. A request without an answer goes to the fallback, which answers
/// 404 by default.
///
/// An answer with `delay` waits that long before answering; if the request
/// is cancelled meanwhile (the screen was disposed, the event restarted, the
/// service `timeout` ran out), the fake stops waiting, records the request
/// in [cancelled] and throws an [ActionException] of type `cancelled`, as
/// a client that aborts would.
///
/// ```dart
/// final api = FakeService()
///   ..replyJson('GET', '/orders/1', 200, {'status': 'shipped'})
///   ..replyJson('GET', '/orders/1', 503)
///   ..fail('POST', '/orders/1/cancel', Exception('offline'))
///   ..answer('PUT', '/orders/1/note', (request) {
///     return TramaResponse(204, headers: {'x-echo': '${request.body}'});
///   })
///   ..replyJson('GET', '/slow', 200, [], {}, const Duration(seconds: 5));
/// registry.service(const ServiceSpec('shop.orders'), api);
///
/// expect(api.requestsTo('GET', '/orders/1'), hasLength(1));
/// expect(api.requests.last.headers['authorization'], 'Bearer t');
/// ```
///
/// The first `GET /orders/1` gets 200 (to `as`), the next ones 503 (to
/// `onError` with `error.type` `http`); the `POST` fails with `network`.
final class FakeService implements TramaService {
  /// Creates the service; [fallback] answers what was not programmed (404
  /// with `{path}` by default).
  FakeService({
    FutureOr<TramaResponse> Function(TramaRequest request)? fallback,
  }) : _fallback = fallback ?? _notFound;

  final FutureOr<TramaResponse> Function(TramaRequest request) _fallback;
  final Map<
    String,
    List<(Duration?, FutureOr<TramaResponse> Function(TramaRequest))>
  >
  _answers = {};

  /// The requests received, in order, as they reached the service (after
  /// the service middlewares).
  final List<TramaRequest> requests = [];

  /// The requests that were cancelled while waiting for a delayed answer.
  final List<TramaRequest> cancelled = [];

  /// How many requests are still being answered: it goes up when a request
  /// arrives and down when its answer (after any `delay`), failure or
  /// cancellation is out. Tests wait or advance the clock until it is zero.
  ///
  /// ```dart
  /// api.replyJson('GET', '/slow', 200, [], {}, const Duration(seconds: 1));
  /// unawaited(session.run('load'));
  /// expect(api.inFlight, 1);
  /// async.elapse(const Duration(seconds: 1));
  /// expect(api.inFlight, 0);
  /// ```
  int get inFlight => _inFlight;
  int _inFlight = 0;

  /// The requests received for `method path`, in order.
  List<TramaRequest> requestsTo(String method, String path) => [
    for (final request in requests)
      if (request.method == method.toUpperCase() && request.path == path)
        request,
  ];

  /// Answers `method path` with [response], after [delay] when given.
  void reply(
    String method,
    String path,
    TramaResponse response, {
    Duration? delay,
  }) => answer(method, path, (_) => response, delay: delay);

  /// Answers `method path` with [status], [body] and [headers], after
  /// [delay] when given. A 2xx status reaches `as`; any other goes to
  /// `onError`.
  void replyJson(
    String method,
    String path,
    int status, [
    Object? body,
    Map<String, String> headers = const {},
    Duration? delay,
  ]) => reply(
    method,
    path,
    TramaResponse(status, body: body, headers: headers),
    delay: delay,
  );

  /// Makes `method path` throw [error], as a network failure would; the
  /// document sees `error.type` `network` (or the `type` of an
  /// [ActionException]).
  void fail(String method, String path, Object error, {Duration? delay}) =>
      answer(method, path, (_) => throw error, delay: delay);

  /// Answers `method path` with [handler], after [delay] when given; the
  /// handler sees the request (query, headers, body) and may throw.
  void answer(
    String method,
    String path,
    FutureOr<TramaResponse> Function(TramaRequest request) handler, {
    Duration? delay,
  }) =>
      (_answers['${method.toUpperCase()} $path'] ??= []).add((delay, handler));

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    requests.add(request);
    _inFlight++;
    try {
      return await _answer(request);
    } finally {
      _inFlight--;
    }
  }

  Future<TramaResponse> _answer(TramaRequest request) async {
    final queue = _answers['${request.method.toUpperCase()} ${request.path}'];
    if (queue == null || queue.isEmpty) return _fallback(request);
    final (delay, handler) = queue.length > 1 ? queue.removeAt(0) : queue.first;
    if (delay != null) {
      final cancelled = await Future.any([
        Future<bool>.delayed(delay, () => false),
        request.cancelled.then((_) => true),
      ]);
      if (cancelled) {
        this.cancelled.add(request);
        throw ActionException(
          '${request.method} ${request.path} was cancelled',
          type: 'cancelled',
        );
      }
    }
    return handler(request);
  }

  static TramaResponse _notFound(TramaRequest request) =>
      TramaResponse(404, body: {'path': request.path});
}

/// [TramaObserver] that keeps every event, for assertions.
///
/// ```dart
/// final observer = RecordingObserver();
/// registry.observer(observer);
/// await session.run('save');
/// expect(observer.of<ActionCompleted>().single.name, 'shop.save');
/// ```
final class RecordingObserver implements TramaObserver {
  /// Creates the observer.
  RecordingObserver();

  /// Every event, in order.
  final List<TramaObservation> events = [];

  /// The events of type [T], in order.
  List<T> of<T extends TramaObservation>() => events.whereType<T>().toList();

  /// Forgets the events seen so far.
  void clear() => events.clear();

  @override
  void observe(TramaObservation event) => events.add(event);
}

/// [TramaNavigator] with programmed results that records every request.
///
/// [results] maps a screen id, a route or a presentation type
/// (`generalDialog`) to what pushing or showing it returns; [answer]
/// programs a function instead, which may wait. Anything else returns
/// `null`. [context] is an `ActionContext` with this navigator, to run
/// actions that navigate outside a renderer. [canPopValue] is what
/// `canPop` and `maybePop` see.
///
/// ```dart
/// final navigator = FakeNavigator({'shop/confirm': true})
///   ..answer('/support', (request) async => 'closed by the user');
/// await session.start(context: navigator.context);
/// await session.run('cancel', context: navigator.context);
/// expect(navigator.pushed, ['shop/confirm']);
/// expect(navigator.popped, [{'cancelled': true}]);
/// final push = navigator.requests.first as Push;
/// expect((push.target as ScreenTarget).params, {'message': 'Cancel?'});
/// ```
///
/// An answer can also open the target as a real session and return what
/// its `pop` hands back, to test a flow across screens.
final class FakeNavigator extends TramaNavigator {
  /// Creates the navigator with programmed [results].
  FakeNavigator([Map<String, Object?> results = const {}])
    : results = Map.of(results);

  /// What pushing a screen id or a route, or showing a presentation type,
  /// returns.
  final Map<String, Object?> results;

  final Map<String, FutureOr<Object?> Function(NavigationRequest request)>
  _answers = {};

  /// The requests received, in order.
  final List<NavigationRequest> requests = [];

  /// What `canPop` answers and what `maybePop` checks.
  bool canPopValue = true;

  /// An `ActionContext` whose navigator is this fake.
  late final ActionContext context = ActionContext(navigator: this);

  /// The results of `pop`, in order.
  List<Object?> get popped => [
    for (final request in requests)
      if (request case Pop(:final result)) result,
  ];

  /// The screen ids and routes pushed (by every `push*`) and the types of
  /// the presentations shown, in order.
  List<String> get pushed => [
    for (final request in requests)
      if (_key(request) case final String key) key,
  ];

  static String? _key(NavigationRequest request) => switch (request) {
    Push(:final target) ||
    PushReplacement(:final target) ||
    PushAndRemoveUntil(:final target) ||
    PopAndPush(:final target) => target.name,
    Present(:final presentation) => presentation.type,
    Pop() || MaybePop() || PopUntil() => null,
  };

  /// Pushing [target] (a screen id or a route) or showing a presentation of
  /// type [target] runs [handler], whose value (or future) is what the
  /// action returns to `as`.
  void answer(
    String target,
    FutureOr<Object?> Function(NavigationRequest request) handler,
  ) => _answers[target] = handler;

  Future<Object?> _record(NavigationRequest request) async {
    requests.add(request);
    final key = _key(request);
    if (key == null) return null;
    final handler = _answers[key];
    if (handler != null) return handler(request);
    return results[key];
  }

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) => _record(Push(target, context: context));

  @override
  Future<Object?> pushReplacement(
    NavigationTarget target, {
    Object? result,
    ActionContext context = ActionContext.none,
  }) => _record(PushReplacement(target, result: result, context: context));

  @override
  Future<Object?> pushAndRemoveUntil(
    NavigationTarget target,
    RouteMatch until, {
    ActionContext context = ActionContext.none,
  }) => _record(PushAndRemoveUntil(target, until, context: context));

  @override
  Future<Object?> popAndPush(
    NavigationTarget target, {
    Object? result,
    ActionContext context = ActionContext.none,
  }) => _record(PopAndPush(target, result: result, context: context));

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) =>
      requests.add(Pop(result, context));

  @override
  Future<bool> maybePop([
    Object? result,
    ActionContext context = ActionContext.none,
  ]) async {
    requests.add(MaybePop(result, context));
    return canPopValue;
  }

  @override
  void popUntil(
    RouteMatch until, {
    ActionContext context = ActionContext.none,
  }) => requests.add(PopUntil(until, context: context));

  @override
  bool canPop({ActionContext context = ActionContext.none}) => canPopValue;

  @override
  Future<Object?> present(
    Presentation presentation, {
    ActionContext context = ActionContext.none,
  }) => _record(Present(presentation, context: context));
}
