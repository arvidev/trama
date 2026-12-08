import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama/trama.dart';
import 'package:trama_core/renderer.dart' show Scope;
import 'package:trama_flutter/trama_flutter.dart';

/// The presenter of `dialog`: `showDialog` of Material with the options
/// of the action (`barrierDismissible`, `true` by default as in Flutter,
/// `barrierColor`, `barrierLabel`, `useSafeArea`, `useRootNavigator`,
/// `anchorPoint`, `traversalEdgeBehavior`, `fullscreenDialog`,
/// `requestFocus` and `animationStyle`). The content is shown as it is: a
/// screen that wants the look of an `AlertDialog` or of a `Dialog` draws
/// it. The dialog closes when the sequence that opened it is cancelled,
/// even before its first frame.
///
/// `materialComponents` registers it; register your own with
/// `registry.presenter('dialog', ..., override: true)`.
Future<Object?> presentMaterialDialog(
  BuildContext context,
  TramaPresentation presentation,
) {
  final route = _ClosingRoute(presentation.cancelled);
  return showDialog<Object?>(
    context: context,
    barrierDismissible: presentation.flag('barrierDismissible') ?? true,
    barrierColor: presentation.color(context, 'barrierColor'),
    barrierLabel: presentation.string('barrierLabel'),
    useSafeArea: presentation.flag('useSafeArea') ?? true,
    useRootNavigator: presentation.flag('useRootNavigator') ?? true,
    routeSettings: presentation.settings,
    anchorPoint: TramaStyle.offset(presentation.options['anchorPoint']),
    traversalEdgeBehavior: TramaStyle.enumValue(
      TraversalEdgeBehavior.values,
      presentation.options['traversalEdgeBehavior'],
    ),
    fullscreenDialog: presentation.flag('fullscreenDialog') ?? false,
    requestFocus: presentation.flag('requestFocus'),
    animationStyle: TramaStyle.animationStyle(
      presentation.options['animationStyle'],
    ),
    builder: (context) => route.wrap(context, presentation.content),
  );
}

/// The presenter of `adaptiveDialog`: `showAdaptiveDialog` of Material,
/// a Cupertino dialog on iOS and macOS and a Material one elsewhere, with
/// the options of the action (`barrierDismissible`, which defaults to the
/// one of the platform as in Flutter, `barrierColor`, `barrierLabel`,
/// `useSafeArea`, `useRootNavigator`, `anchorPoint`,
/// `traversalEdgeBehavior`, `requestFocus` and `animationStyle`). The
/// content is shown as it is; an `alertDialog` with the variant `adaptive`
/// takes the look of the platform.
///
/// `materialComponents` registers it; register your own with
/// `registry.presenter('adaptiveDialog', ..., override: true)`.
Future<Object?> presentMaterialAdaptiveDialog(
  BuildContext context,
  TramaPresentation presentation,
) {
  final route = _ClosingRoute(presentation.cancelled);
  return showAdaptiveDialog<Object?>(
    context: context,
    barrierDismissible: presentation.flag('barrierDismissible'),
    barrierColor: presentation.color(context, 'barrierColor'),
    barrierLabel: presentation.string('barrierLabel'),
    useSafeArea: presentation.flag('useSafeArea') ?? true,
    useRootNavigator: presentation.flag('useRootNavigator') ?? true,
    routeSettings: presentation.settings,
    anchorPoint: TramaStyle.offset(presentation.options['anchorPoint']),
    traversalEdgeBehavior: TramaStyle.enumValue(
      TraversalEdgeBehavior.values,
      presentation.options['traversalEdgeBehavior'],
    ),
    requestFocus: presentation.flag('requestFocus'),
    animationStyle: TramaStyle.animationStyle(
      presentation.options['animationStyle'],
    ),
    builder: (context) => route.wrap(context, presentation.content),
  );
}

