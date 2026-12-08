// Group (f) of the component split: form fields and selection. The
// builders of the group live here; their nodes in
// packages/trama/lib/src/nodes/forms.dart.

import 'dart:ui' show BoxHeightStyle, BoxWidthStyle;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show SchedulerPhase;
import 'package:flutter/services.dart'
    show MaxLengthEnforcement, TextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart'
    show buttonStyleOf, decorationFromJson, materialValuesOf;
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> formWidgets(TokenFallbacks tokens) => const [
  TramaComponent(t.Form.fromJson, FormBuilder()),
  TramaComponent(t.FormField.fromJson, FormFieldBuilder()),
  TramaComponent(t.RadioGroup.fromJson, RadioGroupBuilder()),
];

/// The components of this group drawn with Material.
List<TramaComponent> formMaterial() => const [
  TramaComponent(t.TextFormField.fromJson, TextFormFieldBuilder()),
  TramaComponent(t.TextField.fromJson, TextFieldBuilder()),
  TramaComponent(t.Checkbox.fromJson, CheckboxBuilder()),
  TramaComponent(t.CheckboxListTile.fromJson, CheckboxListTileBuilder()),
  TramaComponent(t.Radio.fromJson, RadioBuilder()),
  TramaComponent(t.RadioListTile.fromJson, RadioListTileBuilder()),
  TramaComponent(t.Slider.fromJson, SliderBuilder()),
  TramaComponent(t.Switch.fromJson, SwitchBuilder()),
  TramaComponent(t.SwitchListTile.fromJson, SwitchListTileBuilder()),
  TramaComponent(t.DropdownButton.fromJson, DropdownButtonBuilder()),
  TramaComponent(t.DropdownMenuItem.fromJson, DropdownMenuItemBuilder()),
  TramaComponent(t.DropdownMenu.fromJson, DropdownMenuBuilder()),
  TramaComponent(t.DropdownMenuEntry.fromJson, DropdownMenuEntryBuilder()),
  TramaComponent(
    t.DropdownButtonFormField.fromJson,
    DropdownButtonFormFieldBuilder(),
  ),
  TramaComponent(
    t.DropdownMenuFormField.fromJson,
    DropdownMenuFormFieldBuilder(),
  ),
  TramaComponent(t.CalendarDatePicker.fromJson, CalendarDatePickerBuilder()),
  TramaComponent(
    t.InputDatePickerFormField.fromJson,
    InputDatePickerFormFieldBuilder(),
  ),
];

/// The builder of `textFormField`: Flutter's `TextFormField`, with the
/// methods of its `FormFieldState` (`validate`, `save`, `reset` and
/// `clearError`) and of a text field (`requestFocus`, `unfocus`,
/// `animateTo` and `jumpTo`). With `bind`, the field shows what the state
/// holds and `reset` brings back the text it had when it appeared;
/// `validator` is an expression over the local `value`, the text, and the
/// `error` template draws the error with the local `errorText`.
final class TextFormFieldBuilder extends TramaBuilder<t.TextFormField> {
  /// The builder.
  const TextFormFieldBuilder();

  @override
  Widget build(BuildContext context, t.TextFormField node, TramaBuildScope s) {
    final binding = s.binding(node.bind);
    final key = s.keep('field', GlobalKey<FormFieldState<String>>.new);
    final (scroll, focusNode) = _textFocus(s, _formFieldMethods(key));
    final values = materialValuesOf(context);
    final input = _TextInput.formField(s, node, values);
    final bound = binding == null ? null : tramaString(binding.value);
    final initialValue = s.text(node.initialValue);
    final controller = s.keep(
      'controller',
      () => TextEditingController(text: bound ?? initialValue ?? ''),
      dispose: (controller) => controller.dispose(),
    );
    if (bound != null) _followBinding(key, bound);
    final changed = s.handlerWith(node.onChanged);
    final validator = s.lambda(node.validator);
    final error = s.template(node.errorBuilder);
    return TextFormField(
      key: key,
      controller: controller,
      focusNode: focusNode,
      forceErrorText: s.text(node.forceErrorText),
      decoration: _decoration(
        s,
        node.decoration,
        values,
        formField: true,
      ),
      keyboardType: input.keyboardType,
      textCapitalization: input.textCapitalization,
      textInputAction: input.textInputAction,
      style: input.style,
      strutStyle: input.strutStyle,
      textDirection: input.textDirection,
      textAlign: input.textAlign,
      textAlignVertical: input.textAlignVertical,
      autofocus: input.autofocus,
      readOnly: input.readOnly,
      showCursor: input.showCursor,
      obscuringCharacter: input.obscuringCharacter,
      obscureText: input.obscureText,
      autocorrect: input.autocorrect ?? true,
      smartDashesType: input.smartDashesType,
      smartQuotesType: input.smartQuotesType,
      enableSuggestions: input.enableSuggestions,
      maxLengthEnforcement: input.maxLengthEnforcement,
      maxLines: input.maxLines,
      minLines: input.minLines,
      expands: input.expands,
      maxLength: input.maxLength,
      onChanged: (text) {
        var shown = text;
        if (binding != null) {
          shown = tramaString(binding.set(text));
          final current = controller.value;
          if (shown != current.text) {
            controller.value = TextEditingValue(
              text: shown,
              selection: _keepFromEnd(current, shown),
            );
          }
        }
        changed?.call(shown);
      },
      onTap: input.onTap,
      onTapAlwaysCalled: input.onTapAlwaysCalled,
      onTapOutside: input.onTapOutside,
      onTapUpOutside: input.onTapUpOutside,
      onEditingComplete: input.onEditingComplete,
      onFieldSubmitted: s.handlerWith(node.onFieldSubmitted),
      onSaved: s.handlerWith(node.onSaved),
      validator: validator == null
          ? null
          : (value) {
              final answer = validator({'value': value ?? ''});
              return answer == null ? null : tramaString(answer);
            },
      errorBuilder: error == null
          ? null
          : (context, errorText) => error.build({'errorText': errorText}),
      inputFormatters: input.inputFormatters,
      enabled: input.enabled,
      ignorePointers: input.ignorePointers,
      cursorWidth: input.cursorWidth,
      cursorHeight: input.cursorHeight,
      cursorRadius: input.cursorRadius,
      cursorColor: input.cursorColor,
      cursorErrorColor: input.cursorErrorColor,
      keyboardAppearance: input.keyboardAppearance,
      scrollPadding: input.scrollPadding,
      enableInteractiveSelection: input.enableInteractiveSelection,
      selectAllOnFocus: input.selectAllOnFocus,
      scrollPhysics: input.scrollPhysics,
      autofillHints: input.autofillHints,
      autovalidateMode: s.enumOf(
        node.autovalidateMode,
        AutovalidateMode.values,
      ),
      scrollController: scroll,
      enableIMEPersonalizedLearning: input.enableIMEPersonalizedLearning,
      enableInlinePrediction: input.enableInlinePrediction,
      cursorOpacityAnimates: input.cursorOpacityAnimates,
      selectionHeightStyle: input.selectionHeightStyle,
      selectionWidthStyle: input.selectionWidthStyle,
      dragStartBehavior: input.dragStartBehavior,
      clipBehavior: input.clipBehavior,
      stylusHandwritingEnabled: input.stylusHandwritingEnabled,
      canRequestFocus: input.canRequestFocus,
      hintLocales: input.hintLocales,
    );
  }
}

/// The `ScrollController` and `FocusNode` of a text field node, kept while
/// it is on screen, with the methods `requestFocus`, `unfocus`,
/// `animateTo` and `jumpTo` exposed, plus the [more] methods of the node.
(ScrollController, FocusNode) _textFocus(
  TramaBuildScope s, [
  Map<String, NodeMethod> more = const {},
]) {
  final scroll = s.keep(
    'scroll',
    ScrollController.new,
    dispose: (controller) => controller.dispose(),
  );
  final focusNode = focusNodeOf(s, {
    'animateTo': (args) {
      if (!scroll.hasClients) return null;
      return scroll.animateTo(
        doubleOf(args['offset']) ?? 0,
        duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
        curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
      );
    },
    'jumpTo': (args) {
      if (scroll.hasClients) scroll.jumpTo(doubleOf(args['value']) ?? 0);
      return null;
    },
    ...more,
  });
  return (scroll, focusNode);
}

