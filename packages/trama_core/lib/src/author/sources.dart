part of 'author.dart';

/// Whether the DSL records where screens and action steps are written; the
/// export turns it on to write the source maps. Off, the cost is reading
/// this flag once per action.
var _recordSources = false;

/// Where each action step and screen was written: the stack of its
/// constructor, kept only while [_recordSources] is on.
final _writtenAt = Expando<StackTrace>();

/// The action that produced each step of a generated document, keyed by the
/// JSON map of the step.
final _stepOf = Expando<Action>();

void _wrote(Object value) {
  if (_recordSources) _writtenAt[value] = StackTrace.current;
}

/// Whether the DSL records where screens and action steps are written
/// ([generateWithSources] reads it). The export turns it on before it
/// generates the screens and the source maps; it costs one
/// `StackTrace.current` per action written.
bool get recordSources => _recordSources;
set recordSources(bool value) => _recordSources = value;

/// A screen generated with where its parts were written: the [json] of
/// [Screen.toJson], the stack of each step by its JSON path (the
/// `location` the runtime gives the step, as `root.on.tap[0]`), and the
/// stack of the screen constructor (the `super(id)` of its class).
final class GeneratedScreen {
  GeneratedScreen._(this.json, this.steps, this.screen);

  /// The document, as [Screen.toJson] gives it.
  final Map<String, Object?> json;

  /// The stack of each action step, by its JSON path. Empty when
  /// [recordSources] was off when the actions were written.
  final Map<String, StackTrace> steps;

  /// The stack of the constructor of the screen, or `null`.
  final StackTrace? screen;
}

/// Generates [screen] as [Screen.toJson] does, and tells where each action
/// step was written, while [recordSources] is on. The export writes this as
/// the source map of the screen.
GeneratedScreen generateWithSources(Screen screen) {
  final json = screen.toJson();
  final steps = <String, StackTrace>{};
  void visit(Object? value, String path) {
    if (value is Map) {
      final action = _stepOf[value];
      if (action != null) {
        final stack = _stackOf(action);
        if (stack != null) steps[path] = stack;
      }
      value.forEach((key, child) {
        visit(child, path.isEmpty ? '$key' : '$path.$key');
      });
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        visit(value[i], '$path[$i]');
      }
    }
  }

  visit(json, '');
  return GeneratedScreen._(json, steps, _writtenAt[screen]);
}

/// The stack of [action]; a step changed by `onError`, `whenComplete` or
/// `into` was written where its inner step was (or its `Do.all`).
StackTrace? _stackOf(Action action) {
  switch (action) {
    case _Mod(:final step):
      final inner = _flat(step);
      return (inner.length == 1 ? _stackOf(inner.single) : _writtenAt[step]) ??
          _writtenAt[action];
    case Handler(action: final inner):
      return _stackOf(inner);
    default:
      return _writtenAt[action];
  }
}
