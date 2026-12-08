import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'component.dart';
import 'watch.dart';

/// Puts a [TramaSharedState] above the trama screens of a page, so the
/// keys their documents list in `shared` live in one place: a write in one
/// fragment rebuilds what reads the same path in every fragment.
///
/// ```dart
/// final checkout = TramaSharedState({'cart': {'items': [], 'total': 0}});
///
/// TramaSharedScope(
///   state: checkout,
///   child: Column(children: [
///     const TramaScreen('cart/summary'),
///     NativeCouponField(onApply: (code) => checkout.write('cart.coupon', code)),
///     const Expanded(child: TramaScreen('cart/items')),
///   ]),
/// )
/// ```
///
/// Every `TramaScreen` below it opens with the state (another [state]
/// opens them again). A screen without the scope keeps the keys local,
/// with the initial value of its document. Dialogs and sheets opened from
/// below it (`showTramaGeneralDialog` and the `show*` actions) see it too;
/// pages pushed on the navigator do not, as with any inherited widget.
///
/// The page owns [state]: create it once (in a `State`, a provider) and
/// read or write it directly with `read`, `write` and `watch`.
class TramaSharedScope extends InheritedWidget {
  /// Shares [state] with the trama screens of [child].
  const TramaSharedScope({
    super.key,
    required this.state,
    required super.child,
  });

  /// The shared state.
  final TramaSharedState state;

  /// The nearest shared state, or `null`.
  static TramaSharedState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TramaSharedScope>()?.state;

  @override
  bool updateShouldNotify(TramaSharedScope oldWidget) =>
      !identical(oldWidget.state, state);
}

final Expando<Map<String, PathWatch>> _sharedWatches = Expando();

/// `watch` for the [TramaSharedState] of a page.
extension TramaSharedStateWatch on TramaSharedState {
  /// The value at [path] as a `ValueListenable` that notifies when it
  /// changes, for native widgets of the page that show shared state:
  ///
  /// ```dart
  /// ValueListenableBuilder(
  ///   valueListenable: checkout.watch('cart.total'),
  ///   builder: (context, total, _) => Text('Total: $total'),
  /// )
  /// ```
  ///
  /// The same [path] gives the same instance, and it listens to the state
  /// only while it has listeners.
  ValueListenable<Object?> watch(String path) =>
      (_sharedWatches[this] ??= {}).putIfAbsent(
        path,
        () => PathWatch(
          () => read(path),
          (onChange) => listen(path, onChange),
        ),
      );
}

/// The widgets a page gives to the `hostSlot` nodes of the screens below
/// it, by name. `TramaView` puts it in the tree; not exported.
class HostSlotScope extends InheritedWidget {
  /// Gives [slots] to the `hostSlot` nodes of [child].
  const HostSlotScope({super.key, required this.slots, required super.child});

  /// The widgets by slot name.
  final Map<String, Widget> slots;

  /// The nearest slots, or `null`.
  static Map<String, Widget>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HostSlotScope>()?.slots;

  @override
  bool updateShouldNotify(HostSlotScope oldWidget) =>
      !mapEquals(oldWidget.slots, slots);
}

/// Module of the `hostSlot` component, part of the protocol. Already
/// included in `coreWidgets`; register it alone only in a registry that
/// does not use `coreWidgets`.
///
/// A `hostSlot` node is a place of the screen the page that shows it fills
/// with a Flutter widget of its own, by name:
///
/// ```json
/// {"type": "hostSlot", "name": "promo",
///  "children": [{"type": "text", "data": "No offers today"}]}
/// ```
///
/// ```dart
/// TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
/// ```
///
/// The child of the node shows when the page gives no widget for the
/// name. The `defer` parts of the screen see the slots of their screen; a
/// node shown in a dialog (`showGeneralDialog` with `child`) too.
void hostSlotWidgets(TramaWidgets registry) =>
    registry.component(const ComponentDefinition(hostSlotSpec, _buildSlot));

Widget _buildSlot(TramaContext c) =>
    _HostSlot(name: c.string('name') ?? '', fallback: c.child);

class _HostSlot extends StatelessWidget {
  const _HostSlot({required this.name, required this.fallback});

  final String name;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) =>
      HostSlotScope.maybeOf(context)?[name] ??
      fallback ??
      const SizedBox.shrink();
}

/// Wraps [body], shown in a dialog or sheet opened from [origin], with the
/// [TramaSharedScope] of [origin] and, with [hostSlots], its slots.
Widget capturePageScopes(
  BuildContext origin,
  Widget body, {
  bool hostSlots = false,
}) {
  var result = body;
  if (hostSlots) {
    final slots = origin.getInheritedWidgetOfExactType<HostSlotScope>()?.slots;
    if (slots != null) result = HostSlotScope(slots: slots, child: result);
  }
  final shared = origin
      .getInheritedWidgetOfExactType<TramaSharedScope>()
      ?.state;
  if (shared != null) result = TramaSharedScope(state: shared, child: result);
  return result;
}
