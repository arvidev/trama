import '../application/ports/navigator.dart';
import '../application/ports/observer.dart';

/// [TramaObserver] that writes one line per event to [output], such as
/// `debugPrint` or a logger. Sensitive actions are logged without
/// arguments and results, since the events already omit them, and every
/// event arrives redacted: the values of keys such as `password` or `token`,
/// what the document marks as sensitive and JWT or `Bearer` values are
/// logged as `[REDACTED]` (see `TramaRegistry.redactKeys`).
///
/// ```dart
/// registry.observer(LoggingObserver(debugPrint));
/// // [trama] shop/home opened {id: 7}
/// // [trama] shop/home shop.orders GET /orders/7
/// // [trama] shop/home state loading = false
/// ```
///
/// Use [describe] to reuse the texts in an observer of your own.
final class LoggingObserver implements TramaObserver {
  /// Creates the observer writing to [output], each line starting with
  /// [prefix].
  const LoggingObserver(this.output, {this.prefix = '[trama]'});

  /// Where the lines go.
  final void Function(String line) output;

  /// The start of every line.
  final String prefix;

  @override
  void observe(TramaObservation event) {
    final where = event.screen == null ? '' : ' ${event.screen}';
    output('$prefix$where ${describe(event)}');
  }

  /// The text logged for [event], without prefix and screen. An event this
  /// version does not know is logged by its type name.
  static String describe(TramaObservation event) => switch (event) {
    ScreenOpened(:final params) => params.isEmpty ? 'opened' : 'opened $params',
    ScreenClosed() => 'closed',
    ActionStarted(:final name, :final args, :final sensitive) =>
      sensitive ? 'action $name started (sensitive)' : 'action $name $args',
    ActionCompleted(:final name, :final duration, :final result) =>
      'action $name done in ${_ms(duration)}'
          '${event.sensitive ? '' : ' -> $result'}',
    ActionFailed(:final name, :final duration, :final errorType) =>
      'action $name failed ($errorType) in ${_ms(duration)}'
          '${event.error == null ? '' : ': ${event.error}'}',
    ActionCancelled(:final name, :final duration) =>
      'action $name cancelled after ${_ms(duration)}',
    StateChanged(:final path, :final value) =>
      'state ${path.isEmpty ? '(all)' : path} = $value',
    EventEmitted(:final name, :final data) => 'emit $name $data',
    FeedDuplicated(:final feed, :final keys) =>
      'feed $feed dropped repeated items $keys',
    Navigated(:final request, :final duration, :final error) =>
      '${_navigation(request)} in ${_ms(duration)}'
          '${error == null ? ' -> ${event.result}' : ' failed: $error'}',
    ServiceRequested(:final service, :final request) =>
      '$service ${request.method} ${request.path}',
    ServiceResponded(:final service, :final request, :final duration) =>
      '$service ${request.method} ${request.path} '
          '${event.response?.status ?? (event.sensitive ? 'failed' : 'failed: ${event.error}')} '
          'in ${_ms(duration)}',
    ScreenLoaded(:final origin, :final manifestOrigin, :final duration) =>
      'loaded from ${origin.name} (manifest ${manifestOrigin.name}) '
          'in ${_ms(duration)}'
          '${event.attempts.isEmpty ? '' : ' after ${event.attempts.length} failure(s)'}',
    ScreenLoadFailed(:final error, :final duration) =>
      'load failed in ${_ms(duration)}: ${error.message}',
    ErrorReported(:final error) => 'error $error',
    _ => '${event.runtimeType}',
  };

  static String _ms(Duration duration) => '${duration.inMilliseconds} ms';

  static String _navigation(NavigationRequest request) => switch (request) {
    Push(:final target) ||
    PushReplacement(:final target) ||
    PushAndRemoveUntil(:final target) ||
    PopAndPush(:final target) => '${request.action} $target',
    PopUntil(:final until) => 'popUntil $until',
    Present(:final presentation) => 'present $presentation',
    Pop() || MaybePop() => request.action,
  };
}
