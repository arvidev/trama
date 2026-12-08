import 'dart:convert';

import 'package:trama_core/authoring.dart';
import 'package:trama_core/trama.dart' show ContractChecker, ScreenId;
import 'package:trama_core/widgets.dart';

/// The contracts of the Material actions of `package:trama`, with the
/// names and the parameters of the functions of Flutter: `showDialog`,
/// `showAdaptiveDialog`, `showModalBottomSheet` and the snack bar methods of
/// `ScaffoldMessenger`. Each one is derived from the `fromJson` of its
/// action class ([ShowDialog], [ShowSnackBar], [ShowDatePicker]...), with
/// [actionSpecOf]. `materialComponents` of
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
/// exactly one content of `SdkActionSpecs.contentArgs`: a node of the
/// screen (`child`), a trama screen (`screen` with `params`) or a page of
/// the app (`route` with `arguments`). `as` receives the value of the `pop`
/// inside them, `null` when the user dismisses them.
abstract final class MaterialActionSpecs {
  /// `showDialog` of Material: `presentation` of type `dialog`
  /// ([ShowDialog]).
  ///
  /// ```json
  /// {"do": "showDialog", "child": {"type": "alertDialog", ...}, "as": "ok"}
  /// {"do": "showDialog", "screen": "address/picker", "as": "address"}
  /// ```
  static final ActionSpec showDialog = actionSpecOf(ShowDialog.fromJson);

  /// `showAdaptiveDialog` of Material: `presentation` of type
  /// `adaptiveDialog`, a Cupertino dialog on iOS and macOS and a Material
  /// one elsewhere ([ShowAdaptiveDialog]). Without `barrierDismissible`,
  /// the barrier dismisses the Material dialog and not the Cupertino one,
  /// as in Flutter. The content usually is an `alertDialog` with the
  /// variant `adaptive`.
  ///
  /// ```json
  /// {"do": "showAdaptiveDialog", "child": {"type": "alertDialog",
  ///  "variant": "adaptive", ...}, "as": "ok"}
  /// ```
  static final ActionSpec showAdaptiveDialog = actionSpecOf(
    ShowAdaptiveDialog.fromJson,
  );

  /// `showModalBottomSheet` of Material: `presentation` of type
  /// `modalBottomSheet` ([ShowModalBottomSheet]).
  ///
  /// ```json
  /// {"do": "showModalBottomSheet", "child": {"use": "filters"},
  ///  "isScrollControlled": true, "showDragHandle": true}
  /// ```
  static final ActionSpec showModalBottomSheet = actionSpecOf(
    ShowModalBottomSheet.fromJson,
  );

  /// `ScaffoldMessenger.showSnackBar` ([ShowSnackBar]): shows the
  /// `snackBar` node in `child`, or the snack bar of the shortcut `content`
  /// (the text) and `action` (the label of its button), exactly one form;
  /// `as` receives why it closed: `action`, `timeout`, `swipe`, `dismiss`,
  /// `hide` or `remove`.
  ///
  /// ```json
  /// {"do": "showSnackBar", "content": "Saved", "action": "Undo", "as": "why"}
  /// {"do": "showSnackBar", "child": {"type": "snackBar", "slots": {...}}}
  /// ```
  static final ActionSpec showSnackBar = actionSpecOf(ShowSnackBar.fromJson);

  /// `ScaffoldMessenger.hideCurrentSnackBar` ([HideCurrentSnackBar]):
  /// closes the snack bar on screen with its animation; its `as` receives
  /// `hide`.
  ///
  /// ```json
  /// {"do": "hideCurrentSnackBar"}
  /// ```
  static final ActionSpec hideCurrentSnackBar = actionSpecOf(
    HideCurrentSnackBar.fromJson,
  );

  /// `ScaffoldMessenger.removeCurrentSnackBar` ([RemoveCurrentSnackBar]):
  /// removes the snack bar on screen at once; its `as` receives `remove`.
  ///
  /// ```json
  /// {"do": "removeCurrentSnackBar"}
  /// ```
  static final ActionSpec removeCurrentSnackBar = actionSpecOf(
    RemoveCurrentSnackBar.fromJson,
  );

  /// `ScaffoldMessenger.clearSnackBars` ([ClearSnackBars]): closes the
  /// snack bar on screen and drops the ones waiting in the queue.
  ///
  /// ```json
  /// {"do": "clearSnackBars"}
  /// ```
  static final ActionSpec clearSnackBars = actionSpecOf(
    ClearSnackBars.fromJson,
  );

  /// `showDatePicker` of Material ([ShowDatePicker]): the date picker
  /// dialog; `as` receives the chosen day as ISO 8601 text (`2026-12-04`),
  /// or `null` when the user cancels. The dialog uses the
  /// `MaterialLocalizations` of the app, so the app lists the
  /// `localizationsDelegates` of its languages. `selectableDayPredicate` is
  /// an expression over the local `day` (ISO 8601 text) that tells whether
  /// the user may pick it.
  ///
  /// ```json
  /// {"do": "showDatePicker", "firstDate": "2026-01-01",
  ///  "lastDate": "2026-12-31", "initialDate": {"$": "due"},
  ///  "selectableDayPredicate": {"$": "weekday(day) < 6"}, "as": "day"}
  /// ```
  static final ActionSpec showDatePicker = actionSpecOf(
    ShowDatePicker.fromJson,
  );

  /// `showDateRangePicker` of Material ([ShowDateRangePicker]): the date
  /// range picker; `as` receives `{"start": "2026-12-01", "end":
  /// "2026-12-04"}`, or `null` when the user cancels. `initialDateRange`
  /// has the same form. `selectableDayPredicate` is an expression over the
  /// locals `day`, `selectedStartDay` and `selectedEndDay` (ISO 8601 text;
  /// the last two `null` until chosen), the parameters Flutter gives.
  ///
  /// ```json
  /// {"do": "showDateRangePicker", "firstDate": "2026-01-01",
  ///  "lastDate": "2026-12-31", "as": "period"}
  /// ```
  static final ActionSpec showDateRangePicker = actionSpecOf(
    ShowDateRangePicker.fromJson,
  );

