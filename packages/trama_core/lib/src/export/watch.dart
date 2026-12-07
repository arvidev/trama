import 'dart:async';

/// Debounced, non-overlapping runner for `trama export --watch`.
///
/// Listens to [events] (typically a `Directory.watch` stream filtered to
/// `.dart` files), waits [debounce] after the latest event, and invokes
/// [onTrigger]. If more events arrive while [onTrigger] is running, one
/// follow-up run is scheduled once the current run finishes so no edit is lost.
final class ExportWatcher {
  /// Creates a watcher over [events] that calls [onTrigger] with [debounce].
  ExportWatcher({
    required Stream<Object?> events,
    required Future<void> Function() onTrigger,
    this.debounce = const Duration(milliseconds: 200),
    this.onError,
  }) : _events = events,
       _onTrigger = onTrigger;

  /// Quiet period after a change before re-exporting.
  final Duration debounce;

  /// Called when [onTrigger] throws an uncaught error; defaults to ignoring so
  /// watch mode stays alive while the developer fixes the error.
  final void Function(Object error, StackTrace stackTrace)? onError;

  final Stream<Object?> _events;
  final Future<void> Function() _onTrigger;

  StreamSubscription<Object?>? _subscription;
  Timer? _timer;
  bool _running = false;
  bool _rerun = false;
  bool _closed = false;

  /// Starts listening to [events]. If [runImmediately] is `true`, executes
  /// [onTrigger] once right away.
  Future<void> start({bool runImmediately = true}) async {
    if (_closed || _subscription != null) return;
    _subscription = _events.listen(
      (_) => _schedule(),
      onError: (Object error, StackTrace stackTrace) {
        onError?.call(error, stackTrace);
      },
    );
    if (runImmediately) await _execute();
  }

  /// Stops watching and cancels any pending debounce timer.
  Future<void> close() async {
    _closed = true;
    _timer?.cancel();
    _timer = null;
    await _subscription?.cancel();
    _subscription = null;
  }

  void _schedule() {
    if (_closed) return;
    _timer?.cancel();
    _timer = Timer(debounce, () {
      _timer = null;
      unawaited(_execute());
    });
  }

  Future<void> _execute() async {
    if (_closed) return;
    if (_running) {
      _rerun = true;
      return;
    }
    _running = true;
    try {
      do {
        _rerun = false;
        try {
          await _onTrigger();
        } catch (error, stackTrace) {
          onError?.call(error, stackTrace);
        }
      } while (_rerun && !_closed);
    } finally {
      _running = false;
    }
  }
}
