import 'debugger.dart';
import 'observer.dart';

/// Where development tools, such as the DevTools support of
/// `trama_flutter`, plug into every session, repository, service and
/// navigation of the process, including the ones of registries frozen
/// before the tool started.
///
/// - [observer] gets every observation after the observers of the
///   registry, redacted the same way; with [sessionObserver], a session
///   gives its observations to the observer that function makes for it.
/// - [debugger] is called around every step of the sessions that have no
///   debugger of their own.
///
/// In product builds (release, or `dart compile`) nothing can be set and
/// the getters are constant `null`, so the compiler drops what depends on
/// them.
abstract final class TramaTools {
  /// Whether tools can plug in: `false` in product builds.
  static const bool available = !bool.fromEnvironment('dart.vm.product');

  static TramaObserver? _observer;
  static TramaObserver Function(Object session)? _sessionObserver;
  static TramaDebugger? _debugger;

  /// The observer of the tool, or `null`. Sessions read it when they are
  /// created; repositories, services and navigations, at each use.
  static TramaObserver? get observer => available ? _observer : null;

  static set observer(TramaObserver? observer) {
    if (available) _observer = observer;
  }

  /// Makes the observer of a new session (the `TramaSession` is given as
  /// [Object]), so the tool knows which session an observation comes from;
  /// `null` gives the sessions [observer].
  static TramaObserver Function(Object session)? get sessionObserver =>
      available ? _sessionObserver : null;

  static set sessionObserver(TramaObserver Function(Object session)? make) {
    if (available) _sessionObserver = make;
  }

  /// The debugger of the tool, or `null`; read before every step.
  static TramaDebugger? get debugger => available ? _debugger : null;

  static set debugger(TramaDebugger? debugger) {
    if (available) _debugger = debugger;
  }

  /// The observers of a registry followed by [observer], or `null` when
  /// there are none.
  static List<TramaObserver>? observersWith(List<TramaObserver> observers) {
    final tool = observer;
    if (tool == null) return observers.isEmpty ? null : observers;
    return List.unmodifiable([...observers, tool]);
  }

  /// The observers of a registry followed by the observer of the tool for
  /// [session], or `null` when there are none.
  static List<TramaObserver>? sessionObservers(
    List<TramaObserver> observers,
    Object session,
  ) {
    final tool = sessionObserver?.call(session) ?? observer;
    if (tool == null) return observers.isEmpty ? null : observers;
    return List.unmodifiable([...observers, tool]);
  }
}