/// The presenter of `modalBottomSheet`: `showModalBottomSheet` of Material
/// with the options of the action (`backgroundColor`, `barrierLabel`,
/// `elevation`, `shape`, `clipBehavior`, `constraints`, `barrierColor`,
/// `isScrollControlled`, `scrollControlDisabledMaxHeightRatio`,
/// `useRootNavigator`, `isDismissible`, `enableDrag`, `showDragHandle`,
/// `useSafeArea`, `anchorPoint`, `sheetAnimationStyle` and
/// `requestFocus`).
///
/// `materialComponents` registers it; register your own with
/// `registry.presenter('modalBottomSheet', ..., override: true)`.
Future<Object?> presentMaterialModalBottomSheet(
  BuildContext context,
  TramaPresentation presentation,
) {
  final values = TramaValues(context);
  final options = presentation.options;
  final route = _ClosingRoute(presentation.cancelled);
  return showModalBottomSheet<Object?>(
    context: context,
    backgroundColor: presentation.color(context, 'backgroundColor'),
    barrierLabel: presentation.string('barrierLabel'),
    elevation: presentation.number('elevation'),
    shape: values.shape(options['shape']),
    clipBehavior: TramaStyle.enumValue(Clip.values, options['clipBehavior']),
    constraints: TramaStyle.constraints(options['constraints']),
    barrierColor: presentation.color(context, 'barrierColor'),
    isScrollControlled: presentation.flag('isScrollControlled') ?? false,
    scrollControlDisabledMaxHeightRatio:
        presentation.number('scrollControlDisabledMaxHeightRatio') ?? 9 / 16,
    useRootNavigator: presentation.flag('useRootNavigator') ?? false,
    isDismissible: presentation.flag('isDismissible') ?? true,
    enableDrag: presentation.flag('enableDrag') ?? true,
    showDragHandle: presentation.flag('showDragHandle'),
    useSafeArea: presentation.flag('useSafeArea') ?? false,
    routeSettings: presentation.settings,
    anchorPoint: TramaStyle.offset(options['anchorPoint']),
    sheetAnimationStyle: TramaStyle.animationStyle(
      options['sheetAnimationStyle'],
    ),
    requestFocus: presentation.flag('requestFocus'),
    builder: (context) => route.wrap(context, presentation.content),
  );
}

/// The presenter of `snackBar`: shows the `snackBar` node of the content
/// with `ScaffoldMessenger.showSnackBar` and completes with why it closed
/// (`action`, `timeout`, `swipe`, `dismiss`, `hide` or `remove`). The node
/// is built out of sight, so its props, its `content` and its
/// `snackBarAction` keep the state of the screen; it stays built while the
/// snack bar is on screen. The option `snackBarAnimationStyle` is the one
/// of `showSnackBar`.
///
/// `materialComponents` registers it, with the action `showSnackBar`.
Future<Object?> presentMaterialSnackBar(
  BuildContext context,
  TramaPresentation presentation,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final overlay = Overlay.of(context);
  final delivered = Completer<SnackBar>();
  final entry = OverlayEntry(
    builder: (_) => Offstage(
      child: SnackBarRequest._(
        deliver: (bar) {
          if (!delivered.isCompleted) delivered.complete(bar);
        },
        child: presentation.content,
      ),
    ),
  );
  overlay.insert(entry);
  try {
    unawaited(
      WidgetsBinding.instance.endOfFrame.then((_) async {
        await WidgetsBinding.instance.endOfFrame;
        if (!delivered.isCompleted) {
          delivered.completeError(
            ActionException(
              'the content of "showSnackBar" must be a "snackBar" node',
            ),
          );
        }
      }),
    );
    WidgetsBinding.instance.scheduleFrame();
    final bar = await delivered.future;
    final shown = messenger.showSnackBar(
      bar,
      snackBarAnimationStyle: TramaStyle.animationStyle(
        presentation.options['snackBarAnimationStyle'],
      ),
    );
    unawaited(
      presentation.cancelled?.then((_) {
        // With the tree gone, the messenger disposed its snack bar already.
        if (messenger.mounted) shown.close();
      }),
    );
    final reason = await shown.closed;
    return reason.name;
  } finally {
    entry.remove();
  }
}

