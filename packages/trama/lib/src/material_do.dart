import 'package:trama_core/authoring.dart';
import 'package:trama_core/widgets.dart';

import 'material_actions.dart';

/// The Material actions in the DSL, as members of [Do] with the names and
/// the parameters of Flutter: [showDialog], [showModalBottomSheet],
/// [showSnackBar], [hideCurrentSnackBar], [removeCurrentSnackBar],
/// [clearSnackBars], [showDatePicker], [showDateRangePicker] and
/// [showTimePicker] (the contracts of [MaterialActionSpecs]).
///
/// ```dart
/// final confirm = local<bool?>('confirm');
///
/// FilledButton(
///   onPressed: Do.showDialog(
///     builder: (context) => AlertDialog(
///       title: const Text('Delete the order?'),
///       actions: [
///         TextButton(onPressed: Do.pop(false), child: const Text('Cancel')),
///         FilledButton(onPressed: Do.pop(true), child: const Text('Delete')),
///       ],
///     ),
///     into: confirm,
///   ).then(Do.when(confirm, then: Do.showSnackBar(
///     const SnackBar(content: Text('Deleted')),
///   ))),
///   child: const Text('Delete'),
/// )
/// ```
extension MaterialDo on DoActions {
  /// `{"do": "showDialog", ...}`, as `showDialog` of Material: shows the
  /// widget of [builder] or [child] (a node of this screen, with its
  /// state), a trama [screen] with [params] or the route [routeName] of
  /// the app with [arguments], exactly one, in a Material dialog; [into]
  /// receives the value of the `pop` inside it, `null` when the barrier
  /// dismisses it.
  Action showDialog<T extends Object?>({
    Widget Function(BuildContext context)? builder,
    Widget? child,
    Object? screen,
    Map<String, Object?>? params,
    Object? routeName,
    Object? arguments,
    Object? barrierDismissible,
    Color? barrierColor,
    Object? barrierLabel,
    Object? useSafeArea,
    Object? useRootNavigator,
    Object? anchorPoint,
    Object? traversalEdgeBehavior,
    Object? fullscreenDialog,
    Object? requestFocus,
    Object? animationStyle,
    Ref<T>? into,
  }) => present(
    MaterialActionSpecs.showDialog,
    child: _content('showDialog', builder, child),
    screen: screen,
    params: params,
    routeName: routeName,
    arguments: arguments,
    options: {
      'barrierDismissible': barrierDismissible,
      'barrierColor': barrierColor,
      'barrierLabel': barrierLabel,
      'useSafeArea': useSafeArea,
      'useRootNavigator': useRootNavigator,
      'anchorPoint': anchorPoint,
      'traversalEdgeBehavior': traversalEdgeBehavior,
      'fullscreenDialog': fullscreenDialog,
      'requestFocus': requestFocus,
      'animationStyle': animationStyle,
    },
    into: into,
  );

  /// `{"do": "showAdaptiveDialog", ...}`, as `showAdaptiveDialog` of
  /// Material: shows the widget of [builder] or [child], a trama [screen]
  /// with [params] or the route [routeName] with [arguments], exactly one,
  /// in a Cupertino dialog on iOS and macOS and a Material one elsewhere;
  /// [into] receives the value of the `pop` inside it, `null` when the
  /// barrier dismisses it.
  ///
  /// ```dart
  /// Do.showAdaptiveDialog(
  ///   builder: (context) => AlertDialog.adaptive(
  ///     title: const Text('Delete the order?'),
  ///     actions: [
  ///       TextButton(onPressed: Do.pop(true), child: const Text('Delete')),
  ///     ],
  ///   ),
  ///   into: confirm,
  /// )
  /// ```
  Action showAdaptiveDialog<T extends Object?>({
    Widget Function(BuildContext context)? builder,
    Widget? child,
    Object? screen,
    Map<String, Object?>? params,
    Object? routeName,
    Object? arguments,
    Object? barrierDismissible,
    Color? barrierColor,
    Object? barrierLabel,
    Object? useSafeArea,
    Object? useRootNavigator,
    Object? anchorPoint,
    Object? traversalEdgeBehavior,
    Object? requestFocus,
    Object? animationStyle,
    Ref<T>? into,
  }) => present(
    MaterialActionSpecs.showAdaptiveDialog,
    child: _content('showAdaptiveDialog', builder, child),
    screen: screen,
    params: params,
    routeName: routeName,
    arguments: arguments,
    options: {
      'barrierDismissible': barrierDismissible,
      'barrierColor': barrierColor,
      'barrierLabel': barrierLabel,
      'useSafeArea': useSafeArea,
      'useRootNavigator': useRootNavigator,
      'anchorPoint': anchorPoint,
      'traversalEdgeBehavior': traversalEdgeBehavior,
      'requestFocus': requestFocus,
      'animationStyle': animationStyle,
    },
    into: into,
  );