  /// `showTimePicker` of Material ([ShowTimePicker]): the time picker
  /// dialog; `as` receives the chosen time as `HH:mm`, or `null` when the
  /// user cancels.
  ///
  /// ```json
  /// {"do": "showTimePicker", "initialTime": "08:30", "as": "time"}
  /// ```
  static final ActionSpec showTimePicker = actionSpecOf(
    ShowTimePicker.fromJson,
  );
}

/// The Material actions, in the order of [MaterialActionSpecs].
final List<ActionSpec> materialActionSpecs = List.unmodifiable([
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
]);

const _traversalEdgeBehaviors = PropType.oneOf([
  'closedLoop',
  'leaveFlutterView',
  'parentScope',
  'stop',
]);

const _clips = PropType.oneOf([
  'none',
  'hardEdge',
  'antiAlias',
  'antiAliasWithSaveLayer',
]);

const _dateEntryModes = PropType.oneOf([
  'calendar',
  'input',
  'calendarOnly',
  'inputOnly',
]);

const _timeEntryModes = PropType.oneOf([
  'dial',
  'input',
  'dialOnly',
  'inputOnly',
]);

const _textDirections = PropType.oneOf(['rtl', 'ltr']);

const _datePickerModes = PropType.oneOf(['day', 'year']);

const _orientations = PropType.oneOf(['portrait', 'landscape']);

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

/// Checks the literal arguments of a Material action against its spec
/// when the screen is generated, as the steps written with an
/// `ActionSpec` are: a wrong literal (`initialTime: .literal('8h')`) is an
/// `AuthorException` with the path of the node. Expressions, nodes,
/// functions and value classes of the DSL are checked at export.
mixin _CheckedArgs on TramaAction {
  /// Writes the arguments of the step.
  void _writeArgs(ArgsWriter w);

  @override
  void encode(ArgsWriter w) {
    final writer = _ArgsChecker(w);
    _writeArgs(writer);
    final spec = materialActionSpecs.firstWhere((spec) => spec.name == name);
    final issues = ContractChecker.action(spec, writer.args, name);
    if (issues.isNotEmpty) failAuthoring(issues.first.message);
  }
}

/// An [ArgsWriter] that writes through [_writer] and keeps the JSON of the
/// literal arguments (the others as [ContractChecker.computed]).
final class _ArgsChecker implements ArgsWriter {
  _ArgsChecker(this._writer);

  final ArgsWriter _writer;

  /// The arguments written, for [ContractChecker.action].
  final args = <String, Object?>{};

  @override
  void value(String name, Value<Object?>? value) {
    if (value == null) return;
    _writer.value(name, value);
    _check(name, _constantOf(value));
  }

  @override
  void text(String name, String? value) {
    if (value == null) return;
    _writer.text(name, value);
    _check(name, value);
  }

  @override
  void config<T extends Object>(String name, T? value) {
    if (value == null) return;
    _writer.config(name, value);
    _check(name, value);
  }

  void _check(String name, Object value) {
    final (plain, json) = _plainJson(value);
    args[name] = plain ? json : ContractChecker.computed;
  }

  @override
  void node(String name, Widget? node) {
    if (node == null) return;
    _writer.node(name, node);
    args[name] = ContractChecker.computed;
  }

  @override
  void lambda(String name, Function? function, List<String> locals) {
    if (function == null) return;
    _writer.lambda(name, function, locals);
    args[name] = ContractChecker.computed;
  }
}

/// What [value] holds when it is a constant ([Value.literal]), so its type
/// can be checked when the screen is generated; [value] itself (checked at
/// export) when it is an expression or a value class of the DSL bound to
/// the state.
Object _constantOf(Value<Object?> value) {
  if (value is Expr<Object?>) return value;
  try {
    return value.value ?? value;
  } on StateError {
    return value;
  }
}

/// Writes the content of a `show*` action [action]: exactly one of
/// [child], [screen] or [screenId] (with [params]) and [route] (with
/// [arguments]), as `Do.present` checks it.
void _writeContent(
  ArgsWriter w,
  String action, {
  required Widget? child,
  required Screen? screen,
  required Value<String>? screenId,
  required Value<Map<String, Object?>>? params,
  required Value<String>? route,
  required Value<Object?>? arguments,
}) {
  final given = [
    child,
    screen,
    screenId,
    route,
  ].where((item) => item != null).length;
  if (given != 1) {
    failAuthoring(
      '$action needs child: (a Widget), screen: (a Screen), screenId: (a '
      'screen id) or routeName: (an app route), and only one of them',
    );
  }
  w
    ..node('child', child)
    ..value('screen', _screenOf(action, screen, screenId, params))
    ..value('params', params)
    ..value('route', route)
    ..value('arguments', arguments);
}

/// The screen id to write: the id of [screen] (whose parameters [params]
/// must match) or [screenId], checked when it is a constant.
Value<String>? _screenOf(
  String action,
  Screen? screen,
  Value<String>? screenId,
  Value<Map<String, Object?>>? params,
) {
  if (screen != null) {
    _checkScreenParams(action, screen, _mapOf(params));
    return Value.literal(screen.id);
  }
  if (screenId == null || screenId is Expr<Object?>) return screenId;
  final id = screenId.value;
  if (id != null && !containsExpression(id) && !ScreenId.isValid(id)) {
    failAuthoring(
      '$action: "$id" is not a screen id; use "namespace/name", as '
      '"shop/product"',
    );
  }
  return screenId;
}

/// The map of the parameters [params]: the map of a literal, whose values
/// may be expressions; empty for none or for an expression.
Map<String, Object?> _mapOf(Value<Map<String, Object?>>? params) {
  if (params == null || params is Expr<Object?>) return const {};
  return params.value ?? const {};
}

void _checkScreenParams(
  String action,
  Screen screen,
  Map<String, Object?> given,
) {
  final declared = {for (final param in screen.params) param.name: param};
  for (final MapEntry(:key, :value) in given.entries) {
    final param = declared[key];
    if (param == null) {
      failAuthoring(
        '$action: the screen "${screen.id}" does not declare the parameter '
        '"$key"; ${declared.isEmpty ? 'it declares none' : 'it declares ${declared.keys.join(', ')}'}',
      );
    }
    final (plain, json) = _plainJson(
      value is Value<Object?> ? _constantOf(value) : value,
    );
    if (plain && json != null && !param.prop.type.accepts(json)) {
      failAuthoring(
        '$action: the parameter "$key" of "${screen.id}" expects '
        '${jsonEncode(param.prop.type.toJson())} and got ${jsonEncode(json)}',
      );
    }
  }
  for (final param in screen.params) {
    if (param.prop.required && given[param.name] == null) {
      failAuthoring(
        '$action: the screen "${screen.id}" requires the parameter '
        '"${param.name}"',
      );
    }
  }
}