/// Marks the `snackBar` node that `showSnackBar` builds out of sight: the
/// builder of `snackBar` hands its `SnackBar` to [deliver] instead of
/// drawing it. Not exported.
final class SnackBarRequest extends InheritedWidget {
  const SnackBarRequest._({required this.deliver, required super.child});

  /// Receives the `SnackBar` of the node.
  final void Function(SnackBar bar) deliver;

  /// The request above [context], or `null` when the `snackBar` is drawn
  /// in place.
  static SnackBarRequest? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SnackBarRequest>();

  @override
  bool updateShouldNotify(SnackBarRequest oldWidget) => false;
}

/// The Material actions of `package:trama` ([MaterialActionSpecs]):
/// `showDialog`, `showAdaptiveDialog` and `showModalBottomSheet` (the
/// presenters `dialog`, `adaptiveDialog` and `modalBottomSheet`),
/// `showSnackBar` (the presenter `snackBar`; the
/// shortcut `content` and `action` becomes a `snackBar` node),
/// `hideCurrentSnackBar`, `removeCurrentSnackBar` and `clearSnackBars` on
/// the `ScaffoldMessenger` of the node that fired them, and the pickers
/// `showDatePicker`, `showDateRangePicker` and `showTimePicker` of
/// Material, which give the choice as text (`2026-12-04`, `{"start": ...,
/// "end": ...}` and `14:30`) or `null` when the user cancels. The pickers
/// use the `MaterialLocalizations` of the app, and close when the sequence
/// that opened them is cancelled (the screen goes away, `restart`). The
/// `selectableDayPredicate` of the date pickers is an expression over the
/// local `day` (and `selectedStartDay` and `selectedEndDay` in the range
/// picker); an initial day it refuses is not selected.
///
/// `materialComponents` applies it; a design system with presenters of
/// its own for the same types applies it alone:
///
/// ```dart
/// registry
///   ..use(materialActions)
///   ..presenter('dialog', presentBrandDialog)
///   ..presenter('modalBottomSheet', presentBrandSheet);
/// ```
void materialActions(TramaWidgets registry) => registry
  ..handler(ShowDialog.fromJson, const PresentHandler<ShowDialog>('dialog'))
  ..handler(
    ShowAdaptiveDialog.fromJson,
    const PresentHandler<ShowAdaptiveDialog>('adaptiveDialog'),
  )
  ..handler(
    ShowModalBottomSheet.fromJson,
    const PresentHandler<ShowModalBottomSheet>('modalBottomSheet'),
  )
  ..handler(ShowSnackBar.fromJson, const _ShowSnackBarHandler())
  ..handler(
    HideCurrentSnackBar.fromJson,
    const _MessengerHandler<HideCurrentSnackBar>(_hideCurrentSnackBar),
  )
  ..handler(
    RemoveCurrentSnackBar.fromJson,
    const _MessengerHandler<RemoveCurrentSnackBar>(_removeCurrentSnackBar),
  )
  ..handler(
    ClearSnackBars.fromJson,
    const _MessengerHandler<ClearSnackBars>(_clearSnackBars),
  )
  ..handler(ShowDatePicker.fromJson, const _DatePickerHandler())
  ..handler(ShowDateRangePicker.fromJson, const _DateRangePickerHandler())
  ..handler(ShowTimePicker.fromJson, const _TimePickerHandler());

/// The handler of the actions of the `ScaffoldMessenger` of the node that
/// fired them.
final class _MessengerHandler<A extends TramaAction>
    extends TramaActionHandler<A> {
  const _MessengerHandler(this.run);

  final void Function(ScaffoldMessengerState messenger) run;

  @override
  Object? handle(A action, ActionCall call) {
    final context = call.buildContext;
    if (context == null || !context.mounted) {
      throw ActionException(
        '"${action.name}" needs the BuildContext of the screen',
      );
    }
    run(ScaffoldMessenger.of(context));
    return null;
  }
}

