import '../../domain/errors.dart';
import '../../domain/protocol/route_match.dart';
import '../../domain/protocol/screen_id.dart';

export '../../domain/protocol/route_match.dart';
import '../actions/action_call.dart' show NodeArgument;
import '../actions/cancel.dart';

/// What the renderer offers to actions besides the state. In Flutter it is
/// a `FlutterActionContext`, with the `BuildContext` of whoever fired the
/// action.
///
/// Outside Flutter, pass `ActionContext(navigator: ...)` to
/// `TramaSession.start`, `handle`, `run` and `requestPop` so that `push`,
/// `pop` and the other navigation actions have somewhere to go:
///
/// ```dart
/// final navigator = FakeNavigator();
/// await session.start(context: ActionContext(navigator: navigator));
/// ```
abstract interface class ActionContext {
  /// A context with only a [navigator], for tests and renderers that do not
  /// need more.
  const factory ActionContext({TramaNavigator? navigator}) = _BasicContext;

  /// An empty context, for actions fired outside a renderer.
  static const ActionContext none = _BasicContext();

  /// The navigator of the screen that fired the action, or `null` when the
  /// action runs outside a screen. The navigation actions fail without one.
  TramaNavigator? get navigator;
}

final class _BasicContext implements ActionContext {
  const _BasicContext({this.navigator});

  @override
  final TramaNavigator? navigator;
}

/// What a navigation opens: a trama screen ([ScreenTarget]), a route of the
/// app ([RouteTarget]) or, in a dialog or sheet, a node of the calling
/// screen ([NodeTarget]).
///
/// ```json
/// {"do": "push", "screen": "shop/product", "params": {"id": 7}}
/// {"do": "push", "route": "/profile", "arguments": {"tab": 2}}
/// {"do": "showGeneralDialog", "child": {"type": "text", "props": {"data": "Hi"}}}
/// ```
sealed class NavigationTarget {
  const NavigationTarget();

  /// The name the route of this target carries (`RouteSettings.name` in
  /// Flutter): the screen id or the route name; `null` for a node.
  String? get name;
}

/// A trama screen [id] opened with [params]; it runs in a session of its
/// own.
final class ScreenTarget extends NavigationTarget {
  /// The screen [id] with [params].
  const ScreenTarget(this.id, {this.params = const {}});

  /// The screen to open.
  final ScreenId id;

  /// The screen parameters.
  final Map<String, Object?> params;

  @override
  String get name => id.value;

  @override
  String toString() => 'screen ${id.value}';
}

/// A route of the app, by [name], with [arguments], as
/// `Navigator.pushNamed(name, arguments: arguments)`.
final class RouteTarget extends NavigationTarget {
  /// The route [name] with [arguments].
  const RouteTarget(this.name, {this.arguments});

  @override
  final String name;

  /// The route arguments.
  final Object? arguments;

  @override
  String toString() => 'route $name';
}

/// A node of the calling screen, shown in a dialog or sheet with the
/// session of that screen: it reads and writes the same state.
final class NodeTarget extends NavigationTarget {
  /// Shows [node].
  const NodeTarget(this.node);

  /// The node and the locals of the step that asked for it.
  final NodeArgument node;

  @override
  String? get name => null;

  @override
  String toString() => 'node ${node.node.location}';
}

/// A dialog, sheet or other overlay to show: its [type] (`generalDialog`,
/// and the types a design system adds, such as `dialog` and
/// `modalBottomSheet`), its [content] and the [options] of the call.
///
/// The navigator hands it to the presenter registered for [type]
/// (`TramaRegistry.presenter`); `FlutterNavigator` of `trama_flutter`
/// does it.
final class Presentation {
  /// Shows [content] as [type] with [options].
  const Presentation(
    this.type,
    this.content, {
    this.options = const {},
    this.cancellation = CancelSignal.never,
  });

  /// The kind of overlay, as `generalDialog`.
  final String type;

  /// What the overlay shows.
  final NavigationTarget content;

  /// The other arguments of the call, already evaluated, such as
  /// `barrierDismissible`.
  final Map<String, Object?> options;

  /// Cancelled when the sequence that asked for it is cancelled (the
  /// screen went away, a `restart`); the navigator closes the overlay.
  final CancelSignal cancellation;

  /// The same presentation with another [content] or [options].
  Presentation copyWith({
    NavigationTarget? content,
    Map<String, Object?>? options,
  }) => Presentation(
    type,
    content ?? this.content,
    options: options ?? this.options,
    cancellation: cancellation,
  );

  @override
  String toString() => '$type of $content';
}