/// [value] as JSON when it is a literal of plain JSON (no expression, no
/// value class of the DSL), so its type can be checked when the screen is
/// generated; the others are checked at export.
(bool, Object?) _plainJson(Object? value) {
  switch (value) {
    case null || bool() || num():
      return (true, value);
    case Enum(:final name):
      return (true, name);
    case final String text:
      return (!containsExpression(text), text);
    case final List<Object?> list:
      final items = <Object?>[];
      for (final item in list) {
        final (plain, json) = _plainJson(item);
        if (!plain) return (false, null);
        items.add(json);
      }
      return (true, items);
    case final Map<Object?, Object?> map:
      final entries = <String, Object?>{};
      for (final MapEntry(:key, :value) in map.entries) {
        if (key is! String) return (false, null);
        final (plain, json) = _plainJson(value);
        if (!plain) return (false, null);
        entries[key] = json;
      }
      return (true, entries);
    default:
      return (false, null);
  }
}

/// `showDialog` of Material as a step: `{"do": "showDialog", ...}`, shown
/// by the presenter `dialog`. It shows [child] (a node of this screen,
/// with its state), the trama [screen] (or [screenId]) with [params] or
/// the route [routeName] of the app with [arguments], exactly one; `into:`
/// receives the value of the `pop` inside it, `null` when the barrier
/// dismisses it.
///
/// Screens usually write it as `Do.showDialog(...)`, which also takes a
/// `builder:`.
///
/// ```dart
/// FilledButton(
///   onPressed: ShowDialog(child: const AlertDialog(title: Text('Saved'))),
///   child: const Text('Save'),
/// )
/// ```
final class ShowDialog extends TramaAction with _CheckedArgs {
  /// The step; the trama screen is [screen] (a `Screen`, whose parameters
  /// [params] are checked) or [screenId] (its id or an expression).
  ShowDialog({
    this.child,
    this.screen,
    this.screenId,
    this.params,
    this.routeName,
    this.arguments,
    this.barrierDismissible,
    this.barrierColor,
    this.barrierLabel,
    this.useSafeArea,
    this.useRootNavigator,
    this.anchorPoint,
    this.traversalEdgeBehavior,
    this.fullscreenDialog,
    this.requestFocus,
    this.animationStyle,
  });

  /// Reads a `showDialog` step.
  factory ShowDialog.fromJson(ArgsReader r) => ShowDialog(
    child: r.node('child'),
    screenId: r.string('screen'),
    params: r.map('params'),
    routeName: r.string('route'),
    arguments: r.any('arguments'),
    barrierDismissible: r.config.boolean('barrierDismissible'),
    barrierColor: r.color('barrierColor'),
    barrierLabel: r.text('barrierLabel'),
    useSafeArea: r.config.boolean('useSafeArea'),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    anchorPoint: r.config.numbers('anchorPoint', PropType.offset),
    traversalEdgeBehavior: r.config.value<String>(
      'traversalEdgeBehavior',
      _traversalEdgeBehaviors,
    ),
    fullscreenDialog: r.config.boolean('fullscreenDialog'),
    requestFocus: r.config.boolean('requestFocus'),
    animationStyle: r.animationStyle('animationStyle'),
  );

  /// The node of this screen the dialog shows.
  final Widget? child;

  /// The trama screen the dialog shows, written by its id as `screen`.
  final Screen? screen;

  /// The id of the trama screen the dialog shows (`'shop/product'`) or an
  /// expression that gives it, written as `screen`; the decoded step has
  /// it, never [screen].
  final Value<String>? screenId;

  /// The parameters of the screen; their values may be expressions.
  final Value<Map<String, Object?>>? params;

  /// The route of the app the dialog shows, written as `route`.
  final Value<String>? routeName;

  /// The arguments of [routeName].
  final Value<Object?>? arguments;

  /// Whether a tap on the barrier closes the dialog; `true` by default.
  final bool? barrierDismissible;

  /// The color of the barrier.
  final Color? barrierColor;

  /// The label of the barrier for assistive technologies.
  final String? barrierLabel;

  /// Whether the dialog avoids the system insets; `true` by default.
  final bool? useSafeArea;

  /// Whether the dialog goes on the root navigator; `true` by default.
  final bool? useRootNavigator;

  /// The point the dialog is anchored on a screen with several displays.
  final List<double>? anchorPoint;

  /// What the focus does at the edges of the dialog.
  final String? traversalEdgeBehavior;

  /// Whether the route is a full screen dialog.
  final bool? fullscreenDialog;

  /// Whether the dialog takes the focus.
  final bool? requestFocus;

  /// The animation of the route.
  final AnimationStyle? animationStyle;

  @override
  String get name => 'showDialog';

  @override
  void _writeArgs(ArgsWriter w) {
    _writeContent(
      w,
      name,
      child: child,
      screen: screen,
      screenId: screenId,
      params: params,
      route: routeName,
      arguments: arguments,
    );
    w
      ..config('barrierDismissible', barrierDismissible)
      ..value('barrierColor', barrierColor)
      ..text('barrierLabel', barrierLabel)
      ..config('useSafeArea', useSafeArea)
      ..config('useRootNavigator', useRootNavigator)
      ..config('anchorPoint', anchorPoint)
      ..config('traversalEdgeBehavior', traversalEdgeBehavior)
      ..config('fullscreenDialog', fullscreenDialog)
      ..config('requestFocus', requestFocus)
      ..value('animationStyle', animationStyle);
  }
}

