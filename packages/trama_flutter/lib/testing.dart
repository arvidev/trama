/// Helpers to test trama screens and hybrid fragments in `flutter test`,
/// on top of the test doubles of `package:trama_core/testing.dart`
/// ([FakeService], [FakeNavigator], [RecordingObserver], [MemoryStorage]
/// and [MapSource]), which this library re-exports.
///
/// [pumpTramaScreen] shows a document, its JSON or a DSL `Screen` with the
/// components of the app and fake services; [TramaTester.of] takes the
/// fragment of a real Flutter page. A [TramaTester] reads and writes the
/// state, finds nodes by id, taps and types into them, drives feeds and
/// forms and settles: it pumps until no frame is scheduled and no request
/// of its fake services is waiting.
///
/// ```dart
/// testWidgets('the cart shows the total', (tester) async {
///   final api = FakeService()
///     ..replyJson('GET', '/cart', 200, {'total': 12});
///   final screen = await pumpTramaScreen(
///     tester,
///     CartScreen(), // a Screen of the DSL, a TramaDocument or its JSON
///     components: materialComponents,
///     services: {shopApi: api},
///     app: (screen) => MaterialApp(home: Scaffold(body: screen)),
///   );
///   expect(screen.read('cart.total'), 12);
///   await screen.tap('checkout');
///   expect(screen.navigator.pushed, ['shop/checkout']);
/// });
/// ```
///
/// It depends on `flutter_test`: import it only from tests.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_core/testing.dart';
import 'package:trama_core/widgets.dart' as dsl show Screen;

import 'src/controller.dart' show TramaControllerInternals;
import 'src/devtools/agent.dart';
import 'src/devtools/guard.dart';
import 'trama_flutter.dart';

export 'package:trama_core/testing.dart';

/// Shows [screen] in a widget test and lets it start: a [TramaDocument],
/// its JSON (a `Map`) or a `Screen` of the DSL.
///
/// The registry has [components] (`materialComponents`,
/// `widgetComponents` or the module of your design system), the
/// [services] by contract (their [FakeService]s are the ones [TramaTester.settle]
/// waits for) and whatever [setup] adds (actions, functions, middlewares,
/// observers). The screen navigates with [navigator]; without one, with a
/// new [FakeNavigator] ([TramaTester.navigator]), or over the real routes
/// of [app] when [fakeNavigator] is false. [app] wraps
/// the screen in the app of the test, a bare `WidgetsApp` by default:
///
/// ```dart
/// app: (screen) => MaterialApp(home: Scaffold(body: screen)),
/// ```
///
/// The document must be valid for the registry; the controller is
/// disposed at the end of the test.
Future<TramaTester> pumpTramaScreen(
  WidgetTester tester,
  Object screen, {
  required void Function(TramaWidgets registry) components,
  Map<ServiceSpec, TramaService> services = const {},
  void Function(TramaWidgets registry)? setup,
  Map<String, Object?> params = const {},
  Map<String, Object?> env = const {},
  Map<String, Widget>? hostSlots,
  TramaNavigator? navigator,
  bool fakeNavigator = true,
  Widget Function(Widget screen)? app,
}) async {
  final document = switch (screen) {
    final TramaDocument document => document,
    final Map<String, Object?> json => TramaDocument.parse(json),
    final dsl.Screen screen => TramaDocument.parse(screen.toJson()),
    _ => throw ArgumentError.value(
      screen,
      'screen',
      'a TramaDocument, its JSON or a Screen of the DSL',
    ),
  };
  final registry = TramaWidgets()..use(components);
  services.forEach(registry.service);
  setup?.call(registry);
  final snapshot = registry.freeze();
  final issues = [
    for (final issue in snapshot.validate(document))
      if (issue.severity == Severity.error) issue,
  ];
  if (issues.isNotEmpty) {
    throw TestFailure('the screen is not valid:\n${issues.join('\n')}');
  }
  final errors = <TramaError>[];
  final events = <TramaEvent>[];
  final controller = TramaController(
    document: document,
    registry: snapshot,
    params: params,
    env: env,
    onError: errors.add,
    onEvent: events.add,
  );
  addTearDown(controller.dispose);
  final fake = navigator ?? (fakeNavigator ? FakeNavigator() : null);
  final view = TramaView(
    controller: controller,
    navigator: fake,
    hostSlots: hostSlots,
  );
  await tester.pumpWidget((app ?? _bareApp)(view));
  final result = TramaTester._(
    tester,
    controller,
    fakes: [
      for (final service in services.values)
        if (service is FakeService) service,
    ],
    errors: errors,
    events: events,
    navigator: fake is FakeNavigator ? fake : null,
  );
  await result.settle();
  return result;
}

Widget _bareApp(Widget screen) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
  ),
  home: screen,
);

/// A trama screen (or fragment) on screen in a widget test, with what it
/// reported: [errors], [events] and the [navigator] it uses.
final class TramaTester {
  TramaTester._(
    this.tester,
    this.controller, {
    required this.fakes,
    required this.errors,
    required this.events,
    this.navigator,
  });

