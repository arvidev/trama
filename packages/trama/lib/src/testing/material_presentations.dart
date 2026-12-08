import 'package:trama_core/trama.dart';

import '../catalog.dart';
import '../material_actions.dart';

/// The Material actions of `package:trama` (`showDialog`,
/// `showModalBottomSheet`, `showSnackBar`, the pickers...) for a screen
/// opened in a `TramaSession` without Flutter.
///
/// Each one sends a `Present` to the navigator of the session, with the
/// presentation type the app uses, so a `FakeNavigator` answers it by
/// type, as it answers a `push` by screen id:
///
/// | Action | Type | `FakeNavigator` key |
/// |---|---|---|
/// | `showDialog` | `dialog` | `'dialog'` |
/// | `showAdaptiveDialog` | `adaptiveDialog` | `'adaptiveDialog'` |
/// | `showModalBottomSheet` | `modalBottomSheet` | `'modalBottomSheet'` |
/// | `showSnackBar` | `snackBar` | `'snackBar'` |
/// | `showDatePicker`, `showDateRangePicker`, `showTimePicker` | `datePicker`, `dateRangePicker`, `timePicker` | the same |
///
/// `hideCurrentSnackBar`, `removeCurrentSnackBar` and `clearSnackBars` do
/// nothing. The module reserves `basicCatalog` first, since the names of
/// these actions have no dot.
///
/// ```dart
/// final registry = (TramaRegistry<void>()
///       ..use(coreFunctions)
///       ..use(sdkActions)
///       ..use(materialPresentations))
///     .freeze();
/// navigator.answer('dialog', (_) => true); // the user confirms
/// navigator.answer('datePicker', (_) => '2026-12-24');
/// ```
void materialPresentations<B>(TramaRegistry<B> registry) => registry
  ..reserve(basicCatalog)
  ..handler(ShowDialog.fromJson, const PresentHandler('dialog'))
  ..handler(ShowAdaptiveDialog.fromJson, const PresentHandler('adaptiveDialog'))
  ..handler(
    ShowModalBottomSheet.fromJson,
    const PresentHandler('modalBottomSheet'),
  )
  ..handler(ShowSnackBar.fromJson, const _PresentArgs('snackBar'))
  ..handler(HideCurrentSnackBar.fromJson, const _Nothing())
  ..handler(RemoveCurrentSnackBar.fromJson, const _Nothing())
  ..handler(ClearSnackBars.fromJson, const _Nothing())
  ..handler(ShowDatePicker.fromJson, const _PresentArgs('datePicker'))
  ..handler(ShowDateRangePicker.fromJson, const _PresentArgs('dateRangePicker'))
  ..handler(ShowTimePicker.fromJson, const _PresentArgs('timePicker'));

/// Sends a `Present` of [type] with the arguments of the step as the
/// options and as the arguments of a route named after the action.
final class _PresentArgs<A extends TramaAction> extends TramaActionHandler<A> {
  const _PresentArgs(this.type);

  final String type;

  @override
  Future<Object?> handle(A action, ActionCall call) => call.ports.navigate(
    Present(
      Presentation(
        type,
        RouteTarget(action.name, arguments: call.args),
        options: call.args,
        cancellation: call.cancellation,
      ),
      context: call.context,
    ),
  );
}

/// Does nothing.
final class _Nothing<A extends TramaAction> extends TramaActionHandler<A> {
  const _Nothing();

  @override
  Object? handle(A action, ActionCall call) => null;
}
