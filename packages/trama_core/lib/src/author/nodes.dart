part of 'author.dart';

/// Reads a component from its node: the `fromJson` factory of a
/// [TramaWidget], such as `Text.fromJson`.
///
/// It is the single description of the contract of the component. The app
/// calls it to decode the nodes of a document (with the values, children
/// and events of the node), and the SDK calls it once more against a
/// recording reader to learn the props, events, slots and variants of the
/// component: the `ComponentSpec` that validation, `trama export --schema`,
/// the capabilities and `trama mcp` use is derived from it ([specOf]), never
/// written by hand.
typedef NodeDecoder<N extends TramaWidget> = N Function(NodeReader r);

/// Reads an app action from the arguments of its step: the `fromJson`
/// factory of a [TramaAction], such as `ShowToast.fromJson`. The
/// `ActionSpec` of the action is derived from it ([actionSpecOf]).
typedef ActionDecoder<A extends TramaAction> = A Function(ArgsReader r);

/// A component written in pure Dart: the class is the contract of the
/// component and the widget screens write, as Flutter's `Text` or `Column`.
///
/// It has typed fields, a `const` constructor that reads as the Flutter
/// one, [encode] (what the screen generation writes into the node) and a
/// `fromJson` factory (a [NodeDecoder]) that reads the same node back.
/// The app pairs the class with a builder of `trama_flutter`
/// (`TramaComponent(Badge.fromJson, BadgeBuilder())`).
///
/// ```dart
/// final class Badge extends TramaWidget {
///   const Badge(this.label, {super.key, this.count, this.maxLines, this.color, this.onTap});
///
///   factory Badge.fromJson(NodeReader r) => Badge(
///     r.requireText('label'),
///     count: r.integer('count'),
///     maxLines: r.config.integer('maxLines'),
///     color: r.color('color'),
///     onTap: r.event('tap'),
///   );
///
///   final String label;
///   final Value<int>? count;
///   final int? maxLines;
///   final Color? color;
///   final Action? onTap;
///
///   @override
///   String get type => 'shop.badge';
///
///   @override
///   void encode(NodeWriter w) => w
///     ..text('label', label)
///     ..value('count', count)
///     ..config('maxLines', maxLines)
///     ..value('color', color)
///     ..event('tap', onTap);
/// }
/// ```
///
/// Each prop is of one of three kinds, and its field, constructor
/// parameter, read and write follow from the kind:
///
/// | Kind | Field and parameter | `fromJson` | [encode] | Builder |
/// |---|---|---|---|---|
/// | variable (content and state) | `Value<T>` / `Value<T>?` | `r.value`, `r.require`, `r.string`, `r.integer`, `r.boolean`, `r.enumValue`... | `w.value` | `s.watch(node.x)` |
/// | text | `String` / `String?` | `r.requireText`, `r.text` | `w.text` | `s.text(node.x)` |
/// | configuration | the plain type: `int?`, `double?`, `bool?`, `Duration?`, an enum | `r.config.integer`, `r.config.boolean`, `r.config.enumValue`... | `w.config` | `node.x` |
/// | configuration, a value class of the DSL | `Color?`, `EdgeInsets?`, `TextStyle?`... (dot shorthands work: `padding: .all(8)`) | `r.color`, `r.insets`, `r.textStyle`, `r.wire` | `w.value` | `s.raw(node.x)` and `TramaStyle` |
///
/// A variable prop takes an `Expr<T>` as it is (`Checkbox(value:
/// accepted)`), `.literal(x)`, `.when(...)` and `.match(...)` ([Value]). A
/// text takes a constant, an interpolation (`'Total $count'`) or an
/// expression as the whole text (`total.asText`). A configuration prop
/// takes no expression: `w.config` rejects one at generation; a value
/// class of the DSL binds to the state with `.of(expr)`
/// (`TextStyle.of(env['titleStyle'].cast())`).
///
/// The other members:
///
/// | Field | Constructor parameter | `fromJson` | [encode] |
/// |---|---|---|---|
/// | `Widget` / `Widget?` | the same | `r.child`, `r.slot` | `w.child`, `w.slot` |
/// | `List<Widget>` | the same | `r.children`, `r.listSlot` | `w.children`, `w.listSlot` |
/// | `Action?` (an event) | the same | `r.event` | `w.event` |
/// | `Ref<T>?` (`bind`) | the same | `r.bind` | `w.bind` |
/// | a function of Flutter (a builder, a predicate) | the same | `r.template`, `r.lambda` | `w.template`, `w.lambda` |
///
/// No parameter is `Object` or `Object?`, and the constructor stays
/// `const` with no casts. `fromJson` only reads and builds: no other
/// logic, since the SDK runs it with placeholders to derive the contract.
/// Named constructors of Flutter are variants: `final variant =
/// r.variant(const {'rich'})` and pick the constructor from it.
abstract class TramaWidget extends Widget {
  /// Base constructor; [key] becomes the `id` of the node.
  const TramaWidget({super.key});

  /// The `type` of the node, such as `text` or `shop.badge`. Host
  /// components carry a namespace.
  String get type;