void _hideCurrentSnackBar(ScaffoldMessengerState messenger) =>
    messenger.hideCurrentSnackBar();

void _removeCurrentSnackBar(ScaffoldMessengerState messenger) =>
    messenger.removeCurrentSnackBar();

void _clearSnackBars(ScaffoldMessengerState messenger) =>
    messenger.clearSnackBars();

final class _ShowSnackBarHandler extends TramaActionHandler<ShowSnackBar> {
  const _ShowSnackBarHandler();

  @override
  Future<Object?> handle(ShowSnackBar action, ActionCall call) =>
      _showSnackBar(action, call);
}

final class _DatePickerHandler extends TramaActionHandler<ShowDatePicker> {
  const _DatePickerHandler();

  @override
  Future<Object?> handle(ShowDatePicker action, ActionCall call) =>
      _datePicker(action, call);
}

final class _DateRangePickerHandler
    extends TramaActionHandler<ShowDateRangePicker> {
  const _DateRangePickerHandler();

  @override
  Future<Object?> handle(ShowDateRangePicker action, ActionCall call) =>
      _dateRangePicker(action, call);
}

final class _TimePickerHandler extends TramaActionHandler<ShowTimePicker> {
  const _TimePickerHandler();

  @override
  Future<Object?> handle(ShowTimePicker action, ActionCall call) =>
      _timePicker(action, call);
}

/// The context of the node that fired the picker action [call].
BuildContext _pickerContext(ActionCall call) {
  final context = call.buildContext;
  if (context == null || !context.mounted) {
    throw ActionException(
      '"${call.name}" needs the BuildContext of the screen',
    );
  }
  return context;
}

/// The day of the argument [value] of a picker, an ISO 8601 text.
DateTime? _dateArg(Value<String>? value) => TramaStyle.dateTime(value?.value);

/// The day of the required argument [key] of the picker [action].
DateTime _requiredDate(
  TramaAction action,
  String key,
  Value<String> value,
) =>
    _dateArg(value) ??
    (throw ActionException(
      '"${action.name}" needs "$key" as an ISO 8601 date, such as 2026-12-04',
    ));

/// The icon of the argument [key] of [call], written by its code point.
Icon? _iconArg(ActionCall call, String key) => switch (TramaStyle.icon(
  call[key],
)) {
  final IconData icon => Icon(icon),
  null => null,
};

/// The `Locale` of the BCP 47 tag of the argument [key] of [call].
Locale? _localeArg(ActionCall call, String key) {
  final tag = call.string(key);
  if (tag == null || tag.isEmpty) return null;
  final parts = tag.split(RegExp('[-_]'));
  String? script;
  String? country;
  for (final part in parts.skip(1)) {
    if (part.length == 4 && script == null && country == null) {
      script = part;
    } else {
      country ??= part;
    }
  }
  return Locale.fromSubtags(
    languageCode: parts.first,
    scriptCode: script,
    countryCode: country,
  );
}

T? _enumArg<T extends Enum>(ActionCall call, String key, List<T> values) =>
    TramaStyle.enumValue(values, call[key]);

TextInputType? _keyboardArg(ActionCall call) => switch (call['keyboardType']) {
  'text' => TextInputType.text,
  'multiline' => TextInputType.multiline,
  'number' => TextInputType.number,
  'phone' => TextInputType.phone,
  'datetime' => TextInputType.datetime,
  'emailAddress' => TextInputType.emailAddress,
  'url' => TextInputType.url,
  'visiblePassword' => TextInputType.visiblePassword,
  'name' => TextInputType.name,
  'streetAddress' => TextInputType.streetAddress,
  'none' => TextInputType.none,
  'webSearch' => TextInputType.webSearch,
  'twitter' => TextInputType.twitter,
  _ => null,
};

/// The route a dialog, a sheet or a picker shows, closed when [cancelled]
/// completes (the sequence that opened it was cancelled), even before its
/// first frame: the builder of the route ([wrap]) notes it.
final class _ClosingRoute {
  _ClosingRoute(Future<void>? cancelled) {
    cancelled?.then((_) {
      _cancelled = true;
      _close();
    }).ignore();
  }