/// `showAdaptiveDialog` of Material as a step: `{"do":
/// "showAdaptiveDialog", ...}`, shown by the presenter `adaptiveDialog`, a
/// Cupertino dialog on iOS and macOS and a Material one elsewhere. The
/// content is [child], [screen] (or [screenId]) with [params] or
/// [routeName] with [arguments], exactly one.
///
/// Screens usually write it as `Do.showAdaptiveDialog(...)`.
final class ShowAdaptiveDialog extends TramaAction with _CheckedArgs {
  /// The step; the trama screen is [screen] (a `Screen`, whose parameters
  /// [params] are checked) or [screenId] (its id or an expression).
  ShowAdaptiveDialog({
    this.child,
    this.screen,
    this.screenId,
    this.params,
    this.routeName,
    this.arguments,
    this.barrierDismissible,
    this.barrierColor,
    this.barrierLabel,
    this.useSafeArea,
    this.useRootNavigator,
    this.anchorPoint,
    this.traversalEdgeBehavior,
    this.requestFocus,
    this.animationStyle,
  });

  /// Reads a `showAdaptiveDialog` step.
  factory ShowAdaptiveDialog.fromJson(ArgsReader r) => ShowAdaptiveDialog(
    child: r.node('child'),
    screenId: r.string('screen'),
    params: r.map('params'),
    routeName: r.string('route'),
    arguments: r.any('arguments'),
    barrierDismissible: r.config.boolean('barrierDismissible'),
    barrierColor: r.color('barrierColor'),
    barrierLabel: r.text('barrierLabel'),
    useSafeArea: r.config.boolean('useSafeArea'),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    anchorPoint: r.config.numbers('anchorPoint', PropType.offset),
    traversalEdgeBehavior: r.config.value<String>(
      'traversalEdgeBehavior',
      _traversalEdgeBehaviors,
    ),
    requestFocus: r.config.boolean('requestFocus'),
    animationStyle: r.animationStyle('animationStyle'),
  );

  /// The node of this screen the dialog shows.
  final Widget? child;

  /// The trama screen the dialog shows, written by its id as `screen`.
  final Screen? screen;

  /// The id of the trama screen the dialog shows (`'shop/product'`) or an
  /// expression that gives it, written as `screen`; the decoded step has
  /// it, never [screen].
  final Value<String>? screenId;

  /// The parameters of the screen; their values may be expressions.
  final Value<Map<String, Object?>>? params;

  /// The route of the app the dialog shows, written as `route`.
  final Value<String>? routeName;

  /// The arguments of [routeName].
  final Value<Object?>? arguments;

  /// Whether a tap on the barrier closes the dialog; the default of the
  /// platform when absent.
  final bool? barrierDismissible;

  /// The color of the barrier.
  final Color? barrierColor;

  /// The label of the barrier for assistive technologies.
  final String? barrierLabel;

  /// Whether the dialog avoids the system insets; `true` by default.
  final bool? useSafeArea;

  /// Whether the dialog goes on the root navigator; `true` by default.
  final bool? useRootNavigator;

  /// The point the dialog is anchored on a screen with several displays.
  final List<double>? anchorPoint;

  /// What the focus does at the edges of the dialog.
  final String? traversalEdgeBehavior;

  /// Whether the dialog takes the focus.
  final bool? requestFocus;

  /// The animation of the route.
  final AnimationStyle? animationStyle;

  @override
  String get name => 'showAdaptiveDialog';

  @override
  void _writeArgs(ArgsWriter w) {
    _writeContent(
      w,
      name,
      child: child,
      screen: screen,
      screenId: screenId,
      params: params,
      route: routeName,
      arguments: arguments,
    );
    w
      ..config('barrierDismissible', barrierDismissible)
      ..value('barrierColor', barrierColor)
      ..text('barrierLabel', barrierLabel)
      ..config('useSafeArea', useSafeArea)
      ..config('useRootNavigator', useRootNavigator)
      ..config('anchorPoint', anchorPoint)
      ..config('traversalEdgeBehavior', traversalEdgeBehavior)
      ..config('requestFocus', requestFocus)
      ..value('animationStyle', animationStyle);
  }
}

/// `showModalBottomSheet` of Material as a step: `{"do":
/// "showModalBottomSheet", ...}`, shown by the presenter
/// `modalBottomSheet`. The content is [child], [screen] (or [screenId])
/// with [params] or [routeName] with [arguments], exactly one; `into:`
/// receives the value of the `pop` inside it.
///
/// Screens usually write it as `Do.showModalBottomSheet(...)`.
final class ShowModalBottomSheet extends TramaAction with _CheckedArgs {
  /// The step; the trama screen is [screen] (a `Screen`, whose parameters
  /// [params] are checked) or [screenId] (its id or an expression).
  ShowModalBottomSheet({
    this.child,
    this.screen,
    this.screenId,
    this.params,
    this.routeName,
    this.arguments,
    this.backgroundColor,
    this.barrierLabel,
    this.elevation,
    this.shape,
    this.clipBehavior,
    this.constraints,
    this.barrierColor,
    this.isScrollControlled,
    this.scrollControlDisabledMaxHeightRatio,
    this.useRootNavigator,
    this.isDismissible,
    this.enableDrag,
    this.showDragHandle,
    this.useSafeArea,
    this.anchorPoint,
    this.sheetAnimationStyle,
    this.requestFocus,
  });

  /// Reads a `showModalBottomSheet` step.
  factory ShowModalBottomSheet.fromJson(ArgsReader r) => ShowModalBottomSheet(
    child: r.node('child'),
    screenId: r.string('screen'),
    params: r.map('params'),
    routeName: r.string('route'),
    arguments: r.any('arguments'),
    backgroundColor: r.color('backgroundColor'),
    barrierLabel: r.text('barrierLabel'),
    elevation: r.config.number('elevation'),
    shape: r.shape('shape'),
    clipBehavior: r.config.value<String>('clipBehavior', _clips),
    constraints: r.constraints('constraints'),
    barrierColor: r.color('barrierColor'),
    isScrollControlled: r.config.boolean('isScrollControlled'),
    scrollControlDisabledMaxHeightRatio: r.config.number(
      'scrollControlDisabledMaxHeightRatio',
    ),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    isDismissible: r.config.boolean('isDismissible'),
    enableDrag: r.config.boolean('enableDrag'),
    showDragHandle: r.config.boolean('showDragHandle'),
    useSafeArea: r.config.boolean('useSafeArea'),
    anchorPoint: r.config.numbers('anchorPoint', PropType.offset),
    sheetAnimationStyle: r.animationStyle('sheetAnimationStyle'),
    requestFocus: r.config.boolean('requestFocus'),
  );

  /// The node of this screen the sheet shows.
  final Widget? child;

  /// The trama screen the sheet shows, written by its id as `screen`.
  final Screen? screen;

