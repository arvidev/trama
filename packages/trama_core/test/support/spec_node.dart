import 'package:trama_core/widgets.dart';

/// A node of the component of [spec], for the tests of the generation and
/// the validation that need a component of a given contract and no class
/// of its own. It writes what it is given: the contract is checked at
/// export, against [spec].
final class SpecNode extends TramaWidget {
  /// A node of [spec].
  const SpecNode(
    this.spec, {
    super.key,
    this.variant,
    this.props = const {},
    this.on = const {},
    this.children = const [],
    this.slots = const {},
    this.listSlots = const {},
    this.templates = const {},
    this.bind,
  });

  /// The contract of the component.
  final ComponentSpec spec;

  /// The named constructor, written as `"variant"`.
  final String? variant;

  /// The props; `null` values are left out.
  final Map<String, Object?> props;

  /// The action of each event.
  final Map<String, Action?> on;

  /// The children.
  final List<Widget> children;

  /// The named slots.
  final Map<String, Widget?> slots;

  /// The list slots.
  final Map<String, List<Widget>> listSlots;

  /// The slots filled by a builder: the locals and the builder, which
  /// takes an expression for each local.
  final Map<String, (List<String>, Function)> templates;

  /// The state path the component reads and writes.
  final Ref<Object?>? bind;

  @override
  String get type => spec.name;

  @override
  int get version => spec.version;

  @override
  Set<String>? get parent => spec.parent;

  @override
  Set<String>? get ancestor => spec.ancestor;

  @override
  Set<String>? get childTypes => spec.childTypes;

  @override
  bool get sensitive => spec.sensitive;

  @override
  Set<String> get answers => spec.answers;

  @override
  Map<String, MethodSpec> get methods => spec.methods;

  @override
  void encode(NodeWriter w) {
    w.variant(variant);
    props.forEach((name, value) {
      if (value != null) {
        w.value(name, value is Value<Object?> ? value : Value.literal(value));
      }
    });
    w.bind(bind);
    on.forEach(w.event);
    slots.forEach(w.slot);
    templates.forEach(
      (slot, template) =>
          w.template(slot, template.$2, template.$1, context: false),
    );
    listSlots.forEach(w.listSlot);
    if (spec.children == ChildPolicy.one) {
      for (final child in children) {
        w.child(child);
      }
    } else {
      w.children(children);
    }
  }
}
