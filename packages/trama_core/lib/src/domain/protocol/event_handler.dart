import 'action_step.dart';

/// What to do with a new trigger while the previous sequence of the same
/// handler (of the same node on screen) is still running.
///
/// ```json
/// "on": {"tap": {"do": [...], "policy": "restart"}}
/// ```
enum EventPolicy {
  /// Ignores the new trigger: a double tap runs the actions once. The
  /// default.
  drop,

  /// Cancels the running sequence (its `finally` runs, its pending results
  /// are discarded and `onError` is not called) and starts another one: the
  /// latest search or refresh wins.
  restart,

  /// Queues the new trigger: every run happens, one after the other, as
  /// saves that must keep their order.
  queue,
}

/// The handler of an event: `[...]` or
/// `{"do": [...], "policy": "drop", "debounce": 300}`.
///
/// It is used in the `on` of nodes and of the document. A plain list is
/// the same as `policy: drop` without debounce. `TramaSession.handle` and
/// `TramaSession.dispatch` apply the policy.
///
/// ```json
/// {"type": "textField", "bind": "query",
///  "on": {"changed": {"do": [{"do": "run", "name": "search"}],
///                     "policy": "restart", "debounce": 300}}}
/// ```
final class EventHandler {
  /// Creates a handler that runs [steps].
  const EventHandler(
    this.steps, {
    this.policy = EventPolicy.drop,
    this.debounce,
    this.event,
    this.node,
    this.location,
  });

  /// The actions to run, in order.
  final List<ActionStep> steps;

  /// What to do when it fires again while running; see [EventPolicy].
  final EventPolicy policy;

  /// Delays the trigger and groups the ones that arrive meanwhile; the last
  /// one wins (its `event` is the one the actions see). Written in
  /// milliseconds in the JSON. Pending debounces are dropped on `dispose`.
  final Duration? debounce;

  /// The name of the event, such as `tap`, when read from a document.
  final String? event;

  /// The `id` of the node whose `on` holds the handler, when read from a
  /// document; `null` for the `on` of the screen.
  final String? node;

  /// The JSON path of the handler, such as `root.children[3].on.tap`, when
  /// read from a document.
  final String? location;
}