  /// The id of the trama screen the sheet shows (`'shop/product'`) or an
  /// expression that gives it, written as `screen`; the decoded step has
  /// it, never [screen].
  final Value<String>? screenId;

  /// The parameters of the screen; their values may be expressions.
  final Value<Map<String, Object?>>? params;

  /// The route of the app the sheet shows, written as `route`.
  final Value<String>? routeName;

  /// The arguments of [routeName].
  final Value<Object?>? arguments;

  /// The color of the sheet.
  final Color? backgroundColor;

  /// The label of the barrier for assistive technologies.
  final String? barrierLabel;

  /// The elevation of the sheet.
  final double? elevation;

  /// The shape of the sheet.
  final ShapeBorder? shape;

  /// How the content is clipped.
  final String? clipBehavior;

  /// The constraints of the sheet.
  final BoxConstraints? constraints;

  /// The color of the barrier.
  final Color? barrierColor;

  /// Whether the sheet may take the full height.
  final bool? isScrollControlled;

  /// The share of the height the sheet takes when it is not
  /// [isScrollControlled]; 9/16 by default.
  final double? scrollControlDisabledMaxHeightRatio;

  /// Whether the sheet goes on the root navigator.
  final bool? useRootNavigator;

  /// Whether a tap on the barrier closes the sheet; `true` by default.
  final bool? isDismissible;

  /// Whether the sheet closes when dragged down; `true` by default.
  final bool? enableDrag;

  /// Whether the drag handle shows.
  final bool? showDragHandle;

  /// Whether the sheet avoids the system insets.
  final bool? useSafeArea;

  /// The point the sheet is anchored on a screen with several displays.
  final List<double>? anchorPoint;

  /// The animation of the sheet.
  final AnimationStyle? sheetAnimationStyle;

  /// Whether the sheet takes the focus.
  final bool? requestFocus;

  @override
  String get name => 'showModalBottomSheet';

  @override
  void _writeArgs(ArgsWriter w) {
    _writeContent(
      w,
      name,
      child: child,
      screen: screen,
      screenId: screenId,
      params: params,
      route: routeName,
      arguments: arguments,
    );
    w
      ..value('backgroundColor', backgroundColor)
      ..text('barrierLabel', barrierLabel)
      ..config('elevation', elevation)
      ..value('shape', shape)
      ..config('clipBehavior', clipBehavior)
      ..value('constraints', constraints)
      ..value('barrierColor', barrierColor)
      ..config('isScrollControlled', isScrollControlled)
      ..config(
        'scrollControlDisabledMaxHeightRatio',
        scrollControlDisabledMaxHeightRatio,
      )
      ..config('useRootNavigator', useRootNavigator)
      ..config('isDismissible', isDismissible)
      ..config('enableDrag', enableDrag)
      ..config('showDragHandle', showDragHandle)
      ..config('useSafeArea', useSafeArea)
      ..config('anchorPoint', anchorPoint)
      ..value('sheetAnimationStyle', sheetAnimationStyle)
      ..config('requestFocus', requestFocus);
  }
}

/// `ScaffoldMessenger.showSnackBar` as a step: `{"do": "showSnackBar",
/// ...}`, shown by the presenter `snackBar`. It shows the `snackBar` node
/// [child], or the snack bar of the shortcut [content] (its text) and
/// [action] (the label of its button), exactly one form; `into:` receives
/// why it closed (`action`, `timeout`, `swipe`, `dismiss`, `hide` or
/// `remove`).
///
/// Screens usually write it as `Do.showSnackBar(SnackBar(...))`.
///
/// ```dart
/// ShowSnackBar(content: 'Saved', action: 'Undo')
/// ```
final class ShowSnackBar extends TramaAction with _CheckedArgs {
  /// The step.
  ShowSnackBar({
    this.child,
    this.content,
    this.action,
    this.snackBarAnimationStyle,
  });

  /// Reads a `showSnackBar` step.
  factory ShowSnackBar.fromJson(ArgsReader r) => ShowSnackBar(
    child: r.node('child'),
    content: r.text('content'),
    action: r.text('action'),
    snackBarAnimationStyle: r.animationStyle('snackBarAnimationStyle'),
  );

  /// The `snackBar` node to show.
  final Widget? child;

  /// The text of the snack bar of the shortcut.
  final String? content;

  /// The label of the button of the snack bar of the shortcut.
  final String? action;

  /// The animation of the snack bar.
  final AnimationStyle? snackBarAnimationStyle;

  @override
  String get name => 'showSnackBar';

  @override
  void _writeArgs(ArgsWriter w) {
    if ((child == null) == (content == null)) {
      failAuthoring(
        'showSnackBar needs child: (a SnackBar) or content: (its text), and '
        'only one of them',
      );
    }
    if (child != null && action != null) {
      failAuthoring(
        'showSnackBar: action: goes with content:; a child SnackBar has its '
        'own',
      );
    }
    w
      ..node('child', child)
      ..text('content', content)
      ..text('action', action)
      ..value('snackBarAnimationStyle', snackBarAnimationStyle);
  }
}

/// `ScaffoldMessenger.hideCurrentSnackBar` as a step: `{"do":
/// "hideCurrentSnackBar"}` closes the snack bar on screen with its
/// animation.
final class HideCurrentSnackBar extends TramaAction {
  /// The step.
  HideCurrentSnackBar();

  /// Reads a `hideCurrentSnackBar` step.
  factory HideCurrentSnackBar.fromJson(ArgsReader _) => HideCurrentSnackBar();

  @override
  String get name => 'hideCurrentSnackBar';

  @override
  void encode(ArgsWriter w) {}
}

/// `ScaffoldMessenger.removeCurrentSnackBar` as a step: `{"do":
/// "removeCurrentSnackBar"}` removes the snack bar on screen at once.
final class RemoveCurrentSnackBar extends TramaAction {
  /// The step.
  RemoveCurrentSnackBar();

  /// Reads a `removeCurrentSnackBar` step.
  factory RemoveCurrentSnackBar.fromJson(ArgsReader _) =>
      RemoveCurrentSnackBar();

  @override
  String get name => 'removeCurrentSnackBar';

  @override
  void encode(ArgsWriter w) {}
}