TextInputType? _keyboard(Object? name) => switch (name) {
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

TextAlignVertical? _textAlignVertical(Object? value) => switch (value) {
  'top' => TextAlignVertical.top,
  'center' => TextAlignVertical.center,
  'bottom' => TextAlignVertical.bottom,
  _ => null,
};

/// The props of a text field, read during the build of the node.
final class _TextInput {
  /// The props of a `textField` node.
  _TextInput.field(TramaBuildScope s, t.TextField node, TramaValues values)
    : this._(
        s,
        values,
        keyboardType: node.keyboardType,
        textInputAction: node.textInputAction,
        textCapitalization: node.textCapitalization,
        style: node.style,
        strutStyle: s.raw(node.strutStyle),
        textAlign: node.textAlign,
        textAlignVertical: node.textAlignVertical,
        textDirection: node.textDirection,
        readOnly: node.readOnly,
        showCursor: node.showCursor,
        autofocus: node.autofocus,
        obscuringCharacter: node.obscuringCharacter,
        obscureText: node.obscureText,
        autocorrect: node.autocorrect,
        smartDashesType: node.smartDashesType,
        smartQuotesType: node.smartQuotesType,
        enableSuggestions: node.enableSuggestions,
        expands: node.expands,
        maxLines: node.maxLines,
        minLines: node.minLines,
        maxLength: node.maxLength,
        maxLengthEnforcement: node.maxLengthEnforcement,
        inputFormatters: rawList(s, node.inputFormatters),
        enabled: node.enabled,
        ignorePointers: node.ignorePointers,
        cursorWidth: node.cursorWidth,
        cursorHeight: node.cursorHeight,
        cursorRadius: node.cursorRadius,
        cursorOpacityAnimates: node.cursorOpacityAnimates,
        cursorColor: node.cursorColor,
        cursorErrorColor: node.cursorErrorColor,
        selectionHeightStyle: node.selectionHeightStyle,
        selectionWidthStyle: node.selectionWidthStyle,
        keyboardAppearance: node.keyboardAppearance,
        scrollPadding: node.scrollPadding,
        dragStartBehavior: node.dragStartBehavior,
        enableInteractiveSelection: node.enableInteractiveSelection,
        selectAllOnFocus: node.selectAllOnFocus,
        onTapAlwaysCalled: node.onTapAlwaysCalled,
        scrollPhysics: node.scrollPhysics,
        autofillHints: node.autofillHints,
        clipBehavior: node.clipBehavior,
        stylusHandwritingEnabled: node.stylusHandwritingEnabled,
        enableIMEPersonalizedLearning: node.enableIMEPersonalizedLearning,
        enableInlinePrediction: node.enableInlinePrediction,
        canRequestFocus: node.canRequestFocus,
        hintLocales: node.hintLocales,
        onEditingComplete: node.onEditingComplete,
        onTap: node.onTap,
        onTapOutside: node.onTapOutside,
        onTapUpOutside: node.onTapUpOutside,
      );

  /// The props of a `textFormField` node.
  _TextInput.formField(
    TramaBuildScope s,
    t.TextFormField node,
    TramaValues values,
  ) : this._(
        s,
        values,
        keyboardType: node.keyboardType,
        textInputAction: node.textInputAction,
        textCapitalization: node.textCapitalization,
        style: node.style,
        strutStyle: s.raw(node.strutStyle),
        textAlign: node.textAlign,
        textAlignVertical: node.textAlignVertical,
        textDirection: node.textDirection,
        readOnly: node.readOnly,
        showCursor: node.showCursor,
        autofocus: node.autofocus,
        obscuringCharacter: node.obscuringCharacter,
        obscureText: node.obscureText,
        autocorrect: node.autocorrect,
        smartDashesType: node.smartDashesType,
        smartQuotesType: node.smartQuotesType,
        enableSuggestions: node.enableSuggestions,
        expands: node.expands,
        maxLines: node.maxLines,
        minLines: node.minLines,
        maxLength: node.maxLength,
        maxLengthEnforcement: node.maxLengthEnforcement,
        inputFormatters: rawList(s, node.inputFormatters),
        enabled: node.enabled,
        ignorePointers: node.ignorePointers,
        cursorWidth: node.cursorWidth,
        cursorHeight: node.cursorHeight,
        cursorRadius: node.cursorRadius,
        cursorOpacityAnimates: node.cursorOpacityAnimates,
        cursorColor: node.cursorColor,
        cursorErrorColor: node.cursorErrorColor,
        selectionHeightStyle: node.selectionHeightStyle,
        selectionWidthStyle: node.selectionWidthStyle,
        keyboardAppearance: node.keyboardAppearance,
        scrollPadding: node.scrollPadding,
        dragStartBehavior: node.dragStartBehavior,
        enableInteractiveSelection: node.enableInteractiveSelection,
        selectAllOnFocus: node.selectAllOnFocus,
        onTapAlwaysCalled: node.onTapAlwaysCalled,
        scrollPhysics: node.scrollPhysics,
        autofillHints: node.autofillHints,
        clipBehavior: node.clipBehavior,
        stylusHandwritingEnabled: node.stylusHandwritingEnabled,
        enableIMEPersonalizedLearning: node.enableIMEPersonalizedLearning,
        enableInlinePrediction: node.enableInlinePrediction,
        canRequestFocus: node.canRequestFocus,
        hintLocales: node.hintLocales,
        onEditingComplete: node.onEditingComplete,
        onTap: node.onTap,
        onTapOutside: node.onTapOutside,
        onTapUpOutside: node.onTapUpOutside,
      );

  _TextInput._(
    TramaBuildScope s,
    TramaValues values, {
    required t.TextInputType? keyboardType,
    required t.TextInputAction? textInputAction,
    required t.TextCapitalization? textCapitalization,
    required t.TextStyle? style,
    required Object? strutStyle,
    required t.TextAlign? textAlign,
    required String? textAlignVertical,
    required t.TextDirection? textDirection,
    required t.Value<bool>? readOnly,
    required bool? showCursor,
    required bool? autofocus,
    required String? obscuringCharacter,
    required t.Value<bool>? obscureText,
    required bool? autocorrect,
    required t.SmartDashesType? smartDashesType,
    required t.SmartQuotesType? smartQuotesType,
    required bool? enableSuggestions,
    required bool? expands,
    required int? maxLines,
    required int? minLines,
    required int? maxLength,
    required t.MaxLengthEnforcement? maxLengthEnforcement,
    required List<Object?>? inputFormatters,
    required t.Value<bool>? enabled,
    required bool? ignorePointers,
    required double? cursorWidth,
    required double? cursorHeight,
    required double? cursorRadius,
    required bool? cursorOpacityAnimates,
    required t.Color? cursorColor,
    required t.Color? cursorErrorColor,
    required t.BoxHeightStyle? selectionHeightStyle,
    required t.BoxWidthStyle? selectionWidthStyle,
    required t.Brightness? keyboardAppearance,
    required t.EdgeInsets? scrollPadding,
    required t.DragStartBehavior? dragStartBehavior,
    required bool? enableInteractiveSelection,
    required bool? selectAllOnFocus,
    required bool? onTapAlwaysCalled,
    required String? scrollPhysics,
    required List<String>? autofillHints,
    required t.Clip? clipBehavior,
    required bool? stylusHandwritingEnabled,
    required bool? enableIMEPersonalizedLearning,
    required bool? enableInlinePrediction,
    required bool? canRequestFocus,
    required List<String>? hintLocales,
    required t.Action? onEditingComplete,
    required t.Action? onTap,
    required t.Action? onTapOutside,
    required t.Action? onTapUpOutside,
  }) : keyboardType = _keyboard(s.raw(keyboardType)),
       textInputAction = s.enumOf(textInputAction, TextInputAction.values),
       textCapitalization =
           s.enumOf(textCapitalization, TextCapitalization.values) ??
           TextCapitalization.none,
       style = values.textStyle(s.raw(style)),
       strutStyle = TramaStyle.strutStyle(strutStyle),
       textAlign =
           s.enumOfValue(textAlign, TextAlign.values) ?? TextAlign.start,
       textAlignVertical = _textAlignVertical(textAlignVertical),
       textDirection = s.enumOf(textDirection, TextDirection.values),
       readOnly = s.watch(readOnly) ?? false,
       showCursor = showCursor,
       autofocus = autofocus ?? false,
       obscuringCharacter = switch (obscuringCharacter) {
         final String char when char.characters.length == 1 => char,
         _ => '•',
       },
       obscureText = s.watch(obscureText) ?? false,
       autocorrect = autocorrect,
       smartDashesType = s.enumOf(smartDashesType, SmartDashesType.values),
       smartQuotesType = s.enumOf(smartQuotesType, SmartQuotesType.values),
       enableSuggestions = enableSuggestions ?? true,
       expands = expands ?? false,
       maxLinesSet = maxLines != null,
       maxLinesValue = maxLines,
       minLines = minLines,
       maxLength = maxLength,
       maxLengthEnforcement = s.enumOf(
         maxLengthEnforcement,
         MaxLengthEnforcement.values,
       ),
       inputFormatters = TramaStyle.textInputFormatters(
         inputFormatters,
       ),
       enabled = s.watch(enabled),
       ignorePointers = ignorePointers,
       cursorWidth = cursorWidth ?? 2,
       cursorHeight = cursorHeight,
       cursorRadius = switch (cursorRadius) {
         final double radius => Radius.circular(radius),
         null => null,
       },
       cursorOpacityAnimates = cursorOpacityAnimates,
       cursorColor = values.color(s.raw(cursorColor)),
       cursorErrorColor = values.color(s.raw(cursorErrorColor)),
       selectionHeightStyle = s.enumOf(
         selectionHeightStyle,
         BoxHeightStyle.values,
       ),
       selectionWidthStyle = s.enumOf(
         selectionWidthStyle,
         BoxWidthStyle.values,
       ),
       keyboardAppearance = s.enumOf(keyboardAppearance, Brightness.values),
       scrollPadding =
           TramaStyle.insets(s.raw(scrollPadding)) ?? const EdgeInsets.all(20),
       dragStartBehavior =
           s.enumOf(dragStartBehavior, DragStartBehavior.values) ??
           DragStartBehavior.start,
       enableInteractiveSelection = enableInteractiveSelection,
       selectAllOnFocus = selectAllOnFocus,
       onTapAlwaysCalled = onTapAlwaysCalled ?? false,
       scrollPhysics = TramaStyle.scrollPhysics(scrollPhysics),
       autofillHints = autofillHints,
       clipBehavior = s.enumOf(clipBehavior, Clip.values) ?? Clip.hardEdge,
       stylusHandwritingEnabled = stylusHandwritingEnabled ?? true,
       enableIMEPersonalizedLearning = enableIMEPersonalizedLearning ?? true,
       enableInlinePrediction = enableInlinePrediction,
       canRequestFocus = canRequestFocus ?? true,
       hintLocales = hintLocales?.map(localeOf).whereType<Locale>().toList(),
       onEditingComplete = s.handler(onEditingComplete),
       onTap = s.handler(onTap),
       tapOutside = s.handlerWith(onTapOutside),
       tapUpOutside = s.handlerWith(onTapUpOutside);

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;
  final TextDirection? textDirection;
  final bool readOnly;
  final bool? showCursor;
  final bool autofocus;
  final String obscuringCharacter;
  final bool obscureText;
  final bool? autocorrect;
  final SmartDashesType? smartDashesType;
  final SmartQuotesType? smartQuotesType;
  final bool enableSuggestions;
  final bool expands;
  final bool maxLinesSet;
  final int? maxLinesValue;
  final int? minLines;
  final int? maxLength;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final List<TextInputFormatter>? inputFormatters;
  final bool? enabled;
  final bool? ignorePointers;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final bool? cursorOpacityAnimates;
  final Color? cursorColor;
  final Color? cursorErrorColor;
  final BoxHeightStyle? selectionHeightStyle;
  final BoxWidthStyle? selectionWidthStyle;
  final Brightness? keyboardAppearance;
  final EdgeInsets scrollPadding;
  final DragStartBehavior dragStartBehavior;
  final bool? enableInteractiveSelection;
  final bool? selectAllOnFocus;
  final bool onTapAlwaysCalled;
  final ScrollPhysics? scrollPhysics;
  final List<String>? autofillHints;
  final Clip clipBehavior;
  final bool stylusHandwritingEnabled;
  final bool enableIMEPersonalizedLearning;
  final bool? enableInlinePrediction;
  final bool canRequestFocus;
  final List<Locale>? hintLocales;
  final VoidCallback? onEditingComplete;
  final VoidCallback? onTap;
  final ValueChanged<Object?>? tapOutside;
  final ValueChanged<Object?>? tapUpOutside;

  /// The lines of the field: one when the text is obscured, as Flutter
  /// asks, and none (as many as fit) when it expands.
  int? get maxLines => obscureText
      ? 1
      : maxLinesSet
      ? maxLinesValue
      : (expands ? null : 1);

  TapRegionCallback? get onTapOutside {
    final tapOutside = this.tapOutside;
    return tapOutside == null
        ? null
        : (event) => tapOutside(gestureDetails(event));
  }

  TapRegionUpCallback? get onTapUpOutside {
    final tapUpOutside = this.tapUpOutside;
    return tapUpOutside == null
        ? null
        : (event) => tapUpOutside(gestureDetails(event));
  }
}

/// The selection of [old] moved to [text], at the same distance from the
/// end, for a text a `StateMiddleware` changed while it was typed.
TextSelection _keepFromEnd(TextEditingValue old, String text) {
  final selection = old.selection;
  if (!selection.isValid) return TextSelection.collapsed(offset: text.length);
  int place(int offset) =>
      (text.length - (old.text.length - offset)).clamp(0, text.length);
  return TextSelection(
    baseOffset: place(selection.baseOffset),
    extentOffset: place(selection.extentOffset),
  );
}

/// The builder of `form`: Flutter's `Form`, with the methods of its
/// `FormState` (`validate`, which gives whether every field is valid,
/// `save`, `reset` and `clearError`); `popInvokedWithResult` gets
/// `{"didPop": ..., "result": ...}`.
final class FormBuilder extends TramaBuilder<t.Form> {
  /// The builder.
  const FormBuilder();

  @override
  Widget build(BuildContext context, t.Form node, TramaBuildScope s) {
    final key = s.keep('form', GlobalKey<FormState>.new);
    s.expose({
      'validate': (_) {
        _flushPendingBuilds();
        return key.currentState?.validate() ?? false;
      },
      'save': (_) {
        key.currentState?.save();
        return null;
      },
      'reset': (_) {
        key.currentState?.reset();
        return null;
      },
      'clearError': (_) {
        key.currentState?.clearError();
        return null;
      },
    });
    final invoked = s.handlerWith(node.onPopInvokedWithResult);
    return Form(
      key: key,
      canPop: node.canPop,
      onPopInvokedWithResult: invoked == null
          ? null
          : (didPop, result) => invoked({'didPop': didPop, 'result': result}),
      onChanged: s.handler(node.onChanged),
      autovalidateMode: s.enumOf(
        node.autovalidateMode,
        AutovalidateMode.values,
      ),
      child: s.child(node.child) ?? const SizedBox.shrink(),
    );
  }
}

/// The builder of `formField`: Flutter's `FormField`, whose child is a
/// template with the local `field` (`value`, `errorText`, `hasError`,
/// `isValid` and `hasInteractedByUser` of its `FormFieldState`). With
/// `bind`, the value of the field is the state: a child bound to the same
/// path changes it, and `reset` brings back the value the field had when
/// it appeared. `didChange` sets the value, as in Flutter.
final class FormFieldBuilder extends TramaBuilder<t.FormField> {
  /// The builder.
  const FormFieldBuilder();

  @override
  Widget build(BuildContext context, t.FormField node, TramaBuildScope s) {
    final binding = s.binding(node.bind);
    final key = s.keep('field', GlobalKey<FormFieldState<Object?>>.new);
    final initial = s.keep('initial', () => (binding?.value,));
    final template = s.template(node.builder);
    final reset = s.handler(node.onReset);
    s.expose({
      ..._formFieldMethods(key),
      'didChange': (args) {
        final value = args['value'];
        key.currentState?.didChange(
          binding == null ? value : binding.set(value),
        );
        return null;
      },
    });
    if (binding != null) _followBinding(key, binding.value);
    return FormField<Object?>(
      key: key,
      initialValue: binding != null ? initial.$1 : node.initialValue,
      validator: _validator(s, node.validator),
      onSaved: s.handlerWith(node.onSaved),
      onReset: binding == null && reset == null
          ? null
          : () {
              binding?.set(key.currentState?.value);
              reset?.call();
            },
      forceErrorText: s.text(node.forceErrorText),
      enabled: s.watch(node.enabled) ?? true,
      autovalidateMode: s.enumOf(
        node.autovalidateMode,
        AutovalidateMode.values,
      ),
      builder: (field) =>
          template?.build({
            'field': {
              'value': field.value,
              'errorText': field.errorText,
              'hasError': field.hasError,
              'isValid': field.isValid,
              'hasInteractedByUser': field.hasInteractedByUser,
            },
          }) ??
          const SizedBox.shrink(),
    );
  }
}

/// The builder of `radioGroup`: the radios below it select a value, which
/// goes to the `bind` and to `changed`.
final class RadioGroupBuilder extends TramaBuilder<t.RadioGroup> {
  /// The builder.
  const RadioGroupBuilder();

  @override
  Widget build(BuildContext context, t.RadioGroup node, TramaBuildScope s) {
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onChanged);
    return RadioGroup<Object?>(
      groupValue: binding != null ? binding.value : s.raw(node.groupValue),
      onChanged: (value) {
        binding?.set(value);
        changed?.call(value);
      },
      child: s.child(node.child) ?? const SizedBox.shrink(),
    );
  }
}