  /// Goes up when the component changes in a way new documents depend on
  /// (a new prop or event): manifests then require that version and older
  /// apps fall back to older candidates.
  int get version => 1;

  /// The types its parent node may have, as `row`, `column` and `flex` for
  /// `expanded`; `null` accepts any.
  Set<String>? get parent => null;

  /// Types of which one must be an ancestor of the node, at any depth, as
  /// `radioGroup` for `radio`; `null` accepts any.
  Set<String>? get ancestor => null;

  /// The types its children may have, as `tab` for `tabBar`; `null`
  /// accepts any.
  Set<String>? get childTypes => null;

  /// Whether what the user types or picks in the component is personal
  /// data (a password, a card number): see `ComponentSpec.sensitive`.
  bool get sensitive => false;

  /// The events whose steps answer the widget with `return`, for a
  /// callback of Flutter that waits for a value (`confirmDismiss`).
  Set<String> get answers => const {};

  /// The methods a step calls on the node by its `id`
  /// (`{"do": "animateTo", "target": "list"}`), with their arguments.
  Map<String, MethodSpec> get methods => const {};

  /// Writes the props, children, slots, events and `bind` of this widget
  /// into the node; [NodeWriter] converts each value to JSON and checks it.
  void encode(NodeWriter w);

  /// The node of this widget alone, as a screen would write it:
  /// `Text('Hi').toJson()` is `{"type": "text", "data": "Hi"}`. For tests
  /// and tools; screens are generated with `Screen.toJson`.
  Map<String, Object?> toJson() => AuthoringContext._run(null, (gen) {
    gen.where.add(type);
    final nodes = _emit(this);
    if (nodes.length != 1) {
      _fail('the widget generated ${nodes.length} nodes; expected one');
    }
    return nodes.single.toJson();
  });
}

/// What [TramaWidget.encode] writes into the node. Every method ignores a
/// `null` (or empty) value, so `encode` lists every field without tests.
abstract interface class NodeWriter {
  /// Writes `"variant"`: the named constructor of Flutter the widget was
  /// built with (`rich` for `Text.rich`), `null` for the unnamed one.
  void variant(String? name);

  /// Writes the variable prop [name] ([Value]): an `Expr`, a literal, a
  /// choice (`.when`, `.match`) or a value class of the DSL (`Color`,
  /// `EdgeInsets`...), which is also how a configuration prop typed with a
  /// value class of the DSL is written.
  void value(String name, Value<Object?>? value);

  /// Writes the text prop [name]: a constant, a text that interpolates
  /// expressions (`'Total $count'`) or an expression as the whole text
  /// (`count.asText`).
  void text(String name, String? value);

  /// Writes the configuration prop [name]: a constant of a plain type [T]
  /// (a number, a `bool`, a text, a `Duration`, an enum, a value class of
  /// the DSL, a list or a map of those). An expression in it (a text that
  /// interpolates one, a value class bound with `.of`) is an
  /// [AuthorException]: configuration does not change with the state.
  void config<T extends Object>(String name, T? value);

  /// Writes [child] as the single child (`"children": [...]`); it must
  /// generate a single node.
  void child(Widget? child);

  /// Writes [children] as the children; `ForEach` and `Visibility` are
  /// welcome.
  void children(List<Widget> children);

  /// Writes [child] in the slot [name] (`"slots": {"title": ...}`); it must
  /// generate a single node.
  void slot(String name, Widget? child);

  /// Writes [children] in the list slot [name] (`"slots": {"actions":
  /// [...]}`); `ForEach` and `Visibility` are welcome.
  void listSlot(String name, List<Widget>? children);

  /// Writes the action of the event [name] (`"on": {"pressed": [...]}`).
  void event(String name, Action? action);

  /// Writes `"bind"`: the state path the component reads and writes.
  void bind(Ref<Object?>? ref);

  /// Writes a builder of Flutter as the template of the slot [slot] (or of
  /// the children, with `children`): [builder] runs once with an `Expr`
  /// for each name of [locals] (after the `BuildContext` when [context],
  /// and after a [BuilderChild] when [child], for the builders of Flutter
  /// that get the `child` they wrap, as the `loadingBuilder` of an
  /// `Image`), and the device builds the template with the values Flutter
  /// passes.
  void template(
    String slot,
    Function? builder,
    List<String> locals, {
    bool context = true,
    bool child = false,
  });

  /// Writes a function of Flutter that answers at once (a predicate, a
  /// validator) as the expression of the prop [name] over [locals]:
  /// [function] runs once with an `Expr` for each local.
  void lambda(String name, Function? function, List<String> locals);
}

/// What the readers of components and actions share: the props (or
/// arguments) of the node (or step).
///
/// Each read declares the prop with its type, so the SDK derives the
/// contract from `fromJson`: `r.require<String>('label', PropType.string)`
/// is a required string prop. There is one read for each kind of prop:
///
/// | Kind | Read | Gives |
/// |---|---|---|
/// | variable | [value], [require], [enumValue] and the shorthands of [ValueReaders] (`r.string`, `r.integer`, `r.boolean`...) | a [Value] |
/// | text | [text], `r.requireText` | a `String` |
/// | configuration | [plain] and its shorthands (`r.config.integer`, `r.config.boolean`, `r.config.enumValue`...) | the plain type |
/// | a value class of the DSL | [wire] and its shorthands (`r.color`, `r.insets`, `r.textStyle`...) | the class |
abstract interface class ValueReader {
  /// The optional variable prop [name] of [type], or `null` when the node
  /// does not set it.
  Value<T>? value<T extends Object?>(String name, PropType type);

