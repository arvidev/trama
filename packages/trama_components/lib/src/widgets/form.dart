part of 'widget_components.dart';

/// The builder of `form`: Flutter's `Form`, with the methods of its
/// `FormState` (`validate`, which gives whether every field is valid,
/// `save`, `reset` and `clearError`); `popInvokedWithResult` gets
/// `{"didPop": ..., "result": ...}`.
Widget buildForm(TramaContext c) {
  final key = c.keep('form', GlobalKey<FormState>.new);
  c.expose({
    'validate': (_) {
      flushPendingBuilds();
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
  final invoked = c.handlerWith('popInvokedWithResult');
  return Form(
    key: key,
    canPop: c.has('canPop') ? c.flag('canPop') : null,
    onPopInvokedWithResult: invoked == null
        ? null
        : (didPop, result) => invoked({'didPop': didPop, 'result': result}),
    onChanged: c.handler('changed'),
    autovalidateMode: _enum(c, 'autovalidateMode', AutovalidateMode.values),
    child: c.child ?? const SizedBox.shrink(),
  );
}

/// The builder of `formField`: Flutter's `FormField`, whose child is a
/// template with the local `field` (`value`, `errorText`, `hasError`,
/// `isValid` and `hasInteractedByUser` of its `FormFieldState`). With
/// `bind`, the value of the field is the state: a child bound to the same
/// path changes it, and `reset` brings back the value the field had when
/// it appeared. `didChange` sets the value, as in Flutter.
Widget buildFormField(TramaContext c) {
  final binding = c.binding;
  final key = c.keep('field', GlobalKey<FormFieldState<Object?>>.new);
  final initial = c.keep('initial', () => (binding?.value,));
  final template = c.template('children');
  final reset = c.handler('reset');
  c.expose({
    ...formFieldMethods(key),
    'didChange': (args) {
      final value = args['value'];
      key.currentState?.didChange(
        binding == null ? value : binding.set(value),
      );
      return null;
    },
  });
  if (binding != null) followBinding(key, binding.value);
  return FormField<Object?>(
    key: key,
    initialValue: binding != null ? initial.$1 : c.value('initialValue'),
    validator: validatorOf<Object?>(c),
    onSaved: c.handlerWith('saved'),
    onReset: binding == null && reset == null
        ? null
        : () {
            binding?.set(key.currentState?.value);
            reset?.call();
          },
    forceErrorText: c.string('forceErrorText'),
    enabled: c.flag('enabled') ?? true,
    autovalidateMode: _enum(c, 'autovalidateMode', AutovalidateMode.values),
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

/// The `validator` of the form field of [c]: its expression over the local
/// `value` ([local] turns the value of Flutter into the one of the
/// protocol), whose answer is the error text, or `null` when the value is
/// valid. `null` when the node has no `validator`.
FormFieldValidator<T>? validatorOf<T>(
  TramaContext c, [
  Object? Function(T? value)? local,
]) {
  final validator = c.expression('validator');
  if (validator == null) return null;
  return (value) {
    final answer = validator({'value': local == null ? value : local(value)});
    return answer == null ? null : tramaString(answer);
  };
}

/// Builds now the nodes that earlier steps of the running sequence
/// changed, so a method reads what the state holds: after
/// `Do.set(serverErrors, {})`, a `validate` in the same sequence sees the
/// cleared `forceErrorText`, as every later step sees a write. Nothing to
/// do while Flutter is building (a method called from a build).
void flushPendingBuilds() {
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
Map<String, NodeMethod> formFieldMethods<T>(
  GlobalKey<FormFieldState<T>> key,
) => {
  'validate': (_) {
    flushPendingBuilds();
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
void followBinding<T>(GlobalKey<FormFieldState<T>> key, T? value) {
  final state = key.currentState;
  if (state == null || state.value == value) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final current = key.currentState;
    if (current != null && current.mounted && current.value != value) {
      current.didChange(value);
    }
  }, debugLabel: 'trama.followBinding');
}
