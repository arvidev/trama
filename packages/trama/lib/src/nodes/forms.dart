// Group (f) of the component split: form fields and selection. The nodes
// of the group live here; their builders in
// packages/trama_components/lib/src/components/forms.dart.

import 'package:trama_core/authoring.dart';
import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const formNodes = <NodeDecoder>[
  Form.fromJson,
  FormField.fromJson,
  TextFormField.fromJson,
  TextField.fromJson,
  Checkbox.fromJson,
  CheckboxListTile.fromJson,
  RadioGroup.fromJson,
  Radio.fromJson,
  RadioListTile.fromJson,
  Slider.fromJson,
  Switch.fromJson,
  SwitchListTile.fromJson,
  DropdownButton.fromJson,
  DropdownMenuItem.fromJson,
  DropdownMenu.fromJson,
  DropdownMenuEntry.fromJson,
  DropdownButtonFormField.fromJson,
  DropdownMenuFormField.fromJson,
  CalendarDatePicker.fromJson,
  InputDatePickerFormField.fromJson,
];

/// The methods of a text field: focus and scroll.
const textFieldMethods = <String, MethodSpec>{
  'requestFocus': MethodSpec(),
  'unfocus': MethodSpec(),
  'animateTo': MethodSpec(
    args: {
      'offset': Prop(PropType.number, required: true),
      'duration': Prop(PropType.duration, required: true),
      'curve': Prop(PropType.curve, required: true),
    },
  ),
  'jumpTo': MethodSpec(args: {'value': Prop(PropType.number, required: true)}),
};

/// The methods of the `FormFieldState` of a form field.
const formFieldMethods = <String, MethodSpec>{
  'validate': MethodSpec(),
  'save': MethodSpec(),
  'reset': MethodSpec(),
  'clearError': MethodSpec(),
};

const _textAlignVertical = PropType.oneOf(['top', 'center', 'bottom']);
const _colorStates = PropType.states(PropType.color);
const _numberStates = PropType.states(PropType.number);
const _iconStates = PropType.states(PropType.icon);
const _errorLocals = ['errorText'];
const _valueLocals = ['value'];
const _dayLocals = ['day'];
const _detailsLocals = ['details'];
const _fieldLocals = ['field'];
const _filterLocals = ['entries', 'filter'];
const _searchLocals = ['entries', 'query'];

/// The methods of the controls that take the focus.
const _focusMethods = {'requestFocus': MethodSpec(), 'unfocus': MethodSpec()};

/// The methods of the dropdown menus: focus, `open` and `close`.
const _menuMethods = {
  ..._focusMethods,
  'open': MethodSpec(),
  'close': MethodSpec(),
};

/// The parents of a `dropdownMenuItem`.
const _dropdownButtons = {'dropdownButton', 'dropdownButtonFormField'};

/// The ancestor of the radios.
const _radioGroup = {'radioGroup'};

/// The configuration prop [name], a list of texts (`autofillHints`,
/// `hintLocales`), or `null` when absent.
List<String>? _texts(NodeReader r, String name) =>
    switch (r.config.list(name)) {
      final list? => [
        for (final item in list)
          if (item is String) item,
      ],
      null => null,
    };

/// Flutter's `TextFormField`: the `textFormField` component, a text field
/// inside a `Form`, bound to a state text with [bind].
///
/// [validator] is an expression over the local `value` (the text) that
/// gives the error message, or `null` when the text is valid;
/// [errorBuilder] draws the error with the local `errorText`. Steps call
/// the methods of its `FormFieldState` (`validate`, `save`, `reset`,
/// `clearError`) and of a text field (`requestFocus`, `unfocus`,
/// `animateTo`, `jumpTo`) by its key; `reset` brings back the text it had
/// when it appeared.
///
/// ```dart
/// TextFormField(
///   bind: email,
///   decoration: const InputDecoration(labelText: 'E-mail'),
///   keyboardType: .emailAddress,
///   validator: (value) => when(value.eq(const .literal('')),
///       const .literal('Required'), const .literal(null)),
/// )
/// ```
final class TextFormField extends TramaWidget {
  /// Flutter's `TextFormField(...)`.
  const TextFormField({
    super.key,
    this.initialValue,
    this.forceErrorText,
    this.decoration,
    this.keyboardType,
    this.textCapitalization,
    this.textInputAction,
    this.style,
    this.strutStyle,
    this.textDirection,
    this.textAlign,
    this.textAlignVertical,
    this.autofocus,
    this.readOnly,
    this.showCursor,
    this.obscuringCharacter,
    this.obscureText,
    this.autocorrect,
    this.smartDashesType,
    this.smartQuotesType,
    this.enableSuggestions,
    this.maxLengthEnforcement,
    this.maxLines,
    this.minLines,
    this.expands,
    this.maxLength,
    this.onChanged,
    this.onTap,
    this.onTapAlwaysCalled,
    this.onTapOutside,
    this.onTapUpOutside,
    this.onEditingComplete,
    this.onFieldSubmitted,
    this.onSaved,
    this.validator,
    this.errorBuilder,
    this.inputFormatters,
    this.enabled,
    this.ignorePointers,
    this.cursorWidth,
    this.cursorHeight,
    this.cursorRadius,
    this.cursorColor,
    this.cursorErrorColor,
    this.keyboardAppearance,
    this.scrollPadding,
    this.enableInteractiveSelection,
    this.selectAllOnFocus,
    this.scrollPhysics,
    this.autofillHints,
    this.autovalidateMode,
    this.enableIMEPersonalizedLearning,
    this.enableInlinePrediction,
    this.cursorOpacityAnimates,
    this.selectionHeightStyle,
    this.selectionWidthStyle,
    this.dragStartBehavior,
    this.clipBehavior,
    this.stylusHandwritingEnabled,
    this.canRequestFocus,
    this.hintLocales,
    this.bind,
  });

  /// Reads a `textFormField` node.
  factory TextFormField.fromJson(NodeReader r) => TextFormField(
    initialValue: r.text('initialValue'),
    forceErrorText: r.text('forceErrorText'),
    decoration: inputDecorationOf(r, 'decoration'),
    keyboardType: r.textInputType('keyboardType'),
    textCapitalization: r.config.enumValue(
      'textCapitalization',
      TextCapitalization.values,
    ),
    textInputAction: r.config.enumValue(
      'textInputAction',
      TextInputAction.values,
    ),
    style: r.textStyle('style'),
    strutStyle: r.strutStyle('strutStyle'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    textAlign: r.textAlign('textAlign'),
    textAlignVertical: r.config.value<String>(
      'textAlignVertical',
      _textAlignVertical,
    ),
    autofocus: r.config.boolean('autofocus'),
    readOnly: r.boolean('readOnly'),
    showCursor: r.config.boolean('showCursor'),
    obscuringCharacter: r.config.string('obscuringCharacter'),
    obscureText: r.boolean('obscureText'),
    autocorrect: r.config.boolean('autocorrect'),
    smartDashesType: r.config.enumValue(
      'smartDashesType',
      SmartDashesType.values,
    ),
    smartQuotesType: r.config.enumValue(
      'smartQuotesType',
      SmartQuotesType.values,
    ),
    enableSuggestions: r.config.boolean('enableSuggestions'),
    maxLengthEnforcement: r.config.enumValue(
      'maxLengthEnforcement',
      MaxLengthEnforcement.values,
    ),
    maxLines: r.config.integer('maxLines'),
    minLines: r.config.integer('minLines'),
    expands: r.config.boolean('expands'),
    maxLength: r.config.integer('maxLength'),
    onChanged: r.event('changed'),
    onTap: r.event('tap'),
    onTapAlwaysCalled: r.config.boolean('onTapAlwaysCalled'),
    onTapOutside: r.event('tapOutside'),
    onTapUpOutside: r.event('tapUpOutside'),
    onEditingComplete: r.event('editingComplete'),
    onFieldSubmitted: r.event('fieldSubmitted'),
    onSaved: r.event('saved'),
    validator: r.lambda('validator', PropType.string, _valueLocals),
    errorBuilder: r.template('error', _errorLocals),
    inputFormatters: r.wires(
      'inputFormatters',
      PropType.textInputFormatters,
      TextInputFormatter.of,
    ),
    enabled: r.boolean('enabled'),
    ignorePointers: r.config.boolean('ignorePointers'),
    cursorWidth: r.config.number('cursorWidth'),
    cursorHeight: r.config.number('cursorHeight'),
    cursorRadius: r.config.number('cursorRadius'),
    cursorColor: r.color('cursorColor'),
    cursorErrorColor: r.color('cursorErrorColor'),
    keyboardAppearance: r.config.enumValue(
      'keyboardAppearance',
      Brightness.values,
    ),
    scrollPadding: r.insets('scrollPadding'),
    enableInteractiveSelection: r.config.boolean('enableInteractiveSelection'),
    selectAllOnFocus: r.config.boolean('selectAllOnFocus'),
    scrollPhysics: r.config.value<String>(
      'scrollPhysics',
      PropType.scrollPhysics,
    ),
    autofillHints: _texts(r, 'autofillHints'),
    autovalidateMode: r.config.enumValue(
      'autovalidateMode',
      AutovalidateMode.values,
    ),
    enableIMEPersonalizedLearning: r.config.boolean(
      'enableIMEPersonalizedLearning',
    ),
    enableInlinePrediction: r.config.boolean('enableInlinePrediction'),
    cursorOpacityAnimates: r.config.boolean('cursorOpacityAnimates'),
    selectionHeightStyle: r.config.enumValue(
      'selectionHeightStyle',
      BoxHeightStyle.values,
    ),
    selectionWidthStyle: r.config.enumValue(
      'selectionWidthStyle',
      BoxWidthStyle.values,
    ),
    dragStartBehavior: r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    ),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    stylusHandwritingEnabled: r.config.boolean('stylusHandwritingEnabled'),
    canRequestFocus: r.config.boolean('canRequestFocus'),
    hintLocales: _texts(r, 'hintLocales'),
    bind: r.bind<String?>(PropType.string),
  );

  /// The text the field starts with when it has no [bind].
  final String? initialValue;

  /// An error shown without running the [validator].
  final String? forceErrorText;

  /// The decoration: label, hint, helper and the widget slots.
  final InputDecoration? decoration;

  /// The kind of keyboard.
  final TextInputType? keyboardType;

  /// How the keyboard capitalizes.
  final TextCapitalization? textCapitalization;

  /// The action button of the keyboard.
  final TextInputAction? textInputAction;

  /// The style of the text.
  final TextStyle? style;

  /// The strut of the lines.
  final StrutStyle? strutStyle;

  /// The directionality of the text.
  final TextDirection? textDirection;

  /// How the text is aligned horizontally.
  final TextAlign? textAlign;

  /// How the text is aligned vertically: `top`, `center` or `bottom`.
  final String? textAlignVertical;

  /// Whether the field takes the focus when it appears.
  final bool? autofocus;

  /// Whether the text cannot be changed.
  final Value<bool>? readOnly;

  /// Whether the cursor shows.
  final bool? showCursor;

  /// The character shown for each one of an obscured text.
  final String? obscuringCharacter;

  /// Whether the text is hidden, as for a password.
  final Value<bool>? obscureText;

  /// Whether autocorrection is on.
  final bool? autocorrect;

  /// Whether the keyboard turns two dashes into a dash.
  final SmartDashesType? smartDashesType;

  /// Whether the keyboard curls the quotes.
  final SmartQuotesType? smartQuotesType;

  /// Whether the keyboard suggests words.
  final bool? enableSuggestions;

  /// How [maxLength] is enforced.
  final MaxLengthEnforcement? maxLengthEnforcement;

  /// The most lines; one by default.
  final int? maxLines;

  /// The fewest lines.
  final int? minLines;

  /// Whether the field fills its parent.
  final bool? expands;

  /// The most characters.
  final int? maxLength;

  /// Runs on every change; `event` is the text.
  final Action? onChanged;

  /// Runs when the field is tapped.
  final Action? onTap;

  /// Whether [onTap] runs on every tap, not only the first.
  final bool? onTapAlwaysCalled;

  /// Runs on a tap outside the field.
  final Action? onTapOutside;

  /// Runs when a tap outside the field ends.
  final Action? onTapUpOutside;

  /// Runs when the user ends the editing.
  final Action? onEditingComplete;

  /// Runs when the user submits; `event` is the text.
  final Action? onFieldSubmitted;

  /// Runs when the `Form` saves; `event` is the text.
  final Action? onSaved;

  /// The error message for the text `value`, or `null` when it is valid.
  final Value<String?> Function(Expr<Object?> value)? validator;

  /// Draws the error, with the local `errorText`.
  final Widget Function(BuildContext context, Expr<Object?> errorText)?
  errorBuilder;

  /// The formatters of the input (masks, digits only...).
  final List<TextInputFormatter>? inputFormatters;

  /// Whether the field accepts input.
  final Value<bool>? enabled;

  /// Whether pointers are ignored.
  final bool? ignorePointers;

  /// The width of the cursor.
  final double? cursorWidth;

  /// The height of the cursor.
  final double? cursorHeight;

  /// The radius of the corners of the cursor.
  final double? cursorRadius;

  /// The color of the cursor.
  final Color? cursorColor;

  /// The color of the cursor while the field has an error.
  final Color? cursorErrorColor;

  /// The brightness of the keyboard.
  final Brightness? keyboardAppearance;

  /// The space kept around the field when it scrolls into view.
  final EdgeInsets? scrollPadding;

  /// Whether the text can be selected.
  final bool? enableInteractiveSelection;

  /// Whether the text is selected when the field takes the focus.
  final bool? selectAllOnFocus;

  /// How the field scrolls.
  final String? scrollPhysics;

  /// The hints of autofill, such as `email`.
  final List<String>? autofillHints;

  /// When the [validator] runs.
  final AutovalidateMode? autovalidateMode;

  /// Whether the keyboard may learn from the input.
  final bool? enableIMEPersonalizedLearning;

  /// Whether the keyboard predicts inline.
  final bool? enableInlinePrediction;

  /// Whether the cursor fades.
  final bool? cursorOpacityAnimates;

  /// The height of the selection boxes.
  final BoxHeightStyle? selectionHeightStyle;

  /// The width of the selection boxes.
  final BoxWidthStyle? selectionWidthStyle;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether a stylus may write in the field.
  final bool? stylusHandwritingEnabled;

  /// Whether the field can take the focus.
  final bool? canRequestFocus;

  /// The locales the keyboard suggests, as BCP 47 tags.
  final List<String>? hintLocales;

  /// The state the field reads and writes (its text).
  final Ref<String?>? bind;

  @override
  String get type => 'textFormField';

  @override
  Map<String, MethodSpec> get methods => const {
    ...textFieldMethods,
    ...formFieldMethods,
  };

  @override
  void encode(NodeWriter w) {
    final decoration = this.decoration;
    if (errorBuilder != null && decoration?.error != null) {
      failAuthoring(
        'errorBuilder and InputDecoration(error: ...) both draw the error; '
        'keep one of them',
      );
    }
    w
      ..text('initialValue', initialValue)
      ..text('forceErrorText', forceErrorText)
      ..value('decoration', decoration)
      ..value('keyboardType', keyboardType)
      ..config('textCapitalization', textCapitalization)
      ..config('textInputAction', textInputAction)
      ..value('style', style)
      ..value('strutStyle', strutStyle)
      ..config('textDirection', textDirection)
      ..value('textAlign', textAlign)
      ..config('textAlignVertical', textAlignVertical)
      ..config('autofocus', autofocus)
      ..value('readOnly', readOnly)
      ..config('showCursor', showCursor)
      ..config('obscuringCharacter', obscuringCharacter)
      ..value('obscureText', obscureText)
      ..config('autocorrect', autocorrect)
      ..config('smartDashesType', smartDashesType)
      ..config('smartQuotesType', smartQuotesType)
      ..config('enableSuggestions', enableSuggestions)
      ..config('maxLengthEnforcement', maxLengthEnforcement)
      ..config('maxLines', maxLines)
      ..config('minLines', minLines)
      ..config('expands', expands)
      ..config('maxLength', maxLength)
      ..config('onTapAlwaysCalled', onTapAlwaysCalled)
      ..config('inputFormatters', inputFormatters)
      ..value('enabled', enabled)
      ..config('ignorePointers', ignorePointers)
      ..config('cursorWidth', cursorWidth)
      ..config('cursorHeight', cursorHeight)
      ..config('cursorRadius', cursorRadius)
      ..value('cursorColor', cursorColor)
      ..value('cursorErrorColor', cursorErrorColor)
      ..config('keyboardAppearance', keyboardAppearance)
      ..value('scrollPadding', scrollPadding)
      ..config('enableInteractiveSelection', enableInteractiveSelection)
      ..config('selectAllOnFocus', selectAllOnFocus)
      ..config('scrollPhysics', scrollPhysics)
      ..config('autofillHints', autofillHints)
      ..config('autovalidateMode', autovalidateMode)
      ..config('enableIMEPersonalizedLearning', enableIMEPersonalizedLearning)
      ..config('enableInlinePrediction', enableInlinePrediction)
      ..config('cursorOpacityAnimates', cursorOpacityAnimates)
      ..config('selectionHeightStyle', selectionHeightStyle)
      ..config('selectionWidthStyle', selectionWidthStyle)
      ..config('dragStartBehavior', dragStartBehavior)
      ..config('clipBehavior', clipBehavior)
      ..config('stylusHandwritingEnabled', stylusHandwritingEnabled)
      ..config('canRequestFocus', canRequestFocus)
      ..config('hintLocales', hintLocales)
      ..lambda('validator', validator, _valueLocals)
      ..bind(bind)
      ..event('changed', onChanged)
      ..event('tap', onTap)
      ..event('tapOutside', onTapOutside)
      ..event('tapUpOutside', onTapUpOutside)
      ..event('editingComplete', onEditingComplete)
      ..event('fieldSubmitted', onFieldSubmitted)
      ..event('saved', onSaved);
    final slots = decoration?.slots ?? const {'error': null};
    slots.forEach((name, widget) {
      if (name == 'error' && errorBuilder != null) {
        w.template('error', errorBuilder, _errorLocals);
      } else {
        w.slot(name, widget);
      }
    });
  }
}