  /// The required prop [name] of [type]. A node that does not set it (an
  /// invalid document) reads as `null`.
  Value<T> require<T extends Object?>(String name, PropType type);

  /// The prop [name] of [type] as a value class of the DSL, built by its
  /// [of] constructor (`Color.of`), or `null` when absent. For the fields
  /// typed with the classes of the DSL, so their constructor keeps the dot
  /// shorthands of Flutter (`padding: .all(8)`).
  X? wire<X extends Object>(
    String name,
    PropType type,
    X Function(Expr<X> value) of, {
    bool required = false,
  });

  /// The prop [name] with one of the [values] of a Dart enum, written by
  /// its name; `null` when absent.
  Value<E>? enumValue<E extends Enum>(
    String name,
    List<E> values, {
    bool required = false,
  });

  /// The text prop [name] (a `string`), or `null` when absent. On the
  /// device a text that holds an expression comes back as a marker the
  /// build scope evaluates (`s.text(node.label)`); a constant comes back
  /// as it is. With [required], a node that does not set it (an invalid
  /// document) reads as `null`.
  String? text(String name, {bool required = false});

  /// The configuration prop [name] of [type], as the plain type [T] (`int`,
  /// `double`, `bool`, `String`, `Duration`, a JSON `Map<String, Object?>`
  /// or `List<Object?>`), or `null` when absent. With [enumValues] it is
  /// one of them, written by its name. On the device a configuration prop
  /// that holds an expression (a document written by hand) reads as
  /// `null`, so the component falls back to its default: configuration
  /// does not change with the state.
  T? plain<T extends Object>(
    String name,
    PropType type, {
    bool required = false,
    List<Enum>? enumValues,
  });

  /// The prop [name] that Flutter takes as a function answering at once,
  /// written as an expression over [locals] (`{"$": "day != '...'"}`), or
  /// `null` when absent. It returns a function of the type [F] of the
  /// parameter of the constructor (one parameter per local); the builder
  /// evaluates it with `s.lambda`.
  F? lambda<F extends Function>(
    String name,
    PropType type,
    List<String> locals,
  );
}

/// What `fromJson` reads from a node: props ([ValueReader]), children,
/// slots, events, `bind`, templates and the variant.
abstract interface class NodeReader implements ValueReader {
  /// Declares the variants (named constructors of Flutter) the component
  /// has and returns the one of the node, or `null` for the unnamed one.
  String? variant(Set<String> names);

  /// The single child (`ChildPolicy.one`), or `null`.
  Widget? child();

  /// The children (`ChildPolicy.many`). On the device `for`, `if` and
  /// templates are expanded by the build scope, so read the list with it
  /// (`s.children(node.children)`), not with `length`.
  List<Widget> children();

  /// The slot [name], or `null`.
  Widget? slot(String name);

  /// The list slot [name]; empty when absent.
  List<Widget> listSlot(String name);

  /// The action of the event [name], or `null` when the node has none.
  Action? event(String name);

  /// The `bind` of the node, with the [type] of the bound value, or `null`.
  Ref<T>? bind<T extends Object?>(PropType type);

  /// The template of the slot [slot] (or of the children, with `children`)
  /// that a builder of Flutter fills, with [locals]; `null` when absent.
  /// It returns a function of the type [F] of the parameter of the
  /// constructor (one parameter per local, plus the `BuildContext` first
  /// when [context], then the `child` of the builder when [child]); the
  /// builder gets the template with `s.template`. With `children`,
  /// [single] declares one templated child (`ChildPolicy.one`, as
  /// `LayoutBuilder.builder`) instead of a list.
  F? template<F extends Function>(
    String slot,
    List<String> locals, {
    bool context = true,
    bool child = false,
    bool single = false,
  });
}

/// What the `fromJson` of a [TramaAction] reads from the arguments of its
/// step: values ([ValueReader]) and nodes (`PropType.node`, as the `child`
/// of a dialog).
abstract interface class ArgsReader implements ValueReader {
  /// The node argument [name] (`PropType.node`), or `null`.
  Widget? node(String name, {bool required = false});
}

/// What [TramaAction.encode] writes into the step: the same three kinds
/// of [NodeWriter].
abstract interface class ArgsWriter {
  /// Writes the variable argument [name] ([Value]).
  void value(String name, Value<Object?>? value);

  /// Writes the text argument [name]: a constant or an interpolation.
  void text(String name, String? value);

  /// Writes the configuration argument [name]: a constant of a plain type
  /// [T], as [NodeWriter.config].
  void config<T extends Object>(String name, T? value);

  /// Writes the widget [node] as the node argument [name].
  void node(String name, Widget? node);

  /// Writes a function as the expression of the argument [name] over
  /// [locals].
  void lambda(String name, Function? function, List<String> locals);
}

