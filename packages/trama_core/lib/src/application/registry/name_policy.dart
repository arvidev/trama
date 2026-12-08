import '../../domain/contract/catalog.dart';
import '../../domain/contract/core_catalog.dart';
import '../../domain/contract/specs.dart';
import '../../domain/protocol/protocol.dart';

/// The naming rules of the registry.
///
/// Names without a dot belong to trama: only the specs of [reserved] (by
/// default, the [coreCatalog], plus what [reserving] adds, such as the
/// `basicCatalog` of `package:trama`) take them, and with that very spec. Host
/// names carry a namespace, such as `app.toast`. The control-flow actions
/// can never be registered.
///
/// | Kind | Accepted |
/// |---|---|
/// | component, action, function | `namespace.name` (`shop.card`, `app.toast`), or a spec of [reserved] such as `specOf(Text.fromJson)` |
/// | service | `name` or `namespace.name` (`cards`, `shop.orders`) |
/// | action | never `set`, `if`, `run`, `return` or `emit` |
///
/// Pass another [reserved] catalog only when a renderer ships its own
/// basic components under names without a dot. The component packages of
/// trama add their contracts with `TramaRegistry.reserve`.
final class NamePolicy {
  /// A policy that reserves the names of [reserved], or of [coreCatalog].
  const NamePolicy({TramaCatalog? reserved}) : _reserved = reserved;

  final TramaCatalog? _reserved;

  static final _hostName = RegExp(
    r'^[a-z][A-Za-z0-9]*(\.[a-z][A-Za-z0-9_]*)+$',
  );
  static final _serviceName = RegExp(
    r'^[a-z][A-Za-z0-9_]*(\.[a-z][A-Za-z0-9_]*)*$',
  );

  /// The catalog whose names have no dot.
  TramaCatalog get reserved => _reserved ?? coreCatalog;

  /// This policy with the names of [catalog] reserved too, each for its
  /// very spec. A spec already reserved is kept; another spec with a name
  /// already reserved is an [ArgumentError].
  NamePolicy reserving(TramaCatalog catalog) {
    final base = reserved;
    return NamePolicy(
      reserved: TramaCatalog.merge([
        base,
        TramaCatalog(
          components: [
            for (final spec in catalog.components.values)
              if (!identical(base.components[spec.name], spec)) spec,
          ],
          actions: [
            for (final spec in catalog.actions.values)
              if (!identical(base.actions[spec.name], spec)) spec,
          ],
          functions: [
            for (final spec in catalog.functions.values)
              if (!identical(base.functions[spec.name], spec)) spec,
          ],
        ),
      ]),
    );
  }

  /// Throws [ArgumentError] when [spec] may not be registered.
  void component(ComponentSpec spec) => _check(
    'component',
    spec.name,
    spec,
    reserved.components[spec.name],
    'basicCatalog.components',
  );

  /// Throws [ArgumentError] when [spec] may not be registered.
  void function(FunctionSpec spec) => _check(
    'function',
    spec.name,
    spec,
    reserved.functions[spec.name],
    'CoreFunctionSpecs',
  );

  /// Throws [ArgumentError] when [spec] may not be registered, as for the
  /// control-flow actions.
  void action(ActionSpec spec) {
    if (Protocol.controlActions.contains(spec.name)) {
      throw ArgumentError.value(
        spec.name,
        'name',
        '"${spec.name}" is a built-in action of trama and cannot be registered',
      );
    }
    _check('action', spec.name, spec, reserved.actions[spec.name], 'the SDK');
  }

  /// Throws [ArgumentError] when the name of [spec] is not a valid service
  /// name.
  void service(ServiceSpec spec) {
    if (!_serviceName.hasMatch(spec.name)) {
      throw ArgumentError.value(
        spec.name,
        'name',
        '"${spec.name}" is not a valid service name, such as "cards"',
      );
    }
  }

  void _check(
    String kind,
    String name,
    Object spec,
    Object? reservedSpec,
    String origin,
  ) {
    if (name.contains('.')) {
      if (!_hostName.hasMatch(name)) {
        throw ArgumentError.value(
          name,
          'name',
          '"$name" does not follow the format namespace.name, such as "app.card"',
        );
      }
      return;
    }
    if (reservedSpec == null) {
      throw ArgumentError.value(
        name,
        'name',
        '"$name": names without a dot are reserved to trama; '
            'use a namespace, such as "app.$name"',
      );
    }
    if (!identical(spec, reservedSpec)) {
      throw ArgumentError.value(
        name,
        'name',
        '$kind "$name" belongs to trama and must be registered with the spec '
            'of $origin',
      );
    }
  }
}
