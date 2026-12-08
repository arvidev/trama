import '../application/registry/definitions.dart';
import '../application/registry/registry.dart';
import '../author/author.dart';

/// Declaration of the components a registry knows without drawing them.
extension TramaRegistryDeclarations on TramaRegistry<void> {
  /// Declares the component read by [decode] (its `fromJson`) on a registry
  /// that does not render, on a server, in a tool or in a test: the
  /// contract derived from [decode] ([specOf]) enters the catalog, the
  /// capabilities and the validation of the registry. A renderer registers
  /// the component with its builder instead (`registry.node` in
  /// `trama_flutter`). With [override], replaces an earlier declaration of
  /// the same name.
  ///
  /// ```dart
  /// final registry = TramaRegistry<void>()
  ///   ..use(sdkActions)
  ///   ..declare(OrderLine.fromJson);
  /// ```
  void declare<N extends TramaWidget>(
    NodeDecoder<N> decode, {
    bool override = false,
  }) =>
      component(ComponentDefinition(specOf(decode), null), override: override);
}