/// Flutter's `RadioGroup`: the `radioGroup` component, groups the radios below
/// it, bound to the selected value with `bind`.
final class RadioGroup<T extends Object?> extends TramaWidget {
  /// Flutter's `RadioGroup(...)`.
  const RadioGroup({
    super.key,
    this.groupValue,
    this.onChanged,
    required this.child,
    this.bind,
  });

  /// Reads a `radioGroup` node.
  factory RadioGroup.fromJson(NodeReader r) => RadioGroup(
    groupValue: r.value<T>('groupValue', PropType.any),
    onChanged: r.event('changed'),
    child: r.child() ?? const NoWidget(),
    bind: r.bind<T?>(PropType.any),
  );

  /// The selected value under this radio group.
  final Value<T>? groupValue;

  /// Called when selection has changed.
  final Action? onChanged;

  /// The child.
  final Widget child;

  /// The state the component reads and writes (its `groupValue`).
  final Ref<T?>? bind;

  @override
  String get type => 'radioGroup';

  @override
  void encode(NodeWriter w) => w
    ..value('groupValue', groupValue)
    ..bind(bind)
    ..event('changed', onChanged)
    ..child(child);
}

/// Flutter's `Form`: the `form` component, groups the form fields below it;
/// its methods are those of `FormState`: `validate` (which gives whether
/// every field is valid), `save`, `reset` and `clearError`.
///
/// ```dart
/// Form(
///   key: const Key('signup'),
///   autovalidateMode: AutovalidateMode.onUserInteraction,
///   child: Column(children: [TextFormField(bind: email)]),
/// )
/// ```
final class Form extends TramaWidget {
  /// Flutter's `Form(...)`.
  const Form({
    super.key,
    required this.child,
    this.canPop,
    this.onPopInvokedWithResult,
    this.onChanged,
    this.autovalidateMode,
  });

  /// Reads a `form` node.
  factory Form.fromJson(NodeReader r) => Form(
    child: r.child() ?? const NoWidget(),
    canPop: r.config.boolean('canPop'),
    onPopInvokedWithResult: r.event('popInvokedWithResult'),
    onChanged: r.event('changed'),
    autovalidateMode: r.config.enumValue(
      'autovalidateMode',
      AutovalidateMode.values,
    ),
  );

  /// The widget below this widget in the tree.
  final Widget child;

  /// Whether the route can pop; `false` keeps the user on the form.
  final bool? canPop;

  /// Runs after a pop was asked for; `event` is `{"didPop": ..., "result":
  /// ...}`.
  final Action? onPopInvokedWithResult;

  /// Called when one of the form fields changes.
  final Action? onChanged;

  /// Used to enable/disable form fields auto validation and update their error
  /// text.
  final AutovalidateMode? autovalidateMode;

  @override
  String get type => 'form';

  @override
  Map<String, MethodSpec> get methods => formFieldMethods;

  @override
  void encode(NodeWriter w) => w
    ..config('canPop', canPop)
    ..config('autovalidateMode', autovalidateMode)
    ..event('popInvokedWithResult', onPopInvokedWithResult)
    ..event('changed', onChanged)
    ..child(child);
}

/// Flutter's `FormField`: the `formField` component, a form field around any
/// widget: the child is a template with the local `field` (`value`,
/// `errorText`, `hasError`, `isValid` and `hasInteractedByUser`); with `bind`,
/// the value of the field is the state. As in Flutter, [T] is the type of
/// the [initialValue] (`FormField(initialValue: false, ...)` is a
/// `FormField<bool>`).
///
/// [validator] is an expression over the local `value` (the value of the
/// field) that gives the error message, or `null` when it is valid. Steps
/// call the methods of its `FormFieldState` (`validate`, `save`, `reset`,
/// `clearError` and `didChange`, which sets the value) by its key.
///
/// ```dart
/// FormField(
///   bind: terms,
///   validator: (value) => when(value.eq(const .literal(true)),
///       const .literal(null), const .literal('Accept the terms')),
///   builder: (field) => Checkbox(bind: terms, isError: field['hasError']),
/// )
/// ```
final class FormField<T extends Object> extends TramaWidget {
  /// Flutter's `FormField(...)`.
  const FormField({
    super.key,
    required this.builder,
    this.onSaved,
    this.onReset,
    this.forceErrorText,
    this.validator,
    this.initialValue,
    this.enabled,
    this.autovalidateMode,
    this.bind,
  });

  /// Reads a `formField` node.
  factory FormField.fromJson(NodeReader r) => FormField(
    builder:
        r.template(
          'children',
          _fieldLocals,
          context: false,
          single: true,
        ) ??
        _noField,
    onSaved: r.event('saved'),
    onReset: r.event('reset'),
    forceErrorText: r.text('forceErrorText'),
    validator: r.lambda('validator', PropType.string, _valueLocals),
    initialValue: r.config.value<T>('initialValue', PropType.any),
    enabled: r.boolean('enabled'),
    autovalidateMode: r.config.enumValue(
      'autovalidateMode',
      AutovalidateMode.values,
    ),
    bind: r.bind<T?>(PropType.any),
  );

  /// Function that returns the widget representing this form field.
  final Widget Function(Expr<Object?> field) builder;

  /// An optional method to call with the final value when the form is saved via
  /// `FormState.save`.
  final Action? onSaved;

  /// An optional method to call when the form field is reset via
  /// `FormFieldState.reset`.
  final Action? onReset;

  /// An optional property that forces the `FormFieldState` into an error state
  /// by directly setting the `FormFieldState.errorText` property without
  /// running the validator function.
  final String? forceErrorText;

  /// An optional method that validates an input.
  final Value<String?> Function(Expr<Object?> value)? validator;

  /// An optional value to initialize the form field to, or null otherwise.
  final T? initialValue;

  /// Whether the form is able to receive user input.
  final Value<bool>? enabled;

  /// Used to enable/disable this form field auto validation and update its
  /// error text.
  final AutovalidateMode? autovalidateMode;

  /// The state the component reads and writes (its `initialValue`).
  final Ref<T?>? bind;

  @override
  String get type => 'formField';

  @override
  Map<String, MethodSpec> get methods => const {
    ...formFieldMethods,
    'didChange': MethodSpec(args: {'value': Prop(PropType.any)}),
  };

  @override
  void encode(NodeWriter w) => w
    ..text('forceErrorText', forceErrorText)
    ..config('initialValue', initialValue)
    ..value('enabled', enabled)
    ..config('autovalidateMode', autovalidateMode)
    ..lambda('validator', validator, _valueLocals)
    ..bind(bind)
    ..event('saved', onSaved)
    ..event('reset', onReset)
    ..template('children', builder, _fieldLocals, context: false);
}

/// The [FormField.builder] of a node without children (an invalid
/// document): nothing.
Widget _noField(Expr<Object?> field) => const NoWidget();

/// Flutter's `CalendarDatePicker`: the `calendarDatePicker` component, a
/// calendar to pick a day, bound to the day as ISO 8601 text with `bind`.
final class CalendarDatePicker extends TramaWidget {
  /// Flutter's `CalendarDatePicker(...)`.
  const CalendarDatePicker({
    super.key,
    this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.currentDate,
    this.onDateChanged,
    this.onDisplayedMonthChanged,
    this.initialCalendarMode,
    this.selectableDayPredicate,
    this.dayBuilder,
    this.weekdayBuilder,
    this.bind,
  });

  /// Reads a `calendarDatePicker` node.
  factory CalendarDatePicker.fromJson(NodeReader r) => CalendarDatePicker(
    initialDate: r.config.value<String>('initialDate', PropType.dateTime),
    firstDate:
        r.config.value<String>(
          'firstDate',
          PropType.dateTime,
          required: true,
        ) ??
        '',
    lastDate:
        r.config.value<String>('lastDate', PropType.dateTime, required: true) ??
        '',
    currentDate: r.config.value<String>('currentDate', PropType.dateTime),
    onDateChanged: r.event('dateChanged'),
    onDisplayedMonthChanged: r.event('displayedMonthChanged'),
    initialCalendarMode: r.config.enumValue(
      'initialCalendarMode',
      DatePickerMode.values,
    ),
    selectableDayPredicate: r.lambda(
      'selectableDayPredicate',
      PropType.boolean,
      _dayLocals,
    ),
    dayBuilder: r.template('day', _detailsLocals),
    weekdayBuilder: r.template('weekday', _detailsLocals),
    bind: r.bind<String?>(PropType.dateTime),
  );

  /// The initially selected `DateTime` that the picker should display.
  final String? initialDate;

  /// The earliest allowable `DateTime` that the user can select.
  final String firstDate;

  /// The latest allowable `DateTime` that the user can select.
  final String lastDate;

  /// The `DateTime` representing today.
  final String? currentDate;

  /// Called when the user selects a date in the picker.
  final Action? onDateChanged;

  /// Called when the user navigates to a new month/year in the picker.
  final Action? onDisplayedMonthChanged;

  /// The initial display of the calendar picker.
  final DatePickerMode? initialCalendarMode;

  /// Function to provide full control over which dates in the calendar can be
  /// selected.
  final Value<bool?> Function(Expr<String> day)? selectableDayPredicate;

  /// An optional builder for the individual days in the calendar's day grid.
  final Widget Function(BuildContext context, Expr<Object?> details)?
  dayBuilder;

  /// An optional builder for the weekday headers in the calendar's day grid.
  final Widget Function(BuildContext context, Expr<Object?> details)?
  weekdayBuilder;

  /// The state the component reads and writes (its `initialDate`).
  final Ref<String?>? bind;

  @override
  String get type => 'calendarDatePicker';

  @override
  void encode(NodeWriter w) => w
    ..config('initialDate', initialDate)
    ..config('firstDate', firstDate)
    ..config('lastDate', lastDate)
    ..config('currentDate', currentDate)
    ..config('initialCalendarMode', initialCalendarMode)
    ..lambda('selectableDayPredicate', selectableDayPredicate, _dayLocals)
    ..bind(bind)
    ..event('dateChanged', onDateChanged)
    ..event('displayedMonthChanged', onDisplayedMonthChanged)
    ..template('day', dayBuilder, _detailsLocals)
    ..template('weekday', weekdayBuilder, _detailsLocals);
}

/// Flutter's `Checkbox`: the `checkbox` component, a checkbox of Material 3,
/// bound to a state boolean with `bind`.
final class Checkbox extends TramaWidget {
  /// Flutter's `Checkbox(...)`.
  const Checkbox({
    super.key,
    this.value,
    this.tristate,
    this.onChanged,
    this.activeColor,
    this.fillColor,
    this.checkColor,
    this.focusColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.visualDensity,
    this.autofocus,
    this.shape,
    this.side,
    this.isError,
    this.semanticLabel,
    this.markInsets,
    this.enabled,
    this.bind,
  }) : variant = null;

  /// Flutter's `Checkbox.adaptive(...)`, written as `"variant": "adaptive"`.
  const Checkbox.adaptive({
    super.key,
    this.value,
    this.tristate,
    this.onChanged,
    this.activeColor,
    this.fillColor,
    this.checkColor,
    this.focusColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.visualDensity,
    this.autofocus,
    this.shape,
    this.side,
    this.isError,
    this.semanticLabel,
    this.markInsets,
    this.enabled,
    this.bind,
  }) : variant = 'adaptive';

  /// Reads a `checkbox` node.
  factory Checkbox.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.boolean('value');
    final tristate = r.config.boolean('tristate');
    final onChanged = r.event('changed');
    final activeColor = r.color('activeColor');
    final fillColor = r.value<Color>('fillColor', _colorStates);
    final checkColor = r.color('checkColor');
    final focusColor = r.color('focusColor');
    final hoverColor = r.color('hoverColor');
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final splashRadius = r.config.number('splashRadius');
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final autofocus = r.config.boolean('autofocus');
    final shape = r.shape('shape');
    final side = r.borderSide('side');
    final isError = r.boolean('isError');
    final semanticLabel = r.text('semanticLabel');
    final markInsets = r.insets('markInsets');
    final enabled = r.boolean('enabled');
    final bind = r.bind<bool?>(PropType.boolean);
    if (variant == 'adaptive') {
      return Checkbox.adaptive(
        value: value,
        tristate: tristate,
        onChanged: onChanged,
        activeColor: activeColor,
        fillColor: fillColor,
        checkColor: checkColor,
        focusColor: focusColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        materialTapTargetSize: materialTapTargetSize,
        visualDensity: visualDensity,
        autofocus: autofocus,
        shape: shape,
        side: side,
        isError: isError,
        semanticLabel: semanticLabel,
        markInsets: markInsets,
        enabled: enabled,
        bind: bind,
      );
    }
    return Checkbox(
      value: value,
      tristate: tristate,
      onChanged: onChanged,
      activeColor: activeColor,
      fillColor: fillColor,
      checkColor: checkColor,
      focusColor: focusColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      materialTapTargetSize: materialTapTargetSize,
      visualDensity: visualDensity,
      autofocus: autofocus,
      shape: shape,
      side: side,
      isError: isError,
      semanticLabel: semanticLabel,
      markInsets: markInsets,
      enabled: enabled,
      bind: bind,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// Whether this checkbox is checked.
  final Value<bool>? value;

  /// If true the checkbox's `value` can be true, false, or null.
  final bool? tristate;

  /// Called when the value of the checkbox should change.
  final Action? onChanged;

  /// The color to use when this checkbox is checked.
  final Color? activeColor;

  /// The color that fills the checkbox, in all `WidgetState`s.
  final Value<Color>? fillColor;

  /// The color to use for the check icon when this checkbox is checked.
  final Color? checkColor;

  /// The color for the checkbox's `Material` when it has the input focus.
  final Color? focusColor;

  /// The color for the checkbox's `Material` when a pointer is hovering over
  /// it.
  final Color? hoverColor;

  /// The color for the checkbox's `Material`.
  final Value<Color>? overlayColor;

  /// The splash radius of the circular `Material` ink response.
  final double? splashRadius;

  /// Configures the minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// Defines how compact the checkbox's layout will be.
  final VisualDensity? visualDensity;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// The shape of the checkbox's `Material`.
  final ShapeBorder? shape;

  /// The color and width of the checkbox's border.
  final BorderSide? side;

  /// True if this checkbox wants to show an error state.
  final Value<bool>? isError;

  /// The semantic label for the checkbox that will be announced by screen
  /// readers.
  final String? semanticLabel;

  /// The insets applied around the check mark when the checkbox is checked or
  /// in its indeterminate (tristate) state.
  final EdgeInsets? markInsets;

  /// A trama extra: whether the widget accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its `value`).
  final Ref<bool?>? bind;

  @override
  String get type => 'checkbox';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..config('tristate', tristate)
    ..value('activeColor', activeColor)
    ..value('fillColor', fillColor)
    ..value('checkColor', checkColor)
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('overlayColor', overlayColor)
    ..config('splashRadius', splashRadius)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('visualDensity', visualDensity)
    ..config('autofocus', autofocus)
    ..value('shape', shape)
    ..value('side', side)
    ..value('isError', isError)
    ..text('semanticLabel', semanticLabel)
    ..value('markInsets', markInsets)
    ..value('enabled', enabled)
    ..bind(bind)
    ..event('changed', onChanged);
}

/// Flutter's `CheckboxListTile`: the `checkboxListTile` component, a list tile
/// with a checkbox, bound to a state boolean with `bind`.
final class CheckboxListTile extends TramaWidget {
  /// Flutter's `CheckboxListTile(...)`.
  const CheckboxListTile({
    super.key,
    this.value,
    this.onChanged,
    this.activeColor,
    this.fillColor,
    this.checkColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.visualDensity,
    this.autofocus,
    this.shape,
    this.side,
    this.isError,
    this.enabled,
    this.tileColor,
    this.title,
    this.subtitle,
    this.isThreeLine,
    this.dense,
    this.secondary,
    this.selected,
    this.controlAffinity,
    this.contentPadding,
    this.tristate,
    this.checkboxShape,
    this.selectedTileColor,
    this.onFocusChange,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.checkboxSemanticLabel,
    this.checkboxScaleFactor,
    this.titleAlignment,
    this.internalAddSemanticForOnTap,
    this.bind,
  }) : variant = null;

  /// Flutter's `CheckboxListTile.adaptive(...)`, written as `"variant": "adaptive"`.
  const CheckboxListTile.adaptive({
    super.key,
    this.value,
    this.onChanged,
    this.activeColor,
    this.fillColor,
    this.checkColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.visualDensity,
    this.autofocus,
    this.shape,
    this.side,
    this.isError,
    this.enabled,
    this.tileColor,
    this.title,
    this.subtitle,
    this.isThreeLine,
    this.dense,
    this.secondary,
    this.selected,
    this.controlAffinity,
    this.contentPadding,
    this.tristate,
    this.checkboxShape,
    this.selectedTileColor,
    this.onFocusChange,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.checkboxSemanticLabel,
    this.checkboxScaleFactor,
    this.titleAlignment,
    this.internalAddSemanticForOnTap,
    this.bind,
  }) : variant = 'adaptive';

