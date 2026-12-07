/// The components the generator writes, one [Entry] per Flutter class.
///
/// Each entry names the Flutter class and, while a component is not
/// complete yet, the parameters its builder already draws ([Entry.props],
/// [Entry.events]...). A `null` list takes every parameter the generator
/// can map; the parameters left out are listed by `--inventory` as
/// "ainda fora", each with the reason ([Entry.outside], or the reason the
/// generator knows for its type or name).
library;

/// Where a Flutter class comes from.
enum Origin {
  /// `package:flutter/widgets.dart`.
  widgets,

  /// `package:material_ui/material_ui.dart`.
  material,
}

/// A component of the catalog, generated from the constructors of
/// [flutter].
final class Entry {
  /// Describes the component of the Flutter class [flutter].
  const Entry(
    this.flutter, {
    required this.origin,
    required this.summary,
    required this.example,
    this.props,
    this.variants = const {},
    this.events,
    this.slots,
    this.extraProps = const {},
    this.propTypes = const {},
    this.localProps = const {},
    this.extraEvents = const {},
    this.extraSlots = const {},
    this.outside = const {},
    this.outsideVariants = const {},
    this.slotsFrom,
    this.bind,
    this.methods = const {},
    this.parent,
    this.ancestor,
    this.childTypes,
    this.children,
    this.check,
  });

  /// The Flutter class, such as `FilledButton`.
  final String flutter;

  /// The library of [flutter].
  final Origin origin;

  /// One sentence on what the component is, for the dartdoc.
  final String summary;

  /// A JSON example of a node, for the dartdoc.
  final String example;

  /// The parameters of the unnamed constructor that become props; `null`
  /// for all of them.
  final List<String>? props;

  /// The named constructors that become variants, with the parameters
  /// each takes as props (`null` for all of them).
  final Map<String, List<String>?> variants;

  /// The callbacks that become events, by Flutter name (`onPressed`);
  /// `null` for all of them.
  final List<String>? events;

  /// The widget parameters that become slots (builders included, by the
  /// parameter name, such as `errorBuilder`); `null` for all of them.
  final List<String>? slots;

  /// Props trama adds (`enabled`), by name, with the Dart code of
  /// the `PropType` and the type of the DSL parameter.
  final Map<String, (String, String)> extraProps;

  /// Props whose Flutter type says less than its use (an `Object?`), by
  /// name, with the Dart code of the `PropType` and the DSL type.
  final Map<String, (String, String)> propTypes;

  /// Function parameters of Flutter that answer at once (a predicate)
  /// and become a prop with an expression over locals, by name: the
  /// locals, in the order of the parameters of the function, and the
  /// Dart code of the `PropType` of the answer.
  final Map<String, (List<String>, String)> localProps;

  /// Events trama adds where Flutter takes an object of code, by the name
  /// of the DSL parameter, with the event: `{'onTap': 'tap'}` for the
  /// `recognizer` of `TextSpan`.
  final Map<String, String> extraEvents;

  /// Parameters left out on purpose, with the reason `--inventory` prints
  /// (in Portuguese, the language of the inventory).
  final Map<String, String> outside;

  /// Named constructors left out on purpose, with the reason.
  final Map<String, String> outsideVariants;

  /// Slots trama adds, by name, with the locals of the builder they stand
  /// for (empty for a plain slot): the `separator` of `listView`.
  final Map<String, List<String>> extraSlots;

  /// A parameter of type `InputDecoration` whose widget fields are slots of
  /// the node (`decoration` of `TextField`).
  final String? slotsFrom;

  /// The prop `bind` feeds, the Dart code of its `PropType` and the DSL
  /// type of the bound value.
  final (String, String, String)? bind;

  /// The methods of the component: name to the Dart code of its
  /// `MethodSpec`.
  final Map<String, String> methods;

  /// The `parent` rule.
  final List<String>? parent;

  /// The `ancestor` rule.
  final List<String>? ancestor;

  /// The `childTypes` rule.
  final List<String>? childTypes;

  /// The Dart code of the `ChildPolicy` when it is not the one of the
  /// constructor: `animatedSwitcher` takes several nodes and shows the
  /// first visible one, so `if` and `for` change its child.
  final String? children;

  /// Dart code run at the start of `build` of the DSL class: checks what
  /// Flutter asserts, or returns another widget for a simpler form.
  final String? check;

  /// The `type` in the JSON: the class name with the first letter in
  /// lowercase.
  String get type => flutter[0].toLowerCase() + flutter.substring(1);
}

const _scrollMethods = {
  'animateTo':
      "MethodSpec(args: {'offset': Prop(PropType.number, required: true), "
      "'duration': Prop(PropType.duration, required: true), "
      "'curve': Prop(PropType.curve, required: true)})",
  'jumpTo':
      "MethodSpec(args: {'value': Prop(PropType.number, required: true)})",
};

/// What a scrollable gets to show a feed: the `feed` it is bound to, the
/// `endReached` event near the end of the list and the slots by status.
const _feedProps = {
  ..._sliversFeedProps,
  'endReachedThreshold': ('PropType.integer', 'Object?'),
};

/// The feed of `customScrollView`: its children are slivers, all built at
/// once, so the end is near when the end of the scroll comes into the
/// cache extent of the viewport, not a number of items before it.
const _sliversFeedProps = {'feed': ('PropType.string', 'Feed<Object?>?')};

const _feedEvents = {'onEndReached': 'endReached'};

const _feedSlots = <String, List<String>>{
  'loading': [],
  'error': [],
  'empty': [],
  'end': [],
  'loadingMore': [],
  'moreError': [],
};

const _focusMethods = {
  'requestFocus': 'MethodSpec()',
  'unfocus': 'MethodSpec()',
};

const _enabled = {'enabled': ('PropType.boolean', 'Object?')};

const _popupMethods = {'showButtonMenu': 'MethodSpec()'};

const _dropdownMenuMethods = {
  ..._focusMethods,
  'open': 'MethodSpec()',
  'close': 'MethodSpec()',
};

const _pageMethods = {
  'animateToPage':
      "MethodSpec(args: {'page': Prop(PropType.integer, required: true), "
      "'duration': Prop(PropType.duration, required: true), "
      "'curve': Prop(PropType.curve, required: true)})",
  'jumpToPage':
      "MethodSpec(args: {'page': Prop(PropType.integer, required: true)})",
  'nextPage':
      "MethodSpec(args: {'duration': Prop(PropType.duration, required: true), "
      "'curve': Prop(PropType.curve, required: true)})",
  'previousPage':
      "MethodSpec(args: {'duration': Prop(PropType.duration, required: true), "
      "'curve': Prop(PropType.curve, required: true)})",
};

const _colorAndDecoration = r"""
if (color != null && decoration != null) {
      failAuthoring(
        'Container with both color and decoration, which Flutter '
        'rejects too; put the color in BoxDecoration(color: ...)',
      );
    }""";

const _flex = ['row', 'column'];

const _stacks = ['stack', 'indexedStack'];

const _itemExtentBuilder =
    'calculado por item em código; `itemExtent` e `prototypeItem` cobrem '
    'itens de tamanho fixo';

