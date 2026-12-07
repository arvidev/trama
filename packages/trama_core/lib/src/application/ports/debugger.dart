import 'dart:async';

import '../../domain/protocol/action_step.dart';
import '../actions/cancel.dart';
import '../eval/scope.dart';
import '../session/session.dart';
import 'observer.dart';

/// A hook the interpreter calls around every step of every sequence, for
/// tools such as breakpoints and step lists.
///
/// Give one to `TramaExtensions(debugger: ...)`; the sessions built with
/// those extensions, and their `defer` children, call it. Without one the
/// interpreter only reads a `null` field per step.
///
/// [beforeStep] may pause the sequence: the interpreter awaits the future
/// it returns. It must complete it when the sequence is cancelled
/// ([TramaStepFrame.cancellation]); the interpreter stops waiting then,
/// and the step does not run. The pause is outside the step, so it does not count
/// against the `timeout` of an action.
///
/// The frames carry the values as they are, not redacted: a tool that
/// shows them applies the `TramaRedactor` of the registry, and shows
/// nothing of a [TramaStepFrame.sensitive] step.
///
/// ```dart
/// final class StepLog implements TramaDebugger {
///   @override
///   void beforeStep(TramaStepFrame frame) => print('> ${frame.location}');
///
///   @override
///   void afterStep(TramaStepFrame frame, Object? result, Object? error) =>
///       print('< ${frame.location} ${error ?? result}');
///
///   @override
///   FutureOr<void> failedStep(
///     TramaStepFrame frame,
///     Object? error, {
///     required bool handled,
///   }) {}
/// }
/// ```
abstract interface class TramaDebugger {
  /// Called before every step, with its arguments already evaluated; the
  /// interpreter awaits the returned future.
  FutureOr<void> beforeStep(TramaStepFrame frame);

  /// Called after every step with its result, or with the `error` the
  /// document sees (`{type, message, data}`) when it failed; before its
  /// `onError` runs. Never pauses. Not called for a step that was
  /// cancelled while it ran.
  void afterStep(TramaStepFrame frame, Object? result, Object? error);

  /// Called when a step failed, after [afterStep] and before its `onError`
  /// runs (or, without one, before the failure goes up), with the [error]
  /// the document sees; [handled] when the step has its own `onError`. The
  /// interpreter awaits the returned future, so a tool may pause on
  /// failures; a sequence cancelled meanwhile stops there.
  FutureOr<void> failedStep(
    TramaStepFrame frame,
    Object? error, {
    required bool handled,
  });
}

/// A step about to run, as [TramaDebugger.beforeStep] sees it.
final class TramaStepFrame {
  /// Creates the frame of [step].
  const TramaStepFrame({
    required this.step,
    required this.invocation,
    required this.scope,
    required this.cancellation,
    this.parent,
    this.trigger,
    this.screen,
    this.session,
    this.args = const {},
    this.depth = 0,
    this.runs = const [],
    this.sensitive = false,
  });

  /// The step.
  final ActionStep step;

  /// The JSON path of the step, such as `root.on.tap[1]`.
  String get location => step.location;

  /// The value of `do`, such as `set` or `shop.pay`.
  String get name => step.name;

  /// The id of this run of the step, unique in the process; the same as
  /// the `invocation` of its [ActionObservation]s.
  final int invocation;

  /// The [invocation] of the step this one is nested in: the `run` or `if`
  /// around it, or the step whose `onError` or `finally` runs it. `null`
  /// at the top of a sequence.
  final int? parent;

  /// What started the sequence.
  final ActionTrigger? trigger;

  /// The id of the screen, or the `source` of a `defer` child.
  final String? screen;

  /// The session that runs the step.
  final TramaSession? session;

  /// The arguments of the step, evaluated, before the step runs:
  ///
  /// | Step | Arguments |
  /// |---|---|
  /// | registered action, method of a node | its arguments |
  /// | `set` | `path`, `value` |
  /// | `if` | `condition` (a `bool`) |
  /// | `run` | `action`, `args` |
  /// | `return` | `value` |
  /// | `emit` | `name`, `data` |
  final Map<String, Object?> args;

  /// The local variables the step sees (`event`, `item`, the `as` of the
  /// steps before it, `error` in `onError`). Read only: do not change its
  /// maps.
  final Scope scope;

  /// How many `run` levels deep the step is; 0 in the list of an event.
  final int depth;

  /// The names of the `run` actions the step is inside, outermost first.
  final List<String> runs;

  /// Completes when the sequence is cancelled (a `restart`, `dispose`).
  final CancelSignal cancellation;

  /// Whether the step is a sensitive action (or an `emit` marked
  /// `sensitive`): its [args], result and error must not be shown.
  final bool sensitive;
}
