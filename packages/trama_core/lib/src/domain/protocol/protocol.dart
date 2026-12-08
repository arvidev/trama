/// Constants of the document protocol: the versions this SDK reads, the
/// three data roots and the reserved action and event names.
///
/// ```dart
/// Protocol.roots; // {state, env, params}
/// Protocol.controlActions.contains('set'); // true
/// ```
abstract final class Protocol {
  /// The oldest protocol version (`"sdui"` in the document) this SDK reads.
  static const minVersion = 1;

  /// The newest protocol version this SDK reads.
  static const maxVersion = 1;

  /// The version of the expression grammar.
  static const grammarVersion = 1;

  /// The root of the screen state, the only writable root. A bare name
  /// (`count`) reads `state.count`.
  static const stateRoot = 'state';

  /// The root of the app environment, read only: what the host passes with
  /// `env:` and `setEnv`, shared with `defer` children (user, locale,
  /// theme, flags).
  static const envRoot = 'env';

  /// The root of the parameters the screen was opened with, read only:
  /// what `push` (or the host) passes, checked against the document
  /// `params`.
  static const paramsRoot = 'params';

  /// The read roots of expressions: the screen state, the app environment
  /// and the screen parameters.
  static const roots = {stateRoot, envRoot, paramsRoot};

  /// The control flow actions, interpreted by the SDK itself; they can
  /// never be registered.
  static const controlActions = {
    'set',
    'if',
    'run',
    'return',
    'emit',
    'parallel',
    'unawaited',
  };

  /// Asked when the user tries to leave a screen whose `canPop` is false;
  /// the screen closes when the handler ends with `return true`.
  static const popRequestEvent = 'popRequest';

  /// Document events fired by the screen lifecycle: `init` (on `start`),
  /// `dispose` and `popRequest`. The other names in the document `on`
  /// arrive through `TramaSession.dispatch`.
  static const lifecycleEvents = {'init', 'dispose', popRequestEvent};

  /// The deepest chain of `run` steps (an action that runs another one,
  /// that runs another one...). The step that would go deeper fails with
  /// an `ActionException` (`error.type` `action`), which `onError` can
  /// handle; recursion is allowed up to this depth.
  static const maxRunDepth = 64;

  /// The deepest nesting of a document: nodes inside nodes, steps inside
  /// steps (`if`, `onError`, `finally`) and lists or maps inside values.
  /// A deeper document is a `TramaFormatException`, never a stack
  /// overflow.
  static const maxDocumentDepth = 256;
}
