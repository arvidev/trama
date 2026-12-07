import 'package:trama_core/trama.dart';

/// The contracts of the Material actions of `package:trama`, with the
/// names and the parameters of the functions of Flutter: `showDialog`,
/// `showAdaptiveDialog`, `showModalBottomSheet` and the snack bar methods of
/// `ScaffoldMessenger`. `materialComponents` of
/// `package:trama_components/material.dart` implements them; an app with
/// a design system of its own registers its implementation for the same
/// specs.
///
/// The pickers `showDatePicker`, `showDateRangePicker` and
/// `showTimePicker` take and give dates and times as text: a day is ISO
/// 8601 (`2026-12-04`), a range is `{"start": "2026-12-01", "end":
/// "2026-12-04"}` and a time is `HH:mm`. `as` receives the choice, or
/// `null` when the user cancels.
///
/// `showDialog`, `showAdaptiveDialog` and `showModalBottomSheet` show
/// exactly one content of
/// [SdkActionSpecs.contentArgs]: a node of the screen (`child`), a trama
/// screen (`screen` with `params`) or a page of the app (`route` with
/// `arguments`). `as` receives the value of the `pop` inside them, `null`
/// when the user dismisses them.
abstract final class MaterialActionSpecs {
  /// `showDialog` of Material: `presentation` of type `dialog`.
  ///
  /// ```json
  /// {"do": "showDialog", "child": {"type": "alertDialog", ...}, "as": "ok"}
  /// {"do": "showDialog", "screen": "address/picker", "as": "address"}
  /// ```
  static const showDialog = ActionSpec(
    'showDialog',
    args: {
      ...SdkActionSpecs.contentArgs,
      'barrierDismissible': Prop(PropType.boolean),
      'barrierColor': Prop(PropType.color),
      'barrierLabel': Prop(PropType.string),
      'useSafeArea': Prop(PropType.boolean),
      'useRootNavigator': Prop(PropType.boolean),
      'anchorPoint': Prop(PropType.offset),
      'traversalEdgeBehavior': Prop(
        PropType.oneOf([
          'closedLoop',
          'leaveFlutterView',
          'parentScope',
          'stop',
        ]),
      ),
      'fullscreenDialog': Prop(PropType.boolean),
      'requestFocus': Prop(PropType.boolean),
      'animationStyle': Prop(PropType.animationStyle),
    },
  );

  /// `showAdaptiveDialog` of Material: `presentation` of type
  /// `adaptiveDialog`, a Cupertino dialog on iOS and macOS and a Material
  /// one elsewhere. Without `barrierDismissible`, the barrier dismisses the
  /// Material dialog and not the Cupertino one, as in Flutter. The content
  /// usually is an `alertDialog` with the variant `adaptive`.
  ///
  /// ```json
  /// {"do": "showAdaptiveDialog", "child": {"type": "alertDialog",
  ///  "variant": "adaptive", ...}, "as": "ok"}
  /// ```
  static const showAdaptiveDialog = ActionSpec(
    'showAdaptiveDialog',
    args: {
      ...SdkActionSpecs.contentArgs,
      'barrierDismissible': Prop(PropType.boolean),
      'barrierColor': Prop(PropType.color),
      'barrierLabel': Prop(PropType.string),
      'useSafeArea': Prop(PropType.boolean),
      'useRootNavigator': Prop(PropType.boolean),
      'anchorPoint': Prop(PropType.offset),
      'traversalEdgeBehavior': Prop(
        PropType.oneOf([
          'closedLoop',
          'leaveFlutterView',
          'parentScope',
          'stop',
        ]),
      ),
      'requestFocus': Prop(PropType.boolean),
      'animationStyle': Prop(PropType.animationStyle),
    },
  );

  /// `showModalBottomSheet` of Material: `presentation` of type
  /// `modalBottomSheet`.
  ///
  /// ```json
  /// {"do": "showModalBottomSheet", "child": {"use": "filters"},
  ///  "isScrollControlled": true, "showDragHandle": true}
  /// ```
  static const showModalBottomSheet = ActionSpec(
    'showModalBottomSheet',
    args: {
      ...SdkActionSpecs.contentArgs,
      'backgroundColor': Prop(PropType.color),
      'barrierLabel': Prop(PropType.string),
      'elevation': Prop(PropType.number),
      'shape': Prop(PropType.shape),
      'clipBehavior': Prop(
        PropType.oneOf([
          'none',
          'hardEdge',
          'antiAlias',
          'antiAliasWithSaveLayer',
        ]),
      ),
      'constraints': Prop(PropType.constraints),
      'barrierColor': Prop(PropType.color),
      'isScrollControlled': Prop(PropType.boolean),
      'scrollControlDisabledMaxHeightRatio': Prop(PropType.number),
      'useRootNavigator': Prop(PropType.boolean),
      'isDismissible': Prop(PropType.boolean),
      'enableDrag': Prop(PropType.boolean),
      'showDragHandle': Prop(PropType.boolean),
      'useSafeArea': Prop(PropType.boolean),
      'anchorPoint': Prop(PropType.offset),
      'sheetAnimationStyle': Prop(PropType.animationStyle),
      'requestFocus': Prop(PropType.boolean),
    },
  );

