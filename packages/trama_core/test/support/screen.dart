import 'package:trama_core/renderer.dart';

import 'core_functions.dart';

/// A test screen opened with the registry [setup] already frozen.
final class TestScreen {
  TestScreen(
    Map<String, Object?> json, {
    void Function(TramaRegistry<void> registry)? setup,
    Map<String, Object?> env = const {},
  }) {
    final registry = TramaRegistry<void>();
    setup?.call(registry);
    snapshot = registry.freeze();
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      env: env,
      functions: coreFunctionMap,
      actions: snapshot.actions,
      extensions: snapshot.extensions,
      onError: errors.add,
      onEvent: events.add,
    );
  }

  late final RegistrySnapshot<void> snapshot;
  late final TramaSession session;
  final List<TramaError> errors = [];
  final List<TramaEvent> events = [];

  Future<Object?> run(String name, [Map<String, Object?> args = const {}]) =>
      session.run(name, args: args);

  Object? read(String path) => session.read(path);
}

ActionDefinition action(
  String name,
  ActionHandler handler, {
  bool sensitive = false,
  Duration? timeout,
}) => ActionDefinition(
  ActionSpec(name, sensitive: sensitive, timeout: timeout),
  handler,
);