  ModalRoute<Object?>? _route;
  bool _cancelled = false;

  /// The builder of the route: notes it and gives [child] back.
  Widget wrap(BuildContext context, Widget? child) {
    if (_route == null) {
      _route = ModalRoute.of(context);
      if (_cancelled) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _close());
      }
    }
    return child ?? const SizedBox.shrink();
  }

  void _close() {
    final route = _route;
    final navigator = route?.navigator;
    if (route == null || navigator == null || !route.isActive) return;
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }
}

/// The `selectableDayPredicate` [predicate] of a picker over the locals
/// [names], the days as ISO 8601 text.
bool Function(List<DateTime?> days)? _selectable(
  Function? predicate,
  List<String> names,
) {
  if (predicate == null) return null;
  return (days) => tramaTruthy(
    evaluateLocals(predicate, {
      for (var i = 0; i < names.length; i++)
        names[i]: switch (days[i]) {
          final DateTime day => TramaStyle.isoDate(day),
          null => null,
        },
    }),
  );
}

/// The day between [first] and [last] nearest to [day].
DateTime? _clampDay(DateTime? day, DateTime first, DateTime last) => day == null
    ? null
    : day.isBefore(first)
    ? first
    : day.isAfter(last)
    ? last
    : day;

Future<Object?> _datePicker(ShowDatePicker action, ActionCall call) async {
  final context = _pickerContext(call);
  if (call.isCancelled) return null;
  final first = _requiredDate(action, 'firstDate', action.firstDate);
  final last = _requiredDate(action, 'lastDate', action.lastDate);
  final selectable = _selectable(
    action.selectableDayPredicate,
    ShowDatePicker.dayLocals,
  );
  final initial = _clampDay(_dateArg(action.initialDate), first, last);
  final route = _ClosingRoute(call.cancelled);
  final day = await showDatePicker(
    context: context,
    initialDate: initial != null && (selectable?.call([initial]) ?? true)
        ? initial
        : null,
    firstDate: first,
    lastDate: last,
    currentDate: _dateArg(action.currentDate),
    initialEntryMode:
        _enumArg(call, 'initialEntryMode', DatePickerEntryMode.values) ??
        DatePickerEntryMode.calendar,
    helpText: call.string('helpText'),
    cancelText: call.string('cancelText'),
    confirmText: call.string('confirmText'),
    locale: _localeArg(call, 'locale'),
    barrierDismissible: call['barrierDismissible'] != false,
    barrierColor: TramaStyle.color(call['barrierColor']),
    barrierLabel: call.string('barrierLabel'),
    useRootNavigator: call['useRootNavigator'] != false,
    textDirection: _enumArg(call, 'textDirection', TextDirection.values),
    initialDatePickerMode:
        _enumArg(call, 'initialDatePickerMode', DatePickerMode.values) ??
        DatePickerMode.day,
    errorFormatText: call.string('errorFormatText'),
    errorInvalidText: call.string('errorInvalidText'),
    fieldHintText: call.string('fieldHintText'),
    fieldLabelText: call.string('fieldLabelText'),
    keyboardType: _keyboardArg(call),
    anchorPoint: TramaStyle.offset(call['anchorPoint']),
    switchToInputEntryModeIcon: _iconArg(call, 'switchToInputEntryModeIcon'),
    switchToCalendarEntryModeIcon: _iconArg(
      call,
      'switchToCalendarEntryModeIcon',
    ),
    selectableDayPredicate: selectable == null
        ? null
        : (day) => selectable([day]),
    builder: route.wrap,
  );
  return day == null ? null : TramaStyle.isoDate(day);
}