/// The usual reads of [ValueReader] and [NodeReader], each with the
/// [PropType] of the protocol.
extension ValueReaders on ValueReader {
  /// The required text prop [name]; `''` when an invalid document does not
  /// set it.
  String requireText(String name) => text(name, required: true) ?? '';

  /// The reads of configuration props, as their plain types:
  /// `r.config.integer('maxLines')`.
  ConfigReader get config => ConfigReader._(this);

  /// An optional text.
  Value<String>? string(String name) => value<String>(name, PropType.string);

  /// An optional integer.
  Value<int>? integer(String name) => value<int>(name, PropType.integer);

  /// An optional number.
  Value<double>? number(String name) => value<double>(name, PropType.number);

  /// An optional boolean.
  Value<bool>? boolean(String name) => value<bool>(name, PropType.boolean);

  /// An optional list.
  Value<List<Object?>>? list(String name) =>
      value<List<Object?>>(name, PropType.list);

  /// An optional map.
  Value<Map<String, Object?>>? map(String name) =>
      value<Map<String, Object?>>(name, PropType.map);

  /// An optional value of any JSON type.
  Value<Object?>? any(String name) => value<Object?>(name, PropType.any);

  /// A [Color].
  Color? color(String name) => wire(name, PropType.color, Color.of);

  /// [EdgeInsets].
  EdgeInsets? insets(String name) => wire(name, PropType.insets, EdgeInsets.of);

  /// An [Alignment] (or `AlignmentDirectional`).
  Alignment? alignment(String name) =>
      wire(name, PropType.alignment, Alignment.of);

  /// A [TextStyle].
  TextStyle? textStyle(String name) =>
      wire(name, PropType.textStyle, TextStyle.of);

  /// A [TextAlign].
  TextAlign? textAlign(String name) =>
      wire(name, const PropType.oneOf(TextAlign.names), TextAlign.of);

  /// A [MainAxisAlignment].
  MainAxisAlignment? mainAxisAlignment(String name) => wire(
    name,
    const PropType.oneOf(MainAxisAlignment.names),
    MainAxisAlignment.of,
  );

  /// A [CrossAxisAlignment].
  CrossAxisAlignment? crossAxisAlignment(String name) => wire(
    name,
    const PropType.oneOf(CrossAxisAlignment.names),
    CrossAxisAlignment.of,
  );

  /// A [MainAxisSize].
  MainAxisSize? mainAxisSize(String name) => wire(
    name,
    const PropType.oneOf(MainAxisSize.names),
    MainAxisSize.of,
  );

  /// A [FontStyle].
  FontStyle? fontStyle(String name) =>
      wire(name, const PropType.oneOf(FontStyle.names), FontStyle.of);

  /// An [Axis].
  Axis? axis(String name) =>
      wire(name, const PropType.oneOf(Axis.names), Axis.of);

  /// A [BoxFit].
  BoxFit? boxFit(String name) =>
      wire(name, const PropType.oneOf(BoxFit.names), BoxFit.of);

  /// A [FontWeight].
  FontWeight? fontWeight(String name) =>
      wire(name, PropType.fontWeight, FontWeight.of);

  /// A [Curve].
  Curve? curve(String name) => wire(name, PropType.curve, Curve.of);

  /// An [IconData], by its code point (`{"codePoint": ..., "fontFamily":
  /// ...}`).
  IconData? icon(String name) => wire(name, PropType.icon, IconData.of);

  /// A [BorderRadius].
  BorderRadius? borderRadius(String name) =>
      wire(name, PropType.borderRadius, BorderRadius.of);

  /// A [BorderSide].
  BorderSide? borderSide(String name) =>
      wire(name, PropType.borderSide, BorderSide.of);

  /// A [BoxDecoration].
  BoxDecoration? boxDecoration(String name) =>
      wire(name, PropType.boxDecoration, BoxDecoration.of);

  /// A [TextInputType], for the `keyboardType` of the text fields.
  TextInputType? textInputType(String name) => wire(
    name,
    const PropType.oneOf(TextInputType.names),
    TextInputType.of,
  );

  /// An optional duration, written in milliseconds.
  Value<Duration>? duration(String name) =>
      value<Duration>(name, PropType.duration);

  /// A configuration prop by widget state ([ByState]) of [type], a
  /// `PropType.states(...)`: `r.byState<double>('trackOutlineWidth',
  /// const PropType.states(PropType.number))`.
  ByState<T>? byState<T extends Object?>(String name, PropType type) =>
      wire(name, type, ByState<T>._of);

  /// A [ShapeBorder].
  ShapeBorder? shape(String name) => wire(name, PropType.shape, ShapeBorder.of);

  /// [BoxConstraints].
  BoxConstraints? constraints(String name) =>
      wire(name, PropType.constraints, BoxConstraints.of);

  /// An [IconThemeData].
  IconThemeData? iconTheme(String name) =>
      wire(name, PropType.iconTheme, IconThemeData.of);

  /// An [AnimationStyle].
  AnimationStyle? animationStyle(String name) =>
      wire(name, PropType.animationStyle, AnimationStyle.of);

