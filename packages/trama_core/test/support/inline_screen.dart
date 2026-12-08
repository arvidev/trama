import 'package:trama_core/widgets.dart';

/// A screen made of the options its constructor gets, for the tests that
/// write many small screens inline. Screens of a package are classes that
/// extend [Screen]; this one only saves the tests a class per case.
final class InlineScreen extends Screen {
  InlineScreen({
    required String id,
    this.params = const [],
    List<StateRef<Object?>> state = const [],
    this.shared = const [],
    this.onInit,
    this.on = const {},
    this.canPop,
    this.onPopRequest,
    required Widget Function() build,
  }) : extraState = state,
       _build = build,
       super(id);

  @override
  final List<ParamRef<Object?>> params;

  @override
  final List<StateRef<Object?>> extraState;

  @override
  final List<StateRef<Object?>> shared;

  @override
  final Action? onInit;

  @override
  final Map<String, Action> on;

  @override
  final Value<bool>? canPop;

  @override
  final Action? onPopRequest;

  final Widget Function() _build;

  @override
  Widget build() => _build();
}
