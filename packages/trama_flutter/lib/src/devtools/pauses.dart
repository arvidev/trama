import 'dart:async';
import 'dart:collection';

import 'package:trama_core/renderer.dart';

import 'tree.dart';

/// A breakpoint set by the tab or an editor (D17).
///
/// | `kind` | Stops |
/// |---|---|
/// | `action` | before a step, by its exact `location`, or by its `name` (`shop.pay`) |
/// | `node` | before the first step of any handler (`on.*`) of the node `node` |
/// | `expression` | before any step where `expression` turns true (`mode: always`: while true) |
/// | `state` | after the step that wrote a path under `path` (a write outside steps: before the next step anywhere) |
/// | `failure` | when a step fails, before its `onError` (`unhandledOnly`: only steps without one) |
///
/// Any of them may have a `screen`, a `condition` (an expression, true to
/// stop), a `hitCondition` (`3`: the third hit; `%3`: every third; `>=3`:
/// from the third on) and a `logMessage`, which makes it a logpoint: the
/// text, with `${expression}` parts, goes to the log and nothing stops.
/// With `wholeApp` the whole app stops in the Dart debugger instead.
final class Breakpoint {
  /// Reads the breakpoint the tool sent.
  Breakpoint.fromJson(Map<Object?, Object?> json)
    : id = '${json['id']}',
      kind = _kinds.contains(json['kind']) ? json['kind']! as String : 'action',
      location = json['location'] as String?,
      name = json['name'] as String?,
      screen = json['screen'] as String?,
      node = json['node'] as String?,
      expression = json['expression'] as String?,
      always = json['mode'] == 'always',
      path = json['path'] as String?,
      unhandledOnly = json['unhandledOnly'] == true,
      condition = _text(json['condition']),
      hitCondition = _text(json['hitCondition']),
      logMessage = _text(json['logMessage']),
      wholeApp = json['wholeApp'] == true,
      author = json['author'] as String?,
      enabled = json['enabled'] != false;

  static const _kinds = {'action', 'node', 'expression', 'state', 'failure'};

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  /// The id the tool gave it.
  final String id;

  /// `action`, `node`, `expression`, `state` or `failure`.
  final String kind;

  /// The exact location of the step, for `action`.
  final String? location;

  /// The value of `do`, for `action` without location.
  final String? name;

  /// The screen it is limited to, or `null` for any.
  final String? screen;

  /// The node id, for `node`.
  final String? node;

  /// The expression watched, for `expression`.
  final String? expression;

  /// For `expression`: stop whenever it is true, not only when it turns.
  final bool always;

  /// The state path watched, for `state`, with what is under it.
  final String? path;

  /// For `failure`: only steps without their own `onError`.
  final bool unhandledOnly;

  /// An expression that must be true for it to stop.
  final String? condition;

  /// Which hits stop: `3`, `%3` or `>=3`.
  final String? hitCondition;

  /// Makes it a logpoint: this text goes to the log, nothing stops.
  final String? logMessage;

  /// Stops the whole app in the Dart debugger, not only trama.
  final bool wholeApp;

  /// Who set it, such as `mcp`; `null` for the tab.
  final String? author;

  /// Whether it stops; an expression that fails turns it off.
  bool enabled;

  /// How many times it was reached (its condition true).
  int hits = 0;

  /// Why it was turned off, when an expression failed.
  String? error;

  final Map<Object?, bool> _last = {};

  static final _firstStep = RegExp(r'\[0\]$');

  /// Whether the step of [frame] is where an `action` or `node`
  /// breakpoint stops.
  bool at(TramaStepFrame frame) {
    if (screen != null && frame.screen != screen) return false;
    if (kind == 'node') {
      return frame.parent == null &&
          frame.trigger?.node == node &&
          _firstStep.hasMatch(frame.location);
    }
    if (location != null) return frame.location == location;
    return name != null && frame.name == name;
  }

  /// Counts a hit and tells whether [hitCondition] lets it stop.
  bool hit() {
    hits += 1;
    final rule = hitCondition?.replaceAll(' ', '');
    if (rule == null) return true;
    int? number(String text) => int.tryParse(text);
    if (rule.startsWith('%')) {
      final every = number(rule.substring(1));
      return every != null && every > 0 && hits % every == 0;
    }
    if (rule.startsWith('>=')) return hits >= (number(rule.substring(2)) ?? 0);
    if (rule.startsWith('>')) return hits > (number(rule.substring(1)) ?? 0);
    if (rule.startsWith('==')) return hits == number(rule.substring(2));
    return hits == number(rule);
  }