  /// A [StrutStyle].
  StrutStyle? strutStyle(String name) =>
      wire(name, PropType.strutStyle, StrutStyle.of);

  /// A [TextHeightBehavior].
  TextHeightBehavior? textHeightBehavior(String name) =>
      wire(name, PropType.textHeightBehavior, TextHeightBehavior.of);

  /// A [ButtonStyle].
  ButtonStyle? buttonStyle(String name) =>
      wire(name, PropType.buttonStyle, ButtonStyle.of);

  /// A [SliverGridDelegate].
  SliverGridDelegate? gridDelegate(String name) =>
      wire(name, PropType.gridDelegate, SliverGridDelegate.of);

  /// A configuration list of value classes of the DSL, each built by the
  /// [of] constructor of its class from its item: the `inputFormatters`
  /// of a text field (`r.wires('inputFormatters', PropType.list,
  /// TextInputFormatter.of)`), the `shadows` of an icon. [type] is the
  /// type of the list. As configuration, a list that holds an expression
  /// reads as `null` on the device.
  List<X>? wires<X extends Object>(
    String name,
    PropType type,
    X Function(Expr<X> value) of,
  ) => switch (plain<List<Object?>>(name, type)) {
    final list? => [
      for (final item in list)
        of(_compiledExpr<X>(CompiledProp(TramaConstant(item), PropType.any))),
    ],
    null => null,
  };

  /// A [ScrollCacheExtent].
  ScrollCacheExtent? scrollCacheExtent(String name) =>
      wire(name, PropType.scrollCacheExtent, ScrollCacheExtent.of);
}

/// The reads of configuration props ([ValueReader.plain]), each with the
/// [PropType] of the protocol: `r.config.integer('maxLines')` is an
/// `int?`. A configuration prop takes no expression.
final class ConfigReader {
  const ConfigReader._(this._reader);

  final ValueReader _reader;

  /// A configuration prop of [type] as [T]: for the types without a
  /// shorthand, as `r.config.value<String>('locale', PropType.locale)`.
  T? value<T extends Object>(
    String name,
    PropType type, {
    bool required = false,
  }) => _reader.plain<T>(name, type, required: required);

  /// A text.
  String? string(String name, {bool required = false}) =>
      value<String>(name, PropType.string, required: required);

  /// An integer.
  int? integer(String name, {bool required = false}) =>
      value<int>(name, PropType.integer, required: required);

  /// A number.
  double? number(String name, {bool required = false}) =>
      value<double>(name, PropType.number, required: required);

  /// A boolean.
  bool? boolean(String name, {bool required = false}) =>
      value<bool>(name, PropType.boolean, required: required);

  /// A duration, written in milliseconds.
  Duration? duration(String name, {bool required = false}) =>
      value<Duration>(name, PropType.duration, required: required);

  /// A JSON list.
  List<Object?>? list(String name, {bool required = false}) =>
      value<List<Object?>>(name, PropType.list, required: required);

  /// A JSON map.
  Map<String, Object?>? map(String name, {bool required = false}) =>
      value<Map<String, Object?>>(name, PropType.map, required: required);

  /// A list of numbers of [type], as the `[left, top, right, bottom]` of
  /// a `rect`.
  List<double>? numbers(
    String name,
    PropType type, {
    bool required = false,
  }) => switch (value<List<Object?>>(name, type, required: required)) {
    final list? => [
      for (final item in list)
        if (item is num) item.toDouble(),
    ],
    null => null,
  };

  /// A list of JSON maps of [type], as the `shadows` of an icon.
  List<Map<String, Object?>>? maps(
    String name,
    PropType type, {
    bool required = false,
  }) => switch (value<List<Object?>>(name, type, required: required)) {
    final list? => [
      for (final item in list)
        if (item is Map<String, Object?>) item,
    ],
    null => null,
  };

  /// A map of texts, as HTTP headers.
  Map<String, String>? texts(String name, {bool required = false}) =>
      switch (map(name, required: required)) {
        final map? => {
          for (final MapEntry(:key, :value) in map.entries)
            key: tramaString(value),
        },
        null => null,
      };

  /// One of the [values] of a Dart enum, written by its name.
  E? enumValue<E extends Enum>(
    String name,
    List<E> values, {
    bool required = false,
  }) => _reader.plain<E>(
    name,
    PropType.oneOf([for (final value in values) value.name]),
    required: required,
    enumValues: values,
  );
}

/// The [InputDecoration] of the prop [name] and its widget slots (`label`,
/// `prefixIcon`, `error`...), for the `fromJson` of the text fields:
///
/// ```dart
/// decoration: inputDecorationOf(r, 'decoration'),
/// ```
///
/// and in `encode`, `w..value('decoration', decoration)` plus a
/// `w.slot(name, widget)` for each entry of `decoration?.slots`.
InputDecoration? inputDecorationOf(NodeReader r, String name) {
  final value = r.wire(
    name,
    PropType.inputDecoration,
    InputDecoration.of,
  );
  final icon = r.slot('icon');
  final label = r.slot('label');
  final prefix = r.slot('prefix');
  final prefixIcon = r.slot('prefixIcon');
  final suffix = r.slot('suffix');
  final suffixIcon = r.slot('suffixIcon');
  final helper = r.slot('helper');
  final error = r.slot('error');
  final counter = r.slot('counter');
  if (value == null &&
      [
        icon,
        label,
        prefix,
        prefixIcon,
        suffix,
        suffixIcon,
        helper,
        error,
        counter,
      ].every((slot) => slot == null)) {
    return null;
  }
  return InputDecoration._decoded(
    value?._value,
    icon: icon,
    label: label,
    prefix: prefix,
    prefixIcon: prefixIcon,
    suffix: suffix,
    suffixIcon: suffixIcon,
    helper: helper,
    error: error,
    counter: counter,
  );
}