/// `ScaffoldMessenger.clearSnackBars` as a step: `{"do":
/// "clearSnackBars"}` closes the snack bar on screen and drops the ones
/// waiting in the queue.
final class ClearSnackBars extends TramaAction {
  /// The step.
  ClearSnackBars();

  /// Reads a `clearSnackBars` step.
  factory ClearSnackBars.fromJson(ArgsReader _) => ClearSnackBars();

  @override
  String get name => 'clearSnackBars';

  @override
  void encode(ArgsWriter w) {}
}

/// `showDatePicker` of Material as a step: `{"do": "showDatePicker",
/// ...}`. Dates are ISO 8601 text (`.literal('2026-12-04')`) or
/// expressions; `into:` receives the chosen day in the same form, `null`
/// when the user cancels. [selectableDayPredicate] is an expression over
/// the local `day`, evaluated for each day the picker shows.
///
/// Screens usually write it as `Do.showDatePicker(...)`.
final class ShowDatePicker extends TramaAction with _CheckedArgs {
  /// The step.
  ShowDatePicker({
    this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.currentDate,
    this.initialEntryMode,
    this.helpText,
    this.cancelText,
    this.confirmText,
    this.locale,
    this.barrierDismissible,
    this.barrierColor,
    this.barrierLabel,
    this.useRootNavigator,
    this.textDirection,
    this.initialDatePickerMode,
    this.errorFormatText,
    this.errorInvalidText,
    this.fieldHintText,
    this.fieldLabelText,
    this.keyboardType,
    this.anchorPoint,
    this.switchToInputEntryModeIcon,
    this.switchToCalendarEntryModeIcon,
    this.selectableDayPredicate,
  });

  /// Reads a `showDatePicker` step.
  factory ShowDatePicker.fromJson(ArgsReader r) => ShowDatePicker(
    initialDate: r.value<String>('initialDate', PropType.dateTime),
    firstDate: r.require<String>('firstDate', PropType.dateTime),
    lastDate: r.require<String>('lastDate', PropType.dateTime),
    currentDate: r.value<String>('currentDate', PropType.dateTime),
    initialEntryMode: r.config.value<String>(
      'initialEntryMode',
      _dateEntryModes,
    ),
    helpText: r.text('helpText'),
    cancelText: r.text('cancelText'),
    confirmText: r.text('confirmText'),
    locale: r.config.value<String>('locale', PropType.locale),
    barrierDismissible: r.config.boolean('barrierDismissible'),
    barrierColor: r.color('barrierColor'),
    barrierLabel: r.text('barrierLabel'),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    textDirection: r.config.value<String>('textDirection', _textDirections),
    initialDatePickerMode: r.config.value<String>(
      'initialDatePickerMode',
      _datePickerModes,
    ),
    errorFormatText: r.text('errorFormatText'),
    errorInvalidText: r.text('errorInvalidText'),
    fieldHintText: r.text('fieldHintText'),
    fieldLabelText: r.text('fieldLabelText'),
    keyboardType: r.config.value<String>('keyboardType', _keyboardTypes),
    anchorPoint: r.config.numbers('anchorPoint', PropType.offset),
    switchToInputEntryModeIcon: r.icon('switchToInputEntryModeIcon'),
    switchToCalendarEntryModeIcon: r.icon('switchToCalendarEntryModeIcon'),
    selectableDayPredicate: r.lambda<Value<bool?> Function(Expr<String>)>(
      'selectableDayPredicate',
      PropType.boolean,
      dayLocals,
    ),
  );

  /// The locals of [selectableDayPredicate].
  static const dayLocals = ['day'];

  /// The day selected when the picker opens.
  final Value<String>? initialDate;

  /// The first day the user may pick.
  final Value<String> firstDate;

  /// The last day the user may pick.
  final Value<String> lastDate;

  /// The day shown as today.
  final Value<String>? currentDate;

  /// The mode the picker opens in: `calendar`, `input`, `calendarOnly` or
  /// `inputOnly`.
  final String? initialEntryMode;

  /// The text at the top of the picker.
  final String? helpText;

  /// The text of the cancel button.
  final String? cancelText;

  /// The text of the confirm button.
  final String? confirmText;

  /// The locale of the picker, as a BCP 47 tag.
  final String? locale;

  /// Whether a tap on the barrier closes the picker; `true` by default.
  final bool? barrierDismissible;

  /// The color of the barrier.
  final Color? barrierColor;

  /// The label of the barrier for assistive technologies.
  final String? barrierLabel;

  /// Whether the picker goes on the root navigator; `true` by default.
  final bool? useRootNavigator;

  /// The direction of the text: `rtl` or `ltr`.
  final String? textDirection;

  /// What the calendar shows first: `day` or `year`.
  final String? initialDatePickerMode;

  /// The error of a day typed in a wrong format.
  final String? errorFormatText;

  /// The error of a day out of the range.
  final String? errorInvalidText;

  /// The hint of the field of the input mode.
  final String? fieldHintText;

  /// The label of the field of the input mode.
  final String? fieldLabelText;

  /// The keyboard of the field of the input mode.
  final String? keyboardType;

  /// The point the picker is anchored on a screen with several displays.
  final List<double>? anchorPoint;

  /// The icon of the button that goes to the input mode.
  final IconData? switchToInputEntryModeIcon;

  /// The icon of the button that goes to the calendar mode.
  final IconData? switchToCalendarEntryModeIcon;

  /// Whether the user may pick a `day`, as an expression over it.
  final Value<bool?> Function(Expr<String> day)? selectableDayPredicate;

  @override
  String get name => 'showDatePicker';

  @override
  void _writeArgs(ArgsWriter w) => w
    ..value('initialDate', initialDate)
    ..value('firstDate', firstDate)
    ..value('lastDate', lastDate)
    ..value('currentDate', currentDate)
    ..config('initialEntryMode', initialEntryMode)
    ..text('helpText', helpText)
    ..text('cancelText', cancelText)
    ..text('confirmText', confirmText)
    ..config('locale', locale)
    ..config('barrierDismissible', barrierDismissible)
    ..value('barrierColor', barrierColor)
    ..text('barrierLabel', barrierLabel)
    ..config('useRootNavigator', useRootNavigator)
    ..config('textDirection', textDirection)
    ..config('initialDatePickerMode', initialDatePickerMode)
    ..text('errorFormatText', errorFormatText)
    ..text('errorInvalidText', errorInvalidText)
    ..text('fieldHintText', fieldHintText)
    ..text('fieldLabelText', fieldLabelText)
    ..config('keyboardType', keyboardType)
    ..config('anchorPoint', anchorPoint)
    ..value('switchToInputEntryModeIcon', switchToInputEntryModeIcon)
    ..value('switchToCalendarEntryModeIcon', switchToCalendarEntryModeIcon)
    ..lambda('selectableDayPredicate', selectableDayPredicate, dayLocals);
}