  /// The JSON the tool gets.
  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind,
    'location': ?location,
    'name': ?name,
    'screen': ?screen,
    'node': ?node,
    'expression': ?expression,
    if (kind == 'expression') 'mode': always ? 'always' : 'rising',
    'path': ?path,
    if (kind == 'failure') 'unhandledOnly': unhandledOnly,
    'condition': ?condition,
    'hitCondition': ?hitCondition,
    'logMessage': ?logMessage,
    'wholeApp': wholeApp,
    'author': ?author,
    'enabled': enabled,
    'hits': hits,
    'error': ?error,
  };
}

/// A sequence stopped before a step (or after the one that failed, or
/// wrote a watched path).
final class Pause {
  Pause._(
    this.id,
    this.frame,
    this.level,
    this.reason,
    this.breakpoint,
    this.extra,
    this.author,
  );

  /// Unique in the process.
  final int id;

  /// The step that waits (for `failure`, the step that failed).
  final TramaStepFrame frame;

  /// How deep the step is in its sequence: 0 for the steps of the event,
  /// one more inside each `run`, `if`, `onError` or `finally`.
  final int level;

  /// `breakpoint`, `step` (Next, Step into, Step out), `pause` (Pause
  /// all), `state` or `failure`.
  final String reason;

  /// The id of the breakpoint that stopped it.
  final String? breakpoint;

  /// For `failure`, `{error}`; for `state`, the change: `{path, old,
  /// value, author}`.
  final Map<String, Object?> extra;

  /// Who caused the pause (set the breakpoint, asked to pause or to step),
  /// such as `mcp`; `null` for the tab.
  final String? author;

  final Completer<void> _done = Completer<void>();
}

/// What a step of the tool evaluates: [expression] in the scope of
/// [frame].
typedef StepEval = Object? Function(TramaStepFrame frame, String expression);

/// Pausing (D49): only trama by default, the step waiting on a future while
/// the app, its timers and the tools go on; with a `wholeApp` breakpoint,
/// the whole app in the Dart debugger. While trama is paused every other
/// sequence of every session waits before its next step (the gate, D65).
final class Pauses {
  /// Creates the pauses.
  Pauses({
    required this.post,
    required this.evaluate,
    required this.shown,
    required this.log,
    required this.breakApp,
    required this.changed,
  });

  /// Sends `trama:paused` and `trama:resumed`.
  final void Function(String kind, Map<String, Object?> data, Pause pause) post;

  /// Evaluates the expressions of breakpoints and logpoints.
  final StepEval evaluate;

  /// What a logpoint shows of the [value] of [expression] (redacted).
  final Object? Function(TramaStepFrame frame, String expression, Object? value)
  shown;

  /// Writes the text of a logpoint to the log.
  final void Function(TramaStepFrame? frame, Breakpoint breakpoint, String text)
  log;

  /// Stops the whole app at [pause] and returns the command the tool left
  /// (`continue`, `next`, `in`, `out`) when it resumes; [pause] is `null`
  /// for a write outside steps, described by [change].
  final String? Function(Pause? pause, Map<String, Object?> change) breakApp;

  /// Tells the tools that [breakpoint] changed (turned off by an error).
  final void Function(Breakpoint breakpoint) changed;

  /// The breakpoints, as the tool last set them.
  List<Breakpoint> breakpoints = const [];

  /// The sequence stopped now (only trama), if any.
  Pause? get current => _current;
  Pause? _current;

  bool _pauseNext = false;
  String? _pauseAuthor;
  ({String mode, int? trigger, int level, bool wholeApp, String? author})?
  _stepping;
  ({int? trigger, Breakpoint breakpoint, Map<String, Object?> change})?
  _written;
  int _epoch = 0;
  int _nextPause = 0;
  final LinkedHashMap<int, int> _levels = LinkedHashMap();
  final List<Completer<void>> _waiters = [];