  /// Reads a `checkboxListTile` node.
  factory CheckboxListTile.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.boolean('value');
    final onChanged = r.event('changed');
    final activeColor = r.color('activeColor');
    final fillColor = r.value<Color>('fillColor', _colorStates);
    final checkColor = r.color('checkColor');
    final hoverColor = r.color('hoverColor');
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final splashRadius = r.config.number('splashRadius');
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final autofocus = r.config.boolean('autofocus');
    final shape = r.shape('shape');
    final side = r.borderSide('side');
    final isError = r.boolean('isError');
    final enabled = r.boolean('enabled');
    final tileColor = r.color('tileColor');
    final title = r.slot('title');
    final subtitle = r.slot('subtitle');
    final isThreeLine = r.config.boolean('isThreeLine');
    final dense = r.config.boolean('dense');
    final secondary = r.slot('secondary');
    final selected = r.boolean('selected');
    final controlAffinity = r.config.enumValue(
      'controlAffinity',
      ListTileControlAffinity.values,
    );
    final contentPadding = r.insets('contentPadding');
    final tristate = r.config.boolean('tristate');
    final checkboxShape = r.shape('checkboxShape');
    final selectedTileColor = r.color('selectedTileColor');
    final onFocusChange = r.event('focusChange');
    final enableFeedback = r.config.boolean('enableFeedback');
    final horizontalTitleGap = r.config.number('horizontalTitleGap');
    final minVerticalPadding = r.config.number('minVerticalPadding');
    final minLeadingWidth = r.config.number('minLeadingWidth');
    final minTileHeight = r.config.number('minTileHeight');
    final checkboxSemanticLabel = r.text('checkboxSemanticLabel');
    final checkboxScaleFactor = r.config.number('checkboxScaleFactor');
    final titleAlignment = r.config.enumValue(
      'titleAlignment',
      ListTileTitleAlignment.values,
    );
    final internalAddSemanticForOnTap = r.config.boolean(
      'internalAddSemanticForOnTap',
    );
    final bind = r.bind<bool?>(PropType.boolean);
    if (variant == 'adaptive') {
      return CheckboxListTile.adaptive(
        value: value,
        onChanged: onChanged,
        activeColor: activeColor,
        fillColor: fillColor,
        checkColor: checkColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        materialTapTargetSize: materialTapTargetSize,
        visualDensity: visualDensity,
        autofocus: autofocus,
        shape: shape,
        side: side,
        isError: isError,
        enabled: enabled,
        tileColor: tileColor,
        title: title,
        subtitle: subtitle,
        isThreeLine: isThreeLine,
        dense: dense,
        secondary: secondary,
        selected: selected,
        controlAffinity: controlAffinity,
        contentPadding: contentPadding,
        tristate: tristate,
        checkboxShape: checkboxShape,
        selectedTileColor: selectedTileColor,
        onFocusChange: onFocusChange,
        enableFeedback: enableFeedback,
        horizontalTitleGap: horizontalTitleGap,
        minVerticalPadding: minVerticalPadding,
        minLeadingWidth: minLeadingWidth,
        minTileHeight: minTileHeight,
        checkboxSemanticLabel: checkboxSemanticLabel,
        checkboxScaleFactor: checkboxScaleFactor,
        titleAlignment: titleAlignment,
        internalAddSemanticForOnTap: internalAddSemanticForOnTap,
        bind: bind,
      );
    }
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      activeColor: activeColor,
      fillColor: fillColor,
      checkColor: checkColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      materialTapTargetSize: materialTapTargetSize,
      visualDensity: visualDensity,
      autofocus: autofocus,
      shape: shape,
      side: side,
      isError: isError,
      enabled: enabled,
      tileColor: tileColor,
      title: title,
      subtitle: subtitle,
      isThreeLine: isThreeLine,
      dense: dense,
      secondary: secondary,
      selected: selected,
      controlAffinity: controlAffinity,
      contentPadding: contentPadding,
      tristate: tristate,
      checkboxShape: checkboxShape,
      selectedTileColor: selectedTileColor,
      onFocusChange: onFocusChange,
      enableFeedback: enableFeedback,
      horizontalTitleGap: horizontalTitleGap,
      minVerticalPadding: minVerticalPadding,
      minLeadingWidth: minLeadingWidth,
      minTileHeight: minTileHeight,
      checkboxSemanticLabel: checkboxSemanticLabel,
      checkboxScaleFactor: checkboxScaleFactor,
      titleAlignment: titleAlignment,
      internalAddSemanticForOnTap: internalAddSemanticForOnTap,
      bind: bind,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// Whether this checkbox is checked.
  final Value<bool>? value;

  /// Called when the value of the checkbox should change.
  final Action? onChanged;

  /// The color to use when this checkbox is checked.
  final Color? activeColor;

  /// The color that fills the checkbox.
  final Value<Color>? fillColor;

  /// The color to use for the check icon when this checkbox is checked.
  final Color? checkColor;

  /// The color of the control while a pointer hovers over it.
  final Color? hoverColor;

  /// The color for the checkbox's `Material`.
  final Value<Color>? overlayColor;

  /// If null, then the value of `CheckboxThemeData.splashRadius` is used.
  final double? splashRadius;

  /// Defaults to `MaterialTapTargetSize.shrinkWrap`.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// Defines how compact the list tile's layout will be.
  final VisualDensity? visualDensity;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// The shape of the tile (`ShapeBorder`).
  final ShapeBorder? shape;

  /// The given value is passed directly to `Checkbox.side`.
  final BorderSide? side;

  /// Defaults to false.
  final Value<bool>? isError;

  /// Whether the CheckboxListTile is interactive.
  final Value<bool>? enabled;

  /// The color of the tile when it is not selected.
  final Color? tileColor;

  /// The primary content of the list tile.
  final Widget? title;

  /// Additional content displayed below the title.
  final Widget? subtitle;

  /// Whether this list tile is intended to display three lines of text.
  final bool? isThreeLine;

  /// Whether this list tile is part of a vertically dense list.
  final bool? dense;

  /// A widget to display on the opposite side of the tile from the checkbox.
  final Widget? secondary;

  /// Whether to render icons and text in the `activeColor`.
  final Value<bool>? selected;

  /// Where to place the control relative to the text.
  final ListTileControlAffinity? controlAffinity;

  /// Defines insets surrounding the tile's contents.
  final EdgeInsets? contentPadding;

  /// If true the checkbox's `value` can be true, false, or null.
  final bool? tristate;

  /// If this property is null then `CheckboxThemeData.shape` of
  /// `ThemeData.checkboxTheme` is used.
  final ShapeBorder? checkboxShape;

  /// If non-null, defines the background color when `CheckboxListTile.selected`
  /// is true.
  final Color? selectedTileColor;

  /// Runs when `focusChange` fires.
  final Action? onFocusChange;

  /// Whether a tap gives acoustic or haptic feedback.
  final bool? enableFeedback;

  /// The gap between the titles and the leading or trailing widgets.
  final double? horizontalTitleGap;

  /// The least padding above and below the title and subtitle.
  final double? minVerticalPadding;

  /// The least width of the leading widget.
  final double? minLeadingWidth;

  /// The least height of the tile.
  final double? minTileHeight;

  /// The label a screen reader says for the checkbox.
  final String? checkboxSemanticLabel;

  /// Controls the scaling factor applied to the `Checkbox` within the
  /// `CheckboxListTile`.
  final double? checkboxScaleFactor;

  /// Defines how `ListTile.leading` and `ListTile.trailing` are vertically
  /// aligned relative to the `ListTile`'s titles (`ListTile.title` and
  /// `ListTile.subtitle`).
  final ListTileTitleAlignment? titleAlignment;

  /// Whether to add button:true to the semantics if onTap is provided.
  final bool? internalAddSemanticForOnTap;

  /// The state the component reads and writes (its `value`).
  final Ref<bool?>? bind;

  @override
  String get type => 'checkboxListTile';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..value('activeColor', activeColor)
    ..value('fillColor', fillColor)
    ..value('checkColor', checkColor)
    ..value('hoverColor', hoverColor)
    ..value('overlayColor', overlayColor)
    ..config('splashRadius', splashRadius)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('visualDensity', visualDensity)
    ..config('autofocus', autofocus)
    ..value('shape', shape)
    ..value('side', side)
    ..value('isError', isError)
    ..value('enabled', enabled)
    ..value('tileColor', tileColor)
    ..config('isThreeLine', isThreeLine)
    ..config('dense', dense)
    ..value('selected', selected)
    ..config('controlAffinity', controlAffinity)
    ..value('contentPadding', contentPadding)
    ..config('tristate', tristate)
    ..value('checkboxShape', checkboxShape)
    ..value('selectedTileColor', selectedTileColor)
    ..config('enableFeedback', enableFeedback)
    ..config('horizontalTitleGap', horizontalTitleGap)
    ..config('minVerticalPadding', minVerticalPadding)
    ..config('minLeadingWidth', minLeadingWidth)
    ..config('minTileHeight', minTileHeight)
    ..text('checkboxSemanticLabel', checkboxSemanticLabel)
    ..config('checkboxScaleFactor', checkboxScaleFactor)
    ..config('titleAlignment', titleAlignment)
    ..config('internalAddSemanticForOnTap', internalAddSemanticForOnTap)
    ..bind(bind)
    ..event('changed', onChanged)
    ..event('focusChange', onFocusChange)
    ..slot('title', title)
    ..slot('subtitle', subtitle)
    ..slot('secondary', secondary);
}

/// Flutter's `Radio`: the `radio` component, a radio button of Material 3; the
/// `radioGroup` above it holds the selected value.
final class Radio<T extends Object?> extends TramaWidget {
  /// Flutter's `Radio(...)`.
  const Radio({
    super.key,
    required this.value,
    this.toggleable,
    this.activeColor,
    this.fillColor,
    this.focusColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.visualDensity,
    this.autofocus,
    this.enabled,
    this.backgroundColor,
    this.side,
    this.innerRadius,
  }) : variant = null,
       useCupertinoCheckmarkStyle = null;

  /// Flutter's `Radio.adaptive(...)`, written as `"variant": "adaptive"`.
  const Radio.adaptive({
    super.key,
    required this.value,
    this.toggleable,
    this.activeColor,
    this.fillColor,
    this.focusColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.visualDensity,
    this.autofocus,
    this.enabled,
    this.backgroundColor,
    this.side,
    this.innerRadius,
    this.useCupertinoCheckmarkStyle,
  }) : variant = 'adaptive';

  /// Reads a `radio` node.
  factory Radio.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.require<T>('value', PropType.any);
    final toggleable = r.config.boolean('toggleable');
    final activeColor = r.color('activeColor');
    final fillColor = r.value<Color>('fillColor', _colorStates);
    final focusColor = r.color('focusColor');
    final hoverColor = r.color('hoverColor');
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final splashRadius = r.config.number('splashRadius');
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final autofocus = r.config.boolean('autofocus');
    final enabled = r.boolean('enabled');
    final backgroundColor = r.value<Color>('backgroundColor', _colorStates);
    final side = r.borderSide('side');
    final innerRadius = r.byState<double>('innerRadius', _numberStates);
    final useCupertinoCheckmarkStyle = variant == 'adaptive'
        ? r.config.boolean('useCupertinoCheckmarkStyle')
        : null;
    if (variant == 'adaptive') {
      return Radio.adaptive(
        value: value,
        toggleable: toggleable,
        activeColor: activeColor,
        fillColor: fillColor,
        focusColor: focusColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        materialTapTargetSize: materialTapTargetSize,
        visualDensity: visualDensity,
        autofocus: autofocus,
        enabled: enabled,
        backgroundColor: backgroundColor,
        side: side,
        innerRadius: innerRadius,
        useCupertinoCheckmarkStyle: useCupertinoCheckmarkStyle,
      );
    }
    return Radio(
      value: value,
      toggleable: toggleable,
      activeColor: activeColor,
      fillColor: fillColor,
      focusColor: focusColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      materialTapTargetSize: materialTapTargetSize,
      visualDensity: visualDensity,
      autofocus: autofocus,
      enabled: enabled,
      backgroundColor: backgroundColor,
      side: side,
      innerRadius: innerRadius,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// The value this radio button stands for.
  final Value<T> value;

  /// Whether a tap on the selected radio button clears the selection.
  final bool? toggleable;

  /// The color to use when this radio button is selected.
  final Color? activeColor;

  /// The color that fills the radio button, in all `WidgetState`s.
  final Value<Color>? fillColor;

  /// The color for the radio's `Material` when it has the input focus.
  final Color? focusColor;

  /// The color for the radio's `Material` when a pointer is hovering over it.
  final Color? hoverColor;

  /// The color for the radio's `Material`.
  final Value<Color>? overlayColor;

  /// The splash radius of the circular `Material` ink response.
  final double? splashRadius;

  /// Configures the minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// Defines how compact the radio's layout will be.
  final VisualDensity? visualDensity;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// Whether the control accepts input.
  final Value<bool>? enabled;

  /// The color of the background of the radio button, in all `WidgetState`s.
  final Value<Color>? backgroundColor;

  /// The side for the circular border of the radio button, in all
  /// `WidgetState`s.
  final BorderSide? side;

  /// The radius of the inner circle of the radio button, by widget state
  /// (`ByState({.selected: 6}, orElse: 4)`, or `.all(4)` in every state).
  final ByState<double>? innerRadius;

  /// Controls whether the checkmark style is used in an iOS-style radio.
  final bool? useCupertinoCheckmarkStyle;

  @override
  String get type => 'radio';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  Set<String> get ancestor => _radioGroup;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..config('toggleable', toggleable)
    ..value('activeColor', activeColor)
    ..value('fillColor', fillColor)
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('overlayColor', overlayColor)
    ..config('splashRadius', splashRadius)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('visualDensity', visualDensity)
    ..config('autofocus', autofocus)
    ..value('enabled', enabled)
    ..value('backgroundColor', backgroundColor)
    ..value('side', side)
    ..value('innerRadius', innerRadius)
    ..config('useCupertinoCheckmarkStyle', useCupertinoCheckmarkStyle);
}

/// Flutter's `RadioListTile`: the `radioListTile` component, a list tile with a
/// radio button; the `radioGroup` above it holds the selected value.
final class RadioListTile<T extends Object?> extends TramaWidget {
  /// Flutter's `RadioListTile(...)`.
  const RadioListTile({
    super.key,
    required this.value,
    this.toggleable,
    this.activeColor,
    this.fillColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.title,
    this.subtitle,
    this.isThreeLine,
    this.dense,
    this.secondary,
    this.selected,
    this.controlAffinity,
    this.autofocus,
    this.contentPadding,
    this.shape,
    this.tileColor,
    this.selectedTileColor,
    this.visualDensity,
    this.onFocusChange,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.radioScaleFactor,
    this.titleAlignment,
    this.enabled,
    this.internalAddSemanticForOnTap,
    this.radioBackgroundColor,
    this.radioSide,
    this.radioInnerRadius,
  }) : variant = null,
       useCupertinoCheckmarkStyle = null;

  /// Flutter's `RadioListTile.adaptive(...)`, written as `"variant": "adaptive"`.
  const RadioListTile.adaptive({
    super.key,
    required this.value,
    this.toggleable,
    this.activeColor,
    this.fillColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.materialTapTargetSize,
    this.title,
    this.subtitle,
    this.isThreeLine,
    this.dense,
    this.secondary,
    this.selected,
    this.controlAffinity,
    this.autofocus,
    this.contentPadding,
    this.shape,
    this.tileColor,
    this.selectedTileColor,
    this.visualDensity,
    this.onFocusChange,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.radioScaleFactor,
    this.titleAlignment,
    this.enabled,
    this.internalAddSemanticForOnTap,
    this.radioBackgroundColor,
    this.radioSide,
    this.radioInnerRadius,
    this.useCupertinoCheckmarkStyle,
  }) : variant = 'adaptive';

