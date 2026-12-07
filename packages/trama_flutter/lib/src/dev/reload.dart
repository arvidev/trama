import 'package:trama_core/trama.dart';

import '../controller.dart';

/// Swaps the document of [controller] for [next], a newer version of the
/// same screen, keeping the state that fits it: a key keeps its value
/// when [next] still declares it (and it is not a feed) and the value has
/// the JSON type of its new initial value, a `null` on either side
/// fitting. The other keys start from their initial value in [next]; the
/// keys [next] no longer declares go away. The shared keys stay where
/// they are.
///
/// Returns false, changing nothing, when [next] does not fit the params
/// the screen was opened with: the caller opens it from scratch.
bool replaceKeepingState(TramaController controller, TramaDocument next) {
  final before = controller.document.initialState;
  final initial = <String, Object?>{...next.initialState};
  for (final MapEntry(:key, :value) in next.initialState.entries) {
    if (!before.containsKey(key) || next.feeds.containsKey(key)) continue;
    final Object? current;
    try {
      current = controller.read(key);
    } on Object {
      continue;
    }
    if (sameJsonType(current, value)) initial[key] = current;
  }
  try {
    controller.replace(_withInitialState(next, initial));
    return true;
  } on ArgumentError {
    return false;
  }
}

/// Whether [a] and [b] are both maps, lists, strings, numbers or booleans,
/// or one of them is `null`.
bool sameJsonType(Object? a, Object? b) {
  if (a == null || b == null) return true;
  return switch ((a, b)) {
    (Map(), Map()) || (List(), List()) || (String(), String()) => true,
    (num(), num()) || (bool(), bool()) => true,
    _ => false,
  };
}

/// [document] starting from [initialState].
TramaDocument _withInitialState(
  TramaDocument document,
  Map<String, Object?> initialState,
) => TramaDocument(
  version: document.version,
  id: document.id,
  initialState: Map.unmodifiable(initialState),
  functions: document.functions,
  actions: document.actions,
  templates: document.templates,
  on: document.on,
  root: document.root,
  ignoredKeys: document.ignoredKeys,
  params: document.params,
  canPop: document.canPop,
  shared: document.shared,
  feeds: document.feeds,
  sensitive: document.sensitive,
);
