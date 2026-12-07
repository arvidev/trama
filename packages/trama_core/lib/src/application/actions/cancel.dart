import 'dart:async';

/// The read side of a cancellation: whoever receives it can only watch.
///
/// A `TramaService` gets it in `TramaRequest.cancellation` and may abort the
/// request when [cancelled] completes.
abstract interface class CancelSignal {
  /// A signal that is never cancelled.
  static const CancelSignal never = _Never();

  /// Whether the work was cancelled.
  bool get isCancelled;

  /// Completes when the work is cancelled.
  Future<void> get cancelled;
}

final Future<void> _forever = Completer<void>().future;

final class _Never implements CancelSignal {
  const _Never();

  @override
  bool get isCancelled => false;

  @override
  Future<void> get cancelled => _forever;
}

/// Cooperative cancellation of a sequence of actions.
///
/// The session creates one per running sequence and cancels it on
/// `dispose` and on `restart`; the spec `timeout` cancels a child token.
/// Code that starts its own work can create tokens too:
///
/// ```dart
/// final token = CancelToken();
/// final request = TramaRequest(
///   method: 'GET',
///   path: '/x',
///   cancellation: token,
/// );
/// token.cancel();
/// ```
final class CancelToken implements CancelSignal {
  /// A token that is not cancelled yet.
  CancelToken();

  /// A token that is cancelled together with [parent]. A child of
  /// [CancelSignal.never] is independent: nothing listens to the parent.
  factory CancelToken.child(CancelSignal parent) {
    final token = CancelToken();
    if (parent is _Never) return token;
    if (parent.isCancelled) {
      token.cancel();
    } else {
      unawaited(parent.cancelled.then((_) => token.cancel()));
    }
    return token;
  }

  final Completer<void> _signal = Completer<void>();

  @override
  bool get isCancelled => _signal.isCompleted;

  /// Completes when the sequence is cancelled.
  @override
  Future<void> get cancelled => _signal.future;

  /// Cancels the token; later calls do nothing.
  void cancel() {
    if (!_signal.isCompleted) _signal.complete();
  }
}