  /// `{"do": "showModalBottomSheet", ...}`, as `showModalBottomSheet` of
  /// Material: shows the widget of [builder] or [child], a trama [screen]
  /// with [params] or the route [routeName] with [arguments], exactly one,
  /// in a modal sheet; [into] receives the value of the `pop` inside it.
  ///
  /// ```dart
  /// Do.showModalBottomSheet(
  ///   screen: addressPicker,
  ///   params: {'zip': zip},
  ///   isScrollControlled: true,
  ///   into: address,
  /// )
  /// ```
  Action showModalBottomSheet<T extends Object?>({
    Widget Function(BuildContext context)? builder,
    Widget? child,
    Object? screen,
    Map<String, Object?>? params,
    Object? routeName,
    Object? arguments,
    Color? backgroundColor,
    Object? barrierLabel,
    Object? elevation,
    Object? shape,
    Object? clipBehavior,
    Object? constraints,
    Color? barrierColor,
    Object? isScrollControlled,
    Object? scrollControlDisabledMaxHeightRatio,
    Object? useRootNavigator,
    Object? isDismissible,
    Object? enableDrag,
    Object? showDragHandle,
    Object? useSafeArea,
    Object? anchorPoint,
    Object? sheetAnimationStyle,
    Object? requestFocus,
    Ref<T>? into,
  }) => present(
    MaterialActionSpecs.showModalBottomSheet,
    child: _content('showModalBottomSheet', builder, child),
    screen: screen,
    params: params,
    routeName: routeName,
    arguments: arguments,
    options: {
      'backgroundColor': backgroundColor,
      'barrierLabel': barrierLabel,
      'elevation': elevation,
      'shape': shape,
      'clipBehavior': clipBehavior,
      'constraints': constraints,
      'barrierColor': barrierColor,
      'isScrollControlled': isScrollControlled,
      'scrollControlDisabledMaxHeightRatio':
          scrollControlDisabledMaxHeightRatio,
      'useRootNavigator': useRootNavigator,
      'isDismissible': isDismissible,
      'enableDrag': enableDrag,
      'showDragHandle': showDragHandle,
      'useSafeArea': useSafeArea,
      'anchorPoint': anchorPoint,
      'sheetAnimationStyle': sheetAnimationStyle,
      'requestFocus': requestFocus,
    },
    into: into,
  );

  /// `{"do": "showSnackBar", "child": {...}}`, as
  /// `ScaffoldMessenger.of(context).showSnackBar(snackBar)`: shows
  /// [snackBar], a [SnackBar] (or a widget that builds one); [into]
  /// receives why it closed (`action`, `timeout`, `swipe`, `dismiss`,
  /// `hide` or `remove`).
  ///
  /// ```dart
  /// Do.showSnackBar(SnackBar(
  ///   content: const Text('Removed'),
  ///   action: SnackBarAction(label: 'Undo', onPressed: Do.run(undo)),
  /// ))
  /// ```
  Action showSnackBar<T extends Object?>(
    Widget snackBar, {
    Object? snackBarAnimationStyle,
    Ref<T>? into,
  }) => present(
    MaterialActionSpecs.showSnackBar,
    child: snackBar,
    options: {'snackBarAnimationStyle': snackBarAnimationStyle},
    into: into,
  );

  /// `{"do": "hideCurrentSnackBar"}`, as
  /// `ScaffoldMessenger.hideCurrentSnackBar`.
  Action hideCurrentSnackBar() => call(MaterialActionSpecs.hideCurrentSnackBar);