/// An app action written in pure Dart: the class is the contract of the
/// action and the step screens write, as `ShowToast(message: 'Saved')` in
/// an `onPressed:`.
///
/// It has typed fields, [encode] (the arguments of the step) and a
/// `fromJson` factory (an [ActionDecoder]) that reads them back. The app
/// pairs it with a `TramaActionHandler` (`registry.handler(
/// ShowToast.fromJson, const ShowToastHandler())`).
///
/// ```dart
/// final class ShowToast extends TramaAction {
///   ShowToast({required this.message, this.seconds});
///
///   factory ShowToast.fromJson(ArgsReader r) => ShowToast(
///     message: r.requireText('message'),
///     seconds: r.config.integer('seconds'),
///   );
///
///   final String message; // a text: 'Saved' or 'Saved $name'
///   final int? seconds; // configuration
///
///   @override
///   String get name => 'shop.toast';
///
///   @override
///   void encode(ArgsWriter w) => w
///     ..text('message', message)
///     ..config('seconds', seconds);
/// }
/// ```
///
/// The arguments follow the three kinds of the props of a [TramaWidget]
/// (variable `Value<T>`, text `String`, configuration of a plain type).
/// The handler gets them evaluated: a text is the final text, and a
/// `Value` argument gives its value with `.value`. `into:`, `onError` and
/// `whenComplete` work as on any step.
abstract class TramaAction extends Action {
  /// Base constructor; records where the step was written for the source
  /// maps.
  TramaAction() {
    _wrote(this);
  }

  /// The name used in `{"do": name}`, such as `shop.toast`; it needs a
  /// namespace.
  String get name;

  /// Goes up when the action changes in a way new documents depend on.
  int get version => 1;

  /// Arguments and result never show up in error messages or
  /// observations: see `ActionSpec.sensitive`.
  bool get sensitive => false;

  /// The deadline of the action; see `ActionSpec.timeout`.
  Duration? get timeout => null;

  /// Writes the arguments of the step.
  void encode(ArgsWriter w);
}

// ---------------------------------------------------------------------------
// Decoded values (the device side).
// ---------------------------------------------------------------------------

/// A prop of a decoded node: its compiled value and the type its component
/// declares for it. For renderers; builders read values with the build
/// scope.
final class CompiledProp {
  /// The prop [value] of [type].
  const CompiledProp(this.value, this.type, {this.enumValues, this.locals});

  /// The compiled value (constant or expression).
  final TramaValue value;

  /// The declared type, which drives [coerce].
  final PropType type;

  /// The values of the Dart enum of the prop, for [Value.value] and
  /// `s.watch`.
  final List<Enum>? enumValues;

  /// The locals of a prop that Flutter takes as a function.
  final List<String>? locals;

  /// [json] converted to the declared type: text for `string`, an `int`
  /// for `integer`, a `double` for `number`, a `bool` for `boolean`, the
  /// enum value for a Dart enum, a `Duration` for `duration`; the JSON as
  /// it is otherwise.
  Object? coerce(Object? json) {
    if (json == null) return null;
    switch (type) {
      case StringType():
        return tramaString(json);
      case IntegerType():
        return json is num && json.isFinite ? json.round() : null;
      case NumberType():
        return json is num ? json.toDouble() : null;
      case BooleanType():
        return tramaTruthy(json);
      case _ when identical(type, PropType.duration):
        return json is num ? Duration(milliseconds: json.round()) : null;
      default:
        final values = enumValues;
        if (values == null) return json;
        for (final value in values) {
          if (value.name == json) return value;
        }
        return null;
    }
  }
}

/// A child, slot or node argument of a decoded node: the node of the
/// document it stands for. The build scope turns it into a widget.
final class NodeRef extends Widget {
  NodeRef._(this.node, {this.slot, this.argument});

  /// The node of the document.
  final TramaNode node;

  /// The slot it fills; `null` for a child.
  final String? slot;

  /// The `NodeArgument` (node and scope) of the action step it came from.
  final Object? argument;
}

/// The children or the list slot of a decoded node: [NodeRef]s, before
/// `for`, `if` and templates are expanded.
final class NodeRefList extends ListBase<Widget> {
  NodeRefList._(this.nodes, this.slot)
    : _items = [for (final node in nodes) NodeRef._(node, slot: slot)];

  /// The nodes of the document.
  final List<TramaNode> nodes;

  /// The list slot; `null` for the children.
  final String? slot;

  final List<NodeRef> _items;