/// `showDateRangePicker` of Material as a step: `{"do":
/// "showDateRangePicker", ...}`. [initialDateRange] is a [DateTimeRange],
/// written as `{'start': '2026-12-01', 'end': '2026-12-04'}`, the form of
/// the value `into:` receives; `into:` receives `null` when the user
/// cancels. [selectableDayPredicate] is an
/// expression over the locals `day`, `selectedStartDay` and
/// `selectedEndDay`.
///
/// Screens usually write it as `Do.showDateRangePicker(...)`.
final class ShowDateRangePicker extends TramaAction with _CheckedArgs {
  /// The step.
  ShowDateRangePicker({
    this.initialDateRange,
    required this.firstDate,
    required this.lastDate,
    this.currentDate,
    this.initialEntryMode,
    this.helpText,
    this.cancelText,
    this.confirmText,
    this.saveText,
    this.errorFormatText,
    this.errorInvalidText,
    this.errorInvalidRangeText,
    this.fieldStartHintText,
    this.fieldEndHintText,
    this.fieldStartLabelText,
    this.fieldEndLabelText,
    this.locale,
    this.barrierDismissible,
    this.barrierColor,
    this.barrierLabel,
    this.useRootNavigator,
    this.textDirection,
    this.anchorPoint,
    this.keyboardType,
    this.switchToInputEntryModeIcon,
    this.switchToCalendarEntryModeIcon,
    this.selectableDayPredicate,
  });

  /// Reads a `showDateRangePicker` step.
  factory ShowDateRangePicker.fromJson(ArgsReader r) => ShowDateRangePicker(
    initialDateRange: r.wire(
      'initialDateRange',
      PropType.map,
      DateTimeRange.of,
    ),
    firstDate: r.require<String>('firstDate', PropType.dateTime),
    lastDate: r.require<String>('lastDate', PropType.dateTime),
    currentDate: r.value<String>('currentDate', PropType.dateTime),
    initialEntryMode: r.config.value<String>(
      'initialEntryMode',
      _dateEntryModes,
    ),
    helpText: r.text('helpText'),
    cancelText: r.text('cancelText'),
    confirmText: r.text('confirmText'),
    saveText: r.text('saveText'),
    errorFormatText: r.text('errorFormatText'),
    errorInvalidText: r.text('errorInvalidText'),
    errorInvalidRangeText: r.text('errorInvalidRangeText'),
    fieldStartHintText: r.text('fieldStartHintText'),
    fieldEndHintText: r.text('fieldEndHintText'),
    fieldStartLabelText: r.text('fieldStartLabelText'),
    fieldEndLabelText: r.text('fieldEndLabelText'),
    locale: r.config.value<String>('locale', PropType.locale),
    barrierDismissible: r.config.boolean('barrierDismissible'),
    barrierColor: r.color('barrierColor'),
    barrierLabel: r.text('barrierLabel'),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    textDirection: r.config.value<String>('textDirection', _textDirections),
    anchorPoint: r.config.numbers('anchorPoint', PropType.offset),
    keyboardType: r.config.value<String>('keyboardType', _keyboardTypes),
    switchToInputEntryModeIcon: r.icon('switchToInputEntryModeIcon'),
    switchToCalendarEntryModeIcon: r.icon('switchToCalendarEntryModeIcon'),
    selectableDayPredicate: r
        .lambda<
          Value<bool?> Function(Expr<String>, Expr<String?>, Expr<String?>)
        >(
          'selectableDayPredicate',
          PropType.boolean,
          rangeLocals,
        ),
  );

  /// The locals of [selectableDayPredicate].
  static const rangeLocals = ['day', 'selectedStartDay', 'selectedEndDay'];

  /// The range selected when the picker opens, written as
  /// `{"start", "end"}`.
  final DateTimeRange? initialDateRange;

  /// The first day the user may pick.
  final Value<String> firstDate;

  /// The last day the user may pick.
  final Value<String> lastDate;

  /// The day shown as today.
  final Value<String>? currentDate;

  /// The mode the picker opens in: `calendar`, `input`, `calendarOnly` or
  /// `inputOnly`.
  final String? initialEntryMode;

  /// The text at the top of the picker.
  final String? helpText;

  /// The text of the cancel button.
  final String? cancelText;

  /// The text of the confirm button.
  final String? confirmText;

  /// The text of the save button.
  final String? saveText;

  /// The error of a day typed in a wrong format.
  final String? errorFormatText;

  /// The error of a day out of the range.
  final String? errorInvalidText;

  /// The error of a range that ends before it starts.
  final String? errorInvalidRangeText;

  /// The hint of the start field of the input mode.
  final String? fieldStartHintText;

  /// The hint of the end field of the input mode.
  final String? fieldEndHintText;

  /// The label of the start field of the input mode.
  final String? fieldStartLabelText;

  /// The label of the end field of the input mode.
  final String? fieldEndLabelText;

  /// The locale of the picker, as a BCP 47 tag.
  final String? locale;

  /// Whether a tap on the barrier closes the picker; `true` by default.
  final bool? barrierDismissible;

  /// The color of the barrier.
  final Color? barrierColor;

  /// The label of the barrier for assistive technologies.
  final String? barrierLabel;

  /// Whether the picker goes on the root navigator; `true` by default.
  final bool? useRootNavigator;

  /// The direction of the text: `rtl` or `ltr`.
  final String? textDirection;

  /// The point the picker is anchored on a screen with several displays.
  final List<double>? anchorPoint;

  /// The keyboard of the fields of the input mode.
  final String? keyboardType;

  /// The icon of the button that goes to the input mode.
  final IconData? switchToInputEntryModeIcon;

  /// The icon of the button that goes to the calendar mode.
  final IconData? switchToCalendarEntryModeIcon;

