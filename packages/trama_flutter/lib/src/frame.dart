import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Runs [callback] where the app may change widgets: right away, or after
/// the current frame when called while the framework builds, lays out or
/// finalizes the tree (`SchedulerPhase.persistentCallbacks`).
///
/// The SDK delivers through it everything that reaches code of the app
/// from inside a frame: `onError`, `onEvent`, `TramaScreen.onController`
/// and the start of a screen (`on.init`). Callbacks of the same frame run
/// in the order they were deferred. Without a Flutter binding (a plain
/// Dart test) it runs [callback] right away.
void runOutsideBuild(VoidCallback callback) {
  final binding = _binding();
  if (binding != null &&
      binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    binding.addPostFrameCallback((_) => callback());
  } else {
    callback();
  }
}

SchedulerBinding? _binding() {
  try {
    return SchedulerBinding.instance;
  } on Object {
    return null;
  }
}

/// Reports the route of its place in the tree to [onRoute] when it is
/// inserted and whenever the route changes, without rebuilding anything
/// else: its `build` returns the same [child].
///
/// The SDK uses it to find the route of a screen when closing it without
/// making the screen itself depend on [ModalRoute], which notifies on every
/// push and pop above it.
class RouteProbe extends StatefulWidget {
  /// Reports the route around [child] to [onRoute].
  const RouteProbe({super.key, required this.onRoute, required this.child});

  /// Receives the route, or `null` outside one.
  final ValueChanged<ModalRoute<Object?>?> onRoute;

  /// The content.
  final Widget child;

  @override
  State<RouteProbe> createState() => _RouteProbeState();
}

class _RouteProbeState extends State<RouteProbe> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.onRoute(ModalRoute.of(context));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
