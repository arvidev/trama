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
void materialPresentations<B>(TramaRegistry<B> registry) {
  ActionDefinition picker(ActionSpec spec, String type) =>
      ActionDefinition(spec, (call) {
        return call.ports.navigate(
          Present(
            Presentation(
              type,
              RouteTarget(spec.name, arguments: call.args),
              options: call.args,
              cancellation: call.cancellation,
            ),
            context: call.context,
          ),
        );
      });
  ActionDefinition nothing(ActionSpec spec) =>
      ActionDefinition(spec, (_) => null);
  registry
    ..reserve(basicCatalog)
    ..action(presentAction(MaterialActionSpecs.showDialog, 'dialog'))
    ..action(
      presentAction(MaterialActionSpecs.showAdaptiveDialog, 'adaptiveDialog'),
    )
    ..action(
      presentAction(
        MaterialActionSpecs.showModalBottomSheet,
        'modalBottomSheet',
      ),
    )
    ..action(picker(MaterialActionSpecs.showSnackBar, 'snackBar'))
    ..action(nothing(MaterialActionSpecs.hideCurrentSnackBar))
    ..action(nothing(MaterialActionSpecs.removeCurrentSnackBar))
    ..action(nothing(MaterialActionSpecs.clearSnackBars))
    ..action(picker(MaterialActionSpecs.showDatePicker, 'datePicker'))
    ..action(picker(MaterialActionSpecs.showDateRangePicker, 'dateRangePicker'))
    ..action(picker(MaterialActionSpecs.showTimePicker, 'timePicker'));
}