Future<Object?> _dateRangePicker(
  ShowDateRangePicker action,
  ActionCall call,
) async {
  final context = _pickerContext(call);
  if (call.isCancelled) return null;
  final first = _requiredDate(action, 'firstDate', action.firstDate);
  final last = _requiredDate(action, 'lastDate', action.lastDate);
  final selectable = _selectable(
    action.selectableDayPredicate,
    ShowDateRangePicker.rangeLocals,
  );
  final initial = call['initialDateRange'];
  final start = initial is Map ? TramaStyle.dateTime(initial['start']) : null;
  final end = initial is Map ? TramaStyle.dateTime(initial['end']) : null;
  final range = start == null || end == null || end.isBefore(start)
      ? null
      : DateTimeRange(
          start: _clampDay(start, first, last)!,
          end: _clampDay(end, first, last)!,
        );
  final route = _ClosingRoute(call.cancelled);
  final chosen = await showDateRangePicker(
    context: context,
    initialDateRange:
        range == null ||
            (selectable != null &&
                !(selectable([range.start, range.start, range.end]) &&
                    selectable([range.end, range.start, range.end])))
        ? null
        : range,
    firstDate: first,
    lastDate: last,
    currentDate: _dateArg(action.currentDate),
    initialEntryMode:
        _enumArg(call, 'initialEntryMode', DatePickerEntryMode.values) ??
        DatePickerEntryMode.calendar,
    helpText: call.string('helpText'),
    cancelText: call.string('cancelText'),
    confirmText: call.string('confirmText'),
    saveText: call.string('saveText'),
    errorFormatText: call.string('errorFormatText'),
    errorInvalidText: call.string('errorInvalidText'),
    errorInvalidRangeText: call.string('errorInvalidRangeText'),
    fieldStartHintText: call.string('fieldStartHintText'),
    fieldEndHintText: call.string('fieldEndHintText'),
    fieldStartLabelText: call.string('fieldStartLabelText'),
    fieldEndLabelText: call.string('fieldEndLabelText'),
    locale: _localeArg(call, 'locale'),
    barrierDismissible: call['barrierDismissible'] != false,
    barrierColor: TramaStyle.color(call['barrierColor']),
    barrierLabel: call.string('barrierLabel'),
    useRootNavigator: call['useRootNavigator'] != false,
    textDirection: _enumArg(call, 'textDirection', TextDirection.values),
    anchorPoint: TramaStyle.offset(call['anchorPoint']),
    keyboardType: _keyboardArg(call) ?? TextInputType.datetime,
    switchToInputEntryModeIcon: _iconArg(call, 'switchToInputEntryModeIcon'),
    switchToCalendarEntryModeIcon: _iconArg(
      call,
      'switchToCalendarEntryModeIcon',
    ),
    selectableDayPredicate: selectable == null
        ? null
        : (day, start, end) => selectable([day, start, end]),
    builder: route.wrap,
  );
  return chosen == null
      ? null
      : {
          'start': TramaStyle.isoDate(chosen.start),
          'end': TramaStyle.isoDate(chosen.end),
        };
}

Future<Object?> _timePicker(ShowTimePicker action, ActionCall call) async {
  final context = _pickerContext(call);
  if (call.isCancelled) return null;
  final initial = _timeOf(action.initialTime.value);
  if (initial == null) {
    throw ActionException(
      '"showTimePicker" needs "initialTime" as HH:mm, such as 08:30',
    );
  }
  final route = _ClosingRoute(call.cancelled);
  final time = await showTimePicker(
    context: context,
    initialTime: initial,
    barrierDismissible: call['barrierDismissible'] != false,
    barrierColor: TramaStyle.color(call['barrierColor']),
    barrierLabel: call.string('barrierLabel'),
    useRootNavigator: call['useRootNavigator'] != false,
    initialEntryMode:
        _enumArg(call, 'initialEntryMode', TimePickerEntryMode.values) ??
        TimePickerEntryMode.dial,
    cancelText: call.string('cancelText'),
    confirmText: call.string('confirmText'),
    helpText: call.string('helpText'),
    errorInvalidText: call.string('errorInvalidText'),
    hourLabelText: call.string('hourLabelText'),
    minuteLabelText: call.string('minuteLabelText'),
    anchorPoint: TramaStyle.offset(call['anchorPoint']),
    orientation: _enumArg(call, 'orientation', Orientation.values),
    switchToInputEntryModeIcon: _iconArg(call, 'switchToInputEntryModeIcon'),
    switchToTimerEntryModeIcon: _iconArg(call, 'switchToTimerEntryModeIcon'),
    emptyInitialInput: call['emptyInitialInput'] == true,
    builder: route.wrap,
  );
  return time == null ? null : _timeText(time);
}