  /// Reads a `radioListTile` node.
  factory RadioListTile.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.require<T>('value', PropType.any);
    final toggleable = r.config.boolean('toggleable');
    final activeColor = r.color('activeColor');
    final fillColor = r.value<Color>('fillColor', _colorStates);
    final hoverColor = r.color('hoverColor');
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final splashRadius = r.config.number('splashRadius');
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final title = r.slot('title');
    final subtitle = r.slot('subtitle');
    final isThreeLine = r.config.boolean('isThreeLine');
    final dense = r.config.boolean('dense');
    final secondary = r.slot('secondary');
    final selected = r.boolean('selected');
    final controlAffinity = r.config.enumValue(
      'controlAffinity',
      ListTileControlAffinity.values,
    );
    final autofocus = r.config.boolean('autofocus');
    final contentPadding = r.insets('contentPadding');
    final shape = r.shape('shape');
    final tileColor = r.color('tileColor');
    final selectedTileColor = r.color('selectedTileColor');
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final onFocusChange = r.event('focusChange');
    final enableFeedback = r.config.boolean('enableFeedback');
    final horizontalTitleGap = r.config.number('horizontalTitleGap');
    final minVerticalPadding = r.config.number('minVerticalPadding');
    final minLeadingWidth = r.config.number('minLeadingWidth');
    final minTileHeight = r.config.number('minTileHeight');
    final radioScaleFactor = r.config.number('radioScaleFactor');
    final titleAlignment = r.config.enumValue(
      'titleAlignment',
      ListTileTitleAlignment.values,
    );
    final enabled = r.boolean('enabled');
    final internalAddSemanticForOnTap = r.config.boolean(
      'internalAddSemanticForOnTap',
    );
    final radioBackgroundColor = r.value<Color>(
      'radioBackgroundColor',
      _colorStates,
    );
    final radioSide = r.borderSide('radioSide');
    final radioInnerRadius = r.byState<double>(
      'radioInnerRadius',
      _numberStates,
    );
    final useCupertinoCheckmarkStyle = variant == 'adaptive'
        ? r.config.boolean('useCupertinoCheckmarkStyle')
        : null;
    if (variant == 'adaptive') {
      return RadioListTile.adaptive(
        value: value,
        toggleable: toggleable,
        activeColor: activeColor,
        fillColor: fillColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        materialTapTargetSize: materialTapTargetSize,
        title: title,
        subtitle: subtitle,
        isThreeLine: isThreeLine,
        dense: dense,
        secondary: secondary,
        selected: selected,
        controlAffinity: controlAffinity,
        autofocus: autofocus,
        contentPadding: contentPadding,
        shape: shape,
        tileColor: tileColor,
        selectedTileColor: selectedTileColor,
        visualDensity: visualDensity,
        onFocusChange: onFocusChange,
        enableFeedback: enableFeedback,
        horizontalTitleGap: horizontalTitleGap,
        minVerticalPadding: minVerticalPadding,
        minLeadingWidth: minLeadingWidth,
        minTileHeight: minTileHeight,
        radioScaleFactor: radioScaleFactor,
        titleAlignment: titleAlignment,
        enabled: enabled,
        internalAddSemanticForOnTap: internalAddSemanticForOnTap,
        radioBackgroundColor: radioBackgroundColor,
        radioSide: radioSide,
        radioInnerRadius: radioInnerRadius,
        useCupertinoCheckmarkStyle: useCupertinoCheckmarkStyle,
      );
    }
    return RadioListTile(
      value: value,
      toggleable: toggleable,
      activeColor: activeColor,
      fillColor: fillColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      materialTapTargetSize: materialTapTargetSize,
      title: title,
      subtitle: subtitle,
      isThreeLine: isThreeLine,
      dense: dense,
      secondary: secondary,
      selected: selected,
      controlAffinity: controlAffinity,
      autofocus: autofocus,
      contentPadding: contentPadding,
      shape: shape,
      tileColor: tileColor,
      selectedTileColor: selectedTileColor,
      visualDensity: visualDensity,
      onFocusChange: onFocusChange,
      enableFeedback: enableFeedback,
      horizontalTitleGap: horizontalTitleGap,
      minVerticalPadding: minVerticalPadding,
      minLeadingWidth: minLeadingWidth,
      minTileHeight: minTileHeight,
      radioScaleFactor: radioScaleFactor,
      titleAlignment: titleAlignment,
      enabled: enabled,
      internalAddSemanticForOnTap: internalAddSemanticForOnTap,
      radioBackgroundColor: radioBackgroundColor,
      radioSide: radioSide,
      radioInnerRadius: radioInnerRadius,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// The value represented by this radio button.
  final Value<T> value;

  /// Set to true if this radio list tile is allowed to be returned to an
  /// indeterminate state by selecting it again when selected.
  final bool? toggleable;

  /// The color to use when this radio button is selected.
  final Color? activeColor;

  /// The color that fills the radio button.
  final Value<Color>? fillColor;

  /// The color of the control while a pointer hovers over it.
  final Color? hoverColor;

  /// The color for the radio's `Material`.
  final Value<Color>? overlayColor;

  /// If null, then the value of `RadioThemeData.splashRadius` is used.
  final double? splashRadius;

  /// Defaults to `MaterialTapTargetSize.shrinkWrap`.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// The primary content of the list tile.
  final Widget? title;

  /// Additional content displayed below the title.
  final Widget? subtitle;

  /// Whether this list tile is intended to display three lines of text.
  final bool? isThreeLine;

  /// Whether this list tile is part of a vertically dense list.
  final bool? dense;

  /// A widget to display on the opposite side of the tile from the radio
  /// button.
  final Widget? secondary;

  /// Whether to render icons and text in the `activeColor`.
  final Value<bool>? selected;

  /// Where to place the control relative to the text.
  final ListTileControlAffinity? controlAffinity;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// Defines the insets surrounding the contents of the tile.
  final EdgeInsets? contentPadding;

  /// If specified, `shape` defines the shape of the `RadioListTile`'s `InkWell`
  /// border.
  final ShapeBorder? shape;

  /// If specified, defines the background color for `RadioListTile` when
  /// `RadioListTile.selected` is false.
  final Color? tileColor;

  /// If non-null, defines the background color when `RadioListTile.selected` is
  /// true.
  final Color? selectedTileColor;

  /// Defines how compact the list tile's layout will be.
  final VisualDensity? visualDensity;

  /// Runs when `focusChange` fires.
  final Action? onFocusChange;

  /// Whether a tap gives acoustic or haptic feedback.
  final bool? enableFeedback;

  /// The gap between the titles and the leading or trailing widgets.
  final double? horizontalTitleGap;

  /// The least padding above and below the title and subtitle.
  final double? minVerticalPadding;

  /// The least width of the leading widget.
  final double? minLeadingWidth;

  /// The least height of the tile.
  final double? minTileHeight;

  /// Controls the scaling factor applied to the `Radio` within the
  /// `RadioListTile`.
  final double? radioScaleFactor;

  /// Defines how `ListTile.leading` and `ListTile.trailing` are vertically
  /// aligned relative to the `ListTile`'s titles (`ListTile.title` and
  /// `ListTile.subtitle`).
  final ListTileTitleAlignment? titleAlignment;

  /// Whether this widget is interactable.
  final Value<bool>? enabled;

  /// Whether to add button:true to the semantics if onTap is provided.
  final bool? internalAddSemanticForOnTap;

  /// The color of the background of the radio button, in all `WidgetState`s.
  final Value<Color>? radioBackgroundColor;

  /// The side for the circular border of the radio button, in all
  /// `WidgetState`s.
  final BorderSide? radioSide;

  /// The radius of the inner circle of the radio button, by widget state
  /// (`ByState({.selected: 6}, orElse: 4)`, or `.all(4)` in every state).
  final ByState<double>? radioInnerRadius;

  /// Whether to use the checkbox style for the `CupertinoRadio` control.
  final bool? useCupertinoCheckmarkStyle;

  @override
  String get type => 'radioListTile';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  Set<String> get ancestor => _radioGroup;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..config('toggleable', toggleable)
    ..value('activeColor', activeColor)
    ..value('fillColor', fillColor)
    ..value('hoverColor', hoverColor)
    ..value('overlayColor', overlayColor)
    ..config('splashRadius', splashRadius)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('isThreeLine', isThreeLine)
    ..config('dense', dense)
    ..value('selected', selected)
    ..config('controlAffinity', controlAffinity)
    ..config('autofocus', autofocus)
    ..value('contentPadding', contentPadding)
    ..value('shape', shape)
    ..value('tileColor', tileColor)
    ..value('selectedTileColor', selectedTileColor)
    ..config('visualDensity', visualDensity)
    ..config('enableFeedback', enableFeedback)
    ..config('horizontalTitleGap', horizontalTitleGap)
    ..config('minVerticalPadding', minVerticalPadding)
    ..config('minLeadingWidth', minLeadingWidth)
    ..config('minTileHeight', minTileHeight)
    ..config('radioScaleFactor', radioScaleFactor)
    ..config('titleAlignment', titleAlignment)
    ..value('enabled', enabled)
    ..config('internalAddSemanticForOnTap', internalAddSemanticForOnTap)
    ..value('radioBackgroundColor', radioBackgroundColor)
    ..value('radioSide', radioSide)
    ..value('radioInnerRadius', radioInnerRadius)
    ..config('useCupertinoCheckmarkStyle', useCupertinoCheckmarkStyle)
    ..event('focusChange', onFocusChange)
    ..slot('title', title)
    ..slot('subtitle', subtitle)
    ..slot('secondary', secondary);
}

/// Flutter's `Slider`: the `slider` component, a slider of Material 3, bound to
/// a state number with `bind`.
final class Slider extends TramaWidget {
  /// Flutter's `Slider(...)`.
  const Slider({
    super.key,
    this.value,
    this.secondaryTrackValue,
    this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min,
    this.max,
    this.divisions,
    this.label,
    this.activeColor,
    this.inactiveColor,
    this.secondaryActiveColor,
    this.thumbColor,
    this.overlayColor,
    this.semanticFormatterCallback,
    this.autofocus,
    this.allowedInteraction,
    this.padding,
    this.showValueIndicator,
    this.enabled,
    this.bind,
  }) : variant = null;

  /// Flutter's `Slider.adaptive(...)`, written as `"variant": "adaptive"`.
  const Slider.adaptive({
    super.key,
    this.value,
    this.secondaryTrackValue,
    this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min,
    this.max,
    this.divisions,
    this.label,
    this.activeColor,
    this.inactiveColor,
    this.secondaryActiveColor,
    this.thumbColor,
    this.overlayColor,
    this.semanticFormatterCallback,
    this.autofocus,
    this.allowedInteraction,
    this.showValueIndicator,
    this.enabled,
    this.bind,
  }) : variant = 'adaptive',
       padding = null;

  /// Reads a `slider` node.
  factory Slider.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.number('value');
    final secondaryTrackValue = r.config.number('secondaryTrackValue');
    final onChanged = r.event('changed');
    final onChangeStart = r.event('changeStart');
    final onChangeEnd = r.event('changeEnd');
    final min = r.config.number('min');
    final max = r.config.number('max');
    final divisions = r.config.integer('divisions');
    final label = r.text('label');
    final activeColor = r.color('activeColor');
    final inactiveColor = r.color('inactiveColor');
    final secondaryActiveColor = r.color('secondaryActiveColor');
    final thumbColor = r.color('thumbColor');
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final semanticFormatterCallback = r
        .lambda<Value<String?> Function(Expr<Object?> value)>(
          'semanticFormatterCallback',
          PropType.string,
          _valueLocals,
        );
    final autofocus = r.config.boolean('autofocus');
    final allowedInteraction = r.config.enumValue(
      'allowedInteraction',
      SliderInteraction.values,
    );
    final padding = variant == null ? r.insets('padding') : null;
    final showValueIndicator = r.config.enumValue(
      'showValueIndicator',
      ShowValueIndicator.values,
    );
    final enabled = r.boolean('enabled');
    final bind = r.bind<num?>(PropType.number);
    if (variant == 'adaptive') {
      return Slider.adaptive(
        value: value,
        secondaryTrackValue: secondaryTrackValue,
        onChanged: onChanged,
        onChangeStart: onChangeStart,
        onChangeEnd: onChangeEnd,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        activeColor: activeColor,
        inactiveColor: inactiveColor,
        secondaryActiveColor: secondaryActiveColor,
        thumbColor: thumbColor,
        overlayColor: overlayColor,
        semanticFormatterCallback: semanticFormatterCallback,
        autofocus: autofocus,
        allowedInteraction: allowedInteraction,
        showValueIndicator: showValueIndicator,
        enabled: enabled,
        bind: bind,
      );
    }
    return Slider(
      value: value,
      secondaryTrackValue: secondaryTrackValue,
      onChanged: onChanged,
      onChangeStart: onChangeStart,
      onChangeEnd: onChangeEnd,
      min: min,
      max: max,
      divisions: divisions,
      label: label,
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      secondaryActiveColor: secondaryActiveColor,
      thumbColor: thumbColor,
      overlayColor: overlayColor,
      semanticFormatterCallback: semanticFormatterCallback,
      autofocus: autofocus,
      allowedInteraction: allowedInteraction,
      padding: padding,
      showValueIndicator: showValueIndicator,
      enabled: enabled,
      bind: bind,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// The currently selected value for this slider.
  final Value<double>? value;

  /// The secondary track value for this slider.
  final double? secondaryTrackValue;

  /// Called during a drag when the user is selecting a new value for the slider
  /// by dragging.
  final Action? onChanged;

  /// Called when the user starts selecting a new value for the slider.
  final Action? onChangeStart;

  /// Called when the user is done selecting a new value for the slider.
  final Action? onChangeEnd;

  /// The minimum value the user can select.
  final double? min;

  /// The maximum value the user can select.
  final double? max;

  /// The number of discrete divisions.
  final int? divisions;

  /// A label to show inside the value indicator above the slider's thumb.
  final String? label;

  /// The color to use for the portion of the slider track that is active.
  final Color? activeColor;

  /// The color for the inactive portion of the slider track.
  final Color? inactiveColor;

  /// The color to use for the portion of the slider track between the thumb and
  /// the `Slider.secondaryTrackValue`.
  final Color? secondaryActiveColor;

  /// The color of the thumb.
  final Color? thumbColor;

  /// The highlight color that's typically used to indicate that the slider
  /// thumb is focused, hovered, or dragged.
  final Value<Color>? overlayColor;

  /// The callback used to create a semantic value from a slider value.
  final Value<String?> Function(Expr<Object?> value)? semanticFormatterCallback;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// Allowed way for the user to interact with the `Slider`.
  final SliderInteraction? allowedInteraction;

  /// Determines the padding around the `Slider`.
  final EdgeInsets? padding;

  /// Determines the conditions under which the value indicator is shown.
  final ShowValueIndicator? showValueIndicator;

  /// A trama extra: whether the widget accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its `value`).
  final Ref<num?>? bind;

  @override
  String get type => 'slider';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..config('secondaryTrackValue', secondaryTrackValue)
    ..config('min', min)
    ..config('max', max)
    ..config('divisions', divisions)
    ..text('label', label)
    ..value('activeColor', activeColor)
    ..value('inactiveColor', inactiveColor)
    ..value('secondaryActiveColor', secondaryActiveColor)
    ..value('thumbColor', thumbColor)
    ..value('overlayColor', overlayColor)
    ..config('autofocus', autofocus)
    ..config('allowedInteraction', allowedInteraction)
    ..value('padding', padding)
    ..config('showValueIndicator', showValueIndicator)
    ..lambda(
      'semanticFormatterCallback',
      semanticFormatterCallback,
      _valueLocals,
    )
    ..value('enabled', enabled)
    ..bind(bind)
    ..event('changed', onChanged)
    ..event('changeStart', onChangeStart)
    ..event('changeEnd', onChangeEnd);
}

/// Flutter's `DropdownButton`: the `dropdownButton` component, the classic
/// dropdown of `dropdownMenuItem` nodes, bound to the chosen value with `bind`.
final class DropdownButton<T extends Object?> extends TramaWidget {
  /// Flutter's `DropdownButton(...)`.
  const DropdownButton({
    super.key,
    this.items,
    this.selectedItemBuilder,
    this.value,
    this.hint,
    this.disabledHint,
    this.onChanged,
    this.onTap,
    this.elevation,
    this.style,
    this.underline,
    this.icon,
    this.iconDisabledColor,
    this.iconEnabledColor,
    this.iconSize,
    this.isDense,
    this.isExpanded,
    this.itemHeight,
    this.menuWidth,
    this.focusColor,
    this.autofocus,
    this.dropdownColor,
    this.menuMaxHeight,
    this.enableFeedback,
    this.alignment,
    this.borderRadius,
    this.padding,
    this.barrierDismissible,
    this.enabled,
    this.bind,
  });

  /// Reads a `dropdownButton` node.
  factory DropdownButton.fromJson(NodeReader r) => DropdownButton(
    items: r.listSlot('items'),
    selectedItemBuilder: _selectedItemBuilderOf(r),
    value: r.value<T>('value', PropType.any),
    hint: r.slot('hint'),
    disabledHint: r.slot('disabledHint'),
    onChanged: r.event('changed'),
    onTap: r.event('tap'),
    elevation: r.config.integer('elevation'),
    style: r.textStyle('style'),
    underline: r.slot('underline'),
    icon: r.slot('icon'),
    iconDisabledColor: r.color('iconDisabledColor'),
    iconEnabledColor: r.color('iconEnabledColor'),
    iconSize: r.config.number('iconSize'),
    isDense: r.config.boolean('isDense'),
    isExpanded: r.config.boolean('isExpanded'),
    itemHeight: r.config.number('itemHeight'),
    menuWidth: r.config.number('menuWidth'),
    focusColor: r.color('focusColor'),
    autofocus: r.config.boolean('autofocus'),
    dropdownColor: r.color('dropdownColor'),
    menuMaxHeight: r.config.number('menuMaxHeight'),
    enableFeedback: r.config.boolean('enableFeedback'),
    alignment: r.alignment('alignment'),
    borderRadius: r.borderRadius('borderRadius'),
    padding: r.insets('padding'),
    barrierDismissible: r.config.boolean('barrierDismissible'),
    enabled: r.boolean('enabled'),
    bind: r.bind<T?>(PropType.any),
  );

  /// The list of items the user can select.
  final List<Widget>? items;

  /// A builder to customize the dropdown buttons corresponding to the
  /// `DropdownMenuItem`s in `items`.
  final List<Widget> Function(BuildContext context)? selectedItemBuilder;

  /// The value of the currently selected `DropdownMenuItem`.
  final Value<T>? value;

  /// A placeholder widget that is displayed by the dropdown button.
  final Widget? hint;

  /// A preferred placeholder widget that is displayed when the dropdown is
  /// disabled.
  final Widget? disabledHint;

  /// Called when the user selects an item.
  final Action? onChanged;

  /// Called when the dropdown button is tapped.
  final Action? onTap;

  /// The z-coordinate at which to place the menu when open.
  final int? elevation;

  /// The text style to use for text in the dropdown button and the dropdown
  /// menu that appears when you tap the button.
  final TextStyle? style;

  /// The widget to use for drawing the drop-down button's underline.
  final Widget? underline;

  /// The widget to use for the drop-down button's icon.
  final Widget? icon;

  /// The color of the icon while the button is disabled.
  final Color? iconDisabledColor;

  /// The color of the icon while the button is enabled.
  final Color? iconEnabledColor;

  /// The size to use for the drop-down button's down arrow icon button.
  final double? iconSize;

  /// Reduce the button's height.
  final bool? isDense;

  /// Set the dropdown's inner contents to horizontally fill its parent.
  final bool? isExpanded;

  /// If null, then the menu item heights will vary according to each menu
  /// item's intrinsic height.
  final double? itemHeight;

  /// The width of the menu.
  final double? menuWidth;

  /// The color for the button's `Material` when it has the input focus.
  final Color? focusColor;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// The background color of the dropdown.
  final Color? dropdownColor;

  /// The maximum height of the menu.
  final double? menuMaxHeight;

  /// Whether detected gestures should provide acoustic and/or haptic feedback.
  final bool? enableFeedback;

  /// Defines how the hint or the selected item is positioned within the button.
  final Alignment? alignment;

  /// Defines the corner radii of the menu's rounded rectangle shape.
  final BorderRadius? borderRadius;

  /// Padding around the visible portion of the dropdown widget.
  final EdgeInsets? padding;