  /// `{"do": "removeCurrentSnackBar"}`, as
  /// `ScaffoldMessenger.removeCurrentSnackBar`.
  Action removeCurrentSnackBar() =>
      call(MaterialActionSpecs.removeCurrentSnackBar);

  /// `{"do": "clearSnackBars"}`, as `ScaffoldMessenger.clearSnackBars`.
  Action clearSnackBars() => call(MaterialActionSpecs.clearSnackBars);

  /// `{"do": "showDatePicker", ...}`, as `showDatePicker` of Material:
  /// dates are ISO 8601 text (`'2026-12-04'`) or expressions; [into]
  /// receives the chosen day in the same form, `null` when the user
  /// cancels. [selectableDayPredicate] builds an expression over the local
  /// `day`, evaluated for each day the picker shows.
  ///
  /// ```dart
  /// final day = local<String?>('day');
  ///
  /// Do.showDatePicker(
  ///   firstDate: '2026-01-01',
  ///   lastDate: '2026-12-31',
  ///   initialDate: due,
  ///   selectableDayPredicate: (day) => day.neq('2026-12-25'),
  ///   into: day,
  /// ).then(Do.when(day, then: Do.set(due, day)))
  /// ```
  Action showDatePicker<T extends Object?>({
    Object? initialDate,
    required Object firstDate,
    required Object lastDate,
    Object? currentDate,
    Object? initialEntryMode,
    Object? helpText,
    Object? cancelText,
    Object? confirmText,
    Object? locale,
    Object? barrierDismissible,
    Color? barrierColor,
    Object? barrierLabel,
    Object? useRootNavigator,
    Object? textDirection,
    Object? initialDatePickerMode,
    Object? errorFormatText,
    Object? errorInvalidText,
    Object? fieldHintText,
    Object? fieldLabelText,
    Object? keyboardType,
    Object? anchorPoint,
    Object? switchToInputEntryModeIcon,
    Object? switchToCalendarEntryModeIcon,
    Object? Function(Expr<Object?> day)? selectableDayPredicate,
    Ref<T>? into,
  }) => call(MaterialActionSpecs.showDatePicker, {
    'initialDate': initialDate,
    'firstDate': firstDate,
    'lastDate': lastDate,
    'currentDate': currentDate,
    'initialEntryMode': initialEntryMode,
    'helpText': helpText,
    'cancelText': cancelText,
    'confirmText': confirmText,
    'locale': locale,
    'barrierDismissible': barrierDismissible,
    'barrierColor': barrierColor,
    'barrierLabel': barrierLabel,
    'useRootNavigator': useRootNavigator,
    'textDirection': textDirection,
    'initialDatePickerMode': initialDatePickerMode,
    'errorFormatText': errorFormatText,
    'errorInvalidText': errorInvalidText,
    'fieldHintText': fieldHintText,
    'fieldLabelText': fieldLabelText,
    'keyboardType': keyboardType,
    'anchorPoint': anchorPoint,
    'switchToInputEntryModeIcon': switchToInputEntryModeIcon,
    'switchToCalendarEntryModeIcon': switchToCalendarEntryModeIcon,
    'selectableDayPredicate': selectableDayPredicate == null
        ? null
        : ExprTemplate(
            const ['day'],
            (locals) => selectableDayPredicate(locals[0]),
          ),
  }, into);