/// The builder of `textField`: with `bind`, the field always shows what
/// the state holds; `requestFocus`, `unfocus`, `animateTo` and `jumpTo`
/// are its methods.
final class TextFieldBuilder extends TramaBuilder<t.TextField> {
  /// The builder.
  const TextFieldBuilder();

  @override
  Widget build(BuildContext context, t.TextField node, TramaBuildScope s) {
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onChanged);
    final (scroll, focusNode) = _textFocus(s);
    final values = materialValuesOf(context);
    final input = _TextInput.field(s, node, values);
    final decoration = _decoration(s, node.decoration, values);
    final onSubmitted = s.handlerWith(node.onSubmitted);
    return _BoundText(
      value: binding == null ? null : tramaString(binding.value),
      onChanged: (text) {
        final shown = binding == null ? text : tramaString(binding.set(text));
        changed?.call(shown);
        return shown;
      },
      builder: (controller, onChanged) => TextField(
        controller: controller,
        focusNode: focusNode,
        decoration: decoration,
        keyboardType: input.keyboardType,
        textInputAction: input.textInputAction,
        textCapitalization: input.textCapitalization,
        style: input.style,
        strutStyle: input.strutStyle,
        textAlign: input.textAlign,
        textAlignVertical: input.textAlignVertical,
        textDirection: input.textDirection,
        readOnly: input.readOnly,
        showCursor: input.showCursor,
        autofocus: input.autofocus,
        obscuringCharacter: input.obscuringCharacter,
        obscureText: input.obscureText,
        autocorrect: input.autocorrect,
        smartDashesType: input.smartDashesType,
        smartQuotesType: input.smartQuotesType,
        enableSuggestions: input.enableSuggestions,
        maxLines: input.maxLines,
        minLines: input.minLines,
        expands: input.expands,
        maxLength: input.maxLength,
        maxLengthEnforcement: input.maxLengthEnforcement,
        onChanged: onChanged,
        onEditingComplete: input.onEditingComplete,
        onSubmitted: onSubmitted,
        inputFormatters: input.inputFormatters,
        enabled: input.enabled,
        ignorePointers: input.ignorePointers,
        cursorWidth: input.cursorWidth,
        cursorHeight: input.cursorHeight,
        cursorRadius: input.cursorRadius,
        cursorOpacityAnimates: input.cursorOpacityAnimates,
        cursorColor: input.cursorColor,
        cursorErrorColor: input.cursorErrorColor,
        selectionHeightStyle: input.selectionHeightStyle,
        selectionWidthStyle: input.selectionWidthStyle,
        keyboardAppearance: input.keyboardAppearance,
        scrollPadding: input.scrollPadding,
        dragStartBehavior: input.dragStartBehavior,
        enableInteractiveSelection: input.enableInteractiveSelection,
        selectAllOnFocus: input.selectAllOnFocus,
        onTap: input.onTap,
        onTapAlwaysCalled: input.onTapAlwaysCalled,
        onTapOutside: input.onTapOutside,
        onTapUpOutside: input.onTapUpOutside,
        scrollController: scroll,
        scrollPhysics: input.scrollPhysics,
        autofillHints: input.autofillHints,
        clipBehavior: input.clipBehavior,
        stylusHandwritingEnabled: input.stylusHandwritingEnabled,
        enableIMEPersonalizedLearning: input.enableIMEPersonalizedLearning,
        enableInlinePrediction: input.enableInlinePrediction,
        canRequestFocus: input.canRequestFocus,
        hintLocales: input.hintLocales,
      ),
    );
  }
}

/// The builder of `checkbox`, with the variant `adaptive`
/// (`Checkbox.adaptive`: the Cupertino checkbox on iOS and macOS).
final class CheckboxBuilder extends TramaBuilder<t.Checkbox> {
  /// The builder.
  const CheckboxBuilder();

  @override
  Widget build(BuildContext context, t.Checkbox node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final tristate = node.tristate ?? false;
    final raw = _toggleValue(s, node.bind, node.value);
    final create = node.variant == 'adaptive'
        ? Checkbox.adaptive
        : Checkbox.new;
    return create(
      value: tristate && raw == null ? null : tramaTruthy(raw),
      tristate: tristate,
      onChanged: _onToggle(
        s,
        node.bind,
        node.onChanged,
        enabled: s.watch(node.enabled) ?? true,
        tristate: tristate,
      ),
      activeColor: values.color(s.raw(node.activeColor)),
      fillColor: _colorStates(s, values, node.fillColor),
      checkColor: values.color(s.raw(node.checkColor)),
      focusColor: values.color(s.raw(node.focusColor)),
      hoverColor: values.color(s.raw(node.hoverColor)),
      overlayColor: _colorStates(s, values, node.overlayColor),
      splashRadius: node.splashRadius,
      materialTapTargetSize: s.enumOf(
        node.materialTapTargetSize,
        MaterialTapTargetSize.values,
      ),
      visualDensity: _visualDensity(node.visualDensity?.name),
      focusNode: focusNodeOf(s),
      autofocus: node.autofocus ?? false,
      shape: values.shape(s.raw(node.shape)),
      side: values.borderSide(s.raw(node.side)),
      isError: s.watch(node.isError) ?? false,
      semanticLabel: s.text(node.semanticLabel),
      markInsets: TramaStyle.insets(s.raw(node.markInsets)),
    );
  }
}

/// The builder of `checkboxListTile`, with the variant `adaptive`
/// (`CheckboxListTile.adaptive`).
final class CheckboxListTileBuilder extends TramaBuilder<t.CheckboxListTile> {
  /// The builder.
  const CheckboxListTileBuilder();

  @override
  Widget build(
    BuildContext context,
    t.CheckboxListTile node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final tile = _TileParts(
      s,
      values,
      title: node.title,
      subtitle: node.subtitle,
      secondary: node.secondary,
      isThreeLine: node.isThreeLine,
      dense: node.dense,
      selected: node.selected,
      controlAffinity: node.controlAffinity,
      contentPadding: node.contentPadding,
      shape: s.raw(node.shape),
      tileColor: node.tileColor,
      selectedTileColor: node.selectedTileColor,
      visualDensity: node.visualDensity?.name,
      enableFeedback: node.enableFeedback,
      horizontalTitleGap: node.horizontalTitleGap,
      minVerticalPadding: node.minVerticalPadding,
      minLeadingWidth: node.minLeadingWidth,
      minTileHeight: node.minTileHeight,
      onFocusChange: node.onFocusChange,
      internalAddSemanticForOnTap: node.internalAddSemanticForOnTap,
    );
    final tristate = node.tristate ?? false;
    final enabled = s.watch(node.enabled);
    final raw = _toggleValue(s, node.bind, node.value);
    final create = node.variant == 'adaptive'
        ? CheckboxListTile.adaptive
        : CheckboxListTile.new;
    return create(
      value: tristate && raw == null ? null : tramaTruthy(raw),
      onChanged: _onToggle(
        s,
        node.bind,
        node.onChanged,
        enabled: enabled ?? true,
        tristate: tristate,
      ),
      activeColor: values.color(s.raw(node.activeColor)),
      fillColor: _colorStates(s, values, node.fillColor),
      checkColor: values.color(s.raw(node.checkColor)),
      hoverColor: values.color(s.raw(node.hoverColor)),
      overlayColor: _colorStates(s, values, node.overlayColor),
      splashRadius: node.splashRadius,
      materialTapTargetSize: s.enumOf(
        node.materialTapTargetSize,
        MaterialTapTargetSize.values,
      ),
      visualDensity: tile.visualDensity,
      focusNode: focusNodeOf(s),
      autofocus: node.autofocus ?? false,
      shape: tile.shape,
      side: values.borderSide(s.raw(node.side)),
      isError: s.watch(node.isError) ?? false,
      enabled: enabled,
      tileColor: tile.tileColor,
      title: tile.title,
      subtitle: tile.subtitle,
      isThreeLine: tile.isThreeLine,
      dense: tile.dense,
      secondary: tile.secondary,
      selected: tile.selected,
      controlAffinity: tile.controlAffinity,
      contentPadding: tile.contentPadding,
      tristate: tristate,
      checkboxShape: values.shape(s.raw(node.checkboxShape)),
      selectedTileColor: tile.selectedTileColor,
      onFocusChange: tile.onFocusChange,
      enableFeedback: tile.enableFeedback,
      horizontalTitleGap: tile.horizontalTitleGap,
      minVerticalPadding: tile.minVerticalPadding,
      minLeadingWidth: tile.minLeadingWidth,
      minTileHeight: tile.minTileHeight,
      checkboxSemanticLabel: s.text(node.checkboxSemanticLabel),
      checkboxScaleFactor: node.checkboxScaleFactor ?? 1,
      titleAlignment: s.enumOf(
        node.titleAlignment,
        ListTileTitleAlignment.values,
      ),
      internalAddSemanticForOnTap: tile.internalAddSemanticForOnTap,
    );
  }
}

