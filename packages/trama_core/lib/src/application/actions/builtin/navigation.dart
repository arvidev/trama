import '../../../domain/contract/sdk_action_specs.dart';
import '../../../domain/contract/specs.dart';
import '../../../domain/errors.dart';
import '../../../domain/protocol/screen_id.dart';
import '../../ports/navigator.dart';
import '../../registry/definitions.dart';
import '../action_call.dart';

/// `{"do": "push", "screen": "ns/x", "params": {...}, "as": "r"}` or
/// `{"do": "push", "route": "/profile", "arguments": ..., "as": "r"}`.
///
/// Goes through the `NavigationMiddleware`s to the navigator of the screen
/// and completes with the value the opened screen or route pops with,
/// without a deadline.
const pushAction = ActionDefinition(SdkActionSpecs.push, _push);

/// `{"do": "pushReplacement", ...target, "result": ...}`.
const pushReplacementAction = ActionDefinition(
  SdkActionSpecs.pushReplacement,
  _pushReplacement,
);

/// `{"do": "pushAndRemoveUntil", ...target, "until": "first"}`.
const pushAndRemoveUntilAction = ActionDefinition(
  SdkActionSpecs.pushAndRemoveUntil,
  _pushAndRemoveUntil,
);

/// `{"do": "popAndPush", ...target, "result": ...}`.
const popAndPushAction = ActionDefinition(
  SdkActionSpecs.popAndPush,
  _popAndPush,
);

/// `{"do": "pop", "result": ...}`: closes the route of the node that fired
/// and hands `result` to whoever pushed it.
const popAction = ActionDefinition(SdkActionSpecs.pop, _pop);

/// `{"do": "maybePop", "result": ..., "as": "closed"}`.
const maybePopAction = ActionDefinition(SdkActionSpecs.maybePop, _maybePop);

/// `{"do": "popUntil", "until": "shop/home"}`.
const popUntilAction = ActionDefinition(SdkActionSpecs.popUntil, _popUntil);

/// `{"do": "canPop", "as": "back"}`.
const canPopAction = ActionDefinition(SdkActionSpecs.canPop, _canPop);

/// `{"do": "showGeneralDialog", "child": {...}, "as": "r"}`: a dialog
/// without a design of its own, shown by the presenter `generalDialog`.
final showGeneralDialogAction = presentAction(
  SdkActionSpecs.showGeneralDialog,
  'generalDialog',
);

/// The action of [spec] that shows a dialog, a sheet or another overlay:
/// it reads the content (`child`, `screen` with `params` or `route` with
/// `arguments`, exactly one), hands every other argument as an option and
/// sends a [Present] of [type] through the navigation middlewares. `as`
/// receives the value of the `pop` inside the overlay.
///
/// A design system declares its `show*` actions with
/// `SdkActionSpecs.contentArgs` and registers them with this function and
/// a presenter of the same [type]:
///
/// ```dart
/// const showSheetSpec = ActionSpec('showModalBottomSheet', args: {
///   ...SdkActionSpecs.contentArgs,
///   'isScrollControlled': Prop(PropType.boolean),
/// });
/// registry.action(presentAction(showSheetSpec, 'modalBottomSheet'));
/// ```
ActionDefinition presentAction(ActionSpec spec, String type) =>
    ActionDefinition(spec, (call) {
      final content = navigationTarget(call, spec.name, node: true);
      return call.ports.navigate(
        Present(
          Presentation(
            type,
            content,
            options: {
              for (final MapEntry(:key, :value) in call.args.entries)
                if (!SdkActionSpecs.contentArgs.containsKey(key)) key: value,
            },
            cancellation: call.cancellation,
          ),
          context: call.context,
        ),
      );
    });

/// The target of the navigation action [action] in [call]: `screen` with
/// `params` or `route` with `arguments` and, when [node] is true, `child`;
/// exactly one of them. Throws an [ActionException] otherwise.
NavigationTarget navigationTarget(
  ActionCall call,
  String action, {
  bool node = false,
}) {
  final child = node ? call.node('child') : null;
  final screen = call['screen'];
  final route = call['route'];
  final given = [child, screen, route].where((item) => item != null).length;
  if (given != 1) {
    throw ActionException(
      '"$action" needs ${node ? '"child" (a node), ' : ''}"screen" (a trama '
      'screen id) or "route" (an app route), and only one of them',
    );
  }
  if (child != null) {
    if (call['params'] != null || call['arguments'] != null) {
      throw ActionException(
        '"params" goes with "screen" and "arguments" with "route"; "child" '
        'takes neither',
      );
    }
    return NodeTarget(child);
  }
  if (screen != null) {
    if (screen is! String || !ScreenId.isValid(screen)) {
      throw ActionException(
        '"$screen" is not a screen id; use "namespace/name", as "ns/home"',
      );
    }
    final params = call['params'];
    if (params != null && params is! Map) {
      throw ActionException('"params" of "$action" must be a map');
    }
    if (call['arguments'] != null) {
      throw ActionException(
        '"arguments" goes with "route"; a screen takes "params"',
      );
    }
    return ScreenTarget(
      ScreenId.parse(screen),
      params: {
        if (params is Map)
          for (final MapEntry(:key, :value) in params.entries) '$key': value,
      },
    );
  }
  if (route is! String || route.isEmpty) {
    throw ActionException('"route" of "$action" must be a non-empty text');
  }
  if (call['params'] != null) {
    throw ActionException(
      '"params" goes with "screen"; a route takes "arguments"',
    );
  }
  return RouteTarget(route, arguments: call['arguments']);
}

RouteMatch _until(ActionCall call, String action) {
  final until = call['until'];
  if (until is! String || until.isEmpty) {
    throw ActionException(
      '"until" of "$action" must be "first" or a route name (a screen id '
      'or a route)',
    );
  }
  return RouteMatch.parse(until);
}

Future<Object?> _push(ActionCall call) => call.ports.navigate(
  Push(navigationTarget(call, 'push'), context: call.context),
);

Future<Object?> _pushReplacement(ActionCall call) => call.ports.navigate(
  PushReplacement(
    navigationTarget(call, 'pushReplacement'),
    result: call['result'],
    context: call.context,
  ),
);

Future<Object?> _pushAndRemoveUntil(ActionCall call) => call.ports.navigate(
  PushAndRemoveUntil(
    navigationTarget(call, 'pushAndRemoveUntil'),
    _until(call, 'pushAndRemoveUntil'),
    context: call.context,
  ),
);

Future<Object?> _popAndPush(ActionCall call) => call.ports.navigate(
  PopAndPush(
    navigationTarget(call, 'popAndPush'),
    result: call['result'],
    context: call.context,
  ),
);

Future<Object?> _pop(ActionCall call) async {
  await call.ports.navigate(Pop(call['result'], call.context));
  return null;
}

Future<Object?> _maybePop(ActionCall call) =>
    call.ports.navigate(MaybePop(call['result'], call.context));

Future<Object?> _popUntil(ActionCall call) async {
  await call.ports.navigate(
    PopUntil(_until(call, 'popUntil'), context: call.context),
  );
  return null;
}

Object? _canPop(ActionCall call) {
  final navigator = call.context.navigator;
  if (navigator == null) {
    throw ActionException(
      'no navigator: "canPop" needs a screen context with a TramaNavigator '
      '(TramaScreen and TramaView give one)',
    );
  }
  return navigator.canPop(context: call.context);
}