  /// The fragment of a real page: the screen of the [TramaView] around the
  /// first widget [within] finds (a node of the fragment, or a widget of
  /// the page inside it). [fakes] are the services [settle] waits for.
  /// [events] collects what the screen emits from now on.
  ///
  /// ```dart
  /// await tester.pumpWidget(app);
  /// final items = TramaTester.of(tester, find.byKey(const Key('add')));
  /// await items.tap('add');
  /// expect(items.read('cart.count'), 1);
  /// ```
  factory TramaTester.of(
    WidgetTester tester,
    Finder within, {
    List<FakeService> fakes = const [],
  }) {
    final view = find.ancestor(of: within, matching: find.byType(TramaView));
    final controller = tester.widget<TramaView>(view.first).controller;
    final events = <TramaEvent>[];
    final subscription = controller.events.listen(events.add);
    // Awaiting cancel() of the events inside testWidgets can hang the test.
    addTearDown(() => unawaited(subscription.cancel()));
    return TramaTester._(
      tester,
      controller,
      fakes: fakes,
      errors: [],
      events: events,
    );
  }

  /// The tester of the test.
  final WidgetTester tester;

  /// The controller of the screen: `run`, `watch`, `setEnv` and the rest.
  final TramaController controller;

  /// The fake services [settle] waits for.
  final List<FakeService> fakes;

  /// The errors the screen reported, when [pumpTramaScreen] built it; the
  /// fragment of [TramaTester.of] reports to the app.
  final List<TramaError> errors;

  /// The events the screen emitted (`emit`), in order.
  final List<TramaEvent> events;

  /// The [FakeNavigator] the screen navigates with, or `null` when it
  /// navigates the routes of the app.
  final FakeNavigator? navigator;

  /// The names of [events], in order.
  List<String> get eventNames => [for (final event in events) event.name];

  /// The state at [path] (`cart.total`, `orders.items`, `params.id`).
  Object? read(String path) => controller.read(path);

  /// Writes [value] to the state at [path] and lets the screen rebuild.
  Future<void> write(String path, Object? value) {
    controller.write(path, value);
    return settle();
  }

  /// The widget of the node with the id [id]. An item of a `for` is
  /// `id/key`, the key of the item (`order/42`), or `id/index` without
  /// one.
  Finder node(String id) => find.byKey(ValueKey<String>(id));

  /// Taps the node [id] and settles.
  Future<void> tap(String id) async {
    await tester.tap(node(id));
    await settle();
  }

  /// Types [text] into the text field of the node [id] and settles.
  Future<void> enterText(String id, String text) async {
    await tester.enterText(
      find.descendant(of: node(id), matching: find.byType(EditableText)),
      text,
    );
    await settle();
  }

  /// Runs `on.<event>` of the screen with `event = data`, as the app does
  /// with `TramaController.dispatch`, and settles.
  Future<void> dispatch(String event, [Object? data]) async {
    unawaited(controller.dispatch(event, data));
    await settle();
  }

  /// Calls the method [method] of the node [target] and settles: the
  /// `validate`, `save` and `reset` of a `form`, the `animateTo` of a
  /// list. Completes with what the method returns.
  Future<Object?> call(
    String target,
    String method, [
    Map<String, Object?> args = const {},
  ]) async {
    final result = controller.call(target, method, args)..ignore();
    await settle();
    return result;
  }

  /// The state of the feed [name]: `items`, `status`, `end`, `error`.
  Map<String, Object?>? feed(String name) => switch (read(name)) {
    final Map<Object?, Object?> state => {
      for (final MapEntry(:key, :value) in state.entries) '$key': value,
    },
    _ => null,
  };

  /// Asks for the next page of the feed [name] and settles.
  Future<void> loadMore(String name) async {
    unawaited(controller.session.loadMore(name));
    await settle();
  }

  /// Reloads the feed [name] from the start and settles.
  Future<void> refresh(String name) async {
    unawaited(controller.session.refresh(name));
    await settle();
  }

  /// Scrolls the scrollable of the node [id] to its end until it stops
  /// growing, settling after each move: a scrollable bound to a feed loads
  /// its pages on the way.
  Future<void> scrollToEnd(String id) async {
    final scrollable = find
        .descendant(of: node(id), matching: find.byType(Scrollable))
        .first;
    ScrollPosition position() =>
        tester.state<ScrollableState>(scrollable).position;
    for (var i = 0; i < 100; i++) {
      final end = position().maxScrollExtent;
      position().jumpTo(end);
      await settle();
      if (position().maxScrollExtent == end) return;
    }
    throw TestFailure('the scrollable "$id" never reached its end');
  }

  /// Pumps until the screen is still: no frame scheduled and no request
  /// of [fakes] waiting. Runs on the fake clock of the test, so latencies
  /// and transitions do not slow it down; fails when the screen does not
  /// settle within [timeout] of fake time.
  Future<void> settle({Duration timeout = const Duration(minutes: 1)}) async {
    final end = tester.binding.clock.now().add(timeout);
    while (true) {
      await tester.pumpAndSettle();
      // A tool (DevTools, VS Code) paused trama at a breakpoint: wait, in
      // real time, until it resumes through the VM service.
      final paused = tramaDevToolsEnabled
          ? TramaDevToolsAgent.instance?.whilePaused
          : null;
      if (paused != null) {
        await tester.runAsync(() => paused);
        continue;
      }
      if (fakes.every((service) => service.inFlight == 0)) return;
      if (tester.binding.clock.now().isAfter(end)) {
        throw TestFailure('the screen did not settle: a request is waiting');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
}