/// The builder of `radio`, with the variant `adaptive` (`Radio.adaptive`,
/// with `useCupertinoCheckmarkStyle`): the `radioGroup` above it holds the
/// selected value and receives the new one.
final class RadioBuilder extends TramaBuilder<t.Radio> {
  /// The builder.
  const RadioBuilder();

  @override
  Widget build(BuildContext context, t.Radio node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final value = s.watch(node.value);
    final toggleable = node.toggleable ?? false;
    final activeColor = values.color(s.raw(node.activeColor));
    final fillColor = _colorStates(s, values, node.fillColor);
    final focusColor = values.color(s.raw(node.focusColor));
    final hoverColor = values.color(s.raw(node.hoverColor));
    final overlayColor = _colorStates(s, values, node.overlayColor);
    final splashRadius = node.splashRadius;
    final tapTargetSize = s.enumOf(
      node.materialTapTargetSize,
      MaterialTapTargetSize.values,
    );
    final visualDensity = _visualDensity(node.visualDensity?.name);
    final focusNode = focusNodeOf(s);
    final autofocus = node.autofocus ?? false;
    final enabled = s.watch(node.enabled);
    final backgroundColor = _colorStates(s, values, node.backgroundColor);
    final side = values.borderSide(s.raw(node.side));
    final innerRadius = _statesOf(s.raw(node.innerRadius), doubleOf);
    if (node.variant == 'adaptive') {
      return Radio<Object?>.adaptive(
        value: value,
        toggleable: toggleable,
        activeColor: activeColor,
        fillColor: fillColor,
        focusColor: focusColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        materialTapTargetSize: tapTargetSize,
        visualDensity: visualDensity,
        focusNode: focusNode,
        autofocus: autofocus,
        useCupertinoCheckmarkStyle: node.useCupertinoCheckmarkStyle ?? false,
        enabled: enabled,
        backgroundColor: backgroundColor,
        side: side,
        innerRadius: innerRadius,
      );
    }
    return Radio<Object?>(
      value: value,
      toggleable: toggleable,
      activeColor: activeColor,
      fillColor: fillColor,
      focusColor: focusColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      materialTapTargetSize: tapTargetSize,
      visualDensity: visualDensity,
      focusNode: focusNode,
      autofocus: autofocus,
      enabled: enabled,
      backgroundColor: backgroundColor,
      side: side,
      innerRadius: innerRadius,
    );
  }
}

/// The builder of `radioListTile`, with the variant `adaptive`
/// (`RadioListTile.adaptive`, with `useCupertinoCheckmarkStyle`): the
/// `radioGroup` above it holds the selected value and receives the new
/// one.
final class RadioListTileBuilder extends TramaBuilder<t.RadioListTile> {
  /// The builder.
  const RadioListTileBuilder();

  @override
  Widget build(BuildContext context, t.RadioListTile node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final tile = _TileParts(
      s,
      values,
      title: node.title,
      subtitle: node.subtitle,
      secondary: node.secondary,
      isThreeLine: node.isThreeLine,
      dense: node.dense,
      selected: node.selected,
      controlAffinity: node.controlAffinity,
      contentPadding: node.contentPadding,
      shape: s.raw(node.shape),
      tileColor: node.tileColor,
      selectedTileColor: node.selectedTileColor,
      visualDensity: node.visualDensity?.name,
      enableFeedback: node.enableFeedback,
      horizontalTitleGap: node.horizontalTitleGap,
      minVerticalPadding: node.minVerticalPadding,
      minLeadingWidth: node.minLeadingWidth,
      minTileHeight: node.minTileHeight,
      onFocusChange: node.onFocusChange,
      internalAddSemanticForOnTap: node.internalAddSemanticForOnTap,
    );
    final value = s.watch(node.value);
    final toggleable = node.toggleable ?? false;
    final activeColor = values.color(s.raw(node.activeColor));
    final fillColor = _colorStates(s, values, node.fillColor);
    final hoverColor = values.color(s.raw(node.hoverColor));
    final overlayColor = _colorStates(s, values, node.overlayColor);
    final splashRadius = node.splashRadius;
    final tapTargetSize = s.enumOf(
      node.materialTapTargetSize,
      MaterialTapTargetSize.values,
    );
    final autofocus = node.autofocus ?? false;
    final focusNode = focusNodeOf(s);
    final radioScaleFactor = node.radioScaleFactor ?? 1;
    final titleAlignment = s.enumOf(
      node.titleAlignment,
      ListTileTitleAlignment.values,
    );
    final enabled = s.watch(node.enabled);
    final radioBackgroundColor = _colorStates(
      s,
      values,
      node.radioBackgroundColor,
    );
    final radioSide = values.borderSide(s.raw(node.radioSide));
    final radioInnerRadius = _statesOf(
      s.raw(node.radioInnerRadius),
      doubleOf,
    );
    if (node.variant == 'adaptive') {
      return RadioListTile<Object?>.adaptive(
        value: value,
        toggleable: toggleable,
        activeColor: activeColor,
        fillColor: fillColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        materialTapTargetSize: tapTargetSize,
        title: tile.title,
        subtitle: tile.subtitle,
        isThreeLine: tile.isThreeLine,
        dense: tile.dense,
        secondary: tile.secondary,
        selected: tile.selected,
        controlAffinity: tile.controlAffinity,
        autofocus: autofocus,
        contentPadding: tile.contentPadding,
        shape: tile.shape,
        tileColor: tile.tileColor,
        selectedTileColor: tile.selectedTileColor,
        visualDensity: tile.visualDensity,
        focusNode: focusNode,
        onFocusChange: tile.onFocusChange,
        enableFeedback: tile.enableFeedback,
        horizontalTitleGap: tile.horizontalTitleGap,
        minVerticalPadding: tile.minVerticalPadding,
        minLeadingWidth: tile.minLeadingWidth,
        minTileHeight: tile.minTileHeight,
        radioScaleFactor: radioScaleFactor,
        titleAlignment: titleAlignment,
        enabled: enabled,
        internalAddSemanticForOnTap: tile.internalAddSemanticForOnTap,
        radioBackgroundColor: radioBackgroundColor,
        radioSide: radioSide,
        radioInnerRadius: radioInnerRadius,
        useCupertinoCheckmarkStyle: node.useCupertinoCheckmarkStyle ?? false,
      );
    }
    return RadioListTile<Object?>(
      value: value,
      toggleable: toggleable,
      activeColor: activeColor,
      fillColor: fillColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      materialTapTargetSize: tapTargetSize,
      title: tile.title,
      subtitle: tile.subtitle,
      isThreeLine: tile.isThreeLine,
      dense: tile.dense,
      secondary: tile.secondary,
      selected: tile.selected,
      controlAffinity: tile.controlAffinity,
      autofocus: autofocus,
      contentPadding: tile.contentPadding,
      shape: tile.shape,
      tileColor: tile.tileColor,
      selectedTileColor: tile.selectedTileColor,
      visualDensity: tile.visualDensity,
      focusNode: focusNode,
      onFocusChange: tile.onFocusChange,
      enableFeedback: tile.enableFeedback,
      horizontalTitleGap: tile.horizontalTitleGap,
      minVerticalPadding: tile.minVerticalPadding,
      minLeadingWidth: tile.minLeadingWidth,
      minTileHeight: tile.minTileHeight,
      radioScaleFactor: radioScaleFactor,
      titleAlignment: titleAlignment,
      enabled: enabled,
      internalAddSemanticForOnTap: tile.internalAddSemanticForOnTap,
      radioBackgroundColor: radioBackgroundColor,
      radioSide: radioSide,
      radioInnerRadius: radioInnerRadius,
    );
  }
}

/// The builder of `slider`, with the variant `adaptive` (`Slider.adaptive`,
/// without `padding`): with `bind`, the value comes from the state and
/// each change goes back there; `changeStart` and `changeEnd` get the
/// value too. `semanticFormatterCallback` is an expression over the local
/// `value`, the text a screen reader says.
final class SliderBuilder extends TramaBuilder<t.Slider> {
  /// The builder.
  const SliderBuilder();

  @override
  Widget build(BuildContext context, t.Slider node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onChanged);
    final enabled = s.watch(node.enabled) ?? true;
    final min = node.min ?? 0;
    final max = node.max ?? 1;
    final raw = _toggleValue(s, node.bind, node.value);
    final value = raw is num ? raw.toDouble().clamp(min, max) : min;
    final secondary = node.secondaryTrackValue;
    final formatter = s.lambda(node.semanticFormatterCallback);
    final onChanged = enabled
        ? (double next) {
            binding?.set(next);
            changed?.call(next);
          }
        : null;
    final semanticFormatterCallback = formatter == null
        ? null
        : (double value) => switch (formatter({'value': value})) {
            null => '$value',
            final Object text => tramaString(text),
          };
    final onChangeStart = s.handlerWith(node.onChangeStart);
    final onChangeEnd = s.handlerWith(node.onChangeEnd);
    final divisions = node.divisions;
    final label = s.text(node.label);
    final activeColor = values.color(s.raw(node.activeColor));
    final inactiveColor = values.color(s.raw(node.inactiveColor));
    final secondaryActiveColor = values.color(
      s.raw(node.secondaryActiveColor),
    );
    final thumbColor = values.color(s.raw(node.thumbColor));
    final overlayColor = _colorStates(s, values, node.overlayColor);
    final focusNode = focusNodeOf(s);
    final autofocus = node.autofocus ?? false;
    final allowedInteraction = s.enumOf(
      node.allowedInteraction,
      SliderInteraction.values,
    );
    final showValueIndicator = s.enumOf(
      node.showValueIndicator,
      ShowValueIndicator.values,
    );
    if (node.variant == 'adaptive') {
      return Slider.adaptive(
        value: value,
        secondaryTrackValue: secondary?.clamp(min, max),
        onChanged: onChanged,
        semanticFormatterCallback: semanticFormatterCallback,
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
        focusNode: focusNode,
        autofocus: autofocus,
        allowedInteraction: allowedInteraction,
        showValueIndicator: showValueIndicator,
      );
    }
    return Slider(
      value: value,
      secondaryTrackValue: secondary?.clamp(min, max),
      onChanged: onChanged,
      semanticFormatterCallback: semanticFormatterCallback,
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
      focusNode: focusNode,
      autofocus: autofocus,
      allowedInteraction: allowedInteraction,
      padding: TramaStyle.insets(s.raw(node.padding)),
      showValueIndicator: showValueIndicator,
    );
  }
}

/// The builder of `dropdownButton`: the `dropdownMenuItem` nodes of the
/// list slot `items` are the options; with `bind`, the chosen value comes
/// from the state and goes back there. A value that no item has shows the
/// `hint`.
final class DropdownButtonBuilder extends TramaBuilder<t.DropdownButton> {
  /// The builder.
  const DropdownButtonBuilder();