/// The `adaptive` named constructor: the Cupertino form on iOS and macOS,
/// the Material one elsewhere.
const _adaptive = <String, List<String>?>{'adaptive': null};

const _tabMethods = {
  'animateTo':
      "MethodSpec(args: {'value': Prop(PropType.integer, required: true), "
      "'duration': Prop(PropType.duration), 'curve': Prop(PropType.curve)})",
};

const _scaffoldMethods = {
  'openDrawer': 'MethodSpec()',
  'openEndDrawer': 'MethodSpec()',
  'closeDrawer': 'MethodSpec()',
  'closeEndDrawer': 'MethodSpec()',
};

const _expansionMethods = {
  'expand': 'MethodSpec()',
  'collapse': 'MethodSpec()',
};

const _refreshMethods = {
  'show': "MethodSpec(args: {'atTop': Prop(PropType.boolean)})",
};

/// The methods of `FormState` and `FormFieldState`, with the names of
/// Flutter; `validate` gives whether every field is valid.
const _formMethods = {
  'validate': 'MethodSpec()',
  'save': 'MethodSpec()',
  'reset': 'MethodSpec()',
  'clearError': 'MethodSpec()',
};

const _validator = {
  'validator': (['value'], 'PropType.string'),
};

/// The DSL takes the `error` slot from `errorBuilder` or from the
/// `error` of the decoration, not from both.
const _oneError = r'''
if (this.errorBuilder != null && decoration?.slots['error'] != null) {
      failAuthoring(
        'errorBuilder and InputDecoration(error: ...) both draw the error; '
        'keep one of them',
      );
    }''';

