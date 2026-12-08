import 'dart:async';

import '../application/actions/action_call.dart';
import '../application/actions/builtin/navigation.dart';
import '../application/registry/definitions.dart';
import '../application/registry/registry.dart';
import '../author/author.dart';
import '../domain/contract/prop_type.dart';
import '../domain/protocol/document.dart';
import '../domain/values.dart' show tramaString;

/// The handler of an app action written as a class ([TramaAction]): it
/// receives the action already decoded and typed, with its arguments
/// evaluated, and the [ActionCall] (cancellation, ports, `context`).
///
/// ```dart
/// final class ShowToastHandler extends TramaActionHandler<ShowToast> {
///   const ShowToastHandler(this.toasts);
///
///   final Toasts toasts;
///
///   @override
///   Object? handle(ShowToast action, ActionCall call) {
///     toasts.show(action.message.value ?? '');
///     return null;
///   }
/// }
///
/// registry.handler(ShowToast.fromJson, ShowToastHandler(toasts));
/// ```
///
/// What it returns goes to the `into:` of the step (normalized to JSON);
/// an `ActionException` it throws reaches `onError`. The arguments of the
/// step are evaluated before the handler runs, so `action.message.value`
/// is the text itself; a node argument is a widget that
/// [nodeArgumentOf] turns back into the `NodeArgument` a presenter shows,
/// and a function argument is evaluated with [evaluateLocals].
abstract class TramaActionHandler<A extends TramaAction> {
  /// Base constructor.
  const TramaActionHandler();

  /// Runs [action]; may be synchronous or return a `Future`.
  FutureOr<Object?> handle(A action, ActionCall call);
}

/// The handler of a `show*` action of a design system: it shows the
/// content of the step (`child`, a node of the screen; `screen` with
/// `params`; or `route` with `arguments`, exactly one) with the presenter
/// of [type], handing every other argument to it as an option, and gives
/// the step's `into:` the value of the `pop` inside the overlay.
///
/// The action is a [TramaAction] that reads and writes the content
/// arguments (`SdkActionSpecs.contentArgs`) next to its own options:
///
/// ```dart
/// final class ShowSideSheet extends TramaAction {
///   ShowSideSheet({this.child, this.width});
///
///   factory ShowSideSheet.fromJson(ArgsReader r) => ShowSideSheet(
///     child: r.node('child'),
///     width: r.config.number('width'),
///   );
///
///   final Widget? child;
///   final double? width;
///
///   @override
///   String get name => 'brand.showSideSheet';
///
///   @override
///   void encode(ArgsWriter w) => w
///     ..node('child', child)
///     ..config('width', width);
/// }
///
/// registry
///   ..presenter('sideSheet', presentSideSheet)
///   ..handler(ShowSideSheet.fromJson, const PresentHandler('sideSheet'));
/// ```
final class PresentHandler<A extends TramaAction>
    extends TramaActionHandler<A> {
  /// Shows the content of each step with the presenter of [type].
  const PresentHandler(this.type);

  /// The type of the presenter, as registered with
  /// `TramaRegistry.presenter` (`dialog`, `modalBottomSheet`...).
  final String type;

  @override
  Future<Object?> handle(A action, ActionCall call) =>
      present(call, action.name, type);
}

/// Registration of the app actions written as classes.
extension TramaActionHandlers<B> on TramaRegistry<B> {
  /// Registers an app action written as a class: [decode] (its `fromJson`)
  /// and its [handler], class to class. The `ActionSpec` is derived from
  /// [decode] ([actionSpecOf]); the handler receives the action decoded
  /// from the evaluated arguments of each step. With [override], replaces
  /// an earlier registration of the same name.
  ///
  /// ```dart
  /// registry.handler(ShowToast.fromJson, const ShowToastHandler());
  /// ```
  void handler<A extends TramaAction>(
    ActionDecoder<A> decode,
    TramaActionHandler<A> handler, {
    bool override = false,
  }) => action(
    ActionDefinition(
      actionSpecOf(decode),
      (call) => handler.handle(decodeAction(decode, call.args), call),
    ),
    override: override,
  );
}

/// Reads the evaluated [args] of a step (`ActionCall.args`) into its
/// [TramaAction] with [decode].
A decodeAction<A extends TramaAction>(
  ActionDecoder<A> decode,
  Map<String, Object?> args,
) => decode(_CallReader(args));

/// The `NodeArgument` behind the widget of a node argument of a decoded
/// action, as the presenters of dialogs and sheets take it; `null` for any
/// other widget.
NodeArgument? nodeArgumentOf(Widget? widget) => switch (widget) {
  NodeRef(:final NodeArgument argument) => argument,
  _ => null,
};

/// Evaluates the function argument [function] of a decoded action (a
/// predicate written as an expression over locals) with [locals]; `null`
/// when [function] is not one.
Object? evaluateLocals(Function? function, Map<String, Object?> locals) =>
    switch (lambdaArgumentOf(function)) {
      final LocalsArgument argument => argument.evaluate(locals),
      _ => null,
    };

final class _CallReader implements ArgsReader {
  _CallReader(this.args);

  final Map<String, Object?> args;

  CompiledProp? _prop(String name, PropType type, [List<Enum>? values]) {
    if (!args.containsKey(name)) return null;
    return CompiledProp(TramaConstant(args[name]), type, enumValues: values);
  }

  @override
  Value<T>? value<T extends Object?>(String name, PropType type) =>
      switch (_prop(name, type)) {
        final CompiledProp prop => decodedValue<T>(prop),
        null => null,
      };

  @override
  Value<T> require<T extends Object?>(String name, PropType type) =>
      decodedValue<T>(
        _prop(name, type) ?? CompiledProp(const TramaConstant(null), type),
      );

  @override
  String? text(String name, {bool required = false}) =>
      args.containsKey(name) ? tramaString(args[name]) : null;

  @override
  T? plain<T extends Object>(
    String name,
    PropType type, {
    bool required = false,
    List<Enum>? enumValues,
  }) => args.containsKey(name)
      ? plainArgument<T>(args[name], type, enumValues: enumValues)
      : null;

  @override
  X? wire<X extends Object>(
    String name,
    PropType type,
    X Function(Expr<X> value) of, {
    bool required = false,
  }) => switch (_prop(name, type)) {
    final CompiledProp prop => of(decodedExpr(prop).cast<X>()),
    null => null,
  };

  @override
  Value<E>? enumValue<E extends Enum>(
    String name,
    List<E> values, {
    bool required = false,
  }) => switch (_prop(
    name,
    PropType.oneOf([for (final value in values) value.name]),
    values,
  )) {
    final CompiledProp prop => decodedValue<E>(prop),
    null => null,
  };

  @override
  F? lambda<F extends Function>(
    String name,
    PropType type,
    List<String> locals,
  ) => switch (args[name]) {
    final LocalsArgument argument => decodedLambda<F>(locals.length, argument),
    _ => null,
  };

  @override
  Widget? node(String name, {bool required = false}) => switch (args[name]) {
    final NodeArgument argument => decodedNodeArgument(
      argument.node,
      argument,
    ),
    _ => null,
  };
}