  @override
  Widget build(BuildContext context, t.DropdownButton node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onChanged);
    final enabled = s.watch(node.enabled) ?? true;
    final items = _dropdownItems(s, node.items);
    final raw = binding != null ? binding.value : s.watch(node.value);
    final matches = items.where((item) => item.value == raw).length == 1;
    final selected = _selectedItems(s, node.selectedItemBuilder);
    return DropdownButton<Object?>(
      items: items,
      selectedItemBuilder: selected.isEmpty ? null : (_) => selected,
      value: matches ? raw : null,
      hint: s.child(node.hint),
      disabledHint: s.child(node.disabledHint),
      onChanged: enabled
          ? (value) {
              binding?.set(value);
              changed?.call(value);
            }
          : null,
      onTap: s.handler(node.onTap),
      elevation: node.elevation ?? 8,
      style: values.textStyle(s.raw(node.style)),
      underline: s.child(node.underline),
      icon: s.child(node.icon),
      iconDisabledColor: values.color(s.raw(node.iconDisabledColor)),
      iconEnabledColor: values.color(s.raw(node.iconEnabledColor)),
      iconSize: node.iconSize ?? 24,
      isDense: node.isDense ?? false,
      isExpanded: node.isExpanded ?? false,
      itemHeight: node.itemHeight != null
          ? node.itemHeight
          : kMinInteractiveDimension,
      menuWidth: node.menuWidth,
      focusColor: values.color(s.raw(node.focusColor)),
      focusNode: focusNodeOf(s),
      autofocus: node.autofocus ?? false,
      dropdownColor: values.color(s.raw(node.dropdownColor)),
      menuMaxHeight: node.menuMaxHeight,
      enableFeedback: node.enableFeedback,
      alignment:
          TramaStyle.alignment(s.raw(node.alignment)) ??
          AlignmentDirectional.centerStart,
      borderRadius: _borderRadius(s.raw(node.borderRadius)),
      padding: TramaStyle.insets(s.raw(node.padding)),
      barrierDismissible: node.barrierDismissible ?? true,
    );
  }
}

/// The builder of `dropdownMenuItem`: its child; the `dropdownButton`
/// reads its `value`, `enabled`, `alignment` and `tap`.
final class DropdownMenuItemBuilder extends TramaBuilder<t.DropdownMenuItem> {
  /// The builder.
  const DropdownMenuItemBuilder();

  @override
  Widget build(
    BuildContext context,
    t.DropdownMenuItem node,
    TramaBuildScope s,
  ) => s.child(node.child) ?? const SizedBox.shrink();
}

/// The builder of `dropdownMenu`: the `dropdownMenuEntry` nodes of the
/// list slot `dropdownMenuEntries` are read as data; with `bind`, the
/// chosen value comes from the state and goes back there. `open` and
/// `close` open and close the menu. `filterCallback` and `searchCallback`
/// are expressions over the locals `entries` (the options as maps of
/// `value`, `label` and `enabled`) and `filter` or `query` (the text):
/// the first gives the options to show (or their values), the second the
/// index of the option to highlight.
final class DropdownMenuBuilder extends TramaBuilder<t.DropdownMenu> {
  /// The builder.
  const DropdownMenuBuilder();

  @override
  Widget build(BuildContext context, t.DropdownMenu node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final selected = s.handlerWith(node.onSelected);
    final menu = s.keep('menu', MenuController.new);
    final focusNode = focusNodeOf(s, _menuMethods(menu));
    final entries = _menuEntries(s, values, node.dropdownMenuEntries);
    final enableFilter = node.enableFilter ?? false;
    return DropdownMenu<Object?>(
      enabled: s.watch(node.enabled) ?? true,
      width: node.width,
      menuHeight: node.menuHeight,
      leadingIcon: s.child(node.leadingIcon),
      trailingIcon: s.child(node.trailingIcon),
      showTrailingIcon: node.showTrailingIcon ?? true,
      label: s.child(node.label),
      hintText: s.text(node.hintText),
      helperText: s.text(node.helperText),
      errorText: s.text(node.errorText),
      selectedTrailingIcon: s.child(node.selectedTrailingIcon),
      enableFilter: enableFilter,
      enableSearch: node.enableSearch ?? true,
      keyboardType: _keyboard(s.raw(node.keyboardType)),
      textStyle: values.textStyle(s.raw(node.textStyle)),
      textAlign:
          s.enumOfValue(node.textAlign, TextAlign.values) ?? TextAlign.start,
      inputDecorationTheme: _decorationTheme(
        values,
        s.raw(node.inputDecorationTheme),
      ),
      menuStyle: _menuStyle(values, s.raw(node.menuStyle)),
      initialSelection: binding != null
          ? binding.value
          : s.raw(node.initialSelection),
      onSelected: (value) {
        binding?.set(value);
        selected?.call(value);
      },
      focusNode: focusNode,
      requestFocusOnTap: node.requestFocusOnTap,
      selectOnly: node.selectOnly ?? false,
      expandedInsets: TramaStyle.insets(s.raw(node.expandedInsets)),
      filterCallback: _filterCallback(s, node.filterCallback, enableFilter),
      searchCallback: _searchCallback(s, node.searchCallback),
      alignmentOffset: TramaStyle.offset(node.alignmentOffset),
      dropdownMenuEntries: entries,
      inputFormatters: TramaStyle.textInputFormatters(
        rawList(s, node.inputFormatters),
      ),
      closeBehavior:
          s.enumOf(node.closeBehavior, DropdownMenuCloseBehavior.values) ??
          DropdownMenuCloseBehavior.all,
      maxLines: node.maxLines ?? 1,
      textInputAction: s.enumOf(node.textInputAction, TextInputAction.values),
      cursorHeight: node.cursorHeight,
      menuController: menu,
      scrollPadding:
          TramaStyle.insets(s.raw(node.scrollPadding)) ??
          const EdgeInsets.all(20),
    );
  }
}

/// The builder of `dropdownMenuEntry` out of a `dropdownMenu`, which reads
/// it as data: its label.
final class DropdownMenuEntryBuilder extends TramaBuilder<t.DropdownMenuEntry> {
  /// The builder.
  const DropdownMenuEntryBuilder();

  @override
  Widget build(
    BuildContext context,
    t.DropdownMenuEntry node,
    TramaBuildScope s,
  ) => s.child(node.labelWidget) ?? Text(s.text(node.label) ?? '');
}

/// The builder of `dropdownButtonFormField`: Flutter's
/// `DropdownButtonFormField` with the `dropdownMenuItem` nodes of the list
/// slot `items` and the methods of its `FormFieldState`. With `bind`, the
/// chosen value comes from the state and goes back there, and `reset`
/// brings back the value it had when it appeared.
final class DropdownButtonFormFieldBuilder
    extends TramaBuilder<t.DropdownButtonFormField> {
  /// The builder.
  const DropdownButtonFormFieldBuilder();

  @override
  Widget build(
    BuildContext context,
    t.DropdownButtonFormField node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final key = s.keep('field', GlobalKey<FormFieldState<Object?>>.new);
    final focusNode = focusNodeOf(s, _formFieldMethods(key));
    final changed = s.handlerWith(node.onChanged);
    final items = _dropdownItems(s, node.items);
    final selected = _selectedItems(s, node.selectedItemBuilder);
    if (binding != null) _followBinding(key, binding.value);
    final error = s.template(node.errorBuilder);
    return DropdownButtonFormField<Object?>(
      key: key,
      items: items,
      selectedItemBuilder: selected.isEmpty ? null : (_) => selected,
      initialValue: binding != null
          ? _initial(s, binding).$1
          : node.initialValue,
      hint: s.child(node.hint),
      disabledHint: s.child(node.disabledHint),
      onChanged: (value) {
        binding?.set(value);
        changed?.call(value);
      },
      onTap: s.handler(node.onTap),
      elevation: node.elevation ?? 8,
      style: values.textStyle(s.raw(node.style)),
      icon: s.child(node.icon),
      iconDisabledColor: values.color(s.raw(node.iconDisabledColor)),
      iconEnabledColor: values.color(s.raw(node.iconEnabledColor)),
      iconSize: node.iconSize ?? 24,
      isDense: node.isDense ?? true,
      isExpanded: node.isExpanded ?? false,
      itemHeight: node.itemHeight,
      focusColor: values.color(s.raw(node.focusColor)),
      focusNode: focusNode,
      autofocus: node.autofocus ?? false,
      dropdownColor: values.color(s.raw(node.dropdownColor)),
      decoration: _decoration(s, node.decoration, values, formField: true),
      onSaved: s.handlerWith(node.onSaved),
      validator: _validator(s, node.validator),
      errorBuilder: error == null
          ? null
          : (context, errorText) => error.build({'errorText': errorText}),
      forceErrorText: s.text(node.forceErrorText),
      enabled: s.watch(node.enabled),
      autovalidateMode: s.enumOf(
        node.autovalidateMode,
        AutovalidateMode.values,
      ),
      menuMaxHeight: node.menuMaxHeight,
      enableFeedback: node.enableFeedback,
      alignment:
          TramaStyle.alignment(s.raw(node.alignment)) ??
          AlignmentDirectional.centerStart,
      borderRadius: _borderRadius(s.raw(node.borderRadius)),
      padding: TramaStyle.insets(s.raw(node.padding)),
      barrierDismissible: node.barrierDismissible ?? true,
      isVerticallyExpanded: node.isVerticallyExpanded ?? false,
    );
  }
}

/// The builder of `dropdownMenuFormField`: Flutter's
/// `DropdownMenuFormField` with the `dropdownMenuEntry` nodes of the list
/// slot `dropdownMenuEntries`, the methods `open` and `close` and those of
/// its `FormFieldState`. With `bind`, the chosen value comes from the
/// state and goes back there, and `reset` brings back the value it had
/// when it appeared.
final class DropdownMenuFormFieldBuilder
    extends TramaBuilder<t.DropdownMenuFormField> {
  /// The builder.
  const DropdownMenuFormFieldBuilder();

  @override
  Widget build(
    BuildContext context,
    t.DropdownMenuFormField node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final selected = s.handlerWith(node.onSelected);
    final key = s.keep('field', GlobalKey<FormFieldState<Object?>>.new);
    final menu = s.keep('menu', MenuController.new);
    final focusNode = focusNodeOf(s, {
      ..._menuMethods(menu),
      ..._formFieldMethods(key),
    });
    final enableFilter = node.enableFilter ?? false;
    if (binding != null) _followBinding(key, binding.value);
    final error = s.template(node.errorBuilder);
    return DropdownMenuFormField<Object?>(
      key: key,
      enabled: s.watch(node.enabled) ?? true,
      width: node.width,
      menuHeight: node.menuHeight,
      leadingIcon: s.child(node.leadingIcon),
      trailingIcon: s.child(node.trailingIcon),
      showTrailingIcon: node.showTrailingIcon ?? true,
      label: s.child(node.label),
      hintText: s.text(node.hintText),
      helperText: s.text(node.helperText),
      selectedTrailingIcon: s.child(node.selectedTrailingIcon),
      enableFilter: enableFilter,
      enableSearch: node.enableSearch ?? true,
      keyboardType: _keyboard(s.raw(node.keyboardType)),
      scrollPadding:
          TramaStyle.insets(s.raw(node.scrollPadding)) ??
          const EdgeInsets.all(20),
      textStyle: values.textStyle(s.raw(node.textStyle)),
      textAlign:
          s.enumOfValue(node.textAlign, TextAlign.values) ?? TextAlign.start,
      inputDecorationTheme: _decorationTheme(
        values,
        s.raw(node.inputDecorationTheme),
      ),
      menuStyle: _menuStyle(values, s.raw(node.menuStyle)),
      initialSelection: binding != null
          ? _initial(s, binding).$1
          : s.raw(node.initialSelection),
      onSelected: (value) {
        binding?.set(value);
        selected?.call(value);
      },
      focusNode: focusNode,
      requestFocusOnTap: node.requestFocusOnTap,
      selectOnly: node.selectOnly ?? false,
      expandedInsets: TramaStyle.insets(s.raw(node.expandedInsets)),
      alignmentOffset: TramaStyle.offset(node.alignmentOffset),
      filterCallback: _filterCallback(s, node.filterCallback, enableFilter),
      searchCallback: _searchCallback(s, node.searchCallback),
      dropdownMenuEntries: _menuEntries(s, values, node.dropdownMenuEntries),
      inputFormatters: TramaStyle.textInputFormatters(
        rawList(s, node.inputFormatters),
      ),
      closeBehavior:
          s.enumOf(node.closeBehavior, DropdownMenuCloseBehavior.values) ??
          DropdownMenuCloseBehavior.all,
      maxLines: node.maxLines ?? 1,
      textInputAction: s.enumOf(node.textInputAction, TextInputAction.values),
      cursorHeight: node.cursorHeight,
      menuController: menu,
      onSaved: s.handlerWith(node.onSaved),
      autovalidateMode:
          s.enumOf(node.autovalidateMode, AutovalidateMode.values) ??
          AutovalidateMode.disabled,
      validator: _validator(s, node.validator),
      forceErrorText: s.text(node.forceErrorText),
      errorBuilder: error == null
          ? null
          : (context, errorText) => error.build({'errorText': errorText}),
    );
  }
}