/// Opens and closes trama screens, app routes, dialogs and sheets, with
/// the methods of the Flutter `Navigator`. The Flutter adapter lives in
/// `trama_flutter` (`FlutterNavigator`); tests use `FakeNavigator`.
///
/// Only [push] and [pop] must be written; the other methods have a default
/// built on them (and [popUntil] and [present] fail until written), so a
/// navigator over the router of the app starts small. The futures complete
/// with the value the opened route pops with; the action hands it,
/// normalized to JSON, to `as`.
///
/// ```dart
/// final class LoggingNavigator extends TramaNavigator {
///   LoggingNavigator(this.inner);
///
///   final TramaNavigator inner;
///
///   @override
///   Future<Object?> push(
///     NavigationTarget target, {
///     ActionContext context = ActionContext.none,
///   }) {
///     print('push $target');
///     return inner.push(target, context: context);
///   }
///
///   @override
///   void pop([Object? result, ActionContext context = ActionContext.none]) =>
///       inner.pop(result, context);
/// }
/// ```
abstract base class TramaNavigator {
  /// Base constructor of the navigators.
  const TramaNavigator();

  /// Pushes [target] and completes with the value its route pops with.
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  });

  /// Closes the route of the screen that asked (the dialog, when the node
  /// that fired is inside one) with [result].
  void pop([Object? result, ActionContext context = ActionContext.none]);

  /// Replaces the current route with [target]; whoever pushed the current
  /// one receives [result]. By default, [pop] and then [push].
  Future<Object?> pushReplacement(
    NavigationTarget target, {
    Object? result,
    ActionContext context = ActionContext.none,
  }) {
    pop(result, context);
    return push(target, context: context);
  }

  /// Pushes [target] and removes the routes below it until the one [until]
  /// matches. By default, [popUntil] and then [push].
  Future<Object?> pushAndRemoveUntil(
    NavigationTarget target,
    RouteMatch until, {
    ActionContext context = ActionContext.none,
  }) {
    popUntil(until, context: context);
    return push(target, context: context);
  }

  /// Pops the current route with [result] and pushes [target]. By
  /// default, [pop] and then [push].
  Future<Object?> popAndPush(
    NavigationTarget target, {
    Object? result,
    ActionContext context = ActionContext.none,
  }) {
    pop(result, context);
    return push(target, context: context);
  }

  /// Pops the route of the screen when its guards allow it (`popScope`,
  /// `canPop` and `on.popRequest` of the document); `true` when the request
  /// was handled (the route closed, or a guard took it), as
  /// `Navigator.maybePop`. By default, [pop] when [canPop].
  Future<bool> maybePop([
    Object? result,
    ActionContext context = ActionContext.none,
  ]) async {
    if (!canPop(context: context)) return false;
    pop(result, context);
    return true;
  }

  /// Pops routes until the one [until] matches. Fails with an
  /// [ActionException] naming it when no route matches; a navigator that
  /// cannot see its stack (the Flutter one) stops at the first route
  /// before failing. Fails by default.
  void popUntil(
    RouteMatch until, {
    ActionContext context = ActionContext.none,
  }) => throw ActionException('$runtimeType does not support "popUntil"');

  /// Whether there is a route to go back to. `true` by default.
  bool canPop({ActionContext context = ActionContext.none}) => true;

  /// Shows [presentation] (a dialog, a sheet) and completes with the value
  /// it pops with. Fails by default.
  Future<Object?> present(
    Presentation presentation, {
    ActionContext context = ActionContext.none,
  }) => Future.error(
    ActionException(
      '$runtimeType does not present "${presentation.type}"',
    ),
  );
}

/// A navigation that goes through the `NavigationMiddleware`s: one class
/// per method of [TramaNavigator]. Switch over it in a middleware to guard
/// or rewrite routes.
///
/// ```dart
/// NavigationMiddleware.of((request, next) => switch (request) {
///   Push(target: ScreenTarget(:final id))
///       when id.namespace == 'account' && !user.signedIn =>
///     next(Push(ScreenTarget(ScreenId.parse('auth/login')),
///         context: request.context)),
///   _ => next(request),
/// });
/// ```
sealed class NavigationRequest {
  const NavigationRequest({this.context = ActionContext.none});

  /// The renderer context of whoever asked to navigate.
  final ActionContext context;

  /// The name of the action, as `push`.
  String get action;

  /// Sends this request to [navigator] and returns its result.
  Future<Object?> applyTo(TramaNavigator navigator);
}

/// `{"do": "push", "screen": "ns/x", "params": {...}}` or
/// `{"do": "push", "route": "/profile", "arguments": ...}`.
final class Push extends NavigationRequest {
  /// Pushes [target].
  const Push(this.target, {super.context});

