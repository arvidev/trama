import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

export 'harness.dart' show expr, label, set;

/// A step that emits the event [name] with [data].
Map<String, Object?> emit(String name, [Object? data]) => {
  'do': 'emit',
  'name': name,
  'data': data,
};

/// A step that calls the method [method] of the node [target].
Map<String, Object?> method(
  String target,
  String method, [
  Map<String, Object?> args = const {},
]) => {'do': method, 'target': target, ...args};

/// A screen of `materialComponents` in a `MaterialApp`; [scaffold] puts it
/// in the body of a `Scaffold`.
class Shown {
  Shown(
    Map<String, Object?> root, {
    Map<String, Object?> state = const {},
    Map<String, Object?> actions = const {},
  }) {
    document = TramaDocument.parse({
      'sdui': 1,
      'state': state,
      'actions': actions,
      'root': root,
    });
    final registry = (TramaWidgets()..use(materialComponents)).freeze();
    issues = [
      for (final issue in tramaValidate(document, registry.catalog))
        if (issue.severity == Severity.error) issue,
    ];
    controller = TramaController(
      document: document,
      registry: registry,
      onError: errors.add,
      onEvent: events.add,
    );
  }

  late final TramaDocument document;
  late final TramaController controller;
  late final List<TramaIssue> issues;
  final errors = <TramaError>[];
  final events = <TramaEvent>[];

  /// The names of the emitted events, in order.
  List<String> get names => [for (final event in events) event.name];

  /// The data of the emitted events named [name], in order.
  List<Object?> data(String name) => [
    for (final event in events)
      if (event.name == name) event.data,
  ];

  Object? read(String path) => controller.read(path);
}

/// Validates and shows [root] in a `MaterialApp`; the document must have
/// no error. With [scaffold], the screen is the body of a `Scaffold`.
Future<Shown> show(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?> actions = const {},
  bool scaffold = true,
}) async {
  final screen = Shown(root, state: state, actions: actions);
  expect(screen.issues, isEmpty, reason: '${screen.issues}');
  addTearDown(screen.controller.dispose);
  final Widget view = TramaView(controller: screen.controller);
  await tester.pumpWidget(
    MaterialApp(home: scaffold ? Scaffold(body: view) : view),
  );
  return screen;
}

/// The only widget of type [T] inside the `TramaView`.
T one<T extends Widget>(WidgetTester tester) => tester.widget<T>(
  find.descendant(of: find.byType(TramaView), matching: find.byType(T)),
);