/// The `TimeOfDay` of a `HH:mm` text.
TimeOfDay? _timeOf(Object? value) {
  if (value is! String) return null;
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value);
  if (match == null) return null;
  final hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  if (hour > 23 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

String _timeText(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

Future<Object?> _showSnackBar(ShowSnackBar step, ActionCall call) {
  final child = nodeArgumentOf(step.child);
  final content = step.content;
  final action = step.action;
  if ((child == null) == (content == null)) {
    throw ActionException(
      '"showSnackBar" needs "child" (a snackBar node) or "content" (its '
      'text), and only one of them',
    );
  }
  if (child != null && action != null) {
    throw ActionException(
      '"action" goes with "content"; a "child" snackBar has its own',
    );
  }
  final node =
      child ??
      NodeArgument(
        DocumentCodec.node({
          'type': 'snackBar',
          'slots': {
            'content': {'type': 'text', 'data': content},
            if (action != null)
              'action': {'type': 'snackBarAction', 'label': action},
          },
        }, 'showSnackBar'),
        const Scope.root(),
      );
  return call.ports.navigate(
    Present(
      Presentation(
        'snackBar',
        NodeTarget(node),
        options: {
          if (call['snackBarAnimationStyle'] case final style?)
            'snackBarAnimationStyle': style,
        },
        cancellation: call.cancellation,
      ),
      context: call.context,
    ),
  );
}

/// Shows the trama screen [id] in a Material `showDialog` (the `dialog`
/// presenter of `materialComponents`) and completes with the value of its
/// `pop`, or `null` when the barrier dismisses it.
///
/// The way a Flutter page opens a trama screen of another team as a
/// dialog:
///
/// ```dart
/// final address = await showTramaDialog(
///   context,
///   'address/picker',
///   params: {'zip': zip},
/// );
/// ```
///
/// The screen sees the `TramaSharedScope` of [context].
Future<Object?> showTramaDialog(
  BuildContext context,
  String id, {
  Map<String, Object?> params = const {},
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
}) => presentTramaScreen(
  context,
  'dialog',
  id,
  params: params,
  options: {
    'barrierDismissible': barrierDismissible,
    if (barrierColor != null) 'barrierColor': TramaStyle.hex(barrierColor),
    'barrierLabel': ?barrierLabel,
    'useSafeArea': useSafeArea,
    'useRootNavigator': useRootNavigator,
  },
);

/// Shows the trama screen [id] in a Material `showModalBottomSheet` (the
/// `modalBottomSheet` presenter of `materialComponents`) and completes
/// with the value of its `pop`, or `null` when the sheet is dismissed.
///
/// ```dart
/// final filters = await showTramaModalBottomSheet(
///   context,
///   'search/filters',
///   params: {'current': filters},
///   isScrollControlled: true,
/// );
/// ```
///
/// The screen sees the `TramaSharedScope` of [context], so a sheet can
/// change the state the page shares with its fragments live.
Future<Object?> showTramaModalBottomSheet(
  BuildContext context,
  String id, {
  Map<String, Object?> params = const {},
  bool isScrollControlled = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  Color? backgroundColor,
}) => presentTramaScreen(
  context,
  'modalBottomSheet',
  id,
  params: params,
  options: {
    'isScrollControlled': isScrollControlled,
    'isDismissible': isDismissible,
    'enableDrag': enableDrag,
    'showDragHandle': ?showDragHandle,
    'useSafeArea': useSafeArea,
    if (backgroundColor != null)
      'backgroundColor': TramaStyle.hex(backgroundColor),
  },
);
