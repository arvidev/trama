import 'dart:async';

import '../../domain/contract/prop_type.dart';
import '../../domain/errors.dart';
import '../../domain/protocol/action_step.dart';
import '../../domain/protocol/document_codec.dart';
import '../../domain/protocol/document.dart';
import '../../domain/protocol/path.dart';
import '../../domain/protocol/protocol.dart';
import '../../domain/values.dart';
import '../eval/evaluator.dart';
import '../eval/scope.dart';
import '../ports/debugger.dart';
import '../ports/middleware.dart';
import '../ports/observer.dart';
import '../ports/tools.dart';
import '../registry/definitions.dart';
import '../session/session.dart';
import 'action_call.dart';
import 'action_invocation.dart';
import 'normalize.dart';
import 'step_zone.dart';

class _Stop implements Exception {
  const _Stop();
}

class _Return implements Exception {
  const _Return(this.value);
  final Object? value;
}

final class _Failure implements Exception {
  const _Failure(this.report, this.error);

  final TramaError report;
  final Map<String, Object?> error;
}

final class _Sensitive implements Exception {
  const _Sensitive(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

final class _Cancelled {
  const _Cancelled();
}

/// The locals a `parallel` leaves for the next steps: every name of
/// [ParallelStep.exports], `null` until a branch that produced it ends.
final class _Exports {
  _Exports(Set<String> names) : values = {for (final name in names) name: null};

  final Map<String, Object?> values;
}

void _noTokenRelease(CancelToken token) {}

/// The steps one firing ran so far, shared by every `parallel` branch and
/// `unawaited` it starts.
final class _Count {
  int steps = 0;

  /// The turn of the event loop the firing waits for, every
  /// [ActionInterpreter.yieldEvery] steps.
  Future<void>? pause;
}

final class _Run {
  _Run(this.trigger, [_Count? count]) : count = count ?? _Count();

  final ActionTrigger? trigger;

  /// Shared with the branches and the background work this run starts.
  final _Count count;

  /// The `run` actions entered, outermost first; kept only with a debugger.
  List<String>? runs;
}

/// Where a [TramaDebugger] frame of a step is kept between the moment its
/// arguments are evaluated and the moment the step ends.
final class _Slot {
  _Slot(this.debugger);

  final TramaDebugger debugger;
  TramaStepFrame? frame;
}

/// Runs lists of steps: `set`, `if`, `run`, `return` and `emit` right here;
/// a `CallStep` goes to the registered [ActionDefinition] and a
/// `MethodStep` to the node on screen, through [MethodCaller].
///
/// Failures follow `onError`:
///
/// - A step that fails runs its own `onError` with `error` in scope; the
///   sequence then goes on with the next step (its `as` is `null`).
/// - A failure inside a `run` or an `if` that no inner step handles goes up
///   to that `run` or `if`: its `onError` gets the `error` of the inner
///   step, and the sequence of whoever called it goes on. Without an
///   `onError` on the way, the failure is reported once, with the location
///   of the step that failed, and the whole sequence ends.
/// - A failure inside `finally` is reported and does not change the outcome
///   of the step; a `return` inside `finally` only ends the `finally` list.
///
/// A cancelled sequence stops before the next step without reporting
/// anything; `finally` always runs. `run` nests at most
/// [Protocol.maxRunDepth] levels, a firing runs at most [maxSteps] steps
/// (its `parallel` branches and `unawaited` work included), and a long
/// sequence yields to the event loop every [yieldEvery] steps of the
/// firing, so a recursive action never freezes the app and `dispose` can
/// still cancel it.
final class ActionInterpreter {
  /// Creates an interpreter over [evaluator], the registered [actions] and
  /// the named actions of the document.
  ActionInterpreter({
    required Evaluator evaluator,
    this.maxSteps = EvaluationLimits.defaultMaxActionSteps,
    required Map<String, ActionDefinition> actions,
    required StateAccess state,
    required Map<String, List<ActionStep>> Function() namedActions,
    required void Function(TramaError error) report,
    required void Function(
      TramaPath path,
      Object? value,
      StateAuthor author,
      int? invocation,
    )
    commit,
    required String? Function() screen,
    void Function(TramaEvent event)? onEvent,
    Pipeline<ActionInvocation, Object?>? pipeline,
    void Function(TramaObservation event)? observe,
    ActionPorts ports = ActionPorts.none,
    MethodCaller? methods,
    TramaDebugger? debugger,
    TramaSession? session,
    CancelToken Function() backgroundToken = CancelToken.new,
    void Function(CancelToken token) backgroundDone = _noTokenRelease,
  }) : _evaluator = evaluator,
       _backgroundToken = backgroundToken,
       _backgroundDone = backgroundDone,
       _actions = actions,
       _state = state,
       _namedActions = namedActions,
       _report = report,
       _commit = commit,
       _screen = screen,
       _onEvent = onEvent,
       _pipeline = pipeline,
       _observe = observe,
       _ports = ports,
       _methods = methods,
       _debugger = debugger,
       _session = session,
       _observed = observe != null || debugger != null;

  final Evaluator _evaluator;

  /// The most steps one firing runs (see
  /// [EvaluationLimits.maxActionSteps]).
  final int maxSteps;
  final Map<String, ActionDefinition> _actions;
  final StateAccess _state;
  final Map<String, List<ActionStep>> Function() _namedActions;
  final void Function(TramaError error) _report;
  final void Function(
    TramaPath path,
    Object? value,
    StateAuthor author,
    int? invocation,
  )
  _commit;
  final String? Function() _screen;
  final void Function(TramaEvent event)? _onEvent;
  final Pipeline<ActionInvocation, Object?>? _pipeline;
  final void Function(TramaObservation event)? _observe;
  final ActionPorts _ports;
  final MethodCaller? _methods;
  final TramaDebugger? _debugger;
  final TramaSession? _session;
  final bool _observed;

  /// The token of the work an `unawaited` starts: the session cancels it
  /// on `dispose`, not with the sequence that started it.
  final CancelToken Function() _backgroundToken;

  /// Called when the work of an `unawaited` ends.
  final void Function(CancelToken token) _backgroundDone;

  /// Whether steps get invocation ids: someone observes or debugs, the
  /// app or a tool ([TramaTools]).
  bool get _tracing => _observed || TramaTools.debugger != null;

  /// The debugger of the session, or else the one of a tool.
  TramaDebugger? get _stepDebugger => _debugger ?? TramaTools.debugger;

  static int _invocations = 0;
  static int _triggers = 0;

  static final _nodeArgs = Expando<Map<String, TramaNode>>('node arguments');

  /// How many steps a sequence runs before yielding to the event loop.
  static const yieldEvery = 256;

  /// A new [ActionTrigger] for a firing of [event], or `null` when nobody
  /// observes or debugs the steps (nothing is allocated then).
  ActionTrigger? trigger(String event, {String? node, String? location}) =>
      _tracing
      ? ActionTrigger(++_triggers, event: event, node: node, location: location)
      : null;

  /// Runs the list of an event; a `return` only ends the list.
  Future<void> run(
    List<ActionStep> steps,
    Scope scope,
    ActionContext context,
    CancelToken token, {
    ActionTrigger? trigger,
  }) async {
    try {
      await _sequence(steps, scope, context, token, _Run(trigger), 0, null);
    } on _Failure catch (failure) {
      _report(failure.report);
    } on _Stop {
      return;
    } on _Return {
      return;
    }
  }

  /// Runs the list of an event in [scope] and returns the value of its
  /// `return`, or `null` when it ends without one or is cancelled.
  Future<Object?> runReturning(
    List<ActionStep> steps,
    Scope scope,
    ActionContext context,
    CancelToken token, {
    ActionTrigger? trigger,
  }) async {
    try {
      await _sequence(steps, scope, context, token, _Run(trigger), 0, null);
      return null;
    } on _Failure catch (failure) {
      _report(failure.report);
      return null;
    } on _Stop {
      return null;
    } on _Return catch (done) {
      return done.value;
    }
  }

  /// Runs a named action with [args] and returns the value of its `return`.
  Future<Object?> runNamed(
    List<ActionStep> steps,
    Map<String, Object?> args,
    ActionContext context,
    CancelToken token, {
    ActionTrigger? trigger,
  }) async {
    try {
      return await _named(steps, args, context, token, _Run(trigger), 0, null);
    } on _Failure catch (failure) {
      _report(failure.report);
      return null;
    } on _Stop {
      return null;
    }
  }

  /// Runs a named action with [args] like [runNamed], but a failure that
  /// no step handles is not reported: it throws an [ActionException] with
  /// the `type`, `message` and `data` the `onError` would see. Cancelled,
  /// it completes with `null`.
  Future<Object?> runNamedOrThrow(
    List<ActionStep> steps,
    Map<String, Object?> args,
    ActionContext context,
    CancelToken token, {
    ActionTrigger? trigger,
  }) async {
    try {
      return await _named(steps, args, context, token, _Run(trigger), 0, null);
    } on _Failure catch (failure) {
      final error = failure.error;
      throw ActionException(
        '${error['message']}',
        type: '${error['type']}',
        data: error['data'],
      );
    } on _Stop {
      return null;
    }
  }

  Future<Object?> _named(
    List<ActionStep> steps,
    Map<String, Object?> args,
    ActionContext context,
    CancelToken token,
    _Run run,
    int depth,
    int? parent,
  ) async {
    try {
      await _sequence(
        steps,
        Evaluator.rootScope.child(args),
        context,
        token,
        run,
        depth,
        parent,
      );
      return null;
    } on _Return catch (done) {
      return done.value;
    }
  }

  /// Counts a step of the firing of [count] and returns the turn of the
  /// event loop to wait for, if any: every [yieldEvery] steps there is one,
  /// and every branch of the firing waits for the same one, so the event
  /// loop runs even while many branches are busy.
  static Future<void>? _turn(_Count count) {
    if (++count.steps % yieldEvery == 0) {
      count.pause ??= Future<void>(() => count.pause = null);
    }
    return count.pause;
  }

  /// Runs [steps] in order and returns the scope after the last one, with
  /// the `as` of every step.
  Future<Scope> _sequence(
    List<ActionStep> steps,
    Scope scope,
    ActionContext context,
    CancelToken token,
    _Run run,
    int depth,
    int? parent,
  ) async {
    var current = scope;
    for (final step in steps) {
      if (token.isCancelled) throw const _Stop();
      // A branch woken by a turn waits for the next one when the branches
      // woken before it already used up the steps of this turn.
      for (var pause = _turn(run.count); pause != null;) {
        await pause;
        if (token.isCancelled) throw const _Stop();
        pause = run.count.pause;
      }
      final id = _tracing ? ++_invocations : null;
      if (step is UnawaitedStep) {
        _detach(step, current, context, run, depth, id, parent);
        continue;
      }
      final exports = step is ParallelStep ? _Exports(step.exports) : null;
      final always = step.finallySteps;
      final Object? result;
      if (always == null) {
        result = await _attempt(
          step,
          current,
          context,
          token,
          run,
          depth,
          id,
          parent,
          exports,
        );
      } else {
        try {
          result = await _attempt(
            step,
            current,
            context,
            token,
            run,
            depth,
            id,
            parent,
            exports,
          );
        } finally {
          await _cleanup(always, current, context, run, depth, id);
        }
      }
      if (exports != null) current = current.child(exports.values);
      final resultName = step.resultName;
      if (resultName != null) current = current.child({resultName: result});
    }
    return current;
  }

  /// Starts [step] (an `unawaited`) on its own token and returns at once.
  /// Its `onError` and `finally` run with the background work; a failure
  /// nobody handles is reported.
  void _detach(
    UnawaitedStep step,
    Scope scope,
    ActionContext context,
    _Run run,
    int depth,
    int? id,
    int? parent,
  ) {
    final token = _backgroundToken();
    final own = _Run(run.trigger, run.count)..runs = run.runs?.toList();
    Future<void> work() async {
      try {
        try {
          await _attempt(step, scope, context, token, own, depth, id, parent);
        } finally {
          final always = step.finallySteps;
          if (always != null) {
            await _cleanup(always, scope, context, own, depth, id);
          }
        }
      } on _Failure catch (failure) {
        _report(failure.report);
      } on _Stop {
        return;
      } on _Return {
        return;
      } finally {
        _backgroundDone(token);
      }
    }

    unawaited(work());
  }

  /// Runs every branch of [step] at once and waits for all of them; the
  /// locals of the branches that end go to [exports]. Then the first
  /// failure, in the order they happened, fails the step.
  Future<void> _parallel(
    ParallelStep step,
    Scope scope,
    ActionContext context,
    CancelToken token,
    _Run run,
    int depth,
    int? parent,
    _Exports exports,
  ) async {
    (Object, StackTrace)? first;
    Future<void> branch(List<ActionStep> steps) async {
      final own = _Run(run.trigger, run.count)..runs = run.runs?.toList();
      try {
        final end = await _sequence(
          steps,
          scope,
          context,
          token,
          own,
          depth,
          parent,
        );
        final produced = <String, Object?>{};
        for (Scope? at = end; at != null && at != scope; at = at.parent) {
          at.values.forEach(
            (key, value) => produced.putIfAbsent(key, () => value),
          );
        }
        for (final name in {for (final s in steps) ...s.leaves}) {
          if (produced.containsKey(name)) exports.values[name] = produced[name];
        }
      } on _Return {
        return;
      } catch (error, stackTrace) {
        first ??= (error, stackTrace);
      }
    }

    await Future.wait([for (final steps in step.branches) branch(steps)]);
    for (var pause = _turn(run.count); pause != null;) {
      await pause;
      pause = run.count.pause;
    }
    if (token.isCancelled) throw const _Stop();
    if (first case (final error, final stackTrace)) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _cleanup(
    List<ActionStep> steps,
    Scope scope,
    ActionContext context,
    _Run run,
    int depth,
    int? parent,
  ) async {
    try {
      await _sequence(steps, scope, context, CancelToken(), run, depth, parent);
    } on _Failure catch (failure) {
      _report(failure.report);
    } on _Stop {
      return;
    } on _Return {
      return;
    }
  }

  Future<Object?> _attempt(
    ActionStep step,
    Scope scope,
    ActionContext context,
    CancelToken token,
    _Run run,
    int depth,
    int? id,
    int? parent, [
    _Exports? exports,
  ]) async {
    final debugger = _stepDebugger;
    final slot = debugger == null ? null : _Slot(debugger);
    try {
      final result = await _execute(
        step,
        scope,
        context,
        token,
        run,
        depth,
        id,
        parent,
        slot,
        exports,
      );
      if (slot != null) {
        _after(slot, step, scope, token, run, depth, id, parent, result, null);
      }
      return result;
    } on _Stop {
      rethrow;
    } on _Return catch (done) {
      if (slot != null) {
        _after(
          slot,
          step,
          scope,
          token,
          run,
          depth,
          id,
          parent,
          done.value,
          null,
        );
      }
      rethrow;
    } on _Failure catch (failure) {
      if (token.isCancelled) throw const _Stop();
      if (slot != null) {
        _after(
          slot,
          step,
          scope,
          token,
          run,
          depth,
          id,
          parent,
          null,
          failure.error,
        );
      }
      final handler = step.onError;
      if (handler == null) rethrow;
      await _sequence(
        handler,
        scope.child({'error': failure.error}),
        context,
        token,
        run,
        depth,
        id,
      );
      return null;
    } catch (thrown, thrownStack) {
      if (token.isCancelled) throw const _Stop();
      var error = thrown;
      var stackTrace = thrownStack;
      var sensitive = false;
      if (thrown is _Sensitive) {
        error = thrown.error;
        stackTrace = thrown.stackTrace;
        sensitive = true;
      } else {
        sensitive = _isSensitive(step);
      }
      final value = _errorValue(step, error, sensitive);
      final handler = step.onError;
      if (slot != null) {
        _after(slot, step, scope, token, run, depth, id, parent, null, value);
        final frame = slot.frame!;
        final pause = slot.debugger.failedStep(
          frame,
          value,
          handled: handler != null,
        );
        if (pause is Future<void>) {
          await Future.any<void>([pause, token.cancelled]);
        }
        if (token.isCancelled) throw const _Stop();
      }
      if (handler == null) {
        throw _Failure(
          TramaError(
            kind: ErrorKind.action,
            message: sensitive
                ? 'action "${step.name}" failed (${_type(error)}); details '
                      'omitted because the action is sensitive'
                : 'action "${step.name}" failed: ${_message(error)}',
            source: step.location,
            cause: sensitive ? null : error,
            stackTrace: stackTrace,
          ),
          value,
        );
      }
      await _sequence(
        handler,
        scope.child({'error': value}),
        context,
        token,
        run,
        depth,
        id,
      );
      return null;
    }
  }

  /// Tells the debugger that the step ended; a step that failed before its
  /// arguments were evaluated gets a frame without them.
  void _after(
    _Slot slot,
    ActionStep step,
    Scope scope,
    CancelToken token,
    _Run run,
    int depth,
    int? id,
    int? parent,
    Object? result,
    Object? error,
  ) {
    final frame = slot.frame ??= _frame(
      step,
      scope,
      token,
      run,
      depth,
      id,
      parent,
      const {},
      false,
    );
    slot.debugger.afterStep(frame, result, error);
  }

  TramaStepFrame _frame(
    ActionStep step,
    Scope scope,
    CancelToken token,
    _Run run,
    int depth,
    int? id,
    int? parent,
    Map<String, Object?> args,
    bool sensitive,
  ) => TramaStepFrame(
    step: step,
    invocation: id ?? 0,
    parent: parent,
    trigger: run.trigger,
    screen: _screen(),
    session: _session,
    args: args,
    scope: scope,
    depth: depth,
    runs: switch (run.runs) {
      final runs? => List.unmodifiable(runs),
      null => const [],
    },
    cancellation: token,
    sensitive: sensitive,
  );

  /// Calls the debugger before the step, with its evaluated [args], and
  /// waits while it pauses; a sequence cancelled meanwhile stops here.
  Future<void> _before(
    _Slot slot,
    ActionStep step,
    Scope scope,
    CancelToken token,
    _Run run,
    int depth,
    int? id,
    int? parent,
    Map<String, Object?> args, {
    bool sensitive = false,
  }) async {
    final frame = slot.frame = _frame(
      step,
      scope,
      token,
      run,
      depth,
      id,
      parent,
      args,
      sensitive,
    );
    final pause = slot.debugger.beforeStep(frame);
    if (pause is Future<void>) {
      await Future.any<void>([pause, token.cancelled]);
    }
    if (token.isCancelled) throw const _Stop();
  }

  Future<Object?> _execute(
    ActionStep step,
    Scope scope,
    ActionContext context,
    CancelToken token,
    _Run run,
    int depth,
    int? id,
    int? parent,
    _Slot? slot, [
    _Exports? exports,
  ]) async {
    if (run.count.steps > maxSteps) {
      throw ActionException(
        'the firing ran more than $maxSteps action steps (its runs, '
        'parallel branches and unawaited work included); an action that '
        'runs itself more than once per call multiplies its work (raise '
        'EvaluationLimits.maxActionSteps for longer flows)',
      );
    }
    switch (step) {
      case SetStep(:final path, :final value):
        final target = _evaluator.path(path, scope);
        final closures = _evaluator.closures;
        final resolved = _value(value, scope);
        if (_evaluator.closures != closures) _storable(resolved);
        if (slot != null) {
          await _before(slot, step, scope, token, run, depth, id, parent, {
            'path': formatPath(
              target.firstOrNull == Protocol.stateRoot
                  ? target.sublist(1)
                  : target,
            ),
            'value': resolved,
          });
        }
        _commit(target, resolved, StateAuthor.step, id);
        return null;
      case IfStep(:final condition, :final then, :final otherwise):
        final holds = tramaTruthy(_evaluator.eval(condition, scope));
        if (slot != null) {
          await _before(slot, step, scope, token, run, depth, id, parent, {
            'condition': holds,
          });
        }
        await _sequence(
          holds ? then : otherwise,
          scope,
          context,
          token,
          run,
          depth,
          id,
        );
        return null;
      case ParallelStep(:final branches):
        if (slot != null) {
          await _before(slot, step, scope, token, run, depth, id, parent, {
            'branches': branches.length,
          });
        }
        await _parallel(
          step,
          scope,
          context,
          token,
          run,
          depth,
          id,
          exports ?? _Exports(step.exports),
        );
        return null;
      case UnawaitedStep(:final steps):
        if (slot != null) {
          await _before(slot, step, scope, token, run, depth, id, parent, {
            'steps': steps.length,
          });
        }
        await _sequence(steps, scope, context, token, run, depth, id);
        return null;
      case RunStep(:final action, :final args):
        if (depth >= Protocol.maxRunDepth) {
          throw ActionException(
            '"run" of "$action" nested more than ${Protocol.maxRunDepth} '
            'levels; an action that runs itself needs a condition that ends '
            'the recursion',
          );
        }
        final resolved = args == null ? null : _value(args, scope);
        final named = resolved is Map
            ? {
                for (final entry in resolved.entries)
                  '${entry.key}': entry.value,
              }
            : const <String, Object?>{};
        if (slot == null) {
          return _named(
            _namedActions()[action] ?? const [],
            named,
            context,
            token,
            run,
            depth + 1,
            id,
          );
        }
        await _before(slot, step, scope, token, run, depth, id, parent, {
          'action': action,
          'args': named,
        });
        final runs = run.runs ??= [];
        runs.add(action);
        try {
          return await _named(
            _namedActions()[action] ?? const [],
            named,
            context,
            token,
            run,
            depth + 1,
            id,
          );
        } finally {
          runs.removeLast();
        }
      case ReturnStep(:final value):
        final resolved = value == null ? null : _value(value, scope);
        if (slot != null) {
          await _before(slot, step, scope, token, run, depth, id, parent, {
            'value': resolved,
          });
        }
        throw _Return(resolved);
      case EmitStep(:final event, :final data, :final sensitive):
        final name = tramaString(_value(event, scope));
        final payload = data == null ? null : _value(data, scope);
        if (slot != null) {
          await _before(
            slot,
            step,
            scope,
            token,
            run,
            depth,
            id,
            parent,
            {'name': name, 'data': payload},
            sensitive: sensitive,
          );
        }
        _onEvent?.call(TramaEvent(name, payload));
        _observe?.call(
          EventEmitted(
            screen: _screen(),
            name: name,
            data: payload,
            sensitive: sensitive,
          ),
        );
        return null;
      case CallStep():
        return _call(step, scope, context, token, run, depth, id, parent, slot);
      case MethodStep(:final target, :final name, :final args):
        final methods = _methods;
        if (methods == null) {
          throw ActionException(
            'the node "$target" is not on screen',
            type: 'target-unknown',
          );
        }
        final resolved = {
          for (final entry in args.entries)
            entry.key: _value(entry.value, scope),
        };
        if (slot != null) {
          await _before(
            slot,
            step,
            scope,
            token,
            run,
            depth,
            id,
            parent,
            resolved,
          );
        }
        return methods(target, name, resolved, context);
    }
  }

  Future<Object?> _call(
    CallStep step,
    Scope scope,
    ActionContext context,
    CancelToken token,
    _Run run,
    int depth,
    int? id,
    int? parent,
    _Slot? slot,
  ) async {
    final name = step.name;
    final definition = _actions[name];
    if (definition == null) throw ActionException('action not registered');
    final declared = definition.spec.args;
    final locals = definition.spec.locals;
    final resolved = <String, Object?>{
      for (final entry in step.args.entries)
        entry.key: declared[entry.key]?.type is NodeType
            ? NodeArgument(_nodeArg(step, entry.key), scope)
            : locals.containsKey(entry.key)
            ? LocalsArgument(
                (values) => _value(entry.value, scope.child(values)),
              )
            : _value(entry.value, scope),
    };
    final sensitive = definition.isSensitive(resolved, _ports);
    if (slot != null) {
      await _before(
        slot,
        step,
        scope,
        token,
        run,
        depth,
        id,
        parent,
        resolved,
        sensitive: sensitive,
      );
    }
    final observe = _observe;
    if (observe == null) {
      if (!sensitive) return _invoke(definition, resolved, context, token);
      try {
        return await _invoke(definition, resolved, context, token);
      } on _Stop {
        rethrow;
      } catch (error, stackTrace) {
        throw _Sensitive(error, stackTrace);
      }
    }
    final screen = _screen();
    final location = step.location;
    final trigger = run.trigger;
    observe(
      ActionStarted(
        screen: screen,
        name: name,
        args: sensitive ? null : resolved,
        sensitive: sensitive,
        invocation: id,
        parent: parent,
        location: location,
        trigger: trigger,
      ),
    );
    final watch = Stopwatch()..start();
    try {
      final result = id == null
          ? await _invoke(definition, resolved, context, token)
          : await runInStep(
              id,
              () => _invoke(definition, resolved, context, token),
            );
      observe(
        ActionCompleted(
          screen: screen,
          name: name,
          duration: watch.elapsed,
          result: sensitive ? null : result,
          sensitive: sensitive,
          invocation: id,
          parent: parent,
          location: location,
          trigger: trigger,
        ),
      );
      return result;
    } on _Stop {
      observe(
        ActionCancelled(
          screen: screen,
          name: name,
          duration: watch.elapsed,
          invocation: id,
          parent: parent,
          location: location,
          trigger: trigger,
        ),
      );
      rethrow;
    } catch (error, stackTrace) {
      observe(
        token.isCancelled
            ? ActionCancelled(
                screen: screen,
                name: name,
                duration: watch.elapsed,
                invocation: id,
                parent: parent,
                location: location,
                trigger: trigger,
              )
            : ActionFailed(
                screen: screen,
                name: name,
                duration: watch.elapsed,
                errorType: _type(error),
                error: sensitive ? null : error,
                sensitive: sensitive,
                invocation: id,
                parent: parent,
                location: location,
                trigger: trigger,
              ),
      );
      if (sensitive) throw _Sensitive(error, stackTrace);
      rethrow;
    }
  }

  TramaNode _nodeArg(CallStep step, String key) {
    final nodes = _nodeArgs[step] ??= {};
    return nodes[key] ??= DocumentCodec.node(
      step.rawArgs[key],
      '${step.location}.$key',
    );
  }

  Future<Object?> _invoke(
    ActionDefinition definition,
    Map<String, Object?> args,
    ActionContext context,
    CancelToken token,
  ) async {
    final pipeline = _pipeline;
    final outcome = pipeline == null
        ? runActionHandler(definition, args, _state, context, token, _ports)
        : pipeline(
            newActionInvocation(
              definition,
              args: args,
              state: _state,
              context: context,
              screen: _screen(),
              ports: _ports,
              token: token,
            ),
          );
    if (outcome is! Future<Object?>) return normalizeActionResult(outcome);
    final value = await Future.any<Object?>([
      outcome,
      token.cancelled.then((_) => const _Cancelled()),
    ]);
    if (value is _Cancelled || token.isCancelled) throw const _Stop();
    return normalizeActionResult(value);
  }

  Object? _value(TramaValue value, Scope scope) => switch (value) {
    TramaConstant(:final value) => value,
    TramaExprValue(:final expr) => _evaluator.eval(expr, scope),
    TramaListValue(:final items) => _evaluator.checkSize(<Object?>[
      for (final item in items) _value(item, scope),
    ]),
    TramaMapValue(:final entries) => _evaluator.checkSize(<String, Object?>{
      for (final entry in entries.entries)
        entry.key: _value(entry.value, scope),
    }),
  };

  static void _storable(Object? value) {
    switch (value) {
      case TramaCallable():
        throw ActionException(
          'a function (lambda) cannot be stored in the state; store the '
          'data and call the function where it is read',
        );
      case List():
        value.forEach(_storable);
      case Map():
        value.values.forEach(_storable);
    }
  }

  bool _isSensitive(ActionStep step) {
    if (step is! CallStep) return false;
    final definition = _actions[step.name];
    if (definition == null) return false;
    return definition.isSensitive({
      for (final MapEntry(:key, :value) in step.args.entries)
        if (value case TramaConstant(:final value)) key: value,
    }, _ports);
  }

  static String _type(Object error) => switch (error) {
    ActionException(:final type) => type,
    ExpressionException() => 'expression',
    _ => 'action',
  };

  static String _message(Object error) => switch (error) {
    ActionException(:final message) => message,
    ExpressionException(:final message) => message,
    StateError(:final message) => message,
    ArgumentError(:final message) => '$message',
    _ => '$error',
  };

  static Map<String, Object?> _errorValue(
    ActionStep step,
    Object error,
    bool sensitive,
  ) => {
    'type': _type(error),
    'message': !sensitive || error is ActionException
        ? _message(error)
        : 'action "${step.name}" failed',
    'data': error is ActionException ? error.data : null,
  };
}

/// Calls the method [method] of the node with id [target] on screen, with
/// the evaluated [args]; what a `MethodStep` runs. The renderer gives one
/// (the node builders expose their methods); it throws an
/// [ActionException] of type `target-unknown` when no such node is on
/// screen, or `method-unknown` when it does not expose the method.
typedef MethodCaller = FutureOr<Object?> Function(
  String target,
  String method,
  Map<String, Object?> args,
  ActionContext context,
);
