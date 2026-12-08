import 'package:trama_core/authoring.dart';
import 'package:trama_core/widgets.dart';

import 'material_actions.dart';

export 'material_actions.dart'
    show
        ClearSnackBars,
        HideCurrentSnackBar,
        RemoveCurrentSnackBar,
        ShowAdaptiveDialog,
        ShowDatePicker,
        ShowDateRangePicker,
        ShowDialog,
        ShowModalBottomSheet,
        ShowSnackBar,
        ShowTimePicker;

/// The Material actions in the DSL, as members of [Do] with the names and
/// the parameters of Flutter: [showDialog], [showModalBottomSheet],
/// [showSnackBar], [hideCurrentSnackBar], [removeCurrentSnackBar],
/// [clearSnackBars], [showDatePicker], [showDateRangePicker] and
/// [showTimePicker] (the contracts of [MaterialActionSpecs]). Each one
/// builds the step of its action class ([ShowDialog], [ShowSnackBar],
/// [ShowDatePicker]...), which screens may also write directly.
///
/// ```dart
/// final confirm = local<bool?>('confirm');
///
/// FilledButton(
///   onPressed: Do.showDialog(
///     builder: (context) => AlertDialog(
///       title: const Text('Delete the order?'),
///       actions: [
///         TextButton(onPressed: Do.pop(.literal(false)), child: const Text('Cancel')),
///         FilledButton(onPressed: Do.pop(.literal(true)), child: const Text('Delete')),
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
  /// state), a trama [screen] (or its [screenId]) with [params] or the
  /// route [routeName] of
  /// the app with [arguments], exactly one, in a Material dialog; [into]
  /// receives the value of the `pop` inside it, `null` when the barrier
  /// dismisses it.
  Action showDialog<T extends Object?>({
    Widget Function(BuildContext context)? builder,
    Widget? child,
    Screen? screen,
    Value<String>? screenId,
    Map<String, Value<Object?>>? params,
    Value<String>? routeName,
    Value<Object?>? arguments,
    bool? barrierDismissible,
    Color? barrierColor,
    String? barrierLabel,
    bool? useSafeArea,
    bool? useRootNavigator,
    List<double>? anchorPoint,
    String? traversalEdgeBehavior,
    bool? fullscreenDialog,
    bool? requestFocus,
    AnimationStyle? animationStyle,
    Ref<T>? into,
  }) => _into(
    ShowDialog(
      child: _content('showDialog', builder, child),
      screen: screen,
      screenId: screenId,
      params: params == null ? null : .literal(params),
      routeName: routeName,
      arguments: arguments,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useSafeArea: useSafeArea,
      useRootNavigator: useRootNavigator,
      anchorPoint: anchorPoint,
      traversalEdgeBehavior: traversalEdgeBehavior,
      fullscreenDialog: fullscreenDialog,
      requestFocus: requestFocus,
      animationStyle: animationStyle,
    ),
    into,
  );

  /// `{"do": "showAdaptiveDialog", ...}`, as `showAdaptiveDialog` of
  /// Material: shows the widget of [builder] or [child], a trama [screen]
  /// (or its [screenId]) with [params] or the route [routeName] with
  /// [arguments], exactly one,
  /// in a Cupertino dialog on iOS and macOS and a Material one elsewhere;
  /// [into] receives the value of the `pop` inside it, `null` when the
  /// barrier dismisses it.
  ///
  /// ```dart
  /// Do.showAdaptiveDialog(
  ///   builder: (context) => AlertDialog.adaptive(
  ///     title: const Text('Delete the order?'),
  ///     actions: [
  ///       TextButton(onPressed: Do.pop(.literal(true)), child: const Text('Delete')),
  ///     ],
  ///   ),
  ///   into: confirm,
  /// )
  /// ```
  Action showAdaptiveDialog<T extends Object?>({
    Widget Function(BuildContext context)? builder,
    Widget? child,
    Screen? screen,
    Value<String>? screenId,
    Map<String, Value<Object?>>? params,
    Value<String>? routeName,
    Value<Object?>? arguments,
    bool? barrierDismissible,
    Color? barrierColor,
    String? barrierLabel,
    bool? useSafeArea,
    bool? useRootNavigator,
    List<double>? anchorPoint,
    String? traversalEdgeBehavior,
    bool? requestFocus,
    AnimationStyle? animationStyle,
    Ref<T>? into,
  }) => _into(
    ShowAdaptiveDialog(
      child: _content('showAdaptiveDialog', builder, child),
      screen: screen,
      screenId: screenId,
      params: params == null ? null : .literal(params),
      routeName: routeName,
      arguments: arguments,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useSafeArea: useSafeArea,
      useRootNavigator: useRootNavigator,
      anchorPoint: anchorPoint,
      traversalEdgeBehavior: traversalEdgeBehavior,
      requestFocus: requestFocus,
      animationStyle: animationStyle,
    ),
    into,
  );

  /// `{"do": "showModalBottomSheet", ...}`, as `showModalBottomSheet` of
  /// Material: shows the widget of [builder] or [child], a trama [screen]
  /// (or its [screenId]) with [params] or the route [routeName] with
  /// [arguments], exactly one,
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
    Screen? screen,
    Value<String>? screenId,
    Map<String, Value<Object?>>? params,
    Value<String>? routeName,
    Value<Object?>? arguments,
    Color? backgroundColor,
    String? barrierLabel,
    double? elevation,
    ShapeBorder? shape,
    String? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool? isScrollControlled,
    double? scrollControlDisabledMaxHeightRatio,
    bool? useRootNavigator,
    bool? isDismissible,
    bool? enableDrag,
    bool? showDragHandle,
    bool? useSafeArea,
    List<double>? anchorPoint,
    AnimationStyle? sheetAnimationStyle,
    bool? requestFocus,
    Ref<T>? into,
  }) => _into(
    ShowModalBottomSheet(
      child: _content('showModalBottomSheet', builder, child),
      screen: screen,
      screenId: screenId,
      params: params == null ? null : .literal(params),
      routeName: routeName,
      arguments: arguments,
      backgroundColor: backgroundColor,
      barrierLabel: barrierLabel,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      barrierColor: barrierColor,
      isScrollControlled: isScrollControlled,
      scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      anchorPoint: anchorPoint,
      sheetAnimationStyle: sheetAnimationStyle,
      requestFocus: requestFocus,
    ),
    into,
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
    AnimationStyle? snackBarAnimationStyle,
    Ref<T>? into,
  }) => _into(
    ShowSnackBar(
      child: snackBar,
      snackBarAnimationStyle: snackBarAnimationStyle,
    ),
    into,
  );

  /// `{"do": "hideCurrentSnackBar"}`, as
  /// `ScaffoldMessenger.hideCurrentSnackBar` ([HideCurrentSnackBar]).
  Action hideCurrentSnackBar() => HideCurrentSnackBar();

  /// `{"do": "removeCurrentSnackBar"}`, as
  /// `ScaffoldMessenger.removeCurrentSnackBar` ([RemoveCurrentSnackBar]).
  Action removeCurrentSnackBar() => RemoveCurrentSnackBar();

  /// `{"do": "clearSnackBars"}`, as `ScaffoldMessenger.clearSnackBars`
  /// ([ClearSnackBars]).
  Action clearSnackBars() => ClearSnackBars();

  /// `{"do": "showDatePicker", ...}`, as `showDatePicker` of Material:
  /// dates are ISO 8601 text (`.literal('2026-12-04')`) or expressions;
  /// [into] receives the chosen day in the same form, `null` when the user
  /// cancels. [selectableDayPredicate] builds an expression over the local
  /// `day`, evaluated for each day the picker shows.
  ///
  /// ```dart
  /// final day = local<String?>('day');
  ///
  /// Do.showDatePicker(
  ///   firstDate: .literal('2026-01-01'),
  ///   lastDate: .literal('2026-12-31'),
  ///   initialDate: due,
  ///   selectableDayPredicate: (day) => day.neq(.literal('2026-12-25')),
  ///   into: day,
  /// ).then(Do.when(day, then: Do.set(due, day)))
  /// ```
  Action showDatePicker<T extends Object?>({
    Value<String>? initialDate,
    required Value<String> firstDate,
    required Value<String> lastDate,
    Value<String>? currentDate,
    String? initialEntryMode,
    String? helpText,
    String? cancelText,
    String? confirmText,
    String? locale,
    bool? barrierDismissible,
    Color? barrierColor,
    String? barrierLabel,
    bool? useRootNavigator,
    String? textDirection,
    String? initialDatePickerMode,
    String? errorFormatText,
    String? errorInvalidText,
    String? fieldHintText,
    String? fieldLabelText,
    String? keyboardType,
    List<double>? anchorPoint,
    IconData? switchToInputEntryModeIcon,
    IconData? switchToCalendarEntryModeIcon,
    Value<bool?> Function(Expr<String> day)? selectableDayPredicate,
    Ref<T>? into,
  }) => _into(
    ShowDatePicker(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      currentDate: currentDate,
      initialEntryMode: initialEntryMode,
      helpText: helpText,
      cancelText: cancelText,
      confirmText: confirmText,
      locale: locale,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useRootNavigator: useRootNavigator,
      textDirection: textDirection,
      initialDatePickerMode: initialDatePickerMode,
      errorFormatText: errorFormatText,
      errorInvalidText: errorInvalidText,
      fieldHintText: fieldHintText,
      fieldLabelText: fieldLabelText,
      keyboardType: keyboardType,
      anchorPoint: anchorPoint,
      switchToInputEntryModeIcon: switchToInputEntryModeIcon,
      switchToCalendarEntryModeIcon: switchToCalendarEntryModeIcon,
      selectableDayPredicate: selectableDayPredicate,
    ),
    into,
  );

  /// `{"do": "showDateRangePicker", ...}`, as `showDateRangePicker` of
  /// Material: [initialDateRange] is a [DateTimeRange] (`DateTimeRange(
  /// start: checkIn, end: checkOut)`); the value [into] receives is
  /// `{'start': '2026-12-01', 'end': '2026-12-04'}`, or `null` when the
  /// user cancels. [selectableDayPredicate] builds an
  /// expression over the locals `day`, `selectedStartDay` and
  /// `selectedEndDay`.
  Action showDateRangePicker<T extends Object?>({
    DateTimeRange? initialDateRange,
    required Value<String> firstDate,
    required Value<String> lastDate,
    Value<String>? currentDate,
    String? initialEntryMode,
    String? helpText,
    String? cancelText,
    String? confirmText,
    String? saveText,
    String? errorFormatText,
    String? errorInvalidText,
    String? errorInvalidRangeText,
    String? fieldStartHintText,
    String? fieldEndHintText,
    String? fieldStartLabelText,
    String? fieldEndLabelText,
    String? locale,
    bool? barrierDismissible,
    Color? barrierColor,
    String? barrierLabel,
    bool? useRootNavigator,
    String? textDirection,
    List<double>? anchorPoint,
    String? keyboardType,
    IconData? switchToInputEntryModeIcon,
    IconData? switchToCalendarEntryModeIcon,
    Value<bool?> Function(
      Expr<String> day,
      Expr<String?> selectedStartDay,
      Expr<String?> selectedEndDay,
    )?
    selectableDayPredicate,
    Ref<T>? into,
  }) => _into(
    ShowDateRangePicker(
      initialDateRange: initialDateRange,
      firstDate: firstDate,
      lastDate: lastDate,
      currentDate: currentDate,
      initialEntryMode: initialEntryMode,
      helpText: helpText,
      cancelText: cancelText,
      confirmText: confirmText,
      saveText: saveText,
      errorFormatText: errorFormatText,
      errorInvalidText: errorInvalidText,
      errorInvalidRangeText: errorInvalidRangeText,
      fieldStartHintText: fieldStartHintText,
      fieldEndHintText: fieldEndHintText,
      fieldStartLabelText: fieldStartLabelText,
      fieldEndLabelText: fieldEndLabelText,
      locale: locale,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useRootNavigator: useRootNavigator,
      textDirection: textDirection,
      anchorPoint: anchorPoint,
      keyboardType: keyboardType,
      switchToInputEntryModeIcon: switchToInputEntryModeIcon,
      switchToCalendarEntryModeIcon: switchToCalendarEntryModeIcon,
      selectableDayPredicate: selectableDayPredicate,
    ),
    into,
  );

  /// `{"do": "showTimePicker", ...}`, as `showTimePicker` of Material:
  /// [initialTime] and the value [into] receives are `'HH:mm'`; [into]
  /// receives `null` when the user cancels.
  ///
  /// ```dart
  /// Do.showTimePicker(initialTime: .literal('08:30'), into: time)
  /// ```
  Action showTimePicker<T extends Object?>({
    required Value<String> initialTime,
    bool? barrierDismissible,
    Color? barrierColor,
    String? barrierLabel,
    bool? useRootNavigator,
    String? initialEntryMode,
    String? cancelText,
    String? confirmText,
    String? helpText,
    String? errorInvalidText,
    String? hourLabelText,
    String? minuteLabelText,
    List<double>? anchorPoint,
    String? orientation,
    IconData? switchToInputEntryModeIcon,
    IconData? switchToTimerEntryModeIcon,
    bool? emptyInitialInput,
    Ref<T>? into,
  }) => _into(
    ShowTimePicker(
      initialTime: initialTime,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useRootNavigator: useRootNavigator,
      initialEntryMode: initialEntryMode,
      cancelText: cancelText,
      confirmText: confirmText,
      helpText: helpText,
      errorInvalidText: errorInvalidText,
      hourLabelText: hourLabelText,
      minuteLabelText: minuteLabelText,
      anchorPoint: anchorPoint,
      orientation: orientation,
      switchToInputEntryModeIcon: switchToInputEntryModeIcon,
      switchToTimerEntryModeIcon: switchToTimerEntryModeIcon,
      emptyInitialInput: emptyInitialInput,
    ),
    into,
  );
}

/// [action] with `as` [into], when given.
Action _into(Action action, Ref<Object?>? into) =>
    into == null ? action : action.into(into);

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