  /// `ScaffoldMessenger.showSnackBar`: shows the `snackBar` node in
  /// `child`, or the snack bar of the shortcut `content` (the text) and
  /// `action` (the label of its button), exactly one form; `as` receives
  /// why it closed: `action`, `timeout`, `swipe`, `dismiss`, `hide` or
  /// `remove`.
  ///
  /// ```json
  /// {"do": "showSnackBar", "content": "Saved", "action": "Undo", "as": "why"}
  /// {"do": "showSnackBar", "child": {"type": "snackBar", "slots": {...}}}
  /// ```
  static const showSnackBar = ActionSpec(
    'showSnackBar',
    args: {
      'child': Prop(PropType.node),
      'content': Prop(PropType.string),
      'action': Prop(PropType.string),
      'snackBarAnimationStyle': Prop(PropType.animationStyle),
    },
  );

  /// `ScaffoldMessenger.hideCurrentSnackBar`: closes the snack bar on
  /// screen with its animation; its `as` receives `hide`.
  ///
  /// ```json
  /// {"do": "hideCurrentSnackBar"}
  /// ```
  static const hideCurrentSnackBar = ActionSpec('hideCurrentSnackBar');

  /// `ScaffoldMessenger.removeCurrentSnackBar`: removes the snack bar on
  /// screen at once; its `as` receives `remove`.
  ///
  /// ```json
  /// {"do": "removeCurrentSnackBar"}
  /// ```
  static const removeCurrentSnackBar = ActionSpec('removeCurrentSnackBar');

  /// `ScaffoldMessenger.clearSnackBars`: closes the snack bar on screen
  /// and drops the ones waiting in the queue.
  ///
  /// ```json
  /// {"do": "clearSnackBars"}
  /// ```
  static const clearSnackBars = ActionSpec('clearSnackBars');

  /// `showDatePicker` of Material: the date picker dialog; `as` receives
  /// the chosen day as ISO 8601 text (`2026-12-04`), or `null` when the
  /// user cancels. The dialog uses the `MaterialLocalizations` of the app,
  /// so the app lists the `localizationsDelegates` of its languages.
  /// `selectableDayPredicate` is an expression over the local `day` (ISO
  /// 8601 text) that tells whether the user may pick it.
  ///
  /// ```json
  /// {"do": "showDatePicker", "firstDate": "2026-01-01",
  ///  "lastDate": "2026-12-31", "initialDate": {"$": "due"},
  ///  "selectableDayPredicate": {"$": "weekday(day) < 6"}, "as": "day"}
  /// ```
  static const showDatePicker = ActionSpec(
    'showDatePicker',
    args: {
      'initialDate': Prop(PropType.dateTime),
      'firstDate': Prop(PropType.dateTime, required: true),
      'lastDate': Prop(PropType.dateTime, required: true),
      'currentDate': Prop(PropType.dateTime),
      'initialEntryMode': Prop(_dateEntryModes),
      'helpText': Prop(PropType.string),
      'cancelText': Prop(PropType.string),
      'confirmText': Prop(PropType.string),
      'locale': Prop(PropType.locale),
      'barrierDismissible': Prop(PropType.boolean),
      'barrierColor': Prop(PropType.color),
      'barrierLabel': Prop(PropType.string),
      'useRootNavigator': Prop(PropType.boolean),
      'textDirection': Prop(_textDirections),
      'initialDatePickerMode': Prop(PropType.oneOf(['day', 'year'])),
      'errorFormatText': Prop(PropType.string),
      'errorInvalidText': Prop(PropType.string),
      'fieldHintText': Prop(PropType.string),
      'fieldLabelText': Prop(PropType.string),
      'keyboardType': Prop(_keyboardTypes),
      'anchorPoint': Prop(PropType.offset),
      'switchToInputEntryModeIcon': Prop(PropType.icon),
      'switchToCalendarEntryModeIcon': Prop(PropType.icon),
      'selectableDayPredicate': Prop(PropType.boolean),
    },
    locals: {
      'selectableDayPredicate': {'day'},
    },
  );