/// The components the generator writes: the widgets without Material
/// (`trama_components/widgets.dart`), then the Material ones
/// (`trama_components/material.dart`).
const entries = <Entry>[
  // Layout.
  Entry(
    'Align',
    origin: Origin.widgets,
    summary: 'aligns its child inside itself',
    example:
        '{"type": "align", "alignment": "bottomEnd", '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'AspectRatio',
    origin: Origin.widgets,
    summary: 'sizes its child to a width to height ratio',
    example:
        '{"type": "aspectRatio", "aspectRatio": 1.78, '
        '"children": [{"type": "image", "image": "banner.png"}]}',
  ),
  Entry(
    'Center',
    origin: Origin.widgets,
    summary: 'centers its child',
    example: '{"type": "center", "children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'ClipOval',
    origin: Origin.widgets,
    summary: 'clips its child to an oval',
    example:
        '{"type": "clipOval", '
        '"children": [{"type": "image", "image": "avatar.png"}]}',
  ),
  Entry(
    'ClipRRect',
    origin: Origin.widgets,
    summary: 'clips its child to a rounded rectangle',
    example:
        '{"type": "clipRRect", "borderRadius": 12, '
        '"children": [{"type": "image", "image": "banner.png"}]}',
  ),
  Entry(
    'Column',
    origin: Origin.widgets,
    summary: 'children in a vertical line',
    example:
        '{"type": "column", "spacing": 8, "mainAxisAlignment": "center", '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'ConstrainedBox',
    origin: Origin.widgets,
    summary: 'puts extra constraints on its child',
    example:
        '{"type": "constrainedBox", "constraints": {"maxWidth": 480}, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'Container',
    origin: Origin.widgets,
    summary: 'a box with size, spacing, color and decoration around a child',
    example:
        '{"type": "container", "padding": 16, '
        '"decoration": {"color": "#FFFFFF", "borderRadius": 12}, '
        '"children": [{"type": "text", "data": "A"}]}',
    check: _colorAndDecoration,
  ),
  Entry(
    'DecoratedBox',
    origin: Origin.widgets,
    summary: 'paints a decoration behind or in front of its child',
    example:
        '{"type": "decoratedBox", "decoration": {"color": "#FFF3E0", '
        '"borderRadius": 8}, "children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'Expanded',
    origin: Origin.widgets,
    summary: 'a child that fills the free space of a row or column',
    example:
        '{"type": "row", "children": [{"type": "expanded", "flex": 2, '
        '"children": [{"type": "text", "data": "A"}]}]}',
    parent: _flex,
  ),
  Entry(
    'FittedBox',
    origin: Origin.widgets,
    summary: 'scales and positions its child inside itself by `fit`',
    example:
        '{"type": "fittedBox", "fit": "scaleDown", '
        '"children": [{"type": "text", "data": "R\$ 1.234,00"}]}',
  ),
  Entry(
    'Flexible',
    origin: Origin.widgets,
    summary: 'a child of a row or column that may take part of the free space',
    example:
        '{"type": "row", "children": [{"type": "flexible", "fit": "loose", '
        '"children": [{"type": "text", "data": "A"}]}]}',
    parent: _flex,
  ),
  Entry(
    'FractionallySizedBox',
    origin: Origin.widgets,
    summary: 'sizes its child to a fraction of the space it has',
    example:
        '{"type": "fractionallySizedBox", "widthFactor": 0.8, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'IndexedStack',
    origin: Origin.widgets,
    summary: 'shows only the child at `index`, keeping the state of the others',
    example:
        r'{"type": "indexedStack", "index": {"$": "tab"}, '
        '"children": [{"type": "text", "data": "A"}, '
        '{"type": "text", "data": "B"}]}',
  ),
  Entry(
    'LayoutBuilder',
    origin: Origin.widgets,
    summary:
        'builds its child from the constraints of its parent, as the local '
        '`constraints`',
    example:
        '{"type": "layoutBuilder", "children": [{"type": "text", '
        r'"data": {"$": "constraints.maxWidth >= 600 ? '
        "'wide' : 'narrow'\"}}]}",
  ),
  Entry(
    'Opacity',
    origin: Origin.widgets,
    summary: 'makes its child partially transparent',
    example:
        '{"type": "opacity", "opacity": 0.5, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'Padding',
    origin: Origin.widgets,
    summary: 'insets its child by padding',
    example:
        '{"type": "padding", "padding": [16, 8], '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'Positioned',
    origin: Origin.widgets,
    summary: 'places a child of a stack by its edges or size',
    example:
        '{"type": "stack", "children": [{"type": "positioned", "top": 8, '
        '"right": 8, "children": [{"type": "text", "data": "A"}]}]}',
    variants: {
      'fromRect': null,
      'fromRelativeRect': null,
      'fill': null,
      'directional': null,
    },
    parent: _stacks,
  ),
  Entry(
    'Row',
    origin: Origin.widgets,
    summary: 'children in a horizontal line',
    example:
        '{"type": "row", "mainAxisAlignment": "spaceBetween", '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'SafeArea',
    origin: Origin.widgets,
    summary: 'insets its child away from the notches and system bars',
    example:
        '{"type": "safeArea", "bottom": false, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'SizedBox',
    origin: Origin.widgets,
    summary: 'a box of a fixed size, with or without a child',
    example: '{"type": "sizedBox", "height": 16}',
    variants: {
      'expand': null,
      'shrink': null,
      'fromSize': null,
      'square': null,
    },
  ),
  Entry(
    'Spacer',
    origin: Origin.widgets,
    summary:
        'an empty space that takes part of the free space of a row or '
        'column',
    example:
        '{"type": "row", "children": [{"type": "text", "data": "A"}, '
        '{"type": "spacer"}, {"type": "text", "data": "B"}]}',
    parent: _flex,
  ),
  Entry(
    'Stack',
    origin: Origin.widgets,
    summary: 'children painted on top of each other, the last on top',
    example:
        '{"type": "stack", "alignment": "center", '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'Transform',
    origin: Origin.widgets,
    summary: 'paints its child rotated, moved, scaled or by a matrix',
    example:
        '{"type": "transform", "variant": "rotate", "angle": 0.1, '
        '"children": [{"type": "text", "data": "A"}]}',
    variants: {'rotate': null, 'translate': null, 'scale': null, 'flip': null},
  ),
  Entry(
    'Visibility',
    origin: Origin.widgets,
    summary:
        'shows its child or the `replacement`; with no `maintain` prop nor '
        '`replacement`, the DSL writes an `if` instead',
    example:
        r'{"type": "visibility", "visible": {"$": "ready"}, '
        '"maintainSize": true, "maintainAnimation": true, '
        '"maintainState": true, "children": [{"type": "text", "data": "A"}]}',
    variants: {'maintain': null},
    check: '''
if (_variant == null &&
        replacement == null &&
        maintainState == null &&
        maintainAnimation == null &&
        maintainSize == null &&
        maintainSemantics == null &&
        maintainInteractivity == null &&
        maintainFocusability == null) {
      return core.Visibility(key: key, visible: visible ?? true, child: child);
    }''',
  ),
  Entry(
    'Wrap',
    origin: Origin.widgets,
    summary: 'children in lines that wrap when they run out of space',
    example:
        '{"type": "wrap", "spacing": 8, "runSpacing": 8, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),

  // Text and image.
  Entry(
    'Icon',
    origin: Origin.widgets,
    summary: 'an icon of a registered icon set',
    example: '{"type": "icon", "icon": "refresh", "size": 20}',
  ),
  Entry(
    'Image',
    origin: Origin.widgets,
    summary: 'an image from the network, an asset, a file or bytes',
    example:
        '{"type": "image", "variant": "network", '
        '"src": "https://cdn.example.com/p.png", "fit": "cover", '
        '"semanticLabel": "Coffee"}',
    variants: {'network': null, 'file': null, 'asset': null, 'memory': null},
  ),
  Entry(
    'Text',
    origin: Origin.widgets,
    summary: 'a text with a single style, or spans of text with `rich`',
    example: '{"type": "text", "data": "Hello", "style": "titleMedium"}',
    variants: {'rich': null},
  ),
  Entry(
    'TextSpan',
    origin: Origin.widgets,
    summary:
        'a span of text with its own style, inside `text` with the variant '
        '`rich`; its children are spans too',
    example:
        '{"type": "text", "variant": "rich", "slots": {"textSpan": '
        '{"type": "textSpan", "text": "Read the ", "children": '
        '[{"type": "textSpan", "text": "terms", "style": '
        '{"decoration": "underline"}, "on": {"tap": [{"do": "run", '
        '"name": "openTerms"}]}}]}}}',
    extraEvents: {'onTap': 'tap'},
    childTypes: ['textSpan'],
  ),

  // Lists, grids and scrolling.
  Entry(
    'CustomScrollView',
    origin: Origin.widgets,
    summary: 'a scrollable made of slivers',
    example:
        '{"type": "customScrollView", "id": "feed", "children": '
        '[{"type": "sliverToBoxAdapter", "children": [{"type": "text", '
        '"data": "A"}]}]}',
    extraProps: _sliversFeedProps,
    extraEvents: _feedEvents,
    extraSlots: _feedSlots,
    methods: _scrollMethods,
  ),
  Entry(
    'Dismissible',
    origin: Origin.widgets,
    summary:
        'a child the user drags away; `confirmDismiss` answers with '
        '`return true` or `return false`',
    example:
        '{"type": "dismissible", "id": "order-1", "direction": "endToStart", '
        '"on": {"dismissed": [{"do": "run", "name": "remove"}]}, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'GridView',
    origin: Origin.widgets,
    summary:
        'a lazy scrollable grid; a child with `for` repeats an item for each '
        'element',
    example:
        '{"type": "gridView", "variant": "extent", "maxCrossAxisExtent": 180, '
        r'"children": [{"type": "text", "for": "products", "data": {"$": '
        '"item.name"}}]}',
    variants: {'count': null, 'extent': null},
    extraProps: _feedProps,
    extraEvents: _feedEvents,
    extraSlots: _feedSlots,
    methods: _scrollMethods,
  ),
  Entry(
    'ListView',
    origin: Origin.widgets,
    summary:
        'a lazy scrollable list; a child with `for` repeats an item for each '
        'element',
    example:
        '{"type": "listView", "id": "orders", '
        '"slots": {"separator": {"type": "divider", "height": 1}}, '
        '"children": [{"type": "text", "for": "orders", '
        r'"data": {"$": "item.number"}}]}',
    extraProps: _feedProps,
    extraEvents: _feedEvents,
    extraSlots: {
      'separator': ['index'],
      ..._feedSlots,
    },
    outside: {'itemExtentBuilder': _itemExtentBuilder},
    methods: _scrollMethods,
  ),
  Entry(
    'PageView',
    origin: Origin.widgets,
    summary:
        'pages the user swipes through, bound to the page index with `bind`',
    example:
        '{"type": "pageView", "id": "onboarding", "bind": "page", '
        '"children": [{"type": "text", "data": "A"}, '
        '{"type": "text", "data": "B"}]}',
    bind: ('page', 'PropType.integer', 'int?'),
    extraProps: _feedProps,
    extraEvents: _feedEvents,
    extraSlots: _feedSlots,
    methods: _pageMethods,
  ),
  Entry(
    'SingleChildScrollView',
    origin: Origin.widgets,
    summary: 'makes its only child scrollable',
    example:
        '{"type": "singleChildScrollView", "id": "page", "padding": 16, '
        '"children": [{"type": "text", "data": "A"}]}',
    methods: _scrollMethods,
  ),
  Entry(
    'SliverGrid',
    origin: Origin.widgets,
    summary: 'a lazy grid inside a `customScrollView`',
    example:
        '{"type": "sliverGrid", "gridDelegate": {"crossAxisCount": 2}, '
        r'"children": [{"type": "text", "for": "products", "data": {"$": '
        '"item.name"}}]}',
    variants: {'count': null, 'extent': null, 'list': null},
    extraProps: _feedProps,
    extraEvents: _feedEvents,
    extraSlots: _feedSlots,
  ),
  Entry(
    'SliverList',
    origin: Origin.widgets,
    summary: 'a lazy list inside a `customScrollView`',
    example:
        '{"type": "sliverList", "children": [{"type": "text", '
        r'"for": "orders", "data": {"$": "item.number"}}]}',
    variants: {'list': null},
    extraProps: _feedProps,
    extraEvents: _feedEvents,
    extraSlots: {
      'separator': ['index'],
      ..._feedSlots,
    },
  ),
  Entry(
    'SliverPadding',
    origin: Origin.widgets,
    summary: 'insets a sliver by padding',
    example:
        '{"type": "sliverPadding", "padding": 16, "children": '
        '[{"type": "sliverToBoxAdapter", "children": [{"type": "text", '
        '"data": "A"}]}]}',
  ),
  Entry(
    'SliverToBoxAdapter',
    origin: Origin.widgets,
    summary: 'puts a common widget inside a `customScrollView`',
    example:
        '{"type": "sliverToBoxAdapter", '
        '"children": [{"type": "text", "data": "A"}]}',
  ),

  // Animation.
  Entry(
    'AnimatedContainer',
    origin: Origin.widgets,
    summary: 'a `container` that animates the change of its props',
    example:
        r'{"type": "animatedContainer", "duration": 300, "curve": "easeOut", '
        r'"height": {"$": "open ? 200 : 64"}, '
        '"children": [{"type": "text", "data": "A"}]}',
    check: _colorAndDecoration,
  ),
  Entry(
    'AnimatedCrossFade',
    origin: Origin.widgets,
    summary: 'fades between two children by `crossFadeState`',
    example:
        r'{"type": "animatedCrossFade", "duration": 200, "crossFadeState": '
        r'{"$": "open ? '
        "'showSecond' : 'showFirst'\"}, \"slots\": {\"firstChild\": "
        '{"type": "text", "data": "A"}, "secondChild": {"type": "text", '
        '"data": "B"}}}',
    outside: {
      'layoutBuilder':
          'layout de código; o widget usa o padrão, os dois empilhados',
    },
  ),
  Entry(
    'AnimatedOpacity',
    origin: Origin.widgets,
    summary: 'animates the change of the opacity of its child',
    example:
        r'{"type": "animatedOpacity", "duration": 200, "opacity": {"$": '
        '"visible ? 1 : 0"}, "children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'AnimatedSize',
    origin: Origin.widgets,
    summary: 'animates its size when the size of its child changes',
    example:
        '{"type": "animatedSize", "duration": 200, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'AnimatedSwitcher',
    origin: Origin.widgets,
    summary:
        'fades from the old child to the new one; it shows the first visible '
        'of its children, so a child chosen by `if`, or the item of a `for` '
        'with a new key, counts as a new child',
    example:
        '{"type": "animatedSwitcher", "duration": 300, "children": '
        '[{"type": "circularProgressIndicator", "if": "loading"}, '
        r'{"type": "text", "if": "!loading", "data": {"$": "total"}}]}',
    children: 'ChildPolicy.many',
    outside: {
      'transitionBuilder': 'transição de código; o widget usa a padrão, o fade',
      'layoutBuilder': 'layout de código; o widget usa o padrão, uma pilha',
    },
  ),
  Entry(
    'Hero',
    origin: Origin.widgets,
    summary: 'flies its child to the hero with the same `tag` on the next page',
    example:
        '{"type": "hero", "tag": "product-42", '
        '"children": [{"type": "image", "image": "p42.png"}]}',
    outside: {
      'flightShuttleBuilder': 'voo de código; o widget usa o padrão',
      'placeholderBuilder':
          'marcador de código; o widget usa o padrão, uma caixa vazia',
    },
  ),

  // Interaction and accessibility.
  Entry(
    'GestureDetector',
    origin: Origin.widgets,
    summary: 'makes its child react to gestures',
    example:
        '{"type": "gestureDetector", "on": {"tap": [{"do": "run", '
        '"name": "open"}]}, "children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'PopScope',
    origin: Origin.widgets,
    summary:
        'decides with `canPop` whether the user may leave the page, and '
        'reports each try in `popInvokedWithResult`',
    example:
        r'{"type": "popScope", "canPop": {"$": "!dirty"}, "on": '
        '{"popInvokedWithResult": [{"do": "run", "name": "askToLeave"}]}, '
        '"children": [{"type": "text", "data": "A"}]}',
  ),
  Entry(
    'Semantics',
    origin: Origin.widgets,
    summary: 'describes its child to screen readers',
    example:
        '{"type": "semantics", "label": "Close", "button": true, '
        '"children": [{"type": "icon", "icon": "close"}]}',
    outside: {
      'customSemanticsActions':
          'ações com rótulos de código; os eventos cobrem as padrão',
    },
    outsideVariants: {
      'fromProperties':
          'recebe as props do construtor sem nome num objeto de código',
    },
  ),

  // Fields and selection.
  Entry(
    'RadioGroup',
    origin: Origin.widgets,
    summary:
        'groups the radios below it, bound to the selected value with `bind`',
    example:
        '{"type": "radioGroup", "bind": "plan", '
        '"children": [{"type": "column", "children": []}]}',
    bind: ('groupValue', 'PropType.any', 'Object?'),
  ),

  // Forms.
  Entry(
    'Form',
    origin: Origin.widgets,
    summary:
        'groups the form fields below it; its methods are those of '
        '`FormState`: `validate` (which gives whether every field is '
        'valid), `save`, `reset` and `clearError`',
    example:
        '{"type": "form", "id": "signup", "autovalidateMode": '
        '"onUserInteraction", "children": [{"type": "textFormField", '
        '"bind": "email", "validator": {"\$": "value == \'\' ? '
        '\'Required\' : null"}}]}',
    methods: _formMethods,
  ),
  Entry(
    'FormField',
    origin: Origin.widgets,
    summary:
        'a form field around any widget: the child is a template with the '
        'local `field` (`value`, `errorText`, `hasError`, `isValid` and '
        '`hasInteractedByUser`); with `bind`, the value of the field is the '
        'state',
    example:
        '{"type": "formField", "id": "terms", "bind": "terms", "validator": '
        '{"\$": "value == true ? null : \'Accept the terms\'"}, '
        '"children": [{"type": "checkbox", "bind": "terms", "isError": '
        '{"\$": "field.hasError"}}]}',
    bind: ('initialValue', 'PropType.any', 'Object?'),
    localProps: _validator,
    methods: {
      ..._formMethods,
      'didChange': "MethodSpec(args: {'value': Prop(PropType.any)})",
    },
    outside: {
      'errorBuilder':
          'o modelo do filho lê `field.errorText` e desenha o erro onde '
          'quiser',
    },
  ),

  // Material: buttons.
  Entry(
    'ElevatedButton',
    origin: Origin.material,
    summary: 'an elevated button of Material 3',
    example:
        '{"type": "elevatedButton", "on": {"pressed": [{"do": "run", '
        '"name": "save"}]}, "children": [{"type": "text", "data": "Save"}]}',
    variants: {'icon': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'FilledButton',
    origin: Origin.material,
    summary: 'a filled button of Material 3',
    example:
        '{"type": "filledButton", "on": {"pressed": [{"do": "run", '
        '"name": "save"}]}, "children": [{"type": "text", "data": "Save"}]}',
    variants: {'icon': null, 'tonal': null, 'tonalIcon': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'FloatingActionButton',
    origin: Origin.material,
    summary: 'the floating action button of Material 3',
    example:
        '{"type": "floatingActionButton", "tooltip": "New", "on": '
        '{"pressed": [{"do": "run", "name": "create"}]}, "children": '
        '[{"type": "icon", "icon": "add"}]}',
    variants: {'small': null, 'large': null, 'extended': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'IconButton',
    origin: Origin.material,
    summary: 'a button with an icon, in the styles of Material 3',
    example:
        '{"type": "iconButton", "tooltip": "Refresh", "slots": {"icon": '
        '{"type": "icon", "icon": "refresh"}}, "on": {"pressed": '
        '[{"do": "run", "name": "reload"}]}}',
    variants: {'filled': null, 'filledTonal': null, 'outlined': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'OutlinedButton',
    origin: Origin.material,
    summary: 'an outlined button of Material 3',
    example:
        '{"type": "outlinedButton", "on": {"pressed": [{"do": "run", '
        '"name": "cancel"}]}, "children": [{"type": "text", '
        '"data": "Cancel"}]}',
    variants: {'icon': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'PopupMenuButton',
    origin: Origin.material,
    summary:
        'a button that opens a menu of `popupMenuItem` nodes, bound to the '
        'chosen value with `bind`',
    example:
        '{"type": "popupMenuButton", "bind": "sort", "slots": {"items": '
        '[{"type": "popupMenuItem", "value": "price", "children": '
        '[{"type": "text", "data": "Price"}]}]}}',
    bind: ('initialValue', 'PropType.any', 'Object?'),
    methods: _popupMethods,
  ),
  Entry(
    'PopupMenuDivider',
    origin: Origin.material,
    summary: 'a line between the items of a `popupMenuButton`',
    example: '{"type": "popupMenuDivider"}',
  ),
  Entry(
    'PopupMenuItem',
    origin: Origin.material,
    summary:
        'an item of the menu of a `popupMenuButton`; choosing it closes the '
        'menu with its `value`',
    example:
        '{"type": "popupMenuItem", "value": "price", "children": '
        '[{"type": "text", "data": "Price"}]}',
  ),
  Entry(
    'SegmentedButton',
    origin: Origin.material,
    summary:
        'a row of `buttonSegment` options of Material 3, bound to the list '
        'of selected values with `bind`',
    example:
        '{"type": "segmentedButton", "bind": "period", "slots": {"segments": '
        '[{"type": "buttonSegment", "value": "day", "slots": {"label": '
        '{"type": "text", "data": "Day"}}}, {"type": "buttonSegment", '
        '"value": "week", "slots": {"label": {"type": "text", '
        '"data": "Week"}}}]}}',
    bind: ('selected', 'PropType.list', 'List<Object?>?'),
    extraProps: _enabled,
  ),
  Entry(
    'TextButton',
    origin: Origin.material,
    summary: 'a text button of Material 3',
    example:
        '{"type": "textButton", "on": {"pressed": [{"do": "run", '
        '"name": "more"}]}, "children": [{"type": "text", "data": "More"}]}',
    variants: {'icon': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),

  // Material: chips.
  Entry(
    'ActionChip',
    origin: Origin.material,
    summary: 'a chip that runs an action when pressed',
    example:
        '{"type": "actionChip", "slots": {"label": {"type": "text", '
        '"data": "Share"}}, "on": {"pressed": [{"do": "run", '
        '"name": "share"}]}}',
    variants: {'elevated': null},
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'Chip',
    origin: Origin.material,
    summary: 'a compact element with a label, an avatar and a delete button',
    example:
        '{"type": "chip", "slots": {"label": {"type": "text", '
        '"data": "Ana"}}}',
    methods: _focusMethods,
  ),
  Entry(
    'ChoiceChip',
    origin: Origin.material,
    summary:
        'a chip that stands for one choice of a set, bound to whether it is '
        'selected with `bind`',
    example:
        '{"type": "choiceChip", "selected": {"\$": "size == \'M\'"}, '
        '"slots": {"label": {"type": "text", "data": "M"}}, "on": '
        '{"selected": [{"do": "set", "path": "size", "value": "M"}]}}',
    variants: {'elevated': null},
    bind: ('selected', 'PropType.boolean', 'bool?'),
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'FilterChip',
    origin: Origin.material,
    summary:
        'a chip that turns a filter on and off, bound to whether it is '
        'selected with `bind`',
    example:
        '{"type": "filterChip", "bind": "onlyOpen", "slots": {"label": '
        '{"type": "text", "data": "Open"}}}',
    variants: {'elevated': null},
    bind: ('selected', 'PropType.boolean', 'bool?'),
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'InputChip',
    origin: Origin.material,
    summary:
        'a chip for a piece of input, such as a contact, that can be '
        'selected, pressed and deleted',
    example:
        '{"type": "inputChip", "slots": {"label": {"type": "text", '
        '"data": "ana@example.com"}}, "on": {"deleted": [{"do": "run", '
        '"name": "remove"}]}}',
    bind: ('selected', 'PropType.boolean', 'bool?'),
    methods: _focusMethods,
  ),

  // Material: selection.
  Entry(
    'CalendarDatePicker',
    origin: Origin.material,
    summary:
        'a calendar to pick a day, bound to the day as ISO 8601 text with '
        '`bind`',
    example:
        '{"type": "calendarDatePicker", "bind": "day", '
        '"firstDate": "2026-01-01", "lastDate": "2026-12-31"}',
    bind: ('initialDate', 'PropType.dateTime', 'Object?'),
    localProps: {
      'selectableDayPredicate': (['day'], 'PropType.boolean'),
    },
  ),
  Entry(
    'Checkbox',
    origin: Origin.material,
    variants: _adaptive,
    summary: 'a checkbox of Material 3, bound to a state boolean with `bind`',
    example: '{"type": "checkbox", "bind": "accepted"}',
    extraProps: _enabled,
    bind: ('value', 'PropType.boolean', 'bool?'),
    methods: _focusMethods,
  ),
  Entry(
    'CheckboxListTile',
    origin: Origin.material,
    variants: _adaptive,
    summary:
        'a list tile with a checkbox, bound to a state boolean with `bind`',
    example:
        '{"type": "checkboxListTile", "bind": "accepted", "slots": {"title": '
        '{"type": "text", "data": "I accept the terms"}}}',
    bind: ('value', 'PropType.boolean', 'bool?'),
    methods: _focusMethods,
  ),
  Entry(
    'Radio',
    origin: Origin.material,
    variants: _adaptive,
    summary:
        'a radio button of Material 3; the `radioGroup` above it holds the '
        'selected value',
    example: '{"type": "radio", "value": "monthly"}',
    ancestor: ['radioGroup'],
    methods: _focusMethods,
  ),
  Entry(
    'RadioListTile',
    origin: Origin.material,
    variants: _adaptive,
    summary:
        'a list tile with a radio button; the `radioGroup` above it holds '
        'the selected value',
    example:
        '{"type": "radioListTile", "value": "monthly", "slots": {"title": '
        '{"type": "text", "data": "Monthly"}}}',
    ancestor: ['radioGroup'],
    methods: _focusMethods,
  ),
  Entry(
    'Slider',
    origin: Origin.material,
    variants: _adaptive,
    summary: 'a slider of Material 3, bound to a state number with `bind`',
    example:
        '{"type": "slider", "bind": "volume", "min": 0, "max": 10, '
        '"divisions": 10}',
    extraProps: _enabled,
    bind: ('value', 'PropType.number', 'num?'),
    methods: _focusMethods,
    localProps: {
      'semanticFormatterCallback': (['value'], 'PropType.string'),
    },
  ),
  Entry(
    'Switch',
    origin: Origin.material,
    variants: _adaptive,
    summary: 'a switch of Material 3, bound to a state boolean with `bind`',
    example: '{"type": "switch", "bind": "notifications"}',
    extraProps: _enabled,
    bind: ('value', 'PropType.boolean', 'bool?'),
    methods: _focusMethods,
  ),
  Entry(
    'SwitchListTile',
    origin: Origin.material,
    variants: _adaptive,
    summary: 'a list tile with a switch, bound to a state boolean with `bind`',
    example:
        '{"type": "switchListTile", "bind": "notifications", "slots": '
        '{"title": {"type": "text", "data": "Notifications"}}}',
    bind: ('value', 'PropType.boolean', 'bool?'),
    extraProps: _enabled,
    methods: _focusMethods,
  ),

  // Material: fields.
  Entry(
    'DropdownButton',
    origin: Origin.material,
    summary:
        'the classic dropdown of `dropdownMenuItem` nodes, bound to the '
        'chosen value with `bind`',
    example:
        '{"type": "dropdownButton", "bind": "size", "slots": {"items": '
        '[{"type": "dropdownMenuItem", "value": "M", "children": '
        '[{"type": "text", "data": "M"}]}]}}',
    bind: ('value', 'PropType.any', 'Object?'),
    extraProps: _enabled,
    methods: _focusMethods,
  ),
  Entry(
    'DropdownMenuItem',
    origin: Origin.material,
    summary: 'an item of a `dropdownButton`, with the value it stands for',
    example:
        '{"type": "dropdownMenuItem", "value": "M", "children": '
        '[{"type": "text", "data": "M"}]}',
    parent: ['dropdownButton', 'dropdownButtonFormField'],
  ),
  Entry(
    'DropdownMenu',
    origin: Origin.material,
    summary:
        'the dropdown menu of Material 3, a text field with a menu of '
        '`dropdownMenuEntry` nodes, bound to the chosen value with `bind`',
    example:
        '{"type": "dropdownMenu", "bind": "color", "slots": {"label": '
        '{"type": "text", "data": "Color"}, "dropdownMenuEntries": '
        '[{"type": "dropdownMenuEntry", "value": "blue", "label": "Blue"}]}}',
    bind: ('initialSelection', 'PropType.any', 'Object?'),
    methods: _dropdownMenuMethods,
    propTypes: {
      'inputDecorationTheme': ('PropType.inputDecoration', 'Object'),
    },
    localProps: {
      'filterCallback': (['entries', 'filter'], 'PropType.list'),
      'searchCallback': (['entries', 'query'], 'PropType.integer'),
    },
    outside: {
      'controller':
          'controlador: o campo mostra o `label` da opção escolhida no '
          '`bind`',
      'decorationBuilder':
          'decoração de código; `label`, `hintText`, `helperText`, '
          '`errorText` e `inputDecorationTheme` cobrem',
    },
  ),
  Entry(
    'DropdownMenuEntry',
    origin: Origin.material,
    summary: 'an option of a `dropdownMenu`, read by the menu as data',
    example: '{"type": "dropdownMenuEntry", "value": "blue", "label": "Blue"}',
  ),
  Entry(
    'ButtonSegment',
    origin: Origin.material,
    summary: 'a segment of a `segmentedButton`, read by the button as data',
    example:
        '{"type": "buttonSegment", "value": "day", "slots": {"label": '
        '{"type": "text", "data": "Day"}}}',
  ),
  Entry(
    'TextField',
    origin: Origin.material,
    summary:
        'a text field of Material 3, bound to a state text with `bind` (the '
        '`TextEditingController` of Flutter)',
    example:
        '{"type": "textField", "id": "email", "bind": "email", '
        '"keyboardType": "emailAddress", '
        '"decoration": {"labelText": "E-mail"}}',
    slotsFrom: 'decoration',
    bind: ('value', 'PropType.string', 'String?'),
    methods: {..._focusMethods, ..._scrollMethods},
    outside: {
      'groupId':
          'grupo de toque fora do campo, de código; vale o padrão (cada '
          'campo sozinho)',
      'onAppPrivateCommand':
          'comando privado do teclado de uma plataforma; fica com o app',
      'contextMenuBuilder':
          'menu de contexto de código; vale o padrão da plataforma',
      'buildCounter':
          'o slot `counter` e o `counterText` da decoração fazem o papel',
    },
  ),

  // Material: form fields.
  Entry(
    'TextFormField',
    origin: Origin.material,
    summary:
        'a `textField` that is a form field, with `validator` and the '
        'methods of `FormFieldState`, bound to a state text with `bind`',
    example:
        '{"type": "textFormField", "id": "email", "bind": "email", '
        '"decoration": {"labelText": "E-mail"}, "validator": {"\$": '
        '"contains(value, \'@\') ? null : \'Invalid e-mail\'"}}',
    slotsFrom: 'decoration',
    bind: ('initialValue', 'PropType.string', 'String?'),
    localProps: _validator,
    methods: {..._focusMethods, ..._scrollMethods, ..._formMethods},
    outside: {
      'groupId':
          'grupo de toque fora do campo, de código; vale o padrão (cada '
          'campo sozinho)',
      'onAppPrivateCommand':
          'comando privado do teclado de uma plataforma; fica com o app',
      'contextMenuBuilder':
          'menu de contexto de código; vale o padrão da plataforma',
      'buildCounter':
          'o slot `counter` e o `counterText` da decoração fazem o papel',
    },
    check: _oneError,
  ),
  Entry(
    'DropdownButtonFormField',
    origin: Origin.material,
    summary:
        'a `dropdownButton` that is a form field, with `validator` and the '
        'methods of `FormFieldState`, bound to the chosen value with `bind`',
    example:
        '{"type": "dropdownButtonFormField", "bind": "size", "validator": '
        '{"\$": "value == null ? \'Choose a size\' : null"}, "slots": '
        '{"items": [{"type": "dropdownMenuItem", "value": "M", "children": '
        '[{"type": "text", "data": "M"}]}]}}',
    slotsFrom: 'decoration',
    bind: ('initialValue', 'PropType.any', 'Object?'),
    localProps: _validator,
    methods: {..._focusMethods, ..._formMethods},
    check: _oneError,
  ),
  Entry(
    'DropdownMenuFormField',
    origin: Origin.material,
    summary:
        'a `dropdownMenu` that is a form field, with `validator` and the '
        'methods of `FormFieldState`, bound to the chosen value with `bind`',
    example:
        '{"type": "dropdownMenuFormField", "bind": "color", "validator": '
        '{"\$": "value == null ? \'Choose a color\' : null"}, "slots": '
        '{"dropdownMenuEntries": [{"type": "dropdownMenuEntry", "value": '
        '"blue", "label": "Blue"}]}}',
    bind: ('initialSelection', 'PropType.any', 'Object?'),
    localProps: {
      ..._validator,
      'filterCallback': (['entries', 'filter'], 'PropType.list'),
      'searchCallback': (['entries', 'query'], 'PropType.integer'),
    },
    propTypes: {
      'inputDecorationTheme': ('PropType.inputDecoration', 'Object'),
    },
    methods: {..._dropdownMenuMethods, ..._formMethods},
    outside: {
      'controller':
          'controlador: o campo mostra o `label` da opção escolhida no '
          '`bind`',
      'decorationBuilder':
          'decoração de código; `label`, `hintText`, `helperText` e '
          '`inputDecorationTheme` cobrem',
    },
  ),
  Entry(
    'InputDatePickerFormField',
    origin: Origin.material,
    summary:
        'a form field to type a date, checked by Flutter against '
        '`firstDate`, `lastDate` and `selectableDayPredicate`, bound to the '
        'day as ISO 8601 text with `bind`',
    example:
        '{"type": "inputDatePickerFormField", "bind": "birth", '
        '"firstDate": "1900-01-01", "lastDate": "2026-12-31"}',
    bind: ('initialDate', 'PropType.dateTime', 'Object?'),
    localProps: {
      'selectableDayPredicate': (['day'], 'PropType.boolean'),
    },
    methods: _focusMethods,
  ),

  // Material: bars and structure.
  Entry(
    'AppBar',
    origin: Origin.material,
    summary: 'the bar at the top of a page, with a title, a leading button and actions',
    example:
        '{"type": "appBar", "centerTitle": true, "slots": {"title": '
        '{"type": "text", "data": "Orders"}, "actions": [{"type": "icon", '
        '"icon": "search"}]}}',
  ),
  Entry(
    'BackButton',
    origin: Origin.material,
    summary: 'the back arrow button; without `pressed` it pops the page',
    example: '{"type": "backButton"}',
  ),
  Entry(
    'BottomAppBar',
    origin: Origin.material,
    summary: 'a bar at the bottom of a `scaffold`, around its child',
    example:
        '{"type": "bottomAppBar", "children": [{"type": "row", '
        '"children": []}]}',
  ),
  Entry(
    'BottomNavigationBar',
    origin: Origin.material,
    summary:
        'the classic bar of destinations at the bottom, bound to the '
        'selected index with `bind`',
    example:
        '{"type": "bottomNavigationBar", "bind": "tab", "slots": {"items": '
        '[{"type": "bottomNavigationBarItem", "label": "Home", "slots": '
        '{"icon": {"type": "icon", "icon": "home"}}}, '
        '{"type": "bottomNavigationBarItem", "label": "Cart", "slots": '
        '{"icon": {"type": "icon", "icon": "shopping_cart"}}}]}}',
    bind: ('currentIndex', 'PropType.integer', 'int?'),
    outside: {
      'type':
          '`type` é a chave do tipo do nó no protocolo; vale o padrão do '
          'Flutter (`fixed` até três itens, `shifting` com mais)',
    },
  ),
  Entry(
    'BottomNavigationBarItem',
    origin: Origin.widgets,
    summary: 'a destination of `bottomNavigationBar`, read by the bar as data',
    example:
        '{"type": "bottomNavigationBarItem", "label": "Home", "slots": '
        '{"icon": {"type": "icon", "icon": "home"}}}',
  ),
  Entry(
    'CloseButton',
    origin: Origin.material,
    summary: 'the close button; without `pressed` it pops the page',
    example: '{"type": "closeButton"}',
  ),
  Entry(
    'DefaultTabController',
    origin: Origin.material,
    summary:
        'shares the selected tab with the `tabBar` and `tabBarView` below it',
    example:
        '{"type": "defaultTabController", "id": "tabs", "length": 2, '
        '"children": [{"type": "column", "children": []}]}',
    methods: _tabMethods,
  ),
  Entry(
    'Drawer',
    origin: Origin.material,
    summary: 'the panel that slides from the side of a `scaffold`',
    example:
        '{"type": "drawer", "children": [{"type": "listView", '
        '"children": []}]}',
  ),
  Entry(
    'DrawerHeader',
    origin: Origin.material,
    summary: 'the header at the top of a `drawer`',
    example:
        '{"type": "drawerHeader", "decoration": {"color": "@primary"}, '
        '"children": [{"type": "text", "data": "Menu"}]}',
  ),
  Entry(
    'NavigationBar',
    origin: Origin.material,
    summary:
        'the bar of destinations at the bottom of Material 3, bound to the '
        'selected index with `bind`',
    example:
        '{"type": "navigationBar", "bind": "tab", "slots": {"destinations": '
        '[{"type": "navigationDestination", "label": "Home", "slots": '
        '{"icon": {"type": "icon", "icon": "home"}}}, '
        '{"type": "navigationDestination", "label": "Cart", "slots": '
        '{"icon": {"type": "icon", "icon": "shopping_cart"}}}]}}',
    bind: ('selectedIndex', 'PropType.integer', 'int?'),
  ),
  Entry(
    'NavigationDestination',
    origin: Origin.material,
    summary: 'a destination of `navigationBar`',
    example:
        '{"type": "navigationDestination", "label": "Home", "slots": '
        '{"icon": {"type": "icon", "icon": "home"}}}',
    ancestor: ['navigationBar'],
  ),
  Entry(
    'NavigationDrawer',
    origin: Origin.material,
    summary:
        'a drawer of destinations of Material 3, bound to the selected '
        'index with `bind`',
    example:
        '{"type": "navigationDrawer", "bind": "section", "children": '
        '[{"type": "navigationDrawerDestination", "slots": {"icon": '
        '{"type": "icon", "icon": "inbox"}, "label": {"type": "text", '
        '"data": "Inbox"}}}]}',
    bind: ('selectedIndex', 'PropType.integer', 'int?'),
  ),
  Entry(
    'NavigationDrawerDestination',
    origin: Origin.material,
    summary: 'a destination of `navigationDrawer`',
    example:
        '{"type": "navigationDrawerDestination", "slots": {"icon": '
        '{"type": "icon", "icon": "inbox"}, "label": {"type": "text", '
        '"data": "Inbox"}}}',
    parent: ['navigationDrawer'],
  ),
  Entry(
    'Scaffold',
    origin: Origin.material,
    summary:
        'the structure of a Material page: app bar, body, floating button, '
        'drawers and bottom bars',
    example:
        '{"type": "scaffold", "id": "page", "slots": {"appBar": {"type": '
        '"appBar", "slots": {"title": {"type": "text", "data": "Orders"}}}, '
        '"body": {"type": "text", "data": "A"}}}',
    methods: _scaffoldMethods,
    outside: {
      'bottomSheetScrimBuilder':
          'véu de código; vale o padrão, que escurece o corpo',
    },
  ),
  Entry(
    'SliverAppBar',
    origin: Origin.material,
    summary:
        'an app bar inside a `customScrollView` that collapses, floats or '
        'stays pinned as the list scrolls',
    example:
        '{"type": "sliverAppBar", "pinned": true, "expandedHeight": 200, '
        '"slots": {"title": {"type": "text", "data": "Orders"}}}',
    variants: {'medium': null, 'large': null},
  ),
  Entry(
    'Tab',
    origin: Origin.material,
    summary: 'a tab of `tabBar`, with a text, an icon or both',
    example:
        '{"type": "tab", "text": "Open", "slots": {"icon": {"type": "icon", '
        '"icon": "inbox"}}}',
  ),
  Entry(
    'TabBar',
    origin: Origin.material,
    summary:
        'the row of tabs; it uses the `defaultTabController` above it, or '
        'the tab index bound with `bind`',
    example:
        '{"type": "tabBar", "slots": {"tabs": [{"type": "tab", "text": '
        '"Open"}, {"type": "tab", "text": "Done"}]}}',
    variants: {'secondary': null},
    bind: ('index', 'PropType.integer', 'int?'),
    outside: {
      'scrollController':
          'controlador: a barra rola sozinha até a aba escolhida',
    },
    methods: _tabMethods,
  ),
  Entry(
    'TabBarView',
    origin: Origin.material,
    summary:
        'the pages of the tabs; it uses the `defaultTabController` above '
        'it, or the tab index bound with `bind`',
    example:
        '{"type": "tabBarView", "children": [{"type": "text", "data": "A"}, '
        '{"type": "text", "data": "B"}]}',
    bind: ('index', 'PropType.integer', 'int?'),
    methods: _tabMethods,
  ),

  // Material: cards, lists and surfaces.
  Entry(
    'Card',
    origin: Origin.material,
    summary: 'a Material 3 card around its child',
    example:
        '{"type": "card", "variant": "outlined", "children": [{"type": '
        '"text", "data": "A"}]}',
    variants: {'filled': null, 'outlined': null},
  ),
  Entry(
    'Divider',
    origin: Origin.material,
    summary: 'a thin horizontal line',
    example: '{"type": "divider", "height": 1}',
  ),
  Entry(
    'ExpansionTile',
    origin: Origin.material,
    summary:
        'a list tile that expands to show its children, with the expanded '
        'state bound with `bind`',
    example:
        '{"type": "expansionTile", "id": "faq-1", "slots": {"title": '
        '{"type": "text", "data": "How to pay?"}}, "children": [{"type": '
        '"text", "data": "With a card."}]}',
    bind: ('initiallyExpanded', 'PropType.boolean', 'bool?'),
    methods: _expansionMethods,
  ),
  Entry(
    'InkWell',
    origin: Origin.material,
    summary: 'makes its child react to touch with the Material ink splash',
    example:
        '{"type": "inkWell", "on": {"tap": [{"do": "run", "name": "open"}]}, '
        '"children": [{"type": "text", "data": "A"}]}',
    methods: _focusMethods,
  ),
  Entry(
    'ListTile',
    origin: Origin.material,
    summary:
        'a row of a list with a title, a subtitle and leading and trailing '
        'widgets',
    example:
        '{"type": "listTile", "slots": {"title": {"type": "text", "data": '
        '"Order 42"}, "trailing": {"type": "icon", "icon": '
        '"chevron_right"}}, "on": {"tap": [{"do": "run", "name": "open"}]}}',
    methods: _focusMethods,
  ),
  Entry(
    'VerticalDivider',
    origin: Origin.material,
    summary: 'a thin vertical line',
    example: '{"type": "verticalDivider", "width": 1}',
  ),

  // Material: text and tips.
  Entry(
    'SelectableText',
    origin: Origin.material,
    summary: 'a text the user can select and copy',
    example: '{"type": "selectableText", "data": "PIX-1234-5678"}',
    variants: {'rich': null},
    methods: _focusMethods,
    outside: {
      'contextMenuBuilder':
          'menu de contexto de código; vale o padrão da plataforma',
    },
  ),
  Entry(
    'Tooltip',
    origin: Origin.material,
    summary: 'shows a message when the user hovers or long presses its child',
    example:
        '{"type": "tooltip", "message": "Refresh", "children": [{"type": '
        '"icon", "icon": "refresh"}]}',
  ),

  // Material: dialogs, sheets and snack bars.
  Entry(
    'AlertDialog',
    origin: Origin.material,
    summary:
        'a dialog with a title, a content and actions, shown with '
        '`showDialog`',
    example:
        '{"type": "alertDialog", "slots": {"title": {"type": "text", '
        '"data": "Delete?"}, "actions": [{"type": "textButton", "on": '
        '{"pressed": [{"do": "pop", "result": true}]}, "children": '
        '[{"type": "text", "data": "Delete"}]}]}}',
    variants: _adaptive,
    outside: {
      'scrollController': 'controlador: o diálogo rola o próprio conteúdo',
      'actionScrollController': 'controlador: o diálogo rola as próprias ações',
    },
  ),
  Entry(
    'Dialog',
    origin: Origin.material,
    summary: 'the Material surface of a dialog around its child',
    example: '{"type": "dialog", "children": [{"type": "text", "data": "A"}]}',
    variants: {'fullscreen': null},
  ),
  Entry(
    'SimpleDialog',
    origin: Origin.material,
    summary: 'a dialog with a title and a list of options',
    example:
        '{"type": "simpleDialog", "slots": {"title": {"type": "text", '
        '"data": "Size"}}, "children": [{"type": "simpleDialogOption", '
        '"on": {"pressed": [{"do": "pop", "result": "M"}]}, "children": '
        '[{"type": "text", "data": "M"}]}]}',
  ),
  Entry(
    'SimpleDialogOption',
    origin: Origin.material,
    summary: 'an option of `simpleDialog`',
    example:
        '{"type": "simpleDialogOption", "on": {"pressed": [{"do": "pop", '
        '"result": "M"}]}, "children": [{"type": "text", "data": "M"}]}',
  ),
  Entry(
    'SnackBar',
    origin: Origin.material,
    summary:
        'a short message at the bottom of the page, shown with `showSnackBar`',
    example:
        '{"type": "snackBar", "behavior": "floating", "slots": {"content": '
        '{"type": "text", "data": "Saved"}, "action": {"type": '
        '"snackBarAction", "label": "Undo"}}}',
  ),
  Entry(
    'SnackBarAction',
    origin: Origin.material,
    summary: 'the button of a `snackBar`; pressing it closes the snack bar',
    example:
        '{"type": "snackBarAction", "label": "Undo", "on": {"pressed": '
        '[{"do": "run", "name": "undo"}]}}',
  ),

  // Material: progress.
  Entry(
    'CircularProgressIndicator',
    origin: Origin.material,
    summary: 'a circular progress indicator of Material 3',
    example:
        '{"type": "circularProgressIndicator", '
        '"semanticsLabel": "Loading products"}',
    variants: _adaptive,
  ),
  Entry(
    'LinearProgressIndicator',
    origin: Origin.material,
    summary: 'a linear progress indicator of Material 3',
    example: '{"type": "linearProgressIndicator", "value": 0.4}',
  ),
  Entry(
    'RefreshIndicator',
    origin: Origin.material,
    summary:
        'pull to refresh: holds the spinner until the steps of `refresh` end',
    example:
        '{"type": "refreshIndicator", "id": "pull", "on": {"refresh": '
        '[{"do": "run", "name": "reload"}]}, "children": [{"type": '
        '"listView", "children": []}]}',
    variants: {'noSpinner': null, ..._adaptive},
    methods: _refreshMethods,
  ),
];