  @override
  int get length => _items.length;

  @override
  set length(int value) => throw UnsupportedError('a decoded list is fixed');

  @override
  Widget operator [](int index) => _items[index];

  @override
  void operator []=(int index, Widget value) =>
      throw UnsupportedError('a decoded list is fixed');
}

/// What `fromJson` passes for a required child or slot the node does not
/// have (an invalid document): `r.child() ?? const NoWidget()`. The build
/// scope shows nothing for it.
final class NoWidget extends Widget {
  /// The missing widget.
  const NoWidget();
}

/// The event of a decoded node: its name and handler.
final class NodeEvent extends Action {
  NodeEvent._(this.name, this.handler);

  /// The event name, such as `pressed`.
  final String name;

  /// The steps of the handler.
  final EventHandler handler;
}

/// The template of a slot (or of the children) of a decoded node, that a
/// builder of Flutter fills.
final class NodeTemplate extends Widget {
  NodeTemplate._(this.slot, this.nodes, this.locals);

  /// The slot, or `children`.
  final String slot;

  /// The nodes of the template.
  final List<TramaNode> nodes;

  /// The names of the locals the builder gives.
  final List<String> locals;
}

final _templates = Expando<NodeTemplate>('template');
final _lambdas = Expando<Object>('lambda');

/// The [CompiledProp] of a decoded value: a [Value], a value class of the
/// DSL built by a reader, a decoded expression or a text of a decoded node
/// that holds an expression; `null` for a value written in Dart.
CompiledProp? compiledPropOf(Object? value) => switch (value) {
  final String text => _decodedTextProp(text),
  _ => _compiledOf(value),
};

CompiledProp? _compiledOf(Object? value) {
  final expr = switch (value) {
    Expr<Object?>() => value,
    _Wire() => value._dynamic,
    _ => null,
  };
  return switch (expr?._node) {
    _Compiled(:final CompiledProp value) => value,
    _ => null,
  };
}

/// The JSON a value written in Dart stands for (a constant of a test that
/// builds a node by hand), or `null` when it holds an expression.
Object? literalJsonOf(Object? value) {
  try {
    final json = AuthoringContext._run(null, (_) => _json(value));
    return _hasExpression(json) ? null : json;
  } on Object {
    return null;
  }
}

/// The compiled expression of a decoded `bind`, or `null`.
TramaExpr? compiledBindOf(Ref<Object?>? ref) => switch (ref?._node) {
  _Compiled(:final TramaExpr value) => value,
  _ => null,
};

/// The template behind a function a [NodeReader] gave for a slot, or
/// `null`.
NodeTemplate? templateOf(Function? builder) =>
    builder == null ? null : _templates[builder];

/// The decoded prop behind a function a [NodeReader] gave for a prop with
/// locals, or `null`.
CompiledProp? lambdaPropOf(Function? function) =>
    switch (function == null ? null : _lambdas[function]) {
      final CompiledProp prop => prop,
      _ => null,
    };

/// What a function an [ArgsReader] gave for an argument with locals
/// stands for (the `LocalsArgument` of the step), or `null`.
Object? lambdaArgumentOf(Function? function) =>
    function == null ? null : _lambdas[function];

/// A [Value] of a decoded prop or argument, for the readers of renderers.
Value<T> decodedValue<T extends Object?>(CompiledProp prop) =>
    _compiledExpr<T>(prop);

/// An expression of a decoded prop or argument, for the `of`
/// constructors of the value classes.
Expr<Object?> decodedExpr(CompiledProp prop) => _compiledExpr(prop);

/// The widget that stands for the node argument [node] of a step.
Widget decodedNodeArgument(TramaNode node, Object argument) =>
    NodeRef._(node, argument: argument);

/// A function with [arity] parameters that stands for [payload] (a
/// `CompiledProp` or a `LocalsArgument`), found again with
/// [lambdaPropOf] or [lambdaArgumentOf].
F decodedLambda<F extends Function>(int arity, Object payload) {
  final function = _function(arity);
  _lambdas[function] = payload;
  return _typed<F>(function, 'an argument with locals');
}

/// A token function of [arity] parameters for a decoded lambda: the build
/// scope finds its payload again (`s.lambda`), nobody calls it. It returns
/// `Never`, so it fits the typed function of any prop (`Value<bool?>
/// Function(Expr<String> day)`).
Function _function(int arity) => switch (arity) {
  0 => _decodedLambdaCalled,
  1 => (Object? a) => _decodedLambdaCalled(),
  2 => (Object? a, Object? b) => _decodedLambdaCalled(),
  3 => (Object? a, Object? b, Object? c) => _decodedLambdaCalled(),
  4 => (Object? a, Object? b, Object? c, Object? d) => _decodedLambdaCalled(),
  _ => throw ArgumentError.value(arity, 'locals', 'at most 4 are supported'),
};

Never _decodedLambdaCalled() => throw StateError(
  'a function read from a document is evaluated by the build scope '
  '(s.lambda) or by evaluateLocals, not called',
);