  /// `showDateRangePicker` of Material: the date range picker; `as`
  /// receives `{"start": "2026-12-01", "end": "2026-12-04"}`, or `null`
  /// when the user cancels. `initialDateRange` has the same form.
  /// `selectableDayPredicate` is an expression over the locals `day`,
  /// `selectedStartDay` and `selectedEndDay` (ISO 8601 text; the last two
  /// `null` until chosen), the parameters Flutter gives.
  ///
  /// ```json
  /// {"do": "showDateRangePicker", "firstDate": "2026-01-01",
  ///  "lastDate": "2026-12-31", "as": "period"}
  /// ```
  static const showDateRangePicker = ActionSpec(
    'showDateRangePicker',
    args: {
      'initialDateRange': Prop(PropType.map),
      'firstDate': Prop(PropType.dateTime, required: true),
      'lastDate': Prop(PropType.dateTime, required: true),
      'currentDate': Prop(PropType.dateTime),
      'initialEntryMode': Prop(_dateEntryModes),
      'helpText': Prop(PropType.string),
      'cancelText': Prop(PropType.string),
      'confirmText': Prop(PropType.string),
      'saveText': Prop(PropType.string),
      'errorFormatText': Prop(PropType.string),
      'errorInvalidText': Prop(PropType.string),
      'errorInvalidRangeText': Prop(PropType.string),
      'fieldStartHintText': Prop(PropType.string),
      'fieldEndHintText': Prop(PropType.string),
      'fieldStartLabelText': Prop(PropType.string),
      'fieldEndLabelText': Prop(PropType.string),
      'locale': Prop(PropType.locale),
      'barrierDismissible': Prop(PropType.boolean),
      'barrierColor': Prop(PropType.color),
      'barrierLabel': Prop(PropType.string),
      'useRootNavigator': Prop(PropType.boolean),
      'textDirection': Prop(_textDirections),
      'anchorPoint': Prop(PropType.offset),
      'keyboardType': Prop(_keyboardTypes),
      'switchToInputEntryModeIcon': Prop(PropType.icon),
      'switchToCalendarEntryModeIcon': Prop(PropType.icon),
      'selectableDayPredicate': Prop(PropType.boolean),
    },
    locals: {
      'selectableDayPredicate': {'day', 'selectedStartDay', 'selectedEndDay'},
    },
  );

  /// `showTimePicker` of Material: the time picker dialog; `as` receives
  /// the chosen time as `HH:mm`, or `null` when the user cancels.
  ///
  /// ```json
  /// {"do": "showTimePicker", "initialTime": "08:30", "as": "time"}
  /// ```
  static const showTimePicker = ActionSpec(
    'showTimePicker',
    args: {
      'initialTime': Prop(PropType.timeOfDay, required: true),
      'barrierDismissible': Prop(PropType.boolean),
      'barrierColor': Prop(PropType.color),
      'barrierLabel': Prop(PropType.string),
      'useRootNavigator': Prop(PropType.boolean),
      'initialEntryMode': Prop(
        PropType.oneOf(['dial', 'input', 'dialOnly', 'inputOnly']),
      ),
      'cancelText': Prop(PropType.string),
      'confirmText': Prop(PropType.string),
      'helpText': Prop(PropType.string),
      'errorInvalidText': Prop(PropType.string),
      'hourLabelText': Prop(PropType.string),
      'minuteLabelText': Prop(PropType.string),
      'anchorPoint': Prop(PropType.offset),
      'orientation': Prop(PropType.oneOf(['portrait', 'landscape'])),
      'switchToInputEntryModeIcon': Prop(PropType.icon),
      'switchToTimerEntryModeIcon': Prop(PropType.icon),
      'emptyInitialInput': Prop(PropType.boolean),
    },
  );
}

const _dateEntryModes = PropType.oneOf([
  'calendar',
  'input',
  'calendarOnly',
  'inputOnly',
]);

const _textDirections = PropType.oneOf(['rtl', 'ltr']);

const _keyboardTypes = PropType.oneOf([
  'text',
  'multiline',
  'number',
  'phone',
  'datetime',
  'emailAddress',
  'url',
  'visiblePassword',
  'name',
  'streetAddress',
  'none',
  'webSearch',
  'twitter',
]);

/// The Material actions, in the order of [MaterialActionSpecs].
const materialActionSpecs = <ActionSpec>[
  MaterialActionSpecs.showDialog,
  MaterialActionSpecs.showAdaptiveDialog,
  MaterialActionSpecs.showModalBottomSheet,
  MaterialActionSpecs.showSnackBar,
  MaterialActionSpecs.hideCurrentSnackBar,
  MaterialActionSpecs.removeCurrentSnackBar,
  MaterialActionSpecs.clearSnackBars,
  MaterialActionSpecs.showDatePicker,
  MaterialActionSpecs.showDateRangePicker,
  MaterialActionSpecs.showTimePicker,
];