  /// What to open.
  final NavigationTarget target;

  @override
  String get action => 'push';

  /// The same request with another [target].
  Push copyWith({NavigationTarget? target}) =>
      Push(target ?? this.target, context: context);

  @override
  Future<Object?> applyTo(TramaNavigator navigator) =>
      navigator.push(target, context: context);
}

/// `{"do": "pushReplacement", ...target, "result": ...}`.
final class PushReplacement extends NavigationRequest {
  /// Replaces the current route with [target], handing [result] to whoever
  /// pushed it.
  const PushReplacement(this.target, {this.result, super.context});

  /// What to open.
  final NavigationTarget target;

  /// The value of the route that is replaced.
  final Object? result;

  @override
  String get action => 'pushReplacement';

  /// The same request with another [target].
  PushReplacement copyWith({NavigationTarget? target}) =>
      PushReplacement(target ?? this.target, result: result, context: context);

  @override
  Future<Object?> applyTo(TramaNavigator navigator) =>
      navigator.pushReplacement(target, result: result, context: context);
}

/// `{"do": "pushAndRemoveUntil", ...target, "until": "first"}`.
final class PushAndRemoveUntil extends NavigationRequest {
  /// Pushes [target] and removes the routes below it until [until].
  const PushAndRemoveUntil(this.target, this.until, {super.context});

  /// What to open.
  final NavigationTarget target;

  /// The route that stays below [target].
  final RouteMatch until;

  @override
  String get action => 'pushAndRemoveUntil';

  /// The same request with another [target].
  PushAndRemoveUntil copyWith({NavigationTarget? target}) =>
      PushAndRemoveUntil(target ?? this.target, until, context: context);

  @override
  Future<Object?> applyTo(TramaNavigator navigator) =>
      navigator.pushAndRemoveUntil(target, until, context: context);
}

/// `{"do": "popAndPush", ...target, "result": ...}`.
final class PopAndPush extends NavigationRequest {
  /// Pops the current route with [result] and pushes [target].
  const PopAndPush(this.target, {this.result, super.context});

  /// What to open.
  final NavigationTarget target;

  /// The value of the route that is popped.
  final Object? result;

  @override
  String get action => 'popAndPush';

  /// The same request with another [target].
  PopAndPush copyWith({NavigationTarget? target}) =>
      PopAndPush(target ?? this.target, result: result, context: context);

  @override
  Future<Object?> applyTo(TramaNavigator navigator) =>
      navigator.popAndPush(target, result: result, context: context);
}

/// `{"do": "pop", "result": ...}`.
final class Pop extends NavigationRequest {
  /// Pops with [result].
  const Pop([this.result, ActionContext context = ActionContext.none])
    : super(context: context);

  /// The value handed back to whoever pushed the route.
  final Object? result;

  @override
  String get action => 'pop';

  @override
  Future<Object?> applyTo(TramaNavigator navigator) {
    navigator.pop(result, context);
    return Future.value();
  }
}

/// `{"do": "maybePop", "result": ..., "as": "handled"}`; completes with
/// whether the request was handled.
final class MaybePop extends NavigationRequest {
  /// Pops with [result] when the guards allow it.
  const MaybePop([this.result, ActionContext context = ActionContext.none])
    : super(context: context);

  /// The value handed back to whoever pushed the route.
  final Object? result;

  @override
  String get action => 'maybePop';

  @override
  Future<Object?> applyTo(TramaNavigator navigator) =>
      navigator.maybePop(result, context);
}

/// `{"do": "popUntil", "until": "shop/home"}`.
final class PopUntil extends NavigationRequest {
  /// Pops until [until].
  const PopUntil(this.until, {super.context});

  /// The route that stays.
  final RouteMatch until;

  @override
  String get action => 'popUntil';

  @override
  Future<Object?> applyTo(TramaNavigator navigator) {
    navigator.popUntil(until, context: context);
    return Future.value();
  }
}

/// `{"do": "showGeneralDialog", "child": {...}}` and the other actions that
/// show a dialog or a sheet.
final class Present extends NavigationRequest {
  /// Shows [presentation].
  const Present(this.presentation, {super.context});

  /// What to show and how.
  final Presentation presentation;

  @override
  String get action => 'present ${presentation.type}';

  /// The same request with another [presentation].
  Present copyWith({Presentation? presentation}) =>
      Present(presentation ?? this.presentation, context: context);

  @override
  Future<Object?> applyTo(TramaNavigator navigator) =>
      navigator.present(presentation, context: context);
}