/// The builder of `calendarDatePicker`: dates are ISO 8601 text; with
/// `bind`, the chosen day comes from the state and goes back there as
/// `2026-12-04`. The `day` and `weekday` slots are templates with the
/// local `details` (`{"day": "2026-12-04", "states": ["selected"]}` and
/// `{"weekday": 1}`); `builderChild` is the default widget of the picker.
/// `selectableDayPredicate` is an expression over the local `day`; an
/// initial day it refuses is not selected.
final class CalendarDatePickerBuilder
    extends TramaBuilder<t.CalendarDatePicker> {
  /// The builder.
  const CalendarDatePickerBuilder();

  @override
  Widget build(
    BuildContext context,
    t.CalendarDatePicker node,
    TramaBuildScope s,
  ) {
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onDateChanged);
    final monthChanged = s.handlerWith(node.onDisplayedMonthChanged);
    final first = TramaStyle.dateTime(node.firstDate) ?? DateTime(1900);
    final last = TramaStyle.dateTime(node.lastDate) ?? DateTime(2100);
    final initial = TramaStyle.dateTime(
      binding != null ? binding.value : node.initialDate,
    );
    final day = s.template(node.dayBuilder);
    final weekday = s.template(node.weekdayBuilder);
    final predicate = _dayPredicate(s, node.selectableDayPredicate);
    final shown = initial == null
        ? null
        : initial.isBefore(first)
        ? first
        : initial.isAfter(last)
        ? last
        : initial;
    return CalendarDatePicker(
      initialDate: shown != null && (predicate == null || predicate(shown))
          ? shown
          : null,
      firstDate: first,
      lastDate: last,
      currentDate: TramaStyle.dateTime(node.currentDate),
      onDateChanged: (date) {
        final iso = TramaStyle.isoDate(date);
        binding?.set(iso);
        changed?.call(iso);
      },
      onDisplayedMonthChanged: monthChanged == null
          ? null
          : (month) => monthChanged(TramaStyle.isoDate(month)),
      initialCalendarMode:
          s.enumOf(node.initialCalendarMode, DatePickerMode.values) ??
          DatePickerMode.day,
      selectableDayPredicate: predicate,
      dayBuilder: day == null
          ? null
          : (context, details) => day.build({
              'details': {
                'day': TramaStyle.isoDate(details.day),
                'states': [for (final state in details.states) state.name],
              },
            }, details.child),
      weekdayBuilder: weekday == null
          ? null
          : (context, details) => weekday.build({
              'details': {'weekday': details.weekday},
            }, details.child),
    );
  }
}

/// The builder of `inputDatePickerFormField`: Flutter's
/// `InputDatePickerFormField`, which checks the typed date against
/// `firstDate`, `lastDate` and `selectableDayPredicate` (an expression over
/// the local `day`, ISO 8601 text). With `bind`, the field shows the day
/// the state holds (ISO 8601 text) and the state gets the typed day when
/// the field is submitted or the form is saved.
final class InputDatePickerFormFieldBuilder
    extends TramaBuilder<t.InputDatePickerFormField> {
  /// The builder.
  const InputDatePickerFormFieldBuilder();

  @override
  Widget build(
    BuildContext context,
    t.InputDatePickerFormField node,
    TramaBuildScope s,
  ) {
    final binding = s.binding(node.bind);
    final first = TramaStyle.dateTime(node.firstDate) ?? DateTime(1900);
    final last = TramaStyle.dateTime(node.lastDate) ?? DateTime(2100);
    final initial = TramaStyle.dateTime(
      binding != null ? binding.value : node.initialDate,
    );
    final predicate = _dayPredicate(s, node.selectableDayPredicate);
    final day = initial == null
        ? null
        : DateTime(initial.year, initial.month, initial.day);
    final inRange =
        day != null &&
        !day.isBefore(DateTime(first.year, first.month, first.day)) &&
        !day.isAfter(DateTime(last.year, last.month, last.day)) &&
        (predicate == null || predicate(day));
    ValueChanged<DateTime>? write(t.Action? event) {
      final handler = s.handlerWith(event);
      if (binding == null && handler == null) return null;
      return (date) {
        final iso = TramaStyle.isoDate(date);
        binding?.set(iso);
        handler?.call(iso);
      };
    }

    return InputDatePickerFormField(
      initialDate: inRange ? day : null,
      firstDate: first,
      lastDate: last.isBefore(first) ? first : last,
      onDateSubmitted: write(node.onDateSubmitted),
      onDateSaved: write(node.onDateSaved),
      selectableDayPredicate: predicate,
      errorFormatText: s.text(node.errorFormatText),
      errorInvalidText: s.text(node.errorInvalidText),
      fieldHintText: s.text(node.fieldHintText),
      fieldLabelText: s.text(node.fieldLabelText),
      keyboardType: _keyboard(s.raw(node.keyboardType)),
      autofocus: node.autofocus ?? false,
      acceptEmptyDate: node.acceptEmptyDate ?? false,
      focusNode: focusNodeOf(s),
    );
  }
}

/// The `selectableDayPredicate` of a date picker: its expression over the
/// local `day` (ISO 8601 text), or `null` when the node has none.
SelectableDayPredicate? _dayPredicate(TramaBuildScope s, Function? function) {
  final selectable = s.lambda(function);
  if (selectable == null) return null;
  return (date) => tramaTruthy(selectable({'day': TramaStyle.isoDate(date)}));
}

/// The validator of a form field: its expression over the local `value`,
/// whose answer is the error text, or `null` when the value is valid.
/// `null` when the node has no `validator`.
FormFieldValidator<Object?>? _validator(
  TramaBuildScope s,
  Function? function,
) {
  final validator = s.lambda(function);
  if (validator == null) return null;
  return (value) {
    final answer = validator({'value': value});
    return answer == null ? null : tramaString(answer);
  };
}

/// The value a field bound with `bind` had when it appeared, which `reset`
/// brings back; kept while the node is on screen.
(Object?,) _initial(TramaBuildScope s, TramaBinding binding) =>
    s.keep('initial', () => (binding.value,));

/// The decoration of a text field or a form field, with the widget slots
/// of the node; for a form field ([formField]) the `error` slot is its
/// error template (`errorBuilder`), not a widget always shown.
InputDecoration _decoration(
  TramaBuildScope s,
  t.InputDecoration? decoration,
  TramaValues values, {
  bool formField = false,
}) {
  final json = s.raw(decoration);
  return decorationFromJson(
    json is Map
        ? {for (final MapEntry(:key, :value) in json.entries) '$key': value}
        : const {},
    values,
    (name) =>
        formField && name == 'error' ? null : s.child(decoration?.slots[name]),
  );
}

/// The builder of `switch`, with the variant `adaptive` (`Switch.adaptive`,
/// with `applyCupertinoTheme`) and the methods `requestFocus` and
/// `unfocus`; `thumbIcon` is an icon or a map by state of icons.
final class SwitchBuilder extends TramaBuilder<t.Switch> {
  /// The builder.
  const SwitchBuilder();

  @override
  Widget build(BuildContext context, t.Switch node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final parts = _SwitchParts(
      s,
      values,
      value: node.value,
      bind: node.bind,
      onChanged: node.onChanged,
      enabled: node.enabled,
      activeThumbImage: node.activeThumbImage,
      onActiveThumbImageError: node.onActiveThumbImageError,
      inactiveThumbImage: node.inactiveThumbImage,
      onInactiveThumbImageError: node.onInactiveThumbImageError,
      thumbIcon: s.raw(node.thumbIcon),
    );
    final value = parts.value;
    final onChanged = parts.onChanged;
    final activeThumbColor = values.color(s.raw(node.activeThumbColor));
    final activeTrackColor = values.color(s.raw(node.activeTrackColor));
    final inactiveThumbColor = values.color(s.raw(node.inactiveThumbColor));
    final inactiveTrackColor = values.color(s.raw(node.inactiveTrackColor));
    final thumbColor = _colorStates(s, values, node.thumbColor);
    final trackColor = _colorStates(s, values, node.trackColor);
    final trackOutlineColor = _colorStates(s, values, node.trackOutlineColor);
    final trackOutlineWidth = _statesOf(
      s.raw(node.trackOutlineWidth),
      doubleOf,
    );
    final materialTapTargetSize = s.enumOf(
      node.materialTapTargetSize,
      MaterialTapTargetSize.values,
    );
    final dragStartBehavior =
        s.enumOf(node.dragStartBehavior, DragStartBehavior.values) ??
        DragStartBehavior.start;
    final focusColor = values.color(s.raw(node.focusColor));
    final hoverColor = values.color(s.raw(node.hoverColor));
    final overlayColor = _colorStates(s, values, node.overlayColor);
    final splashRadius = node.splashRadius;
    final focusNode = focusNodeOf(s);
    final onFocusChange = s.handlerWith(node.onFocusChange);
    final autofocus = node.autofocus ?? false;
    final padding = TramaStyle.insets(s.raw(node.padding));
    if (node.variant == 'adaptive') {
      return Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: activeThumbColor,
        activeTrackColor: activeTrackColor,
        inactiveThumbColor: inactiveThumbColor,
        inactiveTrackColor: inactiveTrackColor,
        activeThumbImage: parts.activeThumbImage,
        onActiveThumbImageError: parts.onActiveThumbImageError,
        inactiveThumbImage: parts.inactiveThumbImage,
        onInactiveThumbImageError: parts.onInactiveThumbImageError,
        thumbColor: thumbColor,
        trackColor: trackColor,
        trackOutlineColor: trackOutlineColor,
        trackOutlineWidth: trackOutlineWidth,
        thumbIcon: parts.thumbIcon,
        materialTapTargetSize: materialTapTargetSize,
        dragStartBehavior: dragStartBehavior,
        focusColor: focusColor,
        hoverColor: hoverColor,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        focusNode: focusNode,
        onFocusChange: onFocusChange,
        autofocus: autofocus,
        padding: padding,
        applyCupertinoTheme: node.applyCupertinoTheme,
      );
    }
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: activeThumbColor,
      activeTrackColor: activeTrackColor,
      inactiveThumbColor: inactiveThumbColor,
      inactiveTrackColor: inactiveTrackColor,
      activeThumbImage: parts.activeThumbImage,
      onActiveThumbImageError: parts.onActiveThumbImageError,
      inactiveThumbImage: parts.inactiveThumbImage,
      onInactiveThumbImageError: parts.onInactiveThumbImageError,
      thumbColor: thumbColor,
      trackColor: trackColor,
      trackOutlineColor: trackOutlineColor,
      trackOutlineWidth: trackOutlineWidth,
      thumbIcon: parts.thumbIcon,
      materialTapTargetSize: materialTapTargetSize,
      dragStartBehavior: dragStartBehavior,
      focusColor: focusColor,
      hoverColor: hoverColor,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      focusNode: focusNode,
      onFocusChange: onFocusChange,
      autofocus: autofocus,
      padding: padding,
    );
  }
}