  /// Completes when the current pause ends: a future of the root zone, so
  /// code on a fake clock (a widget test) can wait for it in real time,
  /// while a tool resumes through the VM service.
  Future<void> resumed() {
    final waiter = Zone.root.run(Completer<void>.new);
    if (_current == null) {
      Zone.root.run(waiter.complete);
    } else {
      _waiters.add(waiter);
    }
    return waiter.future;
  }

  /// Called by the debugger before every step.
  FutureOr<void> before(TramaStepFrame frame) {
    final parent = frame.parent;
    final level = parent == null ? 0 : (_levels[parent] ?? 0) + 1;
    _levels[frame.invocation] = level;
    if (_levels.length > 10000) _levels.remove(_levels.keys.first);
    if (_current != null) return _gate(frame, level);
    return _check(frame, level);
  }

  Future<void> _gate(TramaStepFrame frame, int level) async {
    final epoch = _epoch;
    for (var pause = _current; pause != null; pause = _current) {
      await pause._done.future;
    }
    if (epoch != _epoch || frame.cancellation.isCancelled) return;
    await _check(frame, level);
  }

  FutureOr<void> _check(TramaStepFrame frame, int level) {
    final stepping = _stepping;
    if (_pauseNext) {
      return _pause(
        frame,
        level,
        'pause',
        null,
        const {},
        author: _pauseAuthor,
      );
    }
    if (stepping != null &&
        stepping.trigger == frame.trigger?.id &&
        switch (stepping.mode) {
          'in' => true,
          'out' => level < stepping.level,
          _ => level <= stepping.level,
        }) {
      return _pause(
        frame,
        level,
        'step',
        null,
        const {},
        wholeApp: stepping.wholeApp,
        author: stepping.author,
      );
    }
    final written = _written;
    if (written != null &&
        (written.trigger == null || written.trigger == frame.trigger?.id)) {
      _written = null;
      return _pause(
        frame,
        level,
        'state',
        written.breakpoint,
        written.change,
        author: written.breakpoint.author,
      );
    }
    for (final breakpoint in breakpoints) {
      if (!breakpoint.enabled) continue;
      final stops = switch (breakpoint.kind) {
        'action' || 'node' => breakpoint.at(frame),
        'expression' => _turnsTrue(breakpoint, frame),
        _ => false,
      };
      if (!stops || !_passes(breakpoint, frame)) continue;
      return _pause(
        frame,
        level,
        'breakpoint',
        breakpoint,
        const {},
        wholeApp: breakpoint.wholeApp,
        author: breakpoint.author,
      );
    }
    return null;
  }

  /// Called by the debugger when a step failed, before its `onError`.
  FutureOr<void> failed(TramaStepFrame frame, Object? error, bool handled) {
    for (final breakpoint in breakpoints) {
      if (!breakpoint.enabled || breakpoint.kind != 'failure') continue;
      if (breakpoint.unhandledOnly && handled) continue;
      if (breakpoint.screen != null && frame.screen != breakpoint.screen) {
        continue;
      }
      if (!_passes(breakpoint, frame)) continue;
      return _pause(
        frame,
        _levels[frame.invocation] ?? 0,
        'failure',
        breakpoint,
        {'error': error},
        wholeApp: breakpoint.wholeApp,
        author: breakpoint.author,
      );
    }
    return null;
  }

  /// Called for every state change: [trigger] is the sequence of the step
  /// that wrote, `null` for a write outside steps; [frame] is that step.
  void wrote(
    String? screen,
    int? trigger,
    TramaStepFrame? frame,
    Map<String, Object?> change,
  ) {
    for (final breakpoint in breakpoints) {
      if (!breakpoint.enabled || breakpoint.kind != 'state') continue;
      if (breakpoint.screen != null && screen != breakpoint.screen) continue;
      final path = breakpoint.path ?? '';
      if (!overlaps('${change['path']}', path)) continue;
      if (frame != null && !_passes(breakpoint, frame)) continue;
      if (frame == null && !breakpoint.hit()) continue;
      if (breakpoint.wholeApp) {
        final command = breakApp(null, {
          ...change,
          'breakpoint': breakpoint.id,
        });
        if (command != null && command != 'continue') _pauseNext = true;
        return;
      }
      _written = (trigger: trigger, breakpoint: breakpoint, change: change);
      return;
    }
  }