  /// `{"do": "showDateRangePicker", ...}`, as `showDateRangePicker` of
  /// Material: [initialDateRange] and the value [into] receives are
  /// `{'start': '2026-12-01', 'end': '2026-12-04'}`; [into] receives
  /// `null` when the user cancels. [selectableDayPredicate] builds an
  /// expression over the locals `day`, `selectedStartDay` and
  /// `selectedEndDay`.
  Action showDateRangePicker<T extends Object?>({
    Object? initialDateRange,
    required Object firstDate,
    required Object lastDate,
    Object? currentDate,
    Object? initialEntryMode,
    Object? helpText,
    Object? cancelText,
    Object? confirmText,
    Object? saveText,
    Object? errorFormatText,
    Object? errorInvalidText,
    Object? errorInvalidRangeText,
    Object? fieldStartHintText,
    Object? fieldEndHintText,
    Object? fieldStartLabelText,
    Object? fieldEndLabelText,
    Object? locale,
    Object? barrierDismissible,
    Color? barrierColor,
    Object? barrierLabel,
    Object? useRootNavigator,
    Object? textDirection,
    Object? anchorPoint,
    Object? keyboardType,
    Object? switchToInputEntryModeIcon,
    Object? switchToCalendarEntryModeIcon,
    Object? Function(
      Expr<Object?> day,
      Expr<Object?> selectedStartDay,
      Expr<Object?> selectedEndDay,
    )?
    selectableDayPredicate,
    Ref<T>? into,
  }) => call(MaterialActionSpecs.showDateRangePicker, {
    'initialDateRange': initialDateRange,
    'firstDate': firstDate,
    'lastDate': lastDate,
    'currentDate': currentDate,
    'initialEntryMode': initialEntryMode,
    'helpText': helpText,
    'cancelText': cancelText,
    'confirmText': confirmText,
    'saveText': saveText,
    'errorFormatText': errorFormatText,
    'errorInvalidText': errorInvalidText,
    'errorInvalidRangeText': errorInvalidRangeText,
    'fieldStartHintText': fieldStartHintText,
    'fieldEndHintText': fieldEndHintText,
    'fieldStartLabelText': fieldStartLabelText,
    'fieldEndLabelText': fieldEndLabelText,
    'locale': locale,
    'barrierDismissible': barrierDismissible,
    'barrierColor': barrierColor,
    'barrierLabel': barrierLabel,
    'useRootNavigator': useRootNavigator,
    'textDirection': textDirection,
    'anchorPoint': anchorPoint,
    'keyboardType': keyboardType,
    'switchToInputEntryModeIcon': switchToInputEntryModeIcon,
    'switchToCalendarEntryModeIcon': switchToCalendarEntryModeIcon,
    'selectableDayPredicate': selectableDayPredicate == null
        ? null
        : ExprTemplate(
            const ['day', 'selectedStartDay', 'selectedEndDay'],
            (locals) => selectableDayPredicate(locals[0], locals[1], locals[2]),
          ),
  }, into);

  /// `{"do": "showTimePicker", ...}`, as `showTimePicker` of Material:
  /// [initialTime] and the value [into] receives are `'HH:mm'`; [into]
  /// receives `null` when the user cancels.
  ///
  /// ```dart
  /// Do.showTimePicker(initialTime: '08:30', into: time)
  /// ```
  Action showTimePicker<T extends Object?>({
    required Object initialTime,
    Object? barrierDismissible,
    Color? barrierColor,
    Object? barrierLabel,
    Object? useRootNavigator,
    Object? initialEntryMode,
    Object? cancelText,
    Object? confirmText,
    Object? helpText,
    Object? errorInvalidText,
    Object? hourLabelText,
    Object? minuteLabelText,
    Object? anchorPoint,
    Object? orientation,
    Object? switchToInputEntryModeIcon,
    Object? switchToTimerEntryModeIcon,
    Object? emptyInitialInput,
    Ref<T>? into,
  }) => call(MaterialActionSpecs.showTimePicker, {
    'initialTime': initialTime,
    'barrierDismissible': barrierDismissible,
    'barrierColor': barrierColor,
    'barrierLabel': barrierLabel,
    'useRootNavigator': useRootNavigator,
    'initialEntryMode': initialEntryMode,
    'cancelText': cancelText,
    'confirmText': confirmText,
    'helpText': helpText,
    'errorInvalidText': errorInvalidText,
    'hourLabelText': hourLabelText,
    'minuteLabelText': minuteLabelText,
    'anchorPoint': anchorPoint,
    'orientation': orientation,
    'switchToInputEntryModeIcon': switchToInputEntryModeIcon,
    'switchToTimerEntryModeIcon': switchToTimerEntryModeIcon,
    'emptyInitialInput': emptyInitialInput,
  }, into);
}

Widget? _content(
  String action,
  Widget Function(BuildContext context)? builder,
  Widget? child,
) {
  if (builder == null) return child;
  if (child != null) {
    failAuthoring('$action takes builder: or child:, not both');
  }
  return _Builder(builder);
}

final class _Builder extends StatelessWidget {
  const _Builder(this.builder);

  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => builder(context);
}