/// The builder of `switchListTile`, with the variant `adaptive`
/// (`SwitchListTile.adaptive`, with `applyCupertinoTheme`) and the methods
/// `requestFocus` and `unfocus`.
final class SwitchListTileBuilder extends TramaBuilder<t.SwitchListTile> {
  /// The builder.
  const SwitchListTileBuilder();

  @override
  Widget build(BuildContext context, t.SwitchListTile node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final parts = _SwitchParts(
      s,
      values,
      value: node.value,
      bind: node.bind,
      onChanged: node.onChanged,
      enabled: node.enabled,
      activeThumbImage: node.activeThumbImage,
      onActiveThumbImageError: node.onActiveThumbImageError,
      inactiveThumbImage: node.inactiveThumbImage,
      onInactiveThumbImageError: node.onInactiveThumbImageError,
      thumbIcon: s.raw(node.thumbIcon),
    );
    final tile = _TileParts(
      s,
      values,
      title: node.title,
      subtitle: node.subtitle,
      secondary: node.secondary,
      isThreeLine: node.isThreeLine,
      dense: node.dense,
      selected: node.selected,
      controlAffinity: node.controlAffinity,
      contentPadding: node.contentPadding,
      shape: s.raw(node.shape),
      tileColor: node.tileColor,
      selectedTileColor: node.selectedTileColor,
      visualDensity: node.visualDensity?.name,
      enableFeedback: node.enableFeedback,
      horizontalTitleGap: node.horizontalTitleGap,
      minVerticalPadding: node.minVerticalPadding,
      minLeadingWidth: node.minLeadingWidth,
      minTileHeight: node.minTileHeight,
      onFocusChange: node.onFocusChange,
      internalAddSemanticForOnTap: node.internalAddSemanticForOnTap,
    );
    final activeThumbColor = values.color(s.raw(node.activeThumbColor));
    final activeTrackColor = values.color(s.raw(node.activeTrackColor));
    final inactiveThumbColor = values.color(s.raw(node.inactiveThumbColor));
    final inactiveTrackColor = values.color(s.raw(node.inactiveTrackColor));
    final thumbColor = _colorStates(s, values, node.thumbColor);
    final trackColor = _colorStates(s, values, node.trackColor);
    final trackOutlineColor = _colorStates(s, values, node.trackOutlineColor);
    final materialTapTargetSize = s.enumOf(
      node.materialTapTargetSize,
      MaterialTapTargetSize.values,
    );
    final dragStartBehavior =
        s.enumOf(node.dragStartBehavior, DragStartBehavior.values) ??
        DragStartBehavior.start;
    final overlayColor = _colorStates(s, values, node.overlayColor);
    final splashRadius = node.splashRadius;
    final focusNode = focusNodeOf(s);
    final autofocus = node.autofocus ?? false;
    final hoverColor = values.color(s.raw(node.hoverColor));
    if (node.variant == 'adaptive') {
      return SwitchListTile.adaptive(
        value: parts.value,
        onChanged: parts.onChanged,
        activeThumbColor: activeThumbColor,
        activeTrackColor: activeTrackColor,
        inactiveThumbColor: inactiveThumbColor,
        inactiveTrackColor: inactiveTrackColor,
        activeThumbImage: parts.activeThumbImage,
        onActiveThumbImageError: parts.onActiveThumbImageError,
        inactiveThumbImage: parts.inactiveThumbImage,
        onInactiveThumbImageError: parts.onInactiveThumbImageError,
        thumbColor: thumbColor,
        trackColor: trackColor,
        trackOutlineColor: trackOutlineColor,
        thumbIcon: parts.thumbIcon,
        materialTapTargetSize: materialTapTargetSize,
        dragStartBehavior: dragStartBehavior,
        overlayColor: overlayColor,
        splashRadius: splashRadius,
        focusNode: focusNode,
        onFocusChange: tile.onFocusChange,
        autofocus: autofocus,
        applyCupertinoTheme: node.applyCupertinoTheme,
        tileColor: tile.tileColor,
        title: tile.title,
        subtitle: tile.subtitle,
        isThreeLine: tile.isThreeLine,
        dense: tile.dense,
        contentPadding: tile.contentPadding,
        secondary: tile.secondary,
        selected: tile.selected,
        controlAffinity: tile.controlAffinity,
        shape: tile.shape,
        selectedTileColor: tile.selectedTileColor,
        visualDensity: tile.visualDensity,
        enableFeedback: tile.enableFeedback,
        horizontalTitleGap: tile.horizontalTitleGap,
        minVerticalPadding: tile.minVerticalPadding,
        minLeadingWidth: tile.minLeadingWidth,
        minTileHeight: tile.minTileHeight,
        hoverColor: hoverColor,
        internalAddSemanticForOnTap: tile.internalAddSemanticForOnTap,
      );
    }
    return SwitchListTile(
      value: parts.value,
      onChanged: parts.onChanged,
      activeThumbColor: activeThumbColor,
      activeTrackColor: activeTrackColor,
      inactiveThumbColor: inactiveThumbColor,
      inactiveTrackColor: inactiveTrackColor,
      activeThumbImage: parts.activeThumbImage,
      onActiveThumbImageError: parts.onActiveThumbImageError,
      inactiveThumbImage: parts.inactiveThumbImage,
      onInactiveThumbImageError: parts.onInactiveThumbImageError,
      thumbColor: thumbColor,
      trackColor: trackColor,
      trackOutlineColor: trackOutlineColor,
      thumbIcon: parts.thumbIcon,
      materialTapTargetSize: materialTapTargetSize,
      dragStartBehavior: dragStartBehavior,
      overlayColor: overlayColor,
      splashRadius: splashRadius,
      focusNode: focusNode,
      onFocusChange: tile.onFocusChange,
      autofocus: autofocus,
      tileColor: tile.tileColor,
      title: tile.title,
      subtitle: tile.subtitle,
      isThreeLine: tile.isThreeLine,
      dense: tile.dense,
      contentPadding: tile.contentPadding,
      secondary: tile.secondary,
      selected: tile.selected,
      controlAffinity: tile.controlAffinity,
      shape: tile.shape,
      selectedTileColor: tile.selectedTileColor,
      visualDensity: tile.visualDensity,
      enableFeedback: tile.enableFeedback,
      horizontalTitleGap: tile.horizontalTitleGap,
      minVerticalPadding: tile.minVerticalPadding,
      minLeadingWidth: tile.minLeadingWidth,
      minTileHeight: tile.minTileHeight,
      hoverColor: hoverColor,
      internalAddSemanticForOnTap: tile.internalAddSemanticForOnTap,
    );
  }
}

/// What the switches share, read during the build of the node: the value
/// (the `bind`, or the prop `value`), `onChanged` (writes the `bind` and
/// fires `changed`; `null` with `enabled: false`), the thumb images with
/// their error events and the thumb icon by state.
final class _SwitchParts {
  _SwitchParts(
    TramaBuildScope s,
    TramaValues values, {
    required t.Value<bool>? value,
    required t.Ref<bool?>? bind,
    required t.Action? onChanged,
    required t.Value<bool>? enabled,
    required String? activeThumbImage,
    required t.Action? onActiveThumbImageError,
    required String? inactiveThumbImage,
    required t.Action? onInactiveThumbImageError,
    required Object? thumbIcon,
  }) : value = tramaTruthy(_toggleValue(s, bind, value)),
       onChanged = _onToggle(
         s,
         bind,
         onChanged,
         enabled: s.watch(enabled) ?? true,
       ),
       activeThumbImage = _imageProvider(activeThumbImage),
       onActiveThumbImageError = _imageError(s, onActiveThumbImageError),
       inactiveThumbImage = _imageProvider(inactiveThumbImage),
       onInactiveThumbImageError = _imageError(s, onInactiveThumbImageError),
       thumbIcon = _statesOf(thumbIcon, (raw) {
         final icon = TramaStyle.icon(raw);
         return icon == null ? null : Icon(icon);
       });

  final bool value;
  final ValueChanged<bool?>? onChanged;
  final ImageProvider? activeThumbImage;
  final ImageErrorListener? onActiveThumbImageError;
  final ImageProvider? inactiveThumbImage;
  final ImageErrorListener? onInactiveThumbImageError;
  final WidgetStateProperty<Icon?>? thumbIcon;
}

/// An `ImageProvider` written as text: a URL (with `://`) or the name of
/// an asset.
ImageProvider? _imageProvider(String? source) => switch (source) {
  null => null,
  final String url when url.contains('://') => NetworkImage(url),
  final String name => AssetImage(name),
};

/// The listener that fires [event] with the error of an image.
ImageErrorListener? _imageError(TramaBuildScope s, t.Action? event) {
  final handler = s.handlerWith(event);
  return handler == null ? null : (error, _) => handler('$error');
}

/// The value of a control bound with `bind`: the state, or the prop
/// [value] without `bind`.
Object? _toggleValue(
  TramaBuildScope s,
  t.Ref<Object?>? bind,
  t.Value<Object?>? value,
) {
  final binding = s.binding(bind);
  return binding == null ? s.watch<Object?>(value) : binding.value;
}

/// The `onChanged` of a boolean control: writes the `bind` and fires
/// [changed]; `null` with `enabled: false`, which disables it.
ValueChanged<bool?>? _onToggle(
  TramaBuildScope s,
  t.Ref<Object?>? bind,
  t.Action? changed, {
  required bool enabled,
  bool tristate = false,
}) {
  final binding = s.binding(bind);
  final handler = s.handlerWith(changed);
  if (!enabled) return null;
  return (value) {
    final next = tristate ? value : (value ?? false);
    binding?.set(next);
    handler?.call(next);
  };
}

/// The parts of `ListTile` that the list tiles with a control share, read
/// during the build of the node.
final class _TileParts {
  _TileParts(
    TramaBuildScope s,
    TramaValues values, {
    required t.Widget? title,
    required t.Widget? subtitle,
    required t.Widget? secondary,
    required bool? isThreeLine,
    required bool? dense,
    required t.Value<bool>? selected,
    required t.ListTileControlAffinity? controlAffinity,
    required t.EdgeInsets? contentPadding,
    required Object? shape,
    required t.Color? tileColor,
    required t.Color? selectedTileColor,
    required String? visualDensity,
    required bool? enableFeedback,
    required double? horizontalTitleGap,
    required double? minVerticalPadding,
    required double? minLeadingWidth,
    required double? minTileHeight,
    required t.Action? onFocusChange,
    required bool? internalAddSemanticForOnTap,
  }) : title = s.child(title),
       subtitle = s.child(subtitle),
       secondary = s.child(secondary),
       isThreeLine = isThreeLine,
       dense = dense,
       selected = s.watch(selected) ?? false,
       controlAffinity = s.enumOf(
         controlAffinity,
         ListTileControlAffinity.values,
       ),
       contentPadding = TramaStyle.insets(s.raw(contentPadding)),
       shape = values.shape(shape),
       tileColor = values.color(s.raw(tileColor)),
       selectedTileColor = values.color(s.raw(selectedTileColor)),
       visualDensity = _visualDensity(visualDensity),
       enableFeedback = enableFeedback,
       horizontalTitleGap = horizontalTitleGap,
       minVerticalPadding = minVerticalPadding,
       minLeadingWidth = minLeadingWidth,
       minTileHeight = minTileHeight,
       onFocusChange = s.handlerWith(onFocusChange),
       internalAddSemanticForOnTap = internalAddSemanticForOnTap ?? false;