  /// Determines whether tapping outside the dropdown will close it.
  final bool? barrierDismissible;

  /// A trama extra: whether the widget accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its `value`).
  final Ref<T?>? bind;

  @override
  String get type => 'dropdownButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) {
    w
      ..value('value', value)
      ..config('elevation', elevation)
      ..value('style', style)
      ..value('iconDisabledColor', iconDisabledColor)
      ..value('iconEnabledColor', iconEnabledColor)
      ..config('iconSize', iconSize)
      ..config('isDense', isDense)
      ..config('isExpanded', isExpanded)
      ..config('itemHeight', itemHeight)
      ..config('menuWidth', menuWidth)
      ..value('focusColor', focusColor)
      ..config('autofocus', autofocus)
      ..value('dropdownColor', dropdownColor)
      ..config('menuMaxHeight', menuMaxHeight)
      ..config('enableFeedback', enableFeedback)
      ..value('alignment', alignment)
      ..value('borderRadius', borderRadius)
      ..value('padding', padding)
      ..config('barrierDismissible', barrierDismissible)
      ..value('enabled', enabled)
      ..bind(bind)
      ..event('changed', onChanged)
      ..event('tap', onTap)
      ..slot('hint', hint)
      ..slot('disabledHint', disabledHint)
      ..slot('underline', underline)
      ..slot('icon', icon)
      ..listSlot('items', items);
    _writeSelectedItems(w, selectedItemBuilder);
  }
}

/// The list slot `selectedItems` of a dropdown read as its
/// `selectedItemBuilder`. The function takes an optional context, so the
/// builder of the device calls it without one.
List<Widget> Function(BuildContext? context) _selectedItemBuilderOf(
  NodeReader r,
) {
  final items = r.listSlot('selectedItems');
  return (_) => items;
}

/// Writes the list slot `selectedItems` of a dropdown from its
/// `selectedItemBuilder`, which takes the `BuildContext` of the
/// generation: a [_ContextProbe], written first, receives it and
/// generates no node; the widgets of [builder] then take the slot.
void _writeSelectedItems(
  NodeWriter w,
  List<Widget> Function(BuildContext context)? builder,
) {
  if (builder == null) return;
  BuildContext? context;
  w.listSlot('selectedItems', [_ContextProbe((value) => context = value)]);
  w.listSlot('selectedItems', builder(context!));
}

/// A widget that hands the `BuildContext` of the generation to [received]
/// and generates no node.
final class _ContextProbe extends StatelessWidget {
  const _ContextProbe(this.received);

  final void Function(BuildContext context) received;

  @override
  Widget build(BuildContext context) {
    received(context);
    return Visibility(visible: const .literal(false), child: this);
  }
}

/// Flutter's `DropdownMenuItem`: the `dropdownMenuItem` component, an item of a
/// `dropdownButton`, with the value it stands for.
final class DropdownMenuItem<T extends Object?> extends TramaWidget {
  /// Flutter's `DropdownMenuItem(...)`.
  const DropdownMenuItem({
    super.key,
    this.onTap,
    this.value,
    this.enabled,
    this.alignment,
    required this.child,
  });

  /// Reads a `dropdownMenuItem` node.
  factory DropdownMenuItem.fromJson(NodeReader r) => DropdownMenuItem(
    onTap: r.event('tap'),
    value: r.value<T>('value', PropType.any),
    enabled: r.boolean('enabled'),
    alignment: r.alignment('alignment'),
    child: r.child() ?? const NoWidget(),
  );

  /// Called when the dropdown menu item is tapped.
  final Action? onTap;

  /// The value to return if the user selects this menu item.
  final Value<T>? value;

  /// Whether or not a user can select this menu item.
  final Value<bool>? enabled;

  /// Defines how the item is positioned within the container.
  final Alignment? alignment;

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  String get type => 'dropdownMenuItem';

  @override
  Set<String> get parent => _dropdownButtons;

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..value('enabled', enabled)
    ..value('alignment', alignment)
    ..event('tap', onTap)
    ..child(child);
}

/// Flutter's `DropdownMenu`: the `dropdownMenu` component, the dropdown menu of
/// Material 3, a text field with a menu of `dropdownMenuEntry` nodes, bound to
/// the chosen value with `bind`.
final class DropdownMenu<T extends Object?> extends TramaWidget {
  /// Flutter's `DropdownMenu(...)`.
  const DropdownMenu({
    super.key,
    this.enabled,
    this.width,
    this.menuHeight,
    this.leadingIcon,
    this.trailingIcon,
    this.showTrailingIcon,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.selectedTrailingIcon,
    this.enableFilter,
    this.enableSearch,
    this.keyboardType,
    this.textStyle,
    this.textAlign,
    this.inputDecorationTheme,
    this.menuStyle,
    this.initialSelection,
    this.onSelected,
    this.requestFocusOnTap,
    this.selectOnly,
    this.expandedInsets,
    this.filterCallback,
    this.searchCallback,
    this.alignmentOffset,
    this.dropdownMenuEntries,
    this.inputFormatters,
    this.closeBehavior,
    this.maxLines,
    this.textInputAction,
    this.cursorHeight,
    this.scrollPadding,
    this.bind,
  });

  /// Reads a `dropdownMenu` node.
  factory DropdownMenu.fromJson(NodeReader r) => DropdownMenu(
    enabled: r.boolean('enabled'),
    width: r.config.number('width'),
    menuHeight: r.config.number('menuHeight'),
    leadingIcon: r.slot('leadingIcon'),
    trailingIcon: r.slot('trailingIcon'),
    showTrailingIcon: r.config.boolean('showTrailingIcon'),
    label: r.slot('label'),
    hintText: r.text('hintText'),
    helperText: r.text('helperText'),
    errorText: r.text('errorText'),
    selectedTrailingIcon: r.slot('selectedTrailingIcon'),
    enableFilter: r.config.boolean('enableFilter'),
    enableSearch: r.config.boolean('enableSearch'),
    keyboardType: r.textInputType('keyboardType'),
    textStyle: r.textStyle('textStyle'),
    textAlign: r.textAlign('textAlign'),
    inputDecorationTheme: r.wire(
      'inputDecorationTheme',
      PropType.inputDecoration,
      InputDecorationTheme.of,
    ),
    menuStyle: r.wire('menuStyle', PropType.menuStyle, MenuStyle.of),
    initialSelection: r.value<T>('initialSelection', PropType.any),
    onSelected: r.event('selected'),
    requestFocusOnTap: r.config.boolean('requestFocusOnTap'),
    selectOnly: r.config.boolean('selectOnly'),
    expandedInsets: r.insets('expandedInsets'),
    filterCallback: r.lambda('filterCallback', PropType.list, _filterLocals),
    searchCallback: r.lambda('searchCallback', PropType.integer, _searchLocals),
    alignmentOffset: r.config.numbers('alignmentOffset', PropType.offset),
    dropdownMenuEntries: r.listSlot('dropdownMenuEntries'),
    inputFormatters: r.wires(
      'inputFormatters',
      PropType.textInputFormatters,
      TextInputFormatter.of,
    ),
    closeBehavior: r.config.enumValue(
      'closeBehavior',
      DropdownMenuCloseBehavior.values,
    ),
    maxLines: r.config.integer('maxLines'),
    textInputAction: r.config.enumValue(
      'textInputAction',
      TextInputAction.values,
    ),
    cursorHeight: r.config.number('cursorHeight'),
    scrollPadding: r.insets('scrollPadding'),
    bind: r.bind<T?>(PropType.any),
  );

  /// Determine if the `DropdownMenu` is enabled.
  final Value<bool>? enabled;

  /// Determine the width of the `DropdownMenu`.
  final double? width;

  /// Determine the height of the menu.
  final double? menuHeight;

  /// An optional Icon at the front of the text input field.
  final Widget? leadingIcon;

  /// An optional icon at the end of the text field.
  final Widget? trailingIcon;

  /// Specifies if the `DropdownMenu` should show the `trailingIcon`.
  final bool? showTrailingIcon;

  /// Optional widget that describes the input field.
  final Widget? label;

  /// Text that suggests what sort of input the field accepts.
  final String? hintText;

  /// Text that provides context about the `DropdownMenu`'s value, such as how
  /// the value will be used.
  final String? helperText;

  /// Text that appears below the input field and the border to show the error
  /// message.
  final String? errorText;

  /// An optional icon at the end of the text field to indicate that the text
  /// field is pressed.
  final Widget? selectedTrailingIcon;

  /// Determine if the menu list can be filtered by the text input.
  final bool? enableFilter;

  /// Determine if the first item that matches the text input can be
  /// highlighted.
  final bool? enableSearch;

  /// The type of keyboard to use for editing the text.
  final TextInputType? keyboardType;

  /// The text style for the `TextField` of the `DropdownMenu`.
  final TextStyle? textStyle;

  /// The text align for the `TextField` of the `DropdownMenu`.
  final TextAlign? textAlign;

  /// The decoration of the text field, as the map of an `InputDecoration` (the
  /// fields that are not widgets).
  final InputDecorationTheme? inputDecorationTheme;

  /// The `MenuStyle` that defines the visual attributes of the menu.
  final MenuStyle? menuStyle;

  /// The value used for an initial selection.
  final Value<T>? initialSelection;

  /// The callback is called when a selection is made.
  final Action? onSelected;

  /// Determine if the dropdown menu requests focus and the on-screen virtual
  /// keyboard is shown in response to a touch event.
  final bool? requestFocusOnTap;

  /// Determines if the dropdown menu behaves as a 'select' component.
  final bool? selectOnly;

  /// Defines the menu text field's width to be equal to its parent's width plus
  /// the horizontal width of the specified insets.
  final EdgeInsets? expandedInsets;

  /// When `DropdownMenu.enableFilter` is true, this callback is used to compute
  /// the list of filtered items.
  final Value<List<Object?>?> Function(
    Expr<Object?> entries,
    Expr<Object?> filter,
  )?
  filterCallback;

  /// When `DropdownMenu.enableSearch` is true, this callback is used to compute
  /// the index of the search result to be highlighted.
  final Value<int?> Function(Expr<Object?> entries, Expr<Object?> query)?
  searchCallback;

  /// The offset of the menu from the text field, as `[dx, dy]`.
  final List<double>? alignmentOffset;

  /// Descriptions of the menu items in the `DropdownMenu`.
  final List<Widget>? dropdownMenuEntries;

  /// Optional input validation and formatting overrides.
  final List<TextInputFormatter>? inputFormatters;

  /// Defines the behavior for closing the dropdown menu when an item is
  /// selected.
  final DropdownMenuCloseBehavior? closeBehavior;

  /// Specifies the maximum number of lines the selected value can display in
  /// the `DropdownMenu`.
  final int? maxLines;

  /// The action button of the keyboard.
  final TextInputAction? textInputAction;

  /// The height of the cursor.
  final double? cursorHeight;

  /// The space kept around the field when it scrolls into view.
  final EdgeInsets? scrollPadding;

  /// The state the component reads and writes (its `initialSelection`).
  final Ref<T?>? bind;

  @override
  String get type => 'dropdownMenu';

  @override
  Map<String, MethodSpec> get methods => _menuMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('enabled', enabled)
    ..config('width', width)
    ..config('menuHeight', menuHeight)
    ..config('showTrailingIcon', showTrailingIcon)
    ..text('hintText', hintText)
    ..text('helperText', helperText)
    ..text('errorText', errorText)
    ..config('enableFilter', enableFilter)
    ..config('enableSearch', enableSearch)
    ..value('keyboardType', keyboardType)
    ..value('textStyle', textStyle)
    ..value('textAlign', textAlign)
    ..value('inputDecorationTheme', inputDecorationTheme)
    ..value('menuStyle', menuStyle)
    ..value('initialSelection', initialSelection)
    ..config('requestFocusOnTap', requestFocusOnTap)
    ..config('selectOnly', selectOnly)
    ..value('expandedInsets', expandedInsets)
    ..config('alignmentOffset', alignmentOffset)
    ..config('inputFormatters', inputFormatters)
    ..config('closeBehavior', closeBehavior)
    ..config('maxLines', maxLines)
    ..config('textInputAction', textInputAction)
    ..config('cursorHeight', cursorHeight)
    ..value('scrollPadding', scrollPadding)
    ..lambda('filterCallback', filterCallback, _filterLocals)
    ..lambda('searchCallback', searchCallback, _searchLocals)
    ..bind(bind)
    ..event('selected', onSelected)
    ..slot('leadingIcon', leadingIcon)
    ..slot('trailingIcon', trailingIcon)
    ..slot('label', label)
    ..slot('selectedTrailingIcon', selectedTrailingIcon)
    ..listSlot('dropdownMenuEntries', dropdownMenuEntries);
}

/// Flutter's `DropdownMenuEntry`: the `dropdownMenuEntry` component, an option
/// of a `dropdownMenu`, read by the menu as data.
final class DropdownMenuEntry<T extends Object?> extends TramaWidget {
  /// Flutter's `DropdownMenuEntry(...)`.
  const DropdownMenuEntry({
    super.key,
    required this.value,
    required this.label,
    this.labelWidget,
    this.leadingIcon,
    this.trailingIcon,
    this.enabled,
    this.style,
  });

  /// Reads a `dropdownMenuEntry` node.
  factory DropdownMenuEntry.fromJson(NodeReader r) => DropdownMenuEntry(
    value: r.require<T>('value', PropType.any),
    label: r.requireText('label'),
    labelWidget: r.slot('labelWidget'),
    leadingIcon: r.slot('leadingIcon'),
    trailingIcon: r.slot('trailingIcon'),
    enabled: r.boolean('enabled'),
    style: r.buttonStyle('style'),
  );

  /// The value used to identify the entry.
  final Value<T> value;

  /// The label displayed in the center of the menu item.
  final String label;

  /// Overrides the default label widget which is `Text(label)`.
  final Widget? labelWidget;

  /// An optional icon to display before the label.
  final Widget? leadingIcon;

  /// An optional icon to display after the label.
  final Widget? trailingIcon;

  /// Whether the menu item is enabled or disabled.
  final Value<bool>? enabled;

  /// Customizes this menu item's appearance.
  final ButtonStyle? style;

  @override
  String get type => 'dropdownMenuEntry';

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..text('label', label)
    ..value('enabled', enabled)
    ..value('style', style)
    ..slot('labelWidget', labelWidget)
    ..slot('leadingIcon', leadingIcon)
    ..slot('trailingIcon', trailingIcon);
}

/// Flutter's `TextField`: the `textField` component, a text field of Material
/// 3, bound to a state text with `bind` (the `TextEditingController` of
/// Flutter).
final class TextField extends TramaWidget {
  /// Flutter's `TextField(...)`.
  const TextField({
    super.key,
    this.decoration,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textAlignVertical,
    this.textDirection,
    this.readOnly,
    this.showCursor,
    this.autofocus,
    this.obscuringCharacter,
    this.obscureText,
    this.autocorrect,
    this.smartDashesType,
    this.smartQuotesType,
    this.enableSuggestions,
    this.maxLines,
    this.minLines,
    this.expands,
    this.maxLength,
    this.maxLengthEnforcement,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.inputFormatters,
    this.enabled,
    this.ignorePointers,
    this.cursorWidth,
    this.cursorHeight,
    this.cursorRadius,
    this.cursorOpacityAnimates,
    this.cursorColor,
    this.cursorErrorColor,
    this.selectionHeightStyle,
    this.selectionWidthStyle,
    this.keyboardAppearance,
    this.scrollPadding,
    this.dragStartBehavior,
    this.enableInteractiveSelection,
    this.selectAllOnFocus,
    this.onTap,
    this.onTapAlwaysCalled,
    this.onTapOutside,
    this.onTapUpOutside,
    this.scrollPhysics,
    this.autofillHints,
    this.clipBehavior,
    this.stylusHandwritingEnabled,
    this.enableIMEPersonalizedLearning,
    this.enableInlinePrediction,
    this.canRequestFocus,
    this.hintLocales,
    this.bind,
  });

  /// Reads a `textField` node.
  factory TextField.fromJson(NodeReader r) => TextField(
    decoration: inputDecorationOf(r, 'decoration'),
    keyboardType: r.textInputType('keyboardType'),
    textInputAction: r.config.enumValue(
      'textInputAction',
      TextInputAction.values,
    ),
    textCapitalization: r.config.enumValue(
      'textCapitalization',
      TextCapitalization.values,
    ),
    style: r.textStyle('style'),
    strutStyle: r.strutStyle('strutStyle'),
    textAlign: r.textAlign('textAlign'),
    textAlignVertical: r.config.value<String>(
      'textAlignVertical',
      _textAlignVertical,
    ),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    readOnly: r.boolean('readOnly'),
    showCursor: r.config.boolean('showCursor'),
    autofocus: r.config.boolean('autofocus'),
    obscuringCharacter: r.config.string('obscuringCharacter'),
    obscureText: r.boolean('obscureText'),
    autocorrect: r.config.boolean('autocorrect'),
    smartDashesType: r.config.enumValue(
      'smartDashesType',
      SmartDashesType.values,
    ),
    smartQuotesType: r.config.enumValue(
      'smartQuotesType',
      SmartQuotesType.values,
    ),
    enableSuggestions: r.config.boolean('enableSuggestions'),
    maxLines: r.config.integer('maxLines'),
    minLines: r.config.integer('minLines'),
    expands: r.config.boolean('expands'),
    maxLength: r.config.integer('maxLength'),
    maxLengthEnforcement: r.config.enumValue(
      'maxLengthEnforcement',
      MaxLengthEnforcement.values,
    ),
    onChanged: r.event('changed'),
    onEditingComplete: r.event('editingComplete'),
    onSubmitted: r.event('submitted'),
    inputFormatters: r.wires(
      'inputFormatters',
      PropType.textInputFormatters,
      TextInputFormatter.of,
    ),
    enabled: r.boolean('enabled'),
    ignorePointers: r.config.boolean('ignorePointers'),
    cursorWidth: r.config.number('cursorWidth'),
    cursorHeight: r.config.number('cursorHeight'),
    cursorRadius: r.config.number('cursorRadius'),
    cursorOpacityAnimates: r.config.boolean('cursorOpacityAnimates'),
    cursorColor: r.color('cursorColor'),
    cursorErrorColor: r.color('cursorErrorColor'),
    selectionHeightStyle: r.config.enumValue(
      'selectionHeightStyle',
      BoxHeightStyle.values,
    ),
    selectionWidthStyle: r.config.enumValue(
      'selectionWidthStyle',
      BoxWidthStyle.values,
    ),
    keyboardAppearance: r.config.enumValue(
      'keyboardAppearance',
      Brightness.values,
    ),
    scrollPadding: r.insets('scrollPadding'),
    dragStartBehavior: r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    ),
    enableInteractiveSelection: r.config.boolean('enableInteractiveSelection'),
    selectAllOnFocus: r.config.boolean('selectAllOnFocus'),
    onTap: r.event('tap'),
    onTapAlwaysCalled: r.config.boolean('onTapAlwaysCalled'),
    onTapOutside: r.event('tapOutside'),
    onTapUpOutside: r.event('tapUpOutside'),
    scrollPhysics: r.config.value<String>(
      'scrollPhysics',
      PropType.scrollPhysics,
    ),
    autofillHints: _texts(r, 'autofillHints'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    stylusHandwritingEnabled: r.config.boolean('stylusHandwritingEnabled'),
    enableIMEPersonalizedLearning: r.config.boolean(
      'enableIMEPersonalizedLearning',
    ),
    enableInlinePrediction: r.config.boolean('enableInlinePrediction'),
    canRequestFocus: r.config.boolean('canRequestFocus'),
    hintLocales: _texts(r, 'hintLocales'),
    bind: r.bind<String?>(PropType.string),
  );