  bool _turnsTrue(Breakpoint breakpoint, TramaStepFrame frame) {
    if (breakpoint.screen != null && frame.screen != breakpoint.screen) {
      return false;
    }
    final bool value;
    try {
      value = tramaTruthy(evaluate(frame, breakpoint.expression ?? 'false'));
    } on Object catch (error) {
      _turnOff(breakpoint, error);
      return false;
    }
    final before = breakpoint._last[frame.session];
    breakpoint._last[frame.session] = value;
    return breakpoint.always ? value : value && before != true;
  }

  /// The condition, the hit count and the logpoint of [breakpoint], which
  /// is at [frame]: whether it stops.
  bool _passes(Breakpoint breakpoint, TramaStepFrame frame) {
    final condition = breakpoint.condition;
    if (condition != null) {
      try {
        if (!tramaTruthy(evaluate(frame, condition))) return false;
      } on Object catch (error) {
        _turnOff(breakpoint, error);
        return false;
      }
    }
    if (!breakpoint.hit()) return false;
    final message = breakpoint.logMessage;
    if (message == null) return true;
    log(frame, breakpoint, _interpolate(message, frame));
    return false;
  }

  static final _part = RegExp(r'\$\{([^}]*)\}');

  String _interpolate(String message, TramaStepFrame frame) =>
      message.replaceAllMapped(_part, (match) {
        final expression = match.group(1)!;
        try {
          return '${shown(frame, expression, evaluate(frame, expression))}';
        } on Object catch (error) {
          return '<$error>';
        }
      });

  void _turnOff(Breakpoint breakpoint, Object error) {
    breakpoint
      ..enabled = false
      ..error = '$error';
    changed(breakpoint);
  }

  FutureOr<void> _pause(
    TramaStepFrame frame,
    int level,
    String reason,
    Breakpoint? breakpoint,
    Map<String, Object?> extra, {
    bool wholeApp = false,
    String? author,
  }) {
    _pauseNext = false;
    _pauseAuthor = null;
    _stepping = null;
    final pause = Pause._(
      ++_nextPause,
      frame,
      level,
      reason,
      breakpoint?.id,
      extra,
      author,
    );
    if (wholeApp) {
      final command = breakApp(pause, extra);
      if (command == 'next' || command == 'in' || command == 'out') {
        _stepping = (
          mode: command!,
          trigger: frame.trigger?.id,
          level: level,
          wholeApp: true,
          author: author,
        );
      }
      return null;
    }
    _current = pause;
    post('trama:paused', const {}, pause);
    unawaited(
      frame.cancellation.cancelled.then((_) => _release(pause, 'cancelled')),
    );
    return pause._done.future;
  }

  /// Pauses before the next step of any sequence; [author] (such as
  /// `mcp`) is told in the pause.
  void pauseAll({String? author}) {
    _pauseNext = true;
    _pauseAuthor = author;
  }

  /// Lets the stopped sequence go on: `continue`, or `next` (the next step
  /// of the same list or of a shallower one), `in` (the next step, inside
  /// `run`, `if`, `onError` or `finally` too) or `out` (the next step of a
  /// shallower list).
  void resume(String mode, {String? author}) {
    final pause = _current;
    if (pause == null) throw StateError('nothing is paused');
    if (!const {'continue', 'next', 'in', 'out'}.contains(mode)) {
      throw ArgumentError.value(mode, 'mode', 'continue, next, in or out');
    }
    if (mode != 'continue') {
      _stepping = (
        mode: mode,
        trigger: pause.frame.trigger?.id,
        level: pause.level,
        wholeApp: false,
        author: author,
      );
    }
    _release(pause, mode);
  }

  /// Releases every pause, the waiting sequences and the stepping, as a
  /// hot reload does.
  void releaseAll(String why) {
    _epoch++;
    _pauseNext = false;
    _stepping = null;
    _written = null;
    final pause = _current;
    if (pause != null) _release(pause, why);
  }

  /// Releases the pause of [session], which was closed.
  void closed(TramaSession session) {
    final pause = _current;
    if (pause != null && identical(pause.frame.session, session)) {
      _release(pause, 'closed');
    }
  }

  void _release(Pause pause, String why) {
    if (!identical(_current, pause)) return;
    _current = null;
    post('trama:resumed', {'reason': why}, pause);
    pause._done.complete();
    for (final waiter in _waiters) {
      Zone.root.run(waiter.complete);
    }
    _waiters.clear();
  }
}