  /// Whether the user may pick a `day`, as an expression over it and the
  /// `selectedStartDay` and `selectedEndDay` chosen so far.
  final Value<bool?> Function(
    Expr<String> day,
    Expr<String?> selectedStartDay,
    Expr<String?> selectedEndDay,
  )?
  selectableDayPredicate;

  @override
  String get name => 'showDateRangePicker';

  @override
  void _writeArgs(ArgsWriter w) => w
    ..value('initialDateRange', initialDateRange)
    ..value('firstDate', firstDate)
    ..value('lastDate', lastDate)
    ..value('currentDate', currentDate)
    ..config('initialEntryMode', initialEntryMode)
    ..text('helpText', helpText)
    ..text('cancelText', cancelText)
    ..text('confirmText', confirmText)
    ..text('saveText', saveText)
    ..text('errorFormatText', errorFormatText)
    ..text('errorInvalidText', errorInvalidText)
    ..text('errorInvalidRangeText', errorInvalidRangeText)
    ..text('fieldStartHintText', fieldStartHintText)
    ..text('fieldEndHintText', fieldEndHintText)
    ..text('fieldStartLabelText', fieldStartLabelText)
    ..text('fieldEndLabelText', fieldEndLabelText)
    ..config('locale', locale)
    ..config('barrierDismissible', barrierDismissible)
    ..value('barrierColor', barrierColor)
    ..text('barrierLabel', barrierLabel)
    ..config('useRootNavigator', useRootNavigator)
    ..config('textDirection', textDirection)
    ..config('anchorPoint', anchorPoint)
    ..config('keyboardType', keyboardType)
    ..value('switchToInputEntryModeIcon', switchToInputEntryModeIcon)
    ..value('switchToCalendarEntryModeIcon', switchToCalendarEntryModeIcon)
    ..lambda('selectableDayPredicate', selectableDayPredicate, rangeLocals);
}

/// `showTimePicker` of Material as a step: `{"do": "showTimePicker",
/// ...}`. [initialTime] and the value `into:` receives are `'HH:mm'`;
/// `into:` receives `null` when the user cancels.
///
/// Screens usually write it as `Do.showTimePicker(...)`.
final class ShowTimePicker extends TramaAction with _CheckedArgs {
  /// The step.
  ShowTimePicker({
    required this.initialTime,
    this.barrierDismissible,
    this.barrierColor,
    this.barrierLabel,
    this.useRootNavigator,
    this.initialEntryMode,
    this.cancelText,
    this.confirmText,
    this.helpText,
    this.errorInvalidText,
    this.hourLabelText,
    this.minuteLabelText,
    this.anchorPoint,
    this.orientation,
    this.switchToInputEntryModeIcon,
    this.switchToTimerEntryModeIcon,
    this.emptyInitialInput,
  });

  /// Reads a `showTimePicker` step.
  factory ShowTimePicker.fromJson(ArgsReader r) => ShowTimePicker(
    initialTime: r.require<String>('initialTime', PropType.timeOfDay),
    barrierDismissible: r.config.boolean('barrierDismissible'),
    barrierColor: r.color('barrierColor'),
    barrierLabel: r.text('barrierLabel'),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    initialEntryMode: r.config.value<String>(
      'initialEntryMode',
      _timeEntryModes,
    ),
    cancelText: r.text('cancelText'),
    confirmText: r.text('confirmText'),
    helpText: r.text('helpText'),
    errorInvalidText: r.text('errorInvalidText'),
    hourLabelText: r.text('hourLabelText'),
    minuteLabelText: r.text('minuteLabelText'),
    anchorPoint: r.config.numbers('anchorPoint', PropType.offset),
    orientation: r.config.value<String>('orientation', _orientations),
    switchToInputEntryModeIcon: r.icon('switchToInputEntryModeIcon'),
    switchToTimerEntryModeIcon: r.icon('switchToTimerEntryModeIcon'),
    emptyInitialInput: r.config.boolean('emptyInitialInput'),
  );

  /// The time selected when the picker opens, as `HH:mm`.
  final Value<String> initialTime;

  /// Whether a tap on the barrier closes the picker; `true` by default.
  final bool? barrierDismissible;

  /// The color of the barrier.
  final Color? barrierColor;

  /// The label of the barrier for assistive technologies.
  final String? barrierLabel;

  /// Whether the picker goes on the root navigator; `true` by default.
  final bool? useRootNavigator;

  /// The mode the picker opens in: `dial`, `input`, `dialOnly` or
  /// `inputOnly`.
  final String? initialEntryMode;

  /// The text of the cancel button.
  final String? cancelText;

  /// The text of the confirm button.
  final String? confirmText;

  /// The text at the top of the picker.
  final String? helpText;

  /// The error of a time typed in a wrong format.
  final String? errorInvalidText;

  /// The label of the hour field of the input mode.
  final String? hourLabelText;

  /// The label of the minute field of the input mode.
  final String? minuteLabelText;

  /// The point the picker is anchored on a screen with several displays.
  final List<double>? anchorPoint;

  /// The orientation of the picker: `portrait` or `landscape`.
  final String? orientation;

  /// The icon of the button that goes to the input mode.
  final IconData? switchToInputEntryModeIcon;

  /// The icon of the button that goes to the dial mode.
  final IconData? switchToTimerEntryModeIcon;

  /// Whether the fields of the input mode start empty.
  final bool? emptyInitialInput;

  @override
  String get name => 'showTimePicker';

  @override
  void _writeArgs(ArgsWriter w) => w
    ..value('initialTime', initialTime)
    ..config('barrierDismissible', barrierDismissible)
    ..value('barrierColor', barrierColor)
    ..text('barrierLabel', barrierLabel)
    ..config('useRootNavigator', useRootNavigator)
    ..config('initialEntryMode', initialEntryMode)
    ..text('cancelText', cancelText)
    ..text('confirmText', confirmText)
    ..text('helpText', helpText)
    ..text('errorInvalidText', errorInvalidText)
    ..text('hourLabelText', hourLabelText)
    ..text('minuteLabelText', minuteLabelText)
    ..config('anchorPoint', anchorPoint)
    ..config('orientation', orientation)
    ..value('switchToInputEntryModeIcon', switchToInputEntryModeIcon)
    ..value('switchToTimerEntryModeIcon', switchToTimerEntryModeIcon)
    ..config('emptyInitialInput', emptyInitialInput);
}