  /// The decoration: label, hint, helper and the widget slots.
  final InputDecoration? decoration;

  /// The kind of keyboard.
  final TextInputType? keyboardType;

  /// The action button of the keyboard.
  final TextInputAction? textInputAction;

  /// How the keyboard capitalizes.
  final TextCapitalization? textCapitalization;

  /// The style of the text.
  final TextStyle? style;

  /// The strut of the lines.
  final StrutStyle? strutStyle;

  /// How the text is aligned horizontally.
  final TextAlign? textAlign;

  /// How the text is aligned vertically: `top`, `center` or `bottom`.
  final String? textAlignVertical;

  /// The directionality of the text.
  final TextDirection? textDirection;

  /// Whether the text cannot be changed.
  final Value<bool>? readOnly;

  /// Whether the cursor shows.
  final bool? showCursor;

  /// Whether the field takes the focus when it appears.
  final bool? autofocus;

  /// The character shown for each one of an obscured text.
  final String? obscuringCharacter;

  /// Whether the text is hidden, as for a password.
  final Value<bool>? obscureText;

  /// Whether autocorrection is on.
  final bool? autocorrect;

  /// Whether the keyboard turns two dashes into a dash.
  final SmartDashesType? smartDashesType;

  /// Whether the keyboard curls the quotes.
  final SmartQuotesType? smartQuotesType;

  /// Whether the keyboard suggests words.
  final bool? enableSuggestions;

  /// The most lines; one by default.
  final int? maxLines;

  /// The fewest lines.
  final int? minLines;

  /// Whether the field fills its parent.
  final bool? expands;

  /// The most characters.
  final int? maxLength;

  /// How [maxLength] is enforced.
  final MaxLengthEnforcement? maxLengthEnforcement;

  /// Runs on every change; `event` is the text.
  final Action? onChanged;

  /// Runs when the user ends the editing.
  final Action? onEditingComplete;

  /// Runs when the user submits; `event` is the text.
  final Action? onSubmitted;

  /// The formatters of the input (masks, digits only...).
  final List<TextInputFormatter>? inputFormatters;

  /// Whether the field accepts input.
  final Value<bool>? enabled;

  /// Whether pointers are ignored.
  final bool? ignorePointers;

  /// The width of the cursor.
  final double? cursorWidth;

  /// The height of the cursor.
  final double? cursorHeight;

  /// The radius of the corners of the cursor.
  final double? cursorRadius;

  /// Whether the cursor fades.
  final bool? cursorOpacityAnimates;

  /// The color of the cursor.
  final Color? cursorColor;

  /// The color of the cursor while the field has an error.
  final Color? cursorErrorColor;

  /// The height of the selection boxes.
  final BoxHeightStyle? selectionHeightStyle;

  /// The width of the selection boxes.
  final BoxWidthStyle? selectionWidthStyle;

  /// The brightness of the keyboard.
  final Brightness? keyboardAppearance;

  /// The space kept around the field when it scrolls into view.
  final EdgeInsets? scrollPadding;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// Whether the text can be selected.
  final bool? enableInteractiveSelection;

  /// Whether the text is selected when the field takes the focus.
  final bool? selectAllOnFocus;

  /// Runs when the field is tapped.
  final Action? onTap;

  /// Whether [onTap] runs on every tap, not only the first.
  final bool? onTapAlwaysCalled;

  /// Runs on a tap outside the field.
  final Action? onTapOutside;

  /// Runs when a tap outside the field ends.
  final Action? onTapUpOutside;

  /// How the field scrolls.
  final String? scrollPhysics;

  /// The hints of autofill, such as `email`.
  final List<String>? autofillHints;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether a stylus may write in the field.
  final bool? stylusHandwritingEnabled;

  /// Whether the keyboard may learn from the input.
  final bool? enableIMEPersonalizedLearning;

  /// Whether the keyboard predicts inline.
  final bool? enableInlinePrediction;

  /// Whether the field can take the focus.
  final bool? canRequestFocus;

  /// The locales the keyboard suggests, as BCP 47 tags.
  final List<String>? hintLocales;

  /// The state the field reads and writes (its text).
  final Ref<String?>? bind;

  @override
  String get type => 'textField';

  @override
  Map<String, MethodSpec> get methods => textFieldMethods;

  @override
  void encode(NodeWriter w) {
    w
      ..value('decoration', decoration)
      ..value('keyboardType', keyboardType)
      ..config('textInputAction', textInputAction)
      ..config('textCapitalization', textCapitalization)
      ..value('style', style)
      ..value('strutStyle', strutStyle)
      ..value('textAlign', textAlign)
      ..config('textAlignVertical', textAlignVertical)
      ..config('textDirection', textDirection)
      ..value('readOnly', readOnly)
      ..config('showCursor', showCursor)
      ..config('autofocus', autofocus)
      ..config('obscuringCharacter', obscuringCharacter)
      ..value('obscureText', obscureText)
      ..config('autocorrect', autocorrect)
      ..config('smartDashesType', smartDashesType)
      ..config('smartQuotesType', smartQuotesType)
      ..config('enableSuggestions', enableSuggestions)
      ..config('maxLines', maxLines)
      ..config('minLines', minLines)
      ..config('expands', expands)
      ..config('maxLength', maxLength)
      ..config('maxLengthEnforcement', maxLengthEnforcement)
      ..config('inputFormatters', inputFormatters)
      ..value('enabled', enabled)
      ..config('ignorePointers', ignorePointers)
      ..config('cursorWidth', cursorWidth)
      ..config('cursorHeight', cursorHeight)
      ..config('cursorRadius', cursorRadius)
      ..config('cursorOpacityAnimates', cursorOpacityAnimates)
      ..value('cursorColor', cursorColor)
      ..value('cursorErrorColor', cursorErrorColor)
      ..config('selectionHeightStyle', selectionHeightStyle)
      ..config('selectionWidthStyle', selectionWidthStyle)
      ..config('keyboardAppearance', keyboardAppearance)
      ..value('scrollPadding', scrollPadding)
      ..config('dragStartBehavior', dragStartBehavior)
      ..config('enableInteractiveSelection', enableInteractiveSelection)
      ..config('selectAllOnFocus', selectAllOnFocus)
      ..config('onTapAlwaysCalled', onTapAlwaysCalled)
      ..config('scrollPhysics', scrollPhysics)
      ..config('autofillHints', autofillHints)
      ..config('clipBehavior', clipBehavior)
      ..config('stylusHandwritingEnabled', stylusHandwritingEnabled)
      ..config('enableIMEPersonalizedLearning', enableIMEPersonalizedLearning)
      ..config('enableInlinePrediction', enableInlinePrediction)
      ..config('canRequestFocus', canRequestFocus)
      ..config('hintLocales', hintLocales)
      ..bind(bind)
      ..event('changed', onChanged)
      ..event('editingComplete', onEditingComplete)
      ..event('submitted', onSubmitted)
      ..event('tap', onTap)
      ..event('tapOutside', onTapOutside)
      ..event('tapUpOutside', onTapUpOutside);
    decoration?.slots.forEach(w.slot);
  }
}

/// Flutter's `DropdownButtonFormField`: the `dropdownButtonFormField`
/// component, a `dropdownButton` that is a form field, with `validator` and the
/// methods of `FormFieldState`, bound to the chosen value with `bind`. As
/// in Flutter, [T] is the type of the [initialValue].
final class DropdownButtonFormField<T extends Object> extends TramaWidget {
  /// Flutter's `DropdownButtonFormField(...)`.
  const DropdownButtonFormField({
    super.key,
    this.items,
    this.selectedItemBuilder,
    this.initialValue,
    this.hint,
    this.disabledHint,
    this.onChanged,
    this.onTap,
    this.elevation,
    this.style,
    this.icon,
    this.iconDisabledColor,
    this.iconEnabledColor,
    this.iconSize,
    this.isDense,
    this.isExpanded,
    this.itemHeight,
    this.focusColor,
    this.autofocus,
    this.dropdownColor,
    this.decoration,
    this.onSaved,
    this.validator,
    this.errorBuilder,
    this.forceErrorText,
    this.enabled,
    this.autovalidateMode,
    this.menuMaxHeight,
    this.enableFeedback,
    this.alignment,
    this.borderRadius,
    this.padding,
    this.barrierDismissible,
    this.isVerticallyExpanded,
    this.bind,
  });

  /// Reads a `dropdownButtonFormField` node.
  factory DropdownButtonFormField.fromJson(NodeReader r) =>
      DropdownButtonFormField(
        items: r.listSlot('items'),
        selectedItemBuilder: _selectedItemBuilderOf(r),
        initialValue: r.config.value<T>('initialValue', PropType.any),
        hint: r.slot('hint'),
        disabledHint: r.slot('disabledHint'),
        onChanged: r.event('changed'),
        onTap: r.event('tap'),
        elevation: r.config.integer('elevation'),
        style: r.textStyle('style'),
        icon: r.slot('icon'),
        iconDisabledColor: r.color('iconDisabledColor'),
        iconEnabledColor: r.color('iconEnabledColor'),
        iconSize: r.config.number('iconSize'),
        isDense: r.config.boolean('isDense'),
        isExpanded: r.config.boolean('isExpanded'),
        itemHeight: r.config.number('itemHeight'),
        focusColor: r.color('focusColor'),
        autofocus: r.config.boolean('autofocus'),
        dropdownColor: r.color('dropdownColor'),
        decoration: inputDecorationOf(r, 'decoration'),
        onSaved: r.event('saved'),
        validator: r.lambda('validator', PropType.string, _valueLocals),
        errorBuilder: r.template('error', _errorLocals),
        forceErrorText: r.text('forceErrorText'),
        enabled: r.boolean('enabled'),
        autovalidateMode: r.config.enumValue(
          'autovalidateMode',
          AutovalidateMode.values,
        ),
        menuMaxHeight: r.config.number('menuMaxHeight'),
        enableFeedback: r.config.boolean('enableFeedback'),
        alignment: r.alignment('alignment'),
        borderRadius: r.borderRadius('borderRadius'),
        padding: r.insets('padding'),
        barrierDismissible: r.config.boolean('barrierDismissible'),
        isVerticallyExpanded: r.config.boolean('isVerticallyExpanded'),
        bind: r.bind<T?>(PropType.any),
      );

  /// The `items` slot.
  final List<Widget>? items;

  /// Builds the `selectedItems` list slot, once.
  final List<Widget> Function(BuildContext context)? selectedItemBuilder;

  /// An optional value to initialize the form field to, or null otherwise.
  final T? initialValue;

  /// The `hint` slot.
  final Widget? hint;

  /// The `disabledHint` slot.
  final Widget? disabledHint;

  /// This callback is invoked after the parent `Form`'s `Form.onChanged`
  /// callback.
  final Action? onChanged;

  /// Runs when `tap` fires.
  final Action? onTap;

  /// The elevation of the menu.
  final int? elevation;

  /// The style of the text.
  final TextStyle? style;

  /// The `icon` slot.
  final Widget? icon;

  /// The color of the icon while the button is disabled.
  final Color? iconDisabledColor;

  /// The color of the icon while the button is enabled.
  final Color? iconEnabledColor;

  /// The size of the icon of the button.
  final double? iconSize;

  /// Whether the button is compact.
  final bool? isDense;

  /// Whether the button fills the width of its parent.
  final bool? isExpanded;

  /// The height of each item of the menu.
  final double? itemHeight;

  /// The color of the control while it has the focus.
  final Color? focusColor;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// The background color of the menu.
  final Color? dropdownColor;

  /// The decoration to show around the dropdown button form field.
  final InputDecoration? decoration;

  /// An optional method to call with the final value when the form is saved via
  /// `FormState.save`.
  final Action? onSaved;

  /// An optional method that validates an input.
  final Value<String?> Function(Expr<Object?> value)? validator;

  /// Function that returns the widget representing the error to display.
  final Widget Function(BuildContext context, Expr<Object?> errorText)?
  errorBuilder;

  /// An optional property that forces the `FormFieldState` into an error state
  /// by directly setting the `FormFieldState.errorText` property without
  /// running the validator function.
  final String? forceErrorText;

  /// Whether the form is able to receive user input.
  final Value<bool>? enabled;

  /// Used to enable/disable this form field auto validation and update its
  /// error text.
  final AutovalidateMode? autovalidateMode;

  /// The greatest height of the menu.
  final double? menuMaxHeight;

  /// Whether a tap gives acoustic or haptic feedback.
  final bool? enableFeedback;

  /// How the item is aligned inside the button.
  final Alignment? alignment;

  /// The radius of the corners of the menu.
  final BorderRadius? borderRadius;

  /// The padding around the control.
  final EdgeInsets? padding;

  /// Determines whether tapping outside the dropdown will close it.
  final bool? barrierDismissible;

  /// Whether the button fills the height of its decoration.
  final bool? isVerticallyExpanded;

  /// The state the component reads and writes (its `initialValue`).
  final Ref<T?>? bind;

  @override
  String get type => 'dropdownButtonFormField';

  @override
  Map<String, MethodSpec> get methods => const {
    ..._focusMethods,
    ...formFieldMethods,
  };

  @override
  void encode(NodeWriter w) {
    final errorBuilder = this.errorBuilder;
    if (errorBuilder != null && decoration?.error != null) {
      failAuthoring(
        'errorBuilder and InputDecoration(error: ...) both draw the error; '
        'keep one of them',
      );
    }
    w
      ..config('initialValue', initialValue)
      ..config('elevation', elevation)
      ..value('style', style)
      ..value('iconDisabledColor', iconDisabledColor)
      ..value('iconEnabledColor', iconEnabledColor)
      ..config('iconSize', iconSize)
      ..config('isDense', isDense)
      ..config('isExpanded', isExpanded)
      ..config('itemHeight', itemHeight)
      ..value('focusColor', focusColor)
      ..config('autofocus', autofocus)
      ..value('dropdownColor', dropdownColor)
      ..value('decoration', decoration)
      ..text('forceErrorText', forceErrorText)
      ..value('enabled', enabled)
      ..config('autovalidateMode', autovalidateMode)
      ..config('menuMaxHeight', menuMaxHeight)
      ..config('enableFeedback', enableFeedback)
      ..value('alignment', alignment)
      ..value('borderRadius', borderRadius)
      ..value('padding', padding)
      ..config('barrierDismissible', barrierDismissible)
      ..config('isVerticallyExpanded', isVerticallyExpanded)
      ..lambda('validator', validator, _valueLocals)
      ..bind(bind)
      ..event('changed', onChanged)
      ..event('tap', onTap)
      ..event('saved', onSaved);
    final slots = {
      ...?decoration?.slots,
      'hint': hint,
      'disabledHint': disabledHint,
      'icon': icon,
      if (errorBuilder != null) 'error': null,
    };
    slots.forEach((name, widget) {
      if (name == 'error' && errorBuilder != null) {
        w.template('error', errorBuilder, _errorLocals);
      } else {
        w.slot(name, widget);
      }
    });
    w.listSlot('items', items);
    _writeSelectedItems(w, selectedItemBuilder);
  }
}

/// Flutter's `DropdownMenuFormField`: the `dropdownMenuFormField` component, a
/// `dropdownMenu` that is a form field, with `validator` and the methods of
/// `FormFieldState`, bound to the chosen value with `bind`.
final class DropdownMenuFormField<T extends Object?> extends TramaWidget {
  /// Flutter's `DropdownMenuFormField(...)`.
  const DropdownMenuFormField({
    super.key,
    this.enabled,
    this.width,
    this.menuHeight,
    this.leadingIcon,
    this.trailingIcon,
    this.showTrailingIcon,
    this.label,
    this.hintText,
    this.helperText,
    this.selectedTrailingIcon,
    this.enableFilter,
    this.enableSearch,
    this.keyboardType,
    this.scrollPadding,
    this.textStyle,
    this.textAlign,
    this.inputDecorationTheme,
    this.menuStyle,
    this.initialSelection,
    this.onSelected,
    this.requestFocusOnTap,
    this.selectOnly,
    this.expandedInsets,
    this.alignmentOffset,
    this.filterCallback,
    this.searchCallback,
    this.dropdownMenuEntries,
    this.inputFormatters,
    this.closeBehavior,
    this.maxLines,
    this.textInputAction,
    this.cursorHeight,
    this.onSaved,
    this.autovalidateMode,
    this.validator,
    this.forceErrorText,
    this.errorBuilder,
    this.bind,
  });

