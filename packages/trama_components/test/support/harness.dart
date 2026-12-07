import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// An expression of the protocol.
Map<String, Object?> expr(String source) => {r'$': source};

/// A step that sets [path] to [value].
Map<String, Object?> set(String path, Object? value) => {
  'do': 'set',
  'path': path,
  'value': value,
};

/// A screen of `widgetComponents` in a `WidgetsApp`, without Material.
class Plain {
  Plain(
    Map<String, Object?> root, {
    Map<String, Object?> state = const {},
    Map<String, Object?> actions = const {},
    void Function(TramaWidgets registry)? setup,
  }) {
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': state,
      'actions': actions,
      'root': root,
    });
    final registry = TramaWidgets()..use(widgetComponents);
    setup?.call(registry);
    final frozen = registry.freeze();
    issues = [
      for (final issue in tramaValidate(document, frozen.catalog))
        if (issue.severity == Severity.error) issue,
    ];
    controller = TramaController(
      document: document,
      registry: frozen,
      onError: errors.add,
      onEvent: events.add,
    );
  }

  late final TramaController controller;

  /// The errors the validation finds in the document.
  late final List<TramaIssue> issues;
  final errors = <TramaError>[];
  final events = <TramaEvent>[];

  Object? read(String path) => controller.read(path);

  Future<void> pump(WidgetTester tester) async {
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: TramaView(controller: controller),
      ),
    );
  }
}

/// Validates and shows [root]; the document must have no error.
Future<Plain> plain(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?> actions = const {},
  void Function(TramaWidgets registry)? setup,
}) async {
  final screen = Plain(root, state: state, actions: actions, setup: setup);
  expect(screen.issues, isEmpty, reason: '${screen.issues}');
  await screen.pump(tester);
  return screen;
}

/// The only widget of type [T] inside the `TramaView`.
T one<T extends Widget>(WidgetTester tester) => tester.widget<T>(
  find.descendant(of: find.byType(TramaView), matching: find.byType(T)),
);

/// Every widget of type [T] inside the `TramaView`.
List<T> all<T extends Widget>(WidgetTester tester) => tester
    .widgetList<T>(
      find.descendant(of: find.byType(TramaView), matching: find.byType(T)),
    )
    .toList();

/// A child that is only a text.
Map<String, Object?> label(String data) => {'type': 'text', 'data': data};
