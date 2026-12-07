import 'dart:async';

/// Runs when a session opens, such as loading persisted state.
///
/// The session calls every hook in its constructor, without waiting.
/// `TramaSession.start` waits for all of them (`TramaSession.ready`) before
/// running `on.init`, so `init` always sees what the hooks restored. The
/// screen renders the initial values meanwhile and rebuilds when a restored
/// value arrives.
///
/// `PersistedState` is the built-in hook. Another one could restore a
/// draft from a server:
///
/// ```dart
/// final class DraftFromServer implements SessionHook {
///   @override
///   Future<void> onSessionOpen(SessionOpening session) async {
///     if (!session.declares('draft')) return;
///     session.restore('draft', await api.loadDraft(session.screen));
///   }
/// }
///
/// registry.sessionHook(DraftFromServer());
/// ```
abstract interface class SessionHook {
  /// Prepares [session]; a failure is reported as an
  /// `ErrorKind.extension` error and does not block `start`.
  FutureOr<void> onSessionOpen(SessionOpening session);
}

/// What a [SessionHook] may do with a session that is opening.
abstract interface class SessionOpening {
  /// The id of the screen (or the `source` of a `defer` child).
  String? get screen;

  /// Whether the document declares [key] in its initial `state`.
  bool declares(String key);

  /// The current value of the top-level state [key].
  Object? read(String key);

  /// Whether [key] was written since the session opened.
  bool written(String key);

  /// Sets the top-level state [key] to [value], notifying the screen, but
  /// only if [key] was not written since the session opened (a user write
  /// wins over a late restore) and the session is still open. It does not
  /// go through the state middlewares. Returns whether it wrote.
  bool restore(String key, Object? value);
}