Function _widgetFunction(int arity, Widget result) => switch (arity) {
  0 => () => result,
  1 => (Object? a) => result,
  2 => (Object? a, Object? b) => result,
  3 => (Object? a, Object? b, Object? c) => result,
  4 => (Object? a, Object? b, Object? c, Object? d) => result,
  _ => throw ArgumentError.value(arity, 'locals', 'at most 4 are supported'),
};

F _typed<F extends Function>(Function function, String what) {
  if (function is F) return function;
  throw StateError(
    'the parameter of $what must be a function with one parameter per '
    'local; got $F',
  );
}

/// The constant [json] of [prop] as the plain type [T], or `null` when it
/// is of another type.
T? _plainOf<T extends Object>(CompiledProp prop, Object? json) {
  final value = prop.coerce(json);
  if (value is T) return value;
  if (value is num) {
    if (<int>[] is List<T>) return value.round() as T;
    if (<double>[] is List<T>) return value.toDouble() as T;
  }
  return null;
}

/// The plain value of a configuration argument of a decoded action
/// ([json] is already evaluated).
T? plainArgument<T extends Object>(
  Object? json,
  PropType type, {
  List<Enum>? enumValues,
}) => _plainOf<T>(
  CompiledProp(TramaConstant(json), type, enumValues: enumValues),
  json,
);

Expr<T> _compiledExpr<T extends Object?>(CompiledProp prop) =>
    Expr<T>._(_Compiled(prop));

/// Reads a node of a document into its [TramaWidget] with [decode]: the
/// renderer calls it once per node of the document (the result does not
/// depend on the state; the build scope evaluates the values).
N decodeNode<N extends TramaWidget>(NodeDecoder<N> decode, TramaNode node) =>
    decode(_DocumentReader(node));

final class _DocumentReader implements NodeReader {
  _DocumentReader(this.node);

  final TramaNode node;

  @override
  Value<T>? value<T extends Object?>(String name, PropType type) {
    final value = node.props[name];
    if (value == null) return null;
    return _compiledExpr<T>(CompiledProp(value, type));
  }

  @override
  Value<T> require<T extends Object?>(String name, PropType type) =>
      _compiledExpr<T>(
        CompiledProp(node.props[name] ?? const TramaConstant(null), type),
      );

  @override
  String? text(String name, {bool required = false}) {
    final value = node.props[name];
    if (value == null) return null;
    final prop = CompiledProp(value, PropType.string);
    if (value is TramaConstant) return tramaString(value.value);
    return _decodedText(prop, node);
  }

  @override
  T? plain<T extends Object>(
    String name,
    PropType type, {
    bool required = false,
    List<Enum>? enumValues,
  }) => switch (node.props[name]) {
    final TramaConstant value => _plainOf<T>(
      CompiledProp(value, type, enumValues: enumValues),
      value.value,
    ),
    _ => null,
  };

  @override
  X? wire<X extends Object>(
    String name,
    PropType type,
    X Function(Expr<X> value) of, {
    bool required = false,
  }) {
    final value = node.props[name];
    if (value == null) return null;
    return of(_compiledExpr<X>(CompiledProp(value, type)));
  }

  @override
  Value<E>? enumValue<E extends Enum>(
    String name,
    List<E> values, {
    bool required = false,
  }) {
    final value = node.props[name];
    if (value == null) return null;
    return _compiledExpr<E>(
      CompiledProp(
        value,
        PropType.oneOf([for (final value in values) value.name]),
        enumValues: values,
      ),
    );
  }

  @override
  F? lambda<F extends Function>(
    String name,
    PropType type,
    List<String> locals,
  ) {
    final value = node.props[name];
    if (value == null) return null;
    final prop = CompiledProp(value, type, locals: locals);
    final function = _function(locals.length);
    _lambdas[function] = prop;
    return _typed<F>(function, 'the prop "$name"');
  }

  @override
  String? variant(Set<String> names) => node.variant;

  @override
  Widget? child() =>
      node.children.isEmpty ? null : NodeRef._(node.children.first);

  @override
  List<Widget> children() => NodeRefList._(node.children, null);

  @override
  Widget? slot(String name) => switch (node.slots[name]) {
    final TramaNode slot => NodeRef._(slot, slot: name),
    null => null,
  };

  @override
  List<Widget> listSlot(String name) =>
      NodeRefList._(node.listSlots[name] ?? const [], name);

  @override
  Action? event(String name) => switch (node.on[name]) {
    final EventHandler handler => NodeEvent._(name, handler),
    null => null,
  };

  @override
  Ref<T>? bind<T extends Object?>(PropType type) => switch (node.bind) {
    final TramaExpr bind => Ref<T>._(_Compiled(bind)),
    null => null,
  };

  @override
  F? template<F extends Function>(
    String slot,
    List<String> locals, {
    bool context = true,
    bool child = false,
    bool single = false,
  }) {
    final nodes = slot == 'children' ? node.children : [?node.slots[slot]];
    if (nodes.isEmpty) return null;
    final template = NodeTemplate._(slot, nodes, locals);
    final function = _widgetFunction(
      locals.length + (context ? 1 : 0) + (child ? 1 : 0),
      template,
    );
    _templates[function] = template;
    return _typed<F>(function, 'the slot "$slot"');
  }
}