  /// Reads a `dropdownMenuFormField` node.
  factory DropdownMenuFormField.fromJson(NodeReader r) => DropdownMenuFormField(
    enabled: r.boolean('enabled'),
    width: r.config.number('width'),
    menuHeight: r.config.number('menuHeight'),
    leadingIcon: r.slot('leadingIcon'),
    trailingIcon: r.slot('trailingIcon'),
    showTrailingIcon: r.config.boolean('showTrailingIcon'),
    label: r.slot('label'),
    hintText: r.text('hintText'),
    helperText: r.text('helperText'),
    selectedTrailingIcon: r.slot('selectedTrailingIcon'),
    enableFilter: r.config.boolean('enableFilter'),
    enableSearch: r.config.boolean('enableSearch'),
    keyboardType: r.textInputType('keyboardType'),
    scrollPadding: r.insets('scrollPadding'),
    textStyle: r.textStyle('textStyle'),
    textAlign: r.textAlign('textAlign'),
    inputDecorationTheme: r.wire(
      'inputDecorationTheme',
      PropType.inputDecoration,
      InputDecorationTheme.of,
    ),
    menuStyle: r.wire('menuStyle', PropType.menuStyle, MenuStyle.of),
    initialSelection: r.value<T>('initialSelection', PropType.any),
    onSelected: r.event('selected'),
    requestFocusOnTap: r.config.boolean('requestFocusOnTap'),
    selectOnly: r.config.boolean('selectOnly'),
    expandedInsets: r.insets('expandedInsets'),
    alignmentOffset: r.config.numbers('alignmentOffset', PropType.offset),
    filterCallback: r.lambda('filterCallback', PropType.list, _filterLocals),
    searchCallback: r.lambda('searchCallback', PropType.integer, _searchLocals),
    dropdownMenuEntries: r.listSlot('dropdownMenuEntries'),
    inputFormatters: r.wires(
      'inputFormatters',
      PropType.textInputFormatters,
      TextInputFormatter.of,
    ),
    closeBehavior: r.config.enumValue(
      'closeBehavior',
      DropdownMenuCloseBehavior.values,
    ),
    maxLines: r.config.integer('maxLines'),
    textInputAction: r.config.enumValue(
      'textInputAction',
      TextInputAction.values,
    ),
    cursorHeight: r.config.number('cursorHeight'),
    onSaved: r.event('saved'),
    autovalidateMode: r.config.enumValue(
      'autovalidateMode',
      AutovalidateMode.values,
    ),
    validator: r.lambda('validator', PropType.string, _valueLocals),
    forceErrorText: r.text('forceErrorText'),
    errorBuilder: r.template('error', _errorLocals),
    bind: r.bind<T?>(PropType.any),
  );

  /// Whether the form is able to receive user input.
  final Value<bool>? enabled;

  /// The width of the menu and of the text field.
  final double? width;

  /// The height of the menu.
  final double? menuHeight;

  /// The `leadingIcon` slot.
  final Widget? leadingIcon;

  /// The `trailingIcon` slot.
  final Widget? trailingIcon;

  /// Whether the trailing icon shows.
  final bool? showTrailingIcon;

  /// The `label` slot.
  final Widget? label;

  /// The hint shown while the field is empty.
  final String? hintText;

  /// The help shown below the field.
  final String? helperText;

  /// The `selectedTrailingIcon` slot.
  final Widget? selectedTrailingIcon;

  /// Whether the options are filtered by the typed text.
  final bool? enableFilter;

  /// Whether the option that starts with the typed text is highlighted.
  final bool? enableSearch;

  /// The kind of keyboard.
  final TextInputType? keyboardType;

  /// The space kept around the field when it scrolls into view.
  final EdgeInsets? scrollPadding;

  /// The style of the text of the field.
  final TextStyle? textStyle;

  /// How the text is aligned horizontally.
  final TextAlign? textAlign;

  /// The decoration of the text field, as the map of an `InputDecoration` (the
  /// fields that are not widgets).
  final InputDecorationTheme? inputDecorationTheme;

  /// The style of the menu (`MenuStyle`), each field a value or a map by state.
  final MenuStyle? menuStyle;

  /// The value selected when the menu appears, without `bind`.
  final Value<T>? initialSelection;

  /// The callback is called when a selection is made.
  final Action? onSelected;

  /// Whether a tap on the text field takes the focus and shows the keyboard.
  final bool? requestFocusOnTap;

  /// Whether the text field only selects, without typing.
  final bool? selectOnly;

  /// The space around the menu when it fills the width of its parent.
  final EdgeInsets? expandedInsets;

  /// The offset of the menu from the text field, as `[dx, dy]`.
  final List<double>? alignmentOffset;

  /// The `filterCallback` of Flutter, an expression over `entries`, `filter`.
  final Value<List<Object?>?> Function(
    Expr<Object?> entries,
    Expr<Object?> filter,
  )?
  filterCallback;

  /// The `searchCallback` of Flutter, an expression over `entries`, `query`.
  final Value<int?> Function(Expr<Object?> entries, Expr<Object?> query)?
  searchCallback;

  /// Descriptions of the menu items in the `DropdownMenuFormField`.
  final List<Widget>? dropdownMenuEntries;

  /// The formatters of the input (masks, digits only...).
  final List<TextInputFormatter>? inputFormatters;

  /// Which menus close when an option is chosen.
  final DropdownMenuCloseBehavior? closeBehavior;

  /// The most lines of the text field.
  final int? maxLines;

  /// The action button of the keyboard.
  final TextInputAction? textInputAction;

  /// The height of the cursor.
  final double? cursorHeight;

  /// An optional method to call with the final value when the form is saved via
  /// `FormState.save`.
  final Action? onSaved;

  /// Used to enable/disable this form field auto validation and update its
  /// error text.
  final AutovalidateMode? autovalidateMode;

  /// An optional method that validates an input.
  final Value<String?> Function(Expr<Object?> value)? validator;

  /// An optional property that forces the `FormFieldState` into an error state
  /// by directly setting the `FormFieldState.errorText` property without
  /// running the validator function.
  final String? forceErrorText;

  /// Function that returns the widget representing the error to display.
  final Widget Function(BuildContext context, Expr<Object?> errorText)?
  errorBuilder;

  /// The state the component reads and writes (its `initialSelection`).
  final Ref<T?>? bind;

  @override
  String get type => 'dropdownMenuFormField';

  @override
  Map<String, MethodSpec> get methods => const {
    ..._menuMethods,
    ...formFieldMethods,
  };

  @override
  void encode(NodeWriter w) => w
    ..value('enabled', enabled)
    ..config('width', width)
    ..config('menuHeight', menuHeight)
    ..config('showTrailingIcon', showTrailingIcon)
    ..text('hintText', hintText)
    ..text('helperText', helperText)
    ..config('enableFilter', enableFilter)
    ..config('enableSearch', enableSearch)
    ..value('keyboardType', keyboardType)
    ..value('scrollPadding', scrollPadding)
    ..value('textStyle', textStyle)
    ..value('textAlign', textAlign)
    ..value('inputDecorationTheme', inputDecorationTheme)
    ..value('menuStyle', menuStyle)
    ..value('initialSelection', initialSelection)
    ..config('requestFocusOnTap', requestFocusOnTap)
    ..config('selectOnly', selectOnly)
    ..value('expandedInsets', expandedInsets)
    ..config('alignmentOffset', alignmentOffset)
    ..config('inputFormatters', inputFormatters)
    ..config('closeBehavior', closeBehavior)
    ..config('maxLines', maxLines)
    ..config('textInputAction', textInputAction)
    ..config('cursorHeight', cursorHeight)
    ..config('autovalidateMode', autovalidateMode)
    ..text('forceErrorText', forceErrorText)
    ..lambda('filterCallback', filterCallback, _filterLocals)
    ..lambda('searchCallback', searchCallback, _searchLocals)
    ..lambda('validator', validator, _valueLocals)
    ..bind(bind)
    ..event('selected', onSelected)
    ..event('saved', onSaved)
    ..slot('leadingIcon', leadingIcon)
    ..slot('trailingIcon', trailingIcon)
    ..slot('label', label)
    ..slot('selectedTrailingIcon', selectedTrailingIcon)
    ..template('error', errorBuilder, _errorLocals)
    ..listSlot('dropdownMenuEntries', dropdownMenuEntries);
}

/// Flutter's `InputDatePickerFormField`: the `inputDatePickerFormField`
/// component, a form field to type a date, checked by Flutter against
/// `firstDate`, `lastDate` and `selectableDayPredicate`, bound to the day as
/// ISO 8601 text with `bind`.
final class InputDatePickerFormField extends TramaWidget {
  /// Flutter's `InputDatePickerFormField(...)`.
  const InputDatePickerFormField({
    super.key,
    this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.onDateSubmitted,
    this.onDateSaved,
    this.selectableDayPredicate,
    this.errorFormatText,
    this.errorInvalidText,
    this.fieldHintText,
    this.fieldLabelText,
    this.keyboardType,
    this.autofocus,
    this.acceptEmptyDate,
    this.bind,
  });

  /// Reads a `inputDatePickerFormField` node.
  factory InputDatePickerFormField.fromJson(NodeReader r) =>
      InputDatePickerFormField(
        initialDate: r.config.value<String>('initialDate', PropType.dateTime),
        firstDate:
            r.config.value<String>(
              'firstDate',
              PropType.dateTime,
              required: true,
            ) ??
            '',
        lastDate:
            r.config.value<String>(
              'lastDate',
              PropType.dateTime,
              required: true,
            ) ??
            '',
        onDateSubmitted: r.event('dateSubmitted'),
        onDateSaved: r.event('dateSaved'),
        selectableDayPredicate: r.lambda(
          'selectableDayPredicate',
          PropType.boolean,
          _dayLocals,
        ),
        errorFormatText: r.text('errorFormatText'),
        errorInvalidText: r.text('errorInvalidText'),
        fieldHintText: r.text('fieldHintText'),
        fieldLabelText: r.text('fieldLabelText'),
        keyboardType: r.textInputType('keyboardType'),
        autofocus: r.config.boolean('autofocus'),
        acceptEmptyDate: r.config.boolean('acceptEmptyDate'),
        bind: r.bind<String?>(PropType.dateTime),
      );

  /// If provided, it will be used as the default value of the field.
  final String? initialDate;

  /// The earliest allowable `DateTime` that the user can input.
  final String firstDate;

  /// The latest allowable `DateTime` that the user can input.
  final String lastDate;

  /// An optional method to call when the user indicates they are done editing
  /// the text in the field.
  final Action? onDateSubmitted;

  /// An optional method to call with the final date when the form is saved via
  /// `FormState.save`.
  final Action? onDateSaved;

  /// Function to provide full control over which `DateTime` can be selected.
  final Value<bool?> Function(Expr<String> day)? selectableDayPredicate;

  /// The error text displayed if the entered date is not in the correct format.
  final String? errorFormatText;

  /// The error text displayed if the date is not valid.
  final String? errorInvalidText;

  /// The hint text displayed in the `TextField`.
  final String? fieldHintText;

  /// The label text displayed in the `TextField`.
  final String? fieldLabelText;

  /// The keyboard type of the `TextField`.
  final TextInputType? keyboardType;

  /// Whether the control takes the focus when it appears.
  final bool? autofocus;

  /// Determines if an empty date would show `errorFormatText` or not.
  final bool? acceptEmptyDate;

  /// The state the component reads and writes (its `initialDate`).
  final Ref<String?>? bind;

  @override
  String get type => 'inputDatePickerFormField';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..config('initialDate', initialDate)
    ..config('firstDate', firstDate)
    ..config('lastDate', lastDate)
    ..text('errorFormatText', errorFormatText)
    ..text('errorInvalidText', errorInvalidText)
    ..text('fieldHintText', fieldHintText)
    ..text('fieldLabelText', fieldLabelText)
    ..value('keyboardType', keyboardType)
    ..config('autofocus', autofocus)
    ..config('acceptEmptyDate', acceptEmptyDate)
    ..lambda('selectableDayPredicate', selectableDayPredicate, _dayLocals)
    ..bind(bind)
    ..event('dateSubmitted', onDateSubmitted)
    ..event('dateSaved', onDateSaved);
}

/// Flutter's `Switch`: the `switch` component, a switch of Material 3,
/// bound to a state boolean with [bind]; the variant `adaptive`
/// ([Switch.adaptive]) is the Cupertino switch on iOS and macOS.
///
/// [thumbIcon] is an icon by widget state ([ByState]):
///
/// ```dart
/// Switch(
///   bind: notifications,
///   thumbIcon: const ByState({.selected: Icons.check}, orElse: Icons.close),
/// )
/// ```
final class Switch extends TramaWidget {
  /// Flutter's `Switch(...)`.
  const Switch({
    super.key,
    this.value,
    this.onChanged,
    this.activeThumbColor,
    this.activeTrackColor,
    this.inactiveThumbColor,
    this.inactiveTrackColor,
    this.activeThumbImage,
    this.onActiveThumbImageError,
    this.inactiveThumbImage,
    this.onInactiveThumbImageError,
    this.thumbColor,
    this.trackColor,
    this.trackOutlineColor,
    this.trackOutlineWidth,
    this.thumbIcon,
    this.materialTapTargetSize,
    this.dragStartBehavior,
    this.focusColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.onFocusChange,
    this.autofocus,
    this.padding,
    this.enabled,
    this.bind,
  }) : variant = null,
       applyCupertinoTheme = null;

  /// Flutter's `Switch.adaptive(...)`, written as `"variant": "adaptive"`.
  const Switch.adaptive({
    super.key,
    this.value,
    this.onChanged,
    this.activeThumbColor,
    this.activeTrackColor,
    this.inactiveThumbColor,
    this.inactiveTrackColor,
    this.activeThumbImage,
    this.onActiveThumbImageError,
    this.inactiveThumbImage,
    this.onInactiveThumbImageError,
    this.materialTapTargetSize,
    this.thumbColor,
    this.trackColor,
    this.trackOutlineColor,
    this.trackOutlineWidth,
    this.thumbIcon,
    this.dragStartBehavior,
    this.focusColor,
    this.hoverColor,
    this.overlayColor,
    this.splashRadius,
    this.onFocusChange,
    this.autofocus,
    this.padding,
    this.applyCupertinoTheme,
    this.enabled,
    this.bind,
  }) : variant = 'adaptive';

  /// Reads a `switch` node.
  factory Switch.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.boolean('value');
    final onChanged = r.event('changed');
    final activeThumbColor = r.color('activeThumbColor');
    final activeTrackColor = r.color('activeTrackColor');
    final inactiveThumbColor = r.color('inactiveThumbColor');
    final inactiveTrackColor = r.color('inactiveTrackColor');
    final activeThumbImage = r.config.value<String>(
      'activeThumbImage',
      PropType.image,
    );
    final onActiveThumbImageError = r.event('activeThumbImageError');
    final inactiveThumbImage = r.config.value<String>(
      'inactiveThumbImage',
      PropType.image,
    );
    final onInactiveThumbImageError = r.event('inactiveThumbImageError');
    final thumbColor = r.value<Color>('thumbColor', _colorStates);
    final trackColor = r.value<Color>('trackColor', _colorStates);
    final trackOutlineColor = r.value<Color>('trackOutlineColor', _colorStates);
    final trackOutlineWidth = r.byState<double>(
      'trackOutlineWidth',
      _numberStates,
    );
    final thumbIcon = r.byState<IconData>('thumbIcon', _iconStates);
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final dragStartBehavior = r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    );
    final focusColor = r.color('focusColor');
    final hoverColor = r.color('hoverColor');
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final splashRadius = r.config.number('splashRadius');
    final onFocusChange = r.event('focusChange');
    final autofocus = r.config.boolean('autofocus');
    final padding = r.insets('padding');
    final enabled = r.boolean('enabled');
    final bind = r.bind<bool?>(PropType.boolean);
    if (variant == 'adaptive') {
      return Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: activeThumbColor,
        activeTrackColor: activeTrackColor,
        inactiveThumbColor: inactiveThumbColor,
        inactiveTrackColor: inactiveTrackColor,
        activeThumbImage: activeThumbImage,
        onActiveThumbImageError: onActiveThumbImageError,
        inactiveThumbImage: inactiveThumbImage,
        onInactiveThumbImageError: onInactiveThumbImageError,
        materialTapTargetSize: materialTapTargetSize,
        thumbColor: thumbColor,
        trackColor: trackColor,
        trackOutlineColor: trackOutlineColor,
        trackOutlineWidth: trackOutlineWidth,
        thumbIcon: thumbIcon,
        dragStartBehavior: dragStartBehavior,
        focusColor: focusColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        onFocusChange: onFocusChange,
        autofocus: autofocus,
        padding: padding,
        applyCupertinoTheme: r.config.boolean('applyCupertinoTheme'),
        enabled: enabled,
        bind: bind,
      );
    }
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: activeThumbColor,
      activeTrackColor: activeTrackColor,
      inactiveThumbColor: inactiveThumbColor,
      inactiveTrackColor: inactiveTrackColor,
      activeThumbImage: activeThumbImage,
      onActiveThumbImageError: onActiveThumbImageError,
      inactiveThumbImage: inactiveThumbImage,
      onInactiveThumbImageError: onInactiveThumbImageError,
      thumbColor: thumbColor,
      trackColor: trackColor,
      trackOutlineColor: trackOutlineColor,
      trackOutlineWidth: trackOutlineWidth,
      thumbIcon: thumbIcon,
      materialTapTargetSize: materialTapTargetSize,
      dragStartBehavior: dragStartBehavior,
      focusColor: focusColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      onFocusChange: onFocusChange,
      autofocus: autofocus,
      padding: padding,
      enabled: enabled,
      bind: bind,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// Whether this switch is on or off.
  final Value<bool>? value;