  final Widget? title;
  final Widget? subtitle;
  final Widget? secondary;
  final bool? isThreeLine;
  final bool? dense;
  final bool selected;
  final ListTileControlAffinity? controlAffinity;
  final EdgeInsetsGeometry? contentPadding;
  final ShapeBorder? shape;
  final Color? tileColor;
  final Color? selectedTileColor;
  final VisualDensity? visualDensity;
  final bool? enableFeedback;
  final double? horizontalTitleGap;
  final double? minVerticalPadding;
  final double? minLeadingWidth;
  final double? minTileHeight;
  final ValueChanged<bool>? onFocusChange;
  final bool internalAddSemanticForOnTap;
}

/// The `dropdownMenuItem` nodes of the list slot `items` of a dropdown.
List<DropdownMenuItem<Object?>> _dropdownItems(
  TramaBuildScope s,
  List<t.Widget>? nodes,
) {
  final widgets = s.children(nodes ?? const []);
  final items = s.items<t.DropdownMenuItem>(nodes ?? const []);
  return [
    for (var i = 0; i < widgets.length && i < items.length; i++)
      DropdownMenuItem<Object?>(
        value: items[i].scope.raw(items[i].node.value),
        onTap: items[i].scope.handler(items[i].node.onTap),
        enabled: items[i].scope.watch(items[i].node.enabled) ?? true,
        alignment:
            TramaStyle.alignment(items[i].scope.raw(items[i].node.alignment)) ??
            AlignmentDirectional.centerStart,
        child: widgets[i],
      ),
  ];
}

/// The widgets of the list slot `selectedItems` of a decoded dropdown:
/// its `selectedItemBuilder` takes an optional context (see the node), so
/// it is called without one; empty when the node has no such slot.
List<Widget> _selectedItems(
  TramaBuildScope s,
  List<t.Widget> Function(t.BuildContext context)? builder,
) => switch (builder) {
  final List<t.Widget> Function(t.BuildContext?) decoded => s.children(
    decoded(null),
  ),
  _ => const [],
};

/// The `dropdownMenuEntry` nodes of the list slot `dropdownMenuEntries`
/// of a menu, read as data.
List<DropdownMenuEntry<Object?>> _menuEntries(
  TramaBuildScope s,
  TramaValues values,
  List<t.Widget>? nodes,
) => [
  for (final entry in s.items<t.DropdownMenuEntry>(nodes ?? const []))
    DropdownMenuEntry<Object?>(
      value: entry.scope.raw(entry.node.value),
      label: entry.scope.text(entry.node.label) ?? '',
      labelWidget: entry.scope.child(entry.node.labelWidget),
      leadingIcon: entry.scope.child(entry.node.leadingIcon),
      trailingIcon: entry.scope.child(entry.node.trailingIcon),
      enabled: entry.scope.watch(entry.node.enabled) ?? true,
      style: buttonStyleOf(values, entry.scope.raw(entry.node.style)),
    ),
];

/// The methods `open` and `close` of a menu kept in [menu].
Map<String, NodeMethod> _menuMethods(MenuController menu) => {
  'open': (_) {
    menu.open();
    return null;
  },
  'close': (_) {
    menu.close();
    return null;
  },
};

/// The options of a menu as the local `entries` of its callbacks.
List<Map<String, Object?>> _entriesLocal(
  List<DropdownMenuEntry<Object?>> list,
) => [
  for (final entry in list)
    {'value': entry.value, 'label': entry.label, 'enabled': entry.enabled},
];

/// The `filterCallback` of a menu: its expression over `entries` and
/// `filter` gives the options to show, or their values.
FilterCallback<Object?>? _filterCallback(
  TramaBuildScope s,
  Function? function,
  bool enableFilter,
) {
  final filter = s.lambda(function);
  if (filter == null || !enableFilter) return null;
  return (list, text) {
    final kept = filter({'entries': _entriesLocal(list), 'filter': text});
    if (kept is! List) return list;
    final values = [
      for (final item in kept) item is Map ? item['value'] : item,
    ];
    return [
      for (final entry in list)
        if (values.contains(entry.value)) entry,
    ];
  };
}

/// The `searchCallback` of a menu: its expression over `entries` and
/// `query` gives the index of the option to highlight.
SearchCallback<Object?>? _searchCallback(
  TramaBuildScope s,
  Function? function,
) {
  final search = s.lambda(function);
  if (search == null) return null;
  return (list, query) =>
      switch (search({'entries': _entriesLocal(list), 'query': query})) {
        final num index when index >= 0 && index < list.length => index.toInt(),
        _ => null,
      };
}

/// The `InputDecorationThemeData` written as the map of an
/// `InputDecoration` (the fields that are not widgets).
InputDecorationThemeData? _decorationTheme(TramaValues values, Object? json) {
  if (json is! Map) return null;
  final d = decorationFromJson(
    {for (final entry in json.entries) '${entry.key}': entry.value},
    values,
    (_) => null,
  );
  return InputDecorationThemeData(
    labelStyle: d.labelStyle,
    floatingLabelStyle: d.floatingLabelStyle,
    helperStyle: d.helperStyle,
    helperMaxLines: d.helperMaxLines,
    hintStyle: d.hintStyle,
    hintMaxLines: d.hintMaxLines,
    errorStyle: d.errorStyle,
    errorMaxLines: d.errorMaxLines,
    floatingLabelBehavior:
        d.floatingLabelBehavior ?? FloatingLabelBehavior.auto,
    isDense: d.isDense ?? false,
    contentPadding: d.contentPadding,
    isCollapsed: d.isCollapsed ?? false,
    iconColor: d.iconColor,
    prefixStyle: d.prefixStyle,
    prefixIconColor: d.prefixIconColor,
    suffixStyle: d.suffixStyle,
    suffixIconColor: d.suffixIconColor,
    counterStyle: d.counterStyle,
    filled: d.filled ?? false,
    fillColor: d.fillColor,
    focusColor: d.focusColor,
    hoverColor: d.hoverColor,
    errorBorder: d.errorBorder,
    focusedBorder: d.focusedBorder,
    focusedErrorBorder: d.focusedErrorBorder,
    disabledBorder: d.disabledBorder,
    enabledBorder: d.enabledBorder,
    border: d.border,
    alignLabelWithHint: d.alignLabelWithHint ?? false,
    constraints: d.constraints,
  );
}

/// The `MenuStyle` written as a map of its fields, each a value or a map
/// by state.
MenuStyle? _menuStyle(TramaValues values, Object? json) {
  if (json is! Map) return null;
  WidgetStateProperty<T?>? states<T>(String name, T? Function(Object?) read) =>
      _statesOf(json[name], read);
  return MenuStyle(
    backgroundColor: states('backgroundColor', values.color),
    shadowColor: states('shadowColor', values.color),
    surfaceTintColor: states('surfaceTintColor', values.color),
    elevation: states('elevation', doubleOf),
    padding: states('padding', TramaStyle.insets),
    minimumSize: states('minimumSize', TramaStyle.size),
    fixedSize: states('fixedSize', TramaStyle.size),
    maximumSize: states('maximumSize', TramaStyle.size),
    side: states('side', values.borderSide),
    shape: states('shape', values.shape),
    visualDensity: _visualDensity(json['visualDensity']),
    alignment: TramaStyle.alignment(json['alignment']),
  );
}

/// A `WidgetStateProperty` written as one value for every state, or as a
/// map by state (`default`, `pressed`, `hovered`, `focused`, `disabled`,
/// `selected`, `error`), each value read with [read].
WidgetStateProperty<T?>? _statesOf<T>(Object? raw, T? Function(Object?) read) {
  if (raw == null) return null;
  if (!StatesType.isStateMap(raw)) {
    final value = read(raw);
    return value == null ? null : WidgetStatePropertyAll<T?>(value);
  }
  final map = raw as Map;
  final fallback = read(map['default']);
  return WidgetStateProperty.resolveWith((current) {
    for (final (state, name) in const [
      (WidgetState.disabled, 'disabled'),
      (WidgetState.error, 'error'),
      (WidgetState.pressed, 'pressed'),
      (WidgetState.hovered, 'hovered'),
      (WidgetState.focused, 'focused'),
      (WidgetState.selected, 'selected'),
    ]) {
      if (current.contains(state) && map.containsKey(name)) {
        return read(map[name]);
      }
    }
    return fallback;
  });
}

/// The colors by state of the prop [value].
WidgetStateProperty<Color?>? _colorStates(
  TramaBuildScope s,
  TramaValues values,
  t.Value<Object?>? value,
) => _statesOf(s.raw(value), values.color);

/// The `VisualDensity` named by [value].
VisualDensity? _visualDensity(Object? value) => switch (value) {
  'standard' => VisualDensity.standard,
  'comfortable' => VisualDensity.comfortable,
  'compact' => VisualDensity.compact,
  'adaptivePlatformDensity' => VisualDensity.adaptivePlatformDensity,
  _ => null,
};

/// The `BorderRadius` of [value], or `null` for another radius.
BorderRadius? _borderRadius(Object? value) =>
    switch (TramaStyle.borderRadius(value)) {
      final BorderRadius radius => radius,
      _ => null,
    };

/// Keeps the `TextEditingController` of a field bound with `bind`: the
/// field always shows [value] (when not `null`), keeping the cursor at the
/// same distance from the end of the text when a `StateMiddleware`
/// normalizes or vetoes the input.
class _BoundText extends StatefulWidget {
  const _BoundText({
    required this.value,
    required this.onChanged,
    required this.builder,
  });

  final String? value;

  /// Takes the typed text and gives the text to show.
  final String Function(String text) onChanged;

  final Widget Function(
    TextEditingController controller,
    ValueChanged<String> onChanged,
  )
  builder;

  @override
  State<_BoundText> createState() => _BoundTextState();
}

class _BoundTextState extends State<_BoundText> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value ?? '',
  );

  @override
  void didUpdateWidget(_BoundText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (value != null) _show(value);
  }

  void _changed(String text) => _show(widget.onChanged(text));

  void _show(String text) {
    final current = _controller.value;
    if (text == current.text) return;
    _controller.value = TextEditingValue(
      text: text,
      selection: _keepFromEnd(current, text),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_controller, _changed);
}

/// Builds now the nodes that earlier steps of the running sequence
/// changed, so a method reads what the state holds: after
/// `Do.set(serverErrors, const .literal({}))`, a `validate` in the same sequence sees the
/// cleared `forceErrorText`, as every later step sees a write. Nothing to
/// do while Flutter is building (a method called from a build).
void _flushPendingBuilds() {
  final binding = WidgetsBinding.instance;
  final root = binding.rootElement;
  if (root == null ||
      binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    return;
  }
  binding.buildOwner?.buildScope(root);
}

/// The methods of the `FormFieldState` kept under [key]: `validate` (which
/// gives whether the field is valid), `save`, `reset` and `clearError`.
Map<String, NodeMethod> _formFieldMethods<T>(
  GlobalKey<FormFieldState<T>> key,
) => {
  'validate': (_) {
    _flushPendingBuilds();
    return key.currentState?.validate() ?? true;
  },
  'save': (_) {
    key.currentState?.save();
    return null;
  },
  'reset': (_) {
    key.currentState?.reset();
    return null;
  },
  'clearError': (_) {
    key.currentState?.clearError();
    return null;
  },
};

/// Brings the field kept under [key] to [value], the one its `bind` holds,
/// when another node or a step changed the state. Flutter does not let a
/// field change during a build, so it changes in the next frame, with
/// `didChange` (the field counts it as an input, as with a controller).
void _followBinding<T>(GlobalKey<FormFieldState<T>> key, T? value) {
  final state = key.currentState;
  if (state == null || state.value == value) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final current = key.currentState;
    if (current != null && current.mounted && current.value != value) {
      current.didChange(value);
    }
  }, debugLabel: 'trama.followBinding');
}