  /// Called when the user toggles the switch on or off.
  final Action? onChanged;

  /// The color to use when this switch is on.
  final Color? activeThumbColor;

  /// The color to use on the track when this switch is on.
  final Color? activeTrackColor;

  /// The color to use on the thumb when this switch is off.
  final Color? inactiveThumbColor;

  /// The color to use on the track when this switch is off.
  final Color? inactiveTrackColor;

  /// An image on the thumb when the switch is on: a URL or an asset.
  final String? activeThumbImage;

  /// Runs when [activeThumbImage] fails to load; `event` is the error.
  final Action? onActiveThumbImageError;

  /// An image on the thumb when the switch is off: a URL or an asset.
  final String? inactiveThumbImage;

  /// Runs when [inactiveThumbImage] fails to load; `event` is the error.
  final Action? onInactiveThumbImageError;

  /// The color of this `Switch`'s thumb.
  final Value<Color>? thumbColor;

  /// The color of this `Switch`'s track.
  final Value<Color>? trackColor;

  /// The outline color of this `Switch`'s track.
  final Value<Color>? trackOutlineColor;

  /// The outline width of this `Switch`'s track, by widget state
  /// (`ByState({.selected: 2}, orElse: 1)`, or `.all(1)` in every state).
  final ByState<double>? trackOutlineWidth;

  /// The icon to use on the thumb of this switch, by widget state
  /// (`ByState({.selected: Icons.check}, orElse: Icons.close)`, or `.all`
  /// for every state).
  final ByState<IconData>? thumbIcon;

  /// Configures the minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// When a drag starts: at the first touch or after the drag gesture
  /// wins.
  final DragStartBehavior? dragStartBehavior;

  /// The color for the button's `Material` when it has the input focus.
  final Color? focusColor;

  /// The color for the button's `Material` when a pointer is hovering over
  /// it.
  final Color? hoverColor;

  /// The color for the switch's `Material`.
  final Value<Color>? overlayColor;

  /// The splash radius of the circular `Material` ink response.
  final double? splashRadius;

  /// Runs when the switch takes or loses the focus; `event` is whether it
  /// has it.
  final Action? onFocusChange;

  /// Whether the switch takes the focus when it appears.
  final bool? autofocus;

  /// The amount of space to surround the child inside the bounds of the
  /// `Switch`.
  final EdgeInsets? padding;

  /// Whether the Cupertino switch of [Switch.adaptive] follows the
  /// `CupertinoTheme`.
  final bool? applyCupertinoTheme;

  /// A trama extra: whether the switch accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its `value`).
  final Ref<bool?>? bind;

  @override
  String get type => 'switch';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..value('activeThumbColor', activeThumbColor)
    ..value('activeTrackColor', activeTrackColor)
    ..value('inactiveThumbColor', inactiveThumbColor)
    ..value('inactiveTrackColor', inactiveTrackColor)
    ..config('activeThumbImage', activeThumbImage)
    ..config('inactiveThumbImage', inactiveThumbImage)
    ..value('thumbColor', thumbColor)
    ..value('trackColor', trackColor)
    ..value('trackOutlineColor', trackOutlineColor)
    ..value('trackOutlineWidth', trackOutlineWidth)
    ..value('thumbIcon', thumbIcon)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('dragStartBehavior', dragStartBehavior)
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('overlayColor', overlayColor)
    ..config('splashRadius', splashRadius)
    ..config('autofocus', autofocus)
    ..value('padding', padding)
    ..config('applyCupertinoTheme', applyCupertinoTheme)
    ..value('enabled', enabled)
    ..bind(bind)
    ..event('changed', onChanged)
    ..event('activeThumbImageError', onActiveThumbImageError)
    ..event('inactiveThumbImageError', onInactiveThumbImageError)
    ..event('focusChange', onFocusChange);
}

/// Flutter's `SwitchListTile`: the `switchListTile` component, a list tile
/// with a switch, bound to a state boolean with [bind]; the variant
/// `adaptive` ([SwitchListTile.adaptive]) is the Cupertino switch on iOS
/// and macOS.
///
/// ```dart
/// SwitchListTile(
///   bind: notifications,
///   title: const Text('Notifications'),
///   thumbIcon: const .all(Icons.notifications),
/// )
/// ```
final class SwitchListTile extends TramaWidget {
  /// Flutter's `SwitchListTile(...)`.
  const SwitchListTile({
    super.key,
    this.value,
    this.onChanged,
    this.activeThumbColor,
    this.activeTrackColor,
    this.inactiveThumbColor,
    this.inactiveTrackColor,
    this.activeThumbImage,
    this.onActiveThumbImageError,
    this.inactiveThumbImage,
    this.onInactiveThumbImageError,
    this.thumbColor,
    this.trackColor,
    this.trackOutlineColor,
    this.thumbIcon,
    this.materialTapTargetSize,
    this.dragStartBehavior,
    this.overlayColor,
    this.splashRadius,
    this.onFocusChange,
    this.autofocus,
    this.tileColor,
    this.title,
    this.subtitle,
    this.isThreeLine,
    this.dense,
    this.contentPadding,
    this.secondary,
    this.selected,
    this.controlAffinity,
    this.shape,
    this.selectedTileColor,
    this.visualDensity,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.hoverColor,
    this.internalAddSemanticForOnTap,
    this.enabled,
    this.bind,
  }) : variant = null,
       applyCupertinoTheme = null;

  /// Flutter's `SwitchListTile.adaptive(...)`, written as
  /// `"variant": "adaptive"`.
  const SwitchListTile.adaptive({
    super.key,
    this.value,
    this.onChanged,
    this.activeThumbColor,
    this.activeTrackColor,
    this.inactiveThumbColor,
    this.inactiveTrackColor,
    this.activeThumbImage,
    this.onActiveThumbImageError,
    this.inactiveThumbImage,
    this.onInactiveThumbImageError,
    this.thumbColor,
    this.trackColor,
    this.trackOutlineColor,
    this.thumbIcon,
    this.materialTapTargetSize,
    this.dragStartBehavior,
    this.overlayColor,
    this.splashRadius,
    this.onFocusChange,
    this.autofocus,
    this.applyCupertinoTheme,
    this.tileColor,
    this.title,
    this.subtitle,
    this.isThreeLine,
    this.dense,
    this.contentPadding,
    this.secondary,
    this.selected,
    this.controlAffinity,
    this.shape,
    this.selectedTileColor,
    this.visualDensity,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.hoverColor,
    this.internalAddSemanticForOnTap,
    this.enabled,
    this.bind,
  }) : variant = 'adaptive';

  /// Reads a `switchListTile` node.
  factory SwitchListTile.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    final value = r.boolean('value');
    final onChanged = r.event('changed');
    final activeThumbColor = r.color('activeThumbColor');
    final activeTrackColor = r.color('activeTrackColor');
    final inactiveThumbColor = r.color('inactiveThumbColor');
    final inactiveTrackColor = r.color('inactiveTrackColor');
    final activeThumbImage = r.config.value<String>(
      'activeThumbImage',
      PropType.image,
    );
    final onActiveThumbImageError = r.event('activeThumbImageError');
    final inactiveThumbImage = r.config.value<String>(
      'inactiveThumbImage',
      PropType.image,
    );
    final onInactiveThumbImageError = r.event('inactiveThumbImageError');
    final thumbColor = r.value<Color>('thumbColor', _colorStates);
    final trackColor = r.value<Color>('trackColor', _colorStates);
    final trackOutlineColor = r.value<Color>('trackOutlineColor', _colorStates);
    final thumbIcon = r.byState<IconData>('thumbIcon', _iconStates);
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final dragStartBehavior = r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    );
    final overlayColor = r.value<Color>('overlayColor', _colorStates);
    final splashRadius = r.config.number('splashRadius');
    final onFocusChange = r.event('focusChange');
    final autofocus = r.config.boolean('autofocus');
    final tileColor = r.color('tileColor');
    final title = r.slot('title');
    final subtitle = r.slot('subtitle');
    final isThreeLine = r.config.boolean('isThreeLine');
    final dense = r.config.boolean('dense');
    final contentPadding = r.insets('contentPadding');
    final secondary = r.slot('secondary');
    final selected = r.boolean('selected');
    final controlAffinity = r.config.enumValue(
      'controlAffinity',
      ListTileControlAffinity.values,
    );
    final shape = r.shape('shape');
    final selectedTileColor = r.color('selectedTileColor');
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final enableFeedback = r.config.boolean('enableFeedback');
    final horizontalTitleGap = r.config.number('horizontalTitleGap');
    final minVerticalPadding = r.config.number('minVerticalPadding');
    final minLeadingWidth = r.config.number('minLeadingWidth');
    final minTileHeight = r.config.number('minTileHeight');
    final hoverColor = r.color('hoverColor');
    final internalAddSemanticForOnTap = r.config.boolean(
      'internalAddSemanticForOnTap',
    );
    final enabled = r.boolean('enabled');
    final bind = r.bind<bool?>(PropType.boolean);
    if (variant == 'adaptive') {
      return SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: activeThumbColor,
        activeTrackColor: activeTrackColor,
        inactiveThumbColor: inactiveThumbColor,
        inactiveTrackColor: inactiveTrackColor,
        activeThumbImage: activeThumbImage,
        onActiveThumbImageError: onActiveThumbImageError,
        inactiveThumbImage: inactiveThumbImage,
        onInactiveThumbImageError: onInactiveThumbImageError,
        thumbColor: thumbColor,
        trackColor: trackColor,
        trackOutlineColor: trackOutlineColor,
        thumbIcon: thumbIcon,
        materialTapTargetSize: materialTapTargetSize,
        dragStartBehavior: dragStartBehavior,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        onFocusChange: onFocusChange,
        autofocus: autofocus,
        applyCupertinoTheme: r.config.boolean('applyCupertinoTheme'),
        tileColor: tileColor,
        title: title,
        subtitle: subtitle,
        isThreeLine: isThreeLine,
        dense: dense,
        contentPadding: contentPadding,
        secondary: secondary,
        selected: selected,
        controlAffinity: controlAffinity,
        shape: shape,
        selectedTileColor: selectedTileColor,
        visualDensity: visualDensity,
        enableFeedback: enableFeedback,
        horizontalTitleGap: horizontalTitleGap,
        minVerticalPadding: minVerticalPadding,
        minLeadingWidth: minLeadingWidth,
        minTileHeight: minTileHeight,
        hoverColor: hoverColor,
        internalAddSemanticForOnTap: internalAddSemanticForOnTap,
        enabled: enabled,
        bind: bind,
      );
    }
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: activeThumbColor,
      activeTrackColor: activeTrackColor,
      inactiveThumbColor: inactiveThumbColor,
      inactiveTrackColor: inactiveTrackColor,
      activeThumbImage: activeThumbImage,
      onActiveThumbImageError: onActiveThumbImageError,
      inactiveThumbImage: inactiveThumbImage,
      onInactiveThumbImageError: onInactiveThumbImageError,
      thumbColor: thumbColor,
      trackColor: trackColor,
      trackOutlineColor: trackOutlineColor,
      thumbIcon: thumbIcon,
      materialTapTargetSize: materialTapTargetSize,
      dragStartBehavior: dragStartBehavior,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      onFocusChange: onFocusChange,
      autofocus: autofocus,
      tileColor: tileColor,
      title: title,
      subtitle: subtitle,
      isThreeLine: isThreeLine,
      dense: dense,
      contentPadding: contentPadding,
      secondary: secondary,
      selected: selected,
      controlAffinity: controlAffinity,
      shape: shape,
      selectedTileColor: selectedTileColor,
      visualDensity: visualDensity,
      enableFeedback: enableFeedback,
      horizontalTitleGap: horizontalTitleGap,
      minVerticalPadding: minVerticalPadding,
      minLeadingWidth: minLeadingWidth,
      minTileHeight: minTileHeight,
      hoverColor: hoverColor,
      internalAddSemanticForOnTap: internalAddSemanticForOnTap,
      enabled: enabled,
      bind: bind,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"`; `null` for the unnamed one.
  final String? variant;

  /// Whether this switch is checked.
  final Value<bool>? value;

  /// Called when the user toggles the switch on or off.
  final Action? onChanged;

  /// The color of the thumb when the switch is on.
  final Color? activeThumbColor;

  /// The color of the track when the switch is on.
  final Color? activeTrackColor;

  /// The color of the thumb when the switch is off.
  final Color? inactiveThumbColor;

  /// The color of the track when the switch is off.
  final Color? inactiveTrackColor;

  /// An image on the thumb when the switch is on: a URL or an asset.
  final String? activeThumbImage;

  /// Runs when [activeThumbImage] fails to load; `event` is the error.
  final Action? onActiveThumbImageError;

  /// An image on the thumb when the switch is off: a URL or an asset.
  final String? inactiveThumbImage;

  /// Runs when [inactiveThumbImage] fails to load; `event` is the error.
  final Action? onInactiveThumbImageError;

  /// The color of this switch's thumb.
  final Value<Color>? thumbColor;

  /// The color of this switch's track.
  final Value<Color>? trackColor;

  /// The outline color of the track.
  final Value<Color>? trackOutlineColor;

  /// The icon to use on the thumb of this switch, by widget state
  /// (`ByState({.selected: Icons.check}, orElse: Icons.close)`, or `.all`
  /// for every state).
  final ByState<IconData>? thumbIcon;

  /// Defaults to `MaterialTapTargetSize.shrinkWrap`.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// When a drag starts: at the first touch or after the drag gesture
  /// wins.
  final DragStartBehavior? dragStartBehavior;

  /// The color for the switch's `Material`.
  final Value<Color>? overlayColor;

  /// If null, then the value of `SwitchThemeData.splashRadius` is used.
  final double? splashRadius;

  /// Runs when the tile takes or loses the focus; `event` is whether it
  /// has it.
  final Action? onFocusChange;

  /// Whether the tile takes the focus when it appears.
  final bool? autofocus;

  /// Whether the Cupertino switch of [SwitchListTile.adaptive] follows the
  /// `CupertinoTheme`.
  final bool? applyCupertinoTheme;

  /// The color of the tile when it is not selected.
  final Color? tileColor;

  /// The primary content of the list tile.
  final Widget? title;

  /// Additional content displayed below the title.
  final Widget? subtitle;

  /// Whether this list tile is intended to display three lines of text.
  final bool? isThreeLine;

  /// Whether this list tile is part of a vertically dense list.
  final bool? dense;

  /// The tile's internal padding.
  final EdgeInsets? contentPadding;

  /// A widget to display on the opposite side of the tile from the switch.
  final Widget? secondary;

  /// Whether to render icons and text in the `activeThumbColor`.
  final Value<bool>? selected;

  /// Where to place the control relative to the text.
  final ListTileControlAffinity? controlAffinity;

  /// The shape of the tile (`ShapeBorder`).
  final ShapeBorder? shape;

  /// If non-null, defines the background color when `selected` is true.
  final Color? selectedTileColor;

  /// Defines how compact the list tile's layout will be.
  final VisualDensity? visualDensity;

  /// Whether a tap gives acoustic or haptic feedback.
  final bool? enableFeedback;

  /// The gap between the titles and the leading or trailing widgets.
  final double? horizontalTitleGap;

  /// The least padding above and below the title and subtitle.
  final double? minVerticalPadding;

  /// The least width of the leading widget.
  final double? minLeadingWidth;

  /// The least height of the tile.
  final double? minTileHeight;

  /// The color for the tile's `Material` when a pointer is hovering over
  /// it.
  final Color? hoverColor;

  /// Whether to add button:true to the semantics if onTap is provided.
  final bool? internalAddSemanticForOnTap;

  /// A trama extra: whether the tile accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its `value`).
  final Ref<bool?>? bind;

  @override
  String get type => 'switchListTile';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..value('activeThumbColor', activeThumbColor)
    ..value('activeTrackColor', activeTrackColor)
    ..value('inactiveThumbColor', inactiveThumbColor)
    ..value('inactiveTrackColor', inactiveTrackColor)
    ..config('activeThumbImage', activeThumbImage)
    ..config('inactiveThumbImage', inactiveThumbImage)
    ..value('thumbColor', thumbColor)
    ..value('trackColor', trackColor)
    ..value('trackOutlineColor', trackOutlineColor)
    ..value('thumbIcon', thumbIcon)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('dragStartBehavior', dragStartBehavior)
    ..value('overlayColor', overlayColor)
    ..config('splashRadius', splashRadius)
    ..config('autofocus', autofocus)
    ..value('tileColor', tileColor)
    ..config('isThreeLine', isThreeLine)
    ..config('dense', dense)
    ..value('contentPadding', contentPadding)
    ..value('selected', selected)
    ..config('controlAffinity', controlAffinity)
    ..value('shape', shape)
    ..value('selectedTileColor', selectedTileColor)
    ..config('visualDensity', visualDensity)
    ..config('enableFeedback', enableFeedback)
    ..config('horizontalTitleGap', horizontalTitleGap)
    ..config('minVerticalPadding', minVerticalPadding)
    ..config('minLeadingWidth', minLeadingWidth)
    ..config('minTileHeight', minTileHeight)
    ..value('hoverColor', hoverColor)
    ..config('internalAddSemanticForOnTap', internalAddSemanticForOnTap)
    ..config('applyCupertinoTheme', applyCupertinoTheme)
    ..value('enabled', enabled)
    ..bind(bind)
    ..event('changed', onChanged)
    ..event('activeThumbImageError', onActiveThumbImageError)
    ..event('inactiveThumbImageError', onInactiveThumbImageError)
    ..event('focusChange', onFocusChange)
    ..slot('title', title)
    ..slot('subtitle', subtitle)
    ..slot('secondary', secondary);
}
