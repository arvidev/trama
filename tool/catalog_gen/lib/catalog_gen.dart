/// The reduced catalog generator of trama: reads the
/// constructors of the Flutter SDK with `package:analyzer` and writes the
/// contract (`ComponentSpec`) and the DSL class of each [entries] item,
/// plus the Material icon names and the Material icon set.
///
/// It runs from the root of the repository:
///
/// ```text
/// fvm dart run tool/catalog_gen/bin/catalog_gen.dart            # writes
/// fvm dart run tool/catalog_gen/bin/catalog_gen.dart --check    # exit 1 if out of date
/// fvm dart run tool/catalog_gen/bin/catalog_gen.dart --inventory
/// ```
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';

import 'entries.dart';

export 'entries.dart';

/// The generated files, by path relative to the root of the repository.
typedef Outputs = Map<String, String>;

/// The value types of Flutter the catalog maps: the Dart code of
/// the `PropType` and the type of the DSL parameter.
const _values = <String, (String, String)>{
  'String': ('PropType.string', 'Object'),
  'bool': ('PropType.boolean', 'Object'),
  'int': ('PropType.integer', 'Object'),
  'double': ('PropType.number', 'Object'),
  'num': ('PropType.number', 'Object'),
  'Color': ('PropType.color', 'Color'),
  'EdgeInsetsGeometry': ('PropType.insets', 'EdgeInsets'),
  'EdgeInsets': ('PropType.insets', 'EdgeInsets'),
  'AlignmentGeometry': ('PropType.alignment', 'Alignment'),
  'Alignment': ('PropType.alignment', 'Alignment'),
  'AlignmentDirectional': ('PropType.alignment', 'Alignment'),
  'Duration': ('PropType.duration', 'Duration'),
  'Curve': ('PropType.curve', 'Curve'),
  'TextStyle': ('PropType.textStyle', 'TextStyle'),
  'Decoration': ('PropType.boxDecoration', 'BoxDecoration'),
  'BoxDecoration': ('PropType.boxDecoration', 'BoxDecoration'),
  'ShapeBorder': ('PropType.shape', 'Object'),
  'OutlinedBorder': ('PropType.shape', 'Object'),
  'BorderRadiusGeometry': ('PropType.borderRadius', 'BorderRadius'),
  'BorderRadius': ('PropType.borderRadius', 'BorderRadius'),
  'BorderSide': ('PropType.borderSide', 'BorderSide'),
  'Gradient': ('PropType.gradient', 'Object'),
  'BoxConstraints': ('PropType.constraints', 'Object'),
  'Offset': ('PropType.offset', 'Object'),
  'Size': ('PropType.size', 'Object'),
  'IconData': ('PropType.icon', 'IconData'),
  'ImageProvider': ('PropType.image', 'Object'),
  'ButtonStyle': ('PropType.buttonStyle', 'Object'),
  'InputDecoration': ('PropType.inputDecoration', 'InputDecoration'),
  'DateTime': ('PropType.dateTime', 'Object'),
  'TimeOfDay': ('PropType.timeOfDay', 'Object'),
  'Locale': ('PropType.locale', 'Object'),
  'TextInputType': ('PropType.oneOf(_textInputTypes)', 'TextInputType'),
  'Object': ('PropType.any', 'Object'),
  'FontWeight': ('PropType.fontWeight', 'FontWeight'),
  'Matrix4': ('PropType.matrix4', 'Object'),
  'Rect': ('PropType.rect', 'Object'),
  'RelativeRect': ('PropType.relativeRect', 'Object'),
  'ScrollPhysics': ('PropType.scrollPhysics', 'Object'),
  'ScrollCacheExtent': ('PropType.scrollCacheExtent', 'Object'),
  'StrutStyle': ('PropType.strutStyle', 'Object'),
  'TextHeightBehavior': ('PropType.textHeightBehavior', 'Object'),
  'TextScaler': ('PropType.number', 'Object'),
  'Uint8List': ('PropType.bytes', 'Object'),
  'SliverGridDelegate': ('PropType.gridDelegate', 'Object'),
  'SemanticsSortKey': ('PropType.number', 'Object'),
  'Key': ('PropType.string', 'Object'),
  'Uri': ('PropType.string', 'Object'),
  'File': ('PropType.string', 'Object'),
  'IconThemeData': ('PropType.iconTheme', 'Object'),
  'SystemUiOverlayStyle': ('PropType.systemUiOverlayStyle', 'Object'),
  'AnimationStyle': ('PropType.animationStyle', 'Object'),
  'Radius': ('PropType.number', 'Object'),
  'Icon': ('PropType.icon', 'IconData'),
  'TextAlignVertical': (
    "PropType.oneOf(['top', 'center', 'bottom'])",
    'Object',
  ),
  'MenuStyle': ('PropType.menuStyle', 'Object'),
  'ChipAnimationStyle': ('PropType.chipAnimationStyle', 'Object'),
  'VisualDensity': (
    "PropType.oneOf(['standard', 'comfortable', 'compact', "
        "'adaptivePlatformDensity'])",
    'Object',
  ),
  'NotchedShape': ("PropType.oneOf(['circularNotchedRectangle'])", 'Object'),
  'FloatingActionButtonAnimator': (
    "PropType.oneOf(['scaling', 'noAnimation'])",
    'Object',
  ),
  'FloatingActionButtonLocation': (
    'PropType.oneOf(_fabLocations)',
    'Object',
  ),
};

/// Why a parameter of these types stays out of the catalog, in the
/// language of the inventory (Portuguese).
const _typeReasons = <String, String>{
  'ScrollController': 'controlador: o `id` do nó e os métodos fazem o papel',
  'PageController':
      'controlador: o `bind` (a página) e os métodos do nó fazem o papel',
  'FocusNode': 'foco: os métodos do nó fazem o papel',
  'WidgetStatesController': 'o widget guarda os próprios estados',
  'ScrollBehavior': 'classe de código; o app define com `ScrollConfiguration`',
  'AttributedString': 'a prop de texto simples com o mesmo nome cobre',
  'SemanticsTag': 'marca da árvore de semântica, definida por código',
  'SemanticsProperties': 'as props do construtor sem nome cobrem',
  'AssetBundle': 'o app escolhe o bundle com `DefaultAssetBundle`',
  'Animation': 'animação de código; o widget usa a padrão',
  'CustomClipper':
      'recorte de código; `borderRadius` e o tamanho do filho cobrem as '
      'formas comuns',
  'MouseCursor': 'o cursor do mouse não tem forma JSON',
  'GestureRecognizer': 'vira o evento `tap`',
  'SliverChildDelegate': 'os filhos com `for` fazem o papel',
  'TabController':
      'controlador: o `bind` (o índice da aba) e o método `animateTo` fazem '
      'o papel',
  'ExpansibleController':
      'controlador: o `bind` (aberto ou fechado) e os métodos `expand` e '
      '`collapse` fazem o papel',
  'AnimationController': 'animação de código; o widget usa a padrão',
  'InteractiveInkFeatureFactory': 'efeito de toque de código; o tema define',
  'TextSelectionControls':
      'controles de seleção de código; vale o padrão da plataforma',
  'TextMagnifierConfiguration': 'lupa de código; vale o padrão da plataforma',
  'TextEditingController': 'controlador: o `bind` (o texto) faz o papel',
  'MenuController':
      'controlador: os métodos `open` e `close` do nó fazem o papel',
  'UndoHistoryController':
      'histórico de desfazer de código; o campo guarda o seu',
  'SpellCheckConfiguration':
      'corretor ortográfico de código; vale o padrão da plataforma',
  'ContentInsertionConfiguration':
      'mídia colada pelo teclado chega por código; fica com o app',
  'RadioGroupRegistry': 'automático: o `radioGroup` acima do nó',
  'CalendarDelegate': 'calendário de código; vale o gregoriano',
  'RouteSettings': 'a rota do menu não tem nome; o app não precisa dela',
};

/// Why a parameter of this name stays out of the catalog.
const _nameReasons = <String, String>{
  'restorationId': 'restaurar a posição de rolagem cabe ao app',
  'semanticChildCount': 'o Flutter conta os filhos',
  'findChildIndexCallback': 'o SDK dá a chave dos itens do `for`',
  'findItemIndexCallback': 'o SDK dá a chave dos itens do `for`',
};

/// The keys of a node in the protocol, which no prop can take.
const _nodeKeys = {
  'type',
  'variant',
  'use',
  'with',
  'id',
  'if',
  'for',
  'bind',
  'on',
  'children',
  'slots',
  'fallback',
};

/// Enums of Flutter with a class in the base of the DSL
/// (`package:trama_core/widgets.dart`).
const _coreEnums = {
  'MainAxisAlignment',
  'CrossAxisAlignment',
  'MainAxisSize',
  'TextAlign',
  'FontStyle',
  'Axis',
  'BoxFit',
};

/// The widget fields of `InputDecoration`, slots of the node.
const _decorationSlots = [
  'icon',
  'label',
  'prefix',
  'prefixIcon',
  'suffix',
  'suffixIcon',
  'helper',
  'error',
  'counter',
];

enum _Kind {
  prop,
  event,
  slot,
  listSlot,
  builder,
  child,
  children,

  /// The single `builder` of a `LayoutBuilder`: the children, as a
  /// template with locals.
  childBuilder,

  /// A builder that returns a list of widgets (the `itemBuilder` of
  /// `PopupMenuButton`): a list slot, built once by the DSL.
  listBuilder,

  /// A function that answers at once (a predicate): a prop with an
  /// expression over locals.
  localProp,
}

final class _Param {
  _Param({
    required this.name,
    required this.kind,
    required this.positional,
    required this.required,
    required this.nullable,
    this.propType,
    this.dslType,
    this.builder,
    this.doc,
    this.answers = false,
  });

  final String name;
  final _Kind kind;
  final bool positional;
  final bool required;
  final bool nullable;
  final String? propType;
  final String? dslType;
  final List<(String, String)>? builder;
  final String? doc;

  /// An event whose steps answer the widget with `return`.
  final bool answers;

  /// The JSON name: events lose `on`, builders lose `Builder`.
  String get jsonName => switch (kind) {
    _Kind.event => _eventName(name),
    _Kind.builder => name.substring(0, name.length - 'Builder'.length),
    _Kind.childBuilder => 'children',
    _Kind.listBuilder =>
      '${name.substring(0, name.length - 'Builder'.length)}s',
    _ => name,
  };

  List<String> get locals => [
    for (final (name, kind) in builder ?? const <(String, String)>[])
      if (kind == 'local') name,
  ];
}

/// The event of the callback [name]: `onPressed` is `pressed`; a callback
/// without `on` (`confirmDismiss`) keeps its name.
String _eventName(String name) =>
    name.length > 2 && name.startsWith('on') && name[2] == name[2].toUpperCase()
    ? name[2].toLowerCase() + name.substring(3)
    : name;

final class _Ctor {
  _Ctor(this.variant, this.params);

  final String? variant;
  final List<_Param> params;
}

final class _Component {
  _Component(this.entry, this.ctors, this.dropped);

  final Entry entry;
  final List<_Ctor> ctors;

  /// The parameters left out, with the reason.
  final Map<String, String> dropped;

  _Ctor get unnamed => ctors.firstWhere((ctor) => ctor.variant == null);

  Iterable<_Param> get all => ctors.expand((ctor) => ctor.params);

  Iterable<_Param> kind(_Kind kind) => {
    for (final param in all)
      if (param.kind == kind) param.jsonName: param,
  }.values;
}

/// Generates every output with the SDK at [root] (the repository).
Future<(Outputs, String)> generate(String root) async {
  final collection = AnalysisContextCollection(
    includedPaths: ['$root/packages/trama_components'],
  );
  final session = collection
      .contextFor('$root/packages/trama_components')
      .currentSession;
  Future<LibraryElement> library(String uri) async {
    final result = await session.getLibraryByUri(uri);
    if (result is! LibraryElementResult) {
      throw StateError('could not resolve $uri: $result');
    }
    return result.element;
  }

  final libraries = {
    Origin.widgets: await library('package:flutter/widgets.dart'),
    Origin.material: await library('package:material_ui/material_ui.dart'),
  };
  final enums = <String, List<String>>{};
  final components = [
    for (final entry in entries) _read(entry, libraries[entry.origin]!, enums),
  ];
  final icons = _icons(libraries[Origin.material]!);
  final inventory = StringBuffer();
  for (final component in components) {
    inventory.writeln(_inventoryLine(component));
  }
  return (
    {
      'packages/trama/lib/src/catalog/specs.g.dart': _specs(components),
      'packages/trama/lib/src/catalog/widgets.g.dart': _widgets(components),
      'packages/trama/lib/src/catalog/enums.g.dart': _enums(enums),
      'packages/trama/lib/src/catalog/icons.g.dart': _iconNames(icons),
      'packages/trama_components/lib/src/material/material_icons.g.dart':
          _iconSet(icons),
    },
    inventory.toString(),
  );
}

_Component _read(
  Entry entry,
  LibraryElement library,
  Map<String, List<String>> enums,
) {
  final element = library.exportNamespace.get2(entry.flutter);
  if (element is! ClassElement) {
    throw StateError('${entry.flutter} is not a class of ${library.uri}');
  }
  final dropped = <String, String>{};
  final ctors = <_Ctor>[];
  for (final ctor in element.constructors) {
    final name = ctor.name;
    final variant = name == null || name == 'new' ? null : name;
    if (variant != null && !entry.variants.containsKey(variant)) continue;
    if (ctor.isPrivate) continue;
    final allowed = variant == null ? entry.props : entry.variants[variant];
    final params = <_Param>[];
    for (final parameter in ctor.formalParameters) {
      final pname = parameter.name!;
      if (pname == 'key') continue;
      final local = entry.localProps[pname];
      if (local != null) {
        params.add(
          _Param(
            name: pname,
            kind: _Kind.localProp,
            positional: parameter.isPositional,
            required: false,
            nullable: true,
            propType: local.$2,
            builder: [for (final name in local.$1) (name, 'local')],
            doc: _doc(element, pname),
          ),
        );
        continue;
      }
      final explicit = entry.outside[pname];
      if (explicit != null) {
        dropped[pname] = explicit;
        continue;
      }
      final byName = _nameReasons[pname];
      if (byName != null) {
        dropped[pname] = byName;
        continue;
      }
      if (parameter.metadata.hasDeprecated) {
        dropped[pname] = 'obsoleto no Flutter';
        continue;
      }
      final param = _param(entry, element, parameter, enums);
      if (param == null) {
        dropped[pname] = _reason(parameter.type);
        continue;
      }
      if (param.kind == _Kind.prop && _nodeKeys.contains(pname)) {
        throw StateError(
          '${entry.flutter}.$pname is a key of the node in the protocol; '
          'leave it out with a reason in Entry.outside',
        );
      }
      final keep = switch (param.kind) {
        _Kind.prop => allowed == null || allowed.contains(param.name),
        _Kind.event =>
          entry.events == null || entry.events!.contains(param.name),
        _Kind.slot || _Kind.builder || _Kind.listSlot || _Kind.listBuilder =>
          entry.slots == null || entry.slots!.contains(param.name),
        _Kind.child ||
        _Kind.children ||
        _Kind.childBuilder ||
        _Kind.localProp => true,
      };
      if (keep) {
        params.add(param);
      } else {
        dropped[pname] = 'o builder ainda não desenha';
      }
    }
    ctors.add(_Ctor(variant, params));
  }
  final missing = entry.variants.keys.toSet().difference({
    for (final ctor in ctors) ?ctor.variant,
  });
  if (missing.isNotEmpty) {
    throw StateError('${entry.flutter} has no constructor $missing');
  }
  final used = {for (final ctor in ctors) ...ctor.params.map((p) => p.name)};
  final unknown = entry.outside.keys.toSet().difference({
    ...dropped.keys,
    ...entry.outsideVariants.keys,
  });
  if (unknown.isNotEmpty) {
    throw StateError('${entry.flutter} has no parameter $unknown');
  }
  return _Component(entry, ctors, {
    for (final name in dropped.keys.toList()..sort())
      if (!used.contains(name)) name: dropped[name]!,
    for (final MapEntry(:key, :value) in entry.outsideVariants.entries)
      '${entry.flutter}.$key': value,
  });
}

String _reason(DartType type) {
  final name = _named(type);
  if (name != null) {
    final reason = _typeReasons[name];
    if (reason != null) return reason;
  }
  if (type is FunctionType) {
    return 'callback de código que responde na hora';
  }
  return 'o tipo `${type.getDisplayString()}` não tem forma JSON';
}

_Param? _param(
  Entry entry,
  ClassElement owner,
  FormalParameterElement parameter,
  Map<String, List<String>> enums,
) {
  final name = parameter.name!;
  if (name == 'key') return null;
  final type = parameter.type;
  final nullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final positional = parameter.isPositional;
  final required = parameter.isRequired && !nullable;
  final doc = _doc(owner, name);
  _Param make(
    _Kind kind, {
    String? propType,
    String? dslType,
    List<(String, String)>? builder,
  }) => _Param(
    name: kind == _Kind.children ? _childrenName(name) : name,
    kind: kind,
    positional: positional,
    required: parameter.isRequired,
    nullable: nullable || !required,
    propType: propType,
    dslType: dslType,
    builder: builder,
    doc: doc,
    answers: _answers(type),
  );

  if (type is FunctionType) {
    if (_isWidget(type.returnType) && name == 'builder') {
      return make(
        _Kind.childBuilder,
        builder: [
          for (final p in type.formalParameters)
            (
              p.name ?? 'arg',
              _named(p.type) == 'BuildContext' ? 'context' : 'local',
            ),
        ],
      );
    }
    if (_isWidget(type.returnType) && name.endsWith('Builder')) {
      return make(
        _Kind.builder,
        builder: [
          for (final p in type.formalParameters)
            (
              p.name ?? 'arg',
              _named(p.type) == 'BuildContext'
                  ? 'context'
                  : _isWidget(p.type)
                  ? 'child'
                  : 'local',
            ),
        ],
      );
    }
    final result = type.returnType;
    if (name.endsWith('Builder') &&
        result is InterfaceType &&
        result.element.name == 'List' &&
        result.typeArguments.length == 1 &&
        _isNode(result.typeArguments.single) &&
        type.formalParameters.every((p) => _named(p.type) == 'BuildContext')) {
      return make(_Kind.listBuilder);
    }
    if (name.startsWith('on') && name.length > 2) return make(_Kind.event);
    if (_answers(type)) return make(_Kind.event);
    return null;
  }
  if (_isNode(type)) {
    return make(
      name == 'child' || name == 'sliver' ? _Kind.child : _Kind.slot,
    );
  }
  if (_named(type) == 'SliverChildDelegate' && name == 'delegate') {
    return make(_Kind.children);
  }
  if (type is InterfaceType &&
      type.element.name == 'List' &&
      type.typeArguments.length == 1 &&
      _isNode(type.typeArguments.single)) {
    return make(
      name == 'children' || name == 'slivers' ? _Kind.children : _Kind.listSlot,
    );
  }
  final value = entry.propTypes[name] ?? _value(type, enums);
  if (value == null) return null;
  return make(_Kind.prop, propType: value.$1, dslType: value.$2);
}

(String, String)? _value(DartType type, Map<String, List<String>> enums) {
  if (type is TypeParameterType) return ('PropType.any', 'Object');
  if (type is! InterfaceType) return null;
  final element = type.element;
  final name = element.name!;
  final args = type.typeArguments;
  if ((name == 'List' || name == 'Set' || name == 'Iterable') &&
      args.length == 1) {
    if (_named(args.single) == 'Shadow') return ('PropType.shadows', 'Object');
    if (_named(args.single) == 'TextInputFormatter') {
      return ('PropType.textInputFormatters', 'Object');
    }
    return _value(args.single, enums) == null
        ? null
        : ('PropType.list', 'Object');
  }
  if (name == 'Map' && args.length == 2) {
    final key = args.first;
    final keyOk =
        _named(key) == 'String' ||
        (key is InterfaceType && key.element is EnumElement);
    return keyOk && _value(args.last, enums) != null
        ? ('PropType.map', 'Object')
        : null;
  }
  if (element is EnumElement) {
    final values = [for (final constant in element.constants) constant.name!];
    final code =
        "PropType.oneOf([${values.map((value) => "'$value'").join(', ')}])";
    if (_coreEnums.contains(name)) return (code, name);
    enums[name] = values;
    return (code, 'Object');
  }
  if (name == 'WidgetStateProperty' && type.typeArguments.length == 1) {
    final inner = _value(type.typeArguments.single, enums);
    if (inner == null) return null;
    return ('PropType.states(${inner.$1})', 'Object');
  }
  return _values[name];
}

bool _isWidget(DartType type) => _isA(type, 'Widget');

/// Whether [type] is the class [name] or a subclass of it: a
/// `PreferredSizeWidget` or a `SnackBarAction` is a widget too.
bool _isA(DartType type, String name) =>
    type is InterfaceType &&
    (type.element.name == name ||
        type.allSupertypes.any((supertype) => supertype.element.name == name));

/// The DSL name of the children: the `delegate` of `SliverList` takes the
/// children, as in the other constructors.
String _childrenName(String name) => name == 'delegate' ? 'children' : name;

/// Whether the callback [type] waits for a value, as `confirmDismiss`
/// (`Future<bool?>`): its event answers with `return`.
bool _answers(DartType type) {
  if (type is! FunctionType) return false;
  final result = type.returnType;
  return result is InterfaceType &&
      result.element.name == 'Future' &&
      result.typeArguments.length == 1 &&
      result.typeArguments.single is! VoidType;
}

/// A widget, an `InlineSpan` or one of [_configClasses], which become
/// nodes.
bool _isNode(DartType type) =>
    _isWidget(type) ||
    _isA(type, 'InlineSpan') ||
    _configClasses.contains(_named(type));

/// The classes of Flutter that are not widgets but become nodes the
/// parent reads as data (the configuration nodes).
const _configClasses = {
  'BottomNavigationBarItem',
  'DropdownMenuEntry',
  'ButtonSegment',
};

String? _named(DartType type) =>
    type is InterfaceType ? type.element.name : null;

String? _doc(ClassElement owner, String name) {
  InterfaceElement? element = owner;
  while (element != null) {
    final field = element.getField(name);
    final comment = field?.documentationComment;
    final sentence = comment == null ? null : _firstSentence(comment);
    if (sentence != null) return sentence;
    element = element.supertype?.element;
  }
  return null;
}

String? _firstSentence(String comment) {
  final text = comment
      .split('\n')
      .map((line) => line.replaceFirst(RegExp(r'^\s*/// ?'), ''))
      .map((line) => line.replaceAll(RegExp(r'\{@[^}]*\}'), '').trim())
      .skipWhile((line) => line.isEmpty)
      .takeWhile((line) => line.isNotEmpty)
      .join(' ')
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]'), (m) => '`${m[1]}`')
      .replaceAll('\u2014', ',')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (text.isEmpty) return null;
  final end = text.indexOf('. ');
  final sentence = end < 0 ? text : text.substring(0, end + 1);
  return sentence.endsWith('.') ? sentence : '$sentence.';
}

List<String> _icons(LibraryElement material) {
  final icons = material.exportNamespace.get2('Icons');
  if (icons is! ClassElement) throw StateError('Icons not found');
  return [
    for (final field in icons.fields)
      if (field.isStatic && field.isConst && _named(field.type) == 'IconData')
        field.name!,
  ]..sort();
}

const _header =
    '// GENERATED by tool/catalog_gen from the constructors of the Flutter\n'
    '// SDK. Do not edit: change tool/catalog_gen/lib/entries.dart and run\n'
    '// `fvm dart run tool/catalog_gen/bin/catalog_gen.dart`.\n';

String _set(Iterable<String> names) =>
    '{${names.map((name) => "'$name'").join(', ')}}';

String _props(Iterable<_Param> params, Entry entry) {
  final buffer = StringBuffer('{');
  for (final param in params) {
    if (param.kind != _Kind.prop && param.kind != _Kind.localProp) continue;
    final required =
        param.required && !param.nullable && entry.bind?.$1 != param.name;
    buffer.write(
      "'${param.name}': Prop(${param.propType}${required ? ', required: true' : ''}),",
    );
  }
  for (final MapEntry(:key, :value) in entry.extraProps.entries) {
    buffer.write("'$key': Prop(${value.$1}),");
  }
  buffer.write('}');
  return buffer.toString();
}

String _specs(List<_Component> components) {
  final out = StringBuffer(_header)
    ..writeln('// ignore_for_file: lines_longer_than_80_chars')
    ..writeln()
    ..writeln("import 'package:trama_core/trama.dart';")
    ..writeln()
    ..writeln('const _textInputTypes = [')
    ..writeln(
      "  'text', 'multiline', 'number', 'phone', 'datetime', 'emailAddress',",
    )
    ..writeln(
      "  'url', 'visiblePassword', 'name', 'streetAddress', 'none',",
    )
    ..writeln("  'webSearch', 'twitter',")
    ..writeln('];')
    ..writeln()
    ..writeln('const _fabLocations = [')
    ..writeln(
      "  'startTop', 'miniStartTop', 'centerTop', 'miniCenterTop', 'endTop',",
    )
    ..writeln(
      "  'miniEndTop', 'startFloat', 'miniStartFloat', 'centerFloat',",
    )
    ..writeln(
      "  'miniCenterFloat', 'endFloat', 'miniEndFloat', 'startDocked',",
    )
    ..writeln(
      "  'miniStartDocked', 'centerDocked', 'miniCenterDocked', 'endDocked',",
    )
    ..writeln("  'miniEndDocked', 'endContained',")
    ..writeln('];');
  for (final component in components) {
    final entry = component.entry;
    final unnamed = component.unnamed;
    final variants = [
      for (final ctor in component.ctors)
        if (ctor.variant != null) ctor,
    ];
    final events = [
      ...component.kind(_Kind.event).map((p) => p.jsonName),
      ...entry.extraEvents.values,
    ];
    final slots = {
      ...component.kind(_Kind.slot).map((p) => p.jsonName),
      ...component.kind(_Kind.builder).map((p) => p.jsonName),
      ...entry.extraSlots.keys,
      if (entry.slotsFrom != null) ..._decorationSlots,
    };
    final lists = [
      ...component.kind(_Kind.listSlot).map((p) => p.jsonName),
      ...component.kind(_Kind.listBuilder).map((p) => p.jsonName),
    ];
    final locals = {
      for (final builder in component.kind(_Kind.childBuilder))
        builder.jsonName: builder.locals,
      for (final builder in component.kind(_Kind.builder))
        builder.jsonName: builder.locals,
      for (final MapEntry(:key, :value) in entry.extraSlots.entries)
        if (value.isNotEmpty) key: value,
      for (final param in component.kind(_Kind.localProp))
        param.name: param.locals,
    };
    final children =
        entry.children ??
        (component.kind(_Kind.children).isNotEmpty
            ? 'ChildPolicy.many'
            : component.kind(_Kind.child).isNotEmpty ||
                  component.kind(_Kind.childBuilder).isNotEmpty
            ? 'ChildPolicy.one'
            : null);
    out
      ..writeln()
      ..writeln(
        '/// `${entry.type}`: ${entry.summary}, as Flutter\'s `${entry.flutter}`.',
      )
      ..writeln('///')
      ..writeln('/// ```json')
      ..writeln('/// ${entry.example}')
      ..writeln('/// ```')
      ..writeln('const ${entry.type}Spec = ComponentSpec(')
      ..writeln("  '${entry.type}',")
      ..writeln('  props: ${_props(unnamed.params, entry)},');
    if (variants.isNotEmpty) {
      out.writeln('  variants: {');
      for (final variant in variants) {
        out.writeln(
          "    '${variant.variant}': ${_props(variant.params, entry)},",
        );
      }
      out.writeln('  },');
    }
    if (events.isNotEmpty) out.writeln('  events: ${_set(events)},');
    final answers = [
      for (final event in component.kind(_Kind.event))
        if (event.answers) event.jsonName,
    ];
    if (answers.isNotEmpty) out.writeln('  answers: ${_set(answers)},');
    if (slots.isNotEmpty) out.writeln('  slots: ${_set(slots)},');
    if (lists.isNotEmpty) out.writeln('  listSlots: ${_set(lists)},');
    if (locals.isNotEmpty) {
      out.writeln('  locals: {');
      locals.forEach(
        (slot, names) => out.writeln("    '$slot': ${_set(names)},"),
      );
      out.writeln('  },');
    }
    if (children != null) out.writeln('  children: $children,');
    if (entry.childTypes != null) {
      out.writeln('  childTypes: ${_set(entry.childTypes!)},');
    }
    if (entry.parent != null) out.writeln('  parent: ${_set(entry.parent!)},');
    if (entry.ancestor != null) {
      out.writeln('  ancestor: ${_set(entry.ancestor!)},');
    }
    if (entry.methods.isNotEmpty) {
      out.writeln('  methods: {');
      entry.methods.forEach((name, code) => out.writeln("    '$name': $code,"));
      out.writeln('  },');
    }
    final bind = entry.bind;
    if (bind != null) out.writeln('  bind: ${bind.$2},');
    out.writeln(');');
  }
  out
    ..writeln()
    ..writeln(
      '/// The specs written by the generator, in the order of its entries.',
    )
    ..writeln('const generatedSpecs = <ComponentSpec>[');
  for (final component in components) {
    out.writeln('  ${component.entry.type}Spec,');
  }
  out.writeln('];');
  return out.toString();
}

String _dslType(_Param param, Entry entry) {
  switch (param.kind) {
    case _Kind.event:
      return 'Action?';
    case _Kind.child:
      return param.required && !param.nullable ? 'Widget' : 'Widget?';
    case _Kind.slot:
      return param.required && !param.nullable ? 'Widget' : 'Widget?';
    case _Kind.childBuilder:
      final args = [
        for (final (name, kind) in param.builder!)
          kind == 'context' ? 'BuildContext $name' : 'Expr<Object?> $name',
      ];
      return 'Widget Function(${args.join(', ')})';
    case _Kind.children:
      return 'List<Widget>';
    case _Kind.listSlot:
      return 'List<Widget>?';
    case _Kind.listBuilder:
      const type = 'List<Widget> Function(BuildContext context)';
      return param.required && !param.nullable ? type : '$type?';
    case _Kind.builder:
      final args = [
        for (final (name, kind) in param.builder!)
          switch (kind) {
            'context' => 'BuildContext $name',
            'child' => 'Widget $name',
            _ => 'Expr<Object?> $name',
          },
      ];
      return 'Widget Function(${args.join(', ')})?';
    case _Kind.localProp:
      final args = [for (final name in param.locals) 'Expr<Object?> $name'];
      return 'Object? Function(${args.join(', ')})?';
    case _Kind.prop:
      final base = param.dslType!;
      final required =
          param.required && !param.nullable && entry.bind?.$1 != param.name;
      return required ? base : '$base?';
  }
}

String _builderCall(_Param param, String field) {
  final locals = param.locals;
  var index = 0;
  final args = [
    for (final (_, kind) in param.builder!)
      switch (kind) {
        'context' => 'context',
        'child' => 'const BuilderChild()',
        _ => 'locals[${index++}]',
      },
  ];
  final template =
      "BuilderTemplate(${locals.isEmpty ? 'const []' : "const ${_list(locals)}"}, "
      '(locals) => $field(${args.join(', ')}))';
  return param.kind == _Kind.childBuilder
      ? template
      : '$field == null ? null : $template';
}

String _list(Iterable<String> names) =>
    '[${names.map((name) => "'$name'").join(', ')}]';

String _widgets(List<_Component> components) {
  final out = StringBuffer(_header)
    ..writeln()
    ..writeln("import 'package:trama_core/authoring.dart';")
    ..writeln("import 'package:trama_core/widgets.dart';")
    ..writeln(
      "import 'package:trama_core/widgets.dart' as core show Visibility;",
    )
    ..writeln()
    ..writeln("import 'specs.g.dart';");
  for (final component in components) {
    final entry = component.entry;
    final members = <String, _Param>{};
    for (final param in component.all) {
      final known = members[param.name];
      if (known == null || (!param.required && known.required)) {
        members[param.name] = param;
      }
    }
    final inEvery = {
      for (final name in members.keys)
        if (component.ctors.every(
          (ctor) => ctor.params.any((param) => param.name == name),
        ))
          name,
    };
    String fieldType(_Param param) {
      final type = _dslType(param, entry);
      if (inEvery.contains(param.name) || type.endsWith('?')) return type;
      return param.kind == _Kind.children ? type : '$type?';
    }

    // Extra slots with locals are templates of the unnamed constructor
    // (`separatorBuilder`); those without are plain widgets of every
    // constructor (the `empty` of a scrollable bound to a feed).
    final extraSlots = {
      for (final MapEntry(:key, :value) in entry.extraSlots.entries)
        if (value.isNotEmpty) key: value,
    };
    final plainSlots = [
      for (final MapEntry(:key, :value) in entry.extraSlots.entries)
        if (value.isEmpty) key,
    ];
    final hasVariants = component.ctors.length > 1;
    out
      ..writeln()
      ..writeln(
        '/// Flutter\'s `${entry.flutter}` in the DSL: the `${entry.type}` '
        'component, ${entry.summary}.',
      )
      ..writeln('///')
      ..writeln(
        '/// Generates `{"type": "${entry.type}", ...}` with the '
        'props, events and slots',
      )
      ..writeln('/// of `${entry.type}Spec`.')
      ..writeln('final class ${entry.flutter} extends StatelessWidget {');
    for (final ctor in component.ctors) {
      final name = ctor.variant == null
          ? entry.flutter
          : '${entry.flutter}.${ctor.variant}';
      final positional = [
        for (final param in ctor.params)
          if (param.positional) 'this.${param.name}',
      ];
      final named = <String>['super.key'];
      for (final param in ctor.params) {
        if (param.positional) continue;
        final required =
            param.required &&
            (param.kind == _Kind.prop ||
                param.kind == _Kind.child ||
                param.kind == _Kind.childBuilder ||
                (param.kind == _Kind.listBuilder && !param.nullable) ||
                (param.kind == _Kind.slot && !param.nullable)) &&
            entry.bind?.$1 != param.name;
        if (param.kind == _Kind.children) {
          named.add('this.${param.name} = const []');
        } else {
          named.add('${required ? 'required ' : ''}this.${param.name}');
        }
      }
      for (final key in entry.extraProps.keys) {
        named.add('this.$key');
      }
      for (final key in entry.extraEvents.keys) {
        named.add('this.$key');
      }
      for (final key in plainSlots) {
        named.add('this.$key');
      }
      if (ctor.variant == null) {
        for (final key in extraSlots.keys) {
          named.add('this.${key}Builder');
        }
      }
      if (entry.bind != null) named.add('this.bind');
      final own = {for (final param in ctor.params) param.name};
      final initializers = <String>[
        if (hasVariants)
          '_variant = ${ctor.variant == null ? 'null' : "'${ctor.variant}'"}',
        for (final member in members.values)
          if (!own.contains(member.name))
            member.kind == _Kind.children
                ? '${member.name} = const []'
                : '${member.name} = null',
        if (ctor.variant != null)
          for (final key in extraSlots.keys) '${key}Builder = null',
      ];
      out
        ..writeln()
        ..writeln(
          ctor.variant == null
              ? '  /// Flutter\'s `${entry.flutter}(...)`.'
              : '  /// Flutter\'s `${entry.flutter}.${ctor.variant}(...)`, '
                    'written as `"variant": "${ctor.variant}"`.',
        )
        ..write('  const $name(')
        ..write(positional.map((p) => '$p, ').join())
        ..write('{${named.join(', ')},}')
        ..write(')')
        ..writeln(
          initializers.isEmpty ? ';' : ' : ${initializers.join(', ')};',
        );
    }
    if (hasVariants) {
      out
        ..writeln()
        ..writeln('  final String? _variant;');
    }
    for (final member in members.values) {
      final doc =
          member.doc ??
          switch (member.kind) {
            _Kind.event => 'Runs when `${member.jsonName}` fires.',
            _Kind.builder =>
              'Builds the `${member.jsonName}` slot, with the parameters of '
                  'the builder as locals.',
            _Kind.childBuilder =>
              'Builds the child, with the parameters of the builder as '
                  'locals.',
            _Kind.slot || _Kind.listSlot => 'The `${member.name}` slot.',
            _Kind.listBuilder =>
              'Builds the `${member.jsonName}` list slot, once.',
            _Kind.child => 'The child.',
            _Kind.children => 'The children.',
            _Kind.prop => 'The `${member.name}` of Flutter.',
            _Kind.localProp =>
              'The `${member.name}` of Flutter, an expression over '
                  '${member.locals.map((l) => '`$l`').join(', ')}.',
          };
      out
        ..writeln()
        ..writeln('  /// $doc')
        ..writeln('  final ${fieldType(member)} ${member.name};');
    }
    for (final MapEntry(:key, :value) in entry.extraProps.entries) {
      out.writeln();
      for (final line in _extraPropDocs[key] ?? const ['A trama extra.']) {
        out.writeln('  /// $line');
      }
      out.writeln('  final ${value.$2} $key;');
    }
    for (final key in plainSlots) {
      out
        ..writeln()
        ..writeln('  /// The `$key` slot.')
        ..writeln('  final Widget? $key;');
    }
    for (final MapEntry(:key, :value) in entry.extraEvents.entries) {
      out
        ..writeln()
        ..writeln('  /// Runs when `$value` fires.')
        ..writeln('  final Action? $key;');
    }
    for (final MapEntry(:key, :value) in extraSlots.entries) {
      final args = [
        'BuildContext context',
        for (final local in value) 'Expr<Object?> $local',
      ];
      out
        ..writeln()
        ..writeln(
          '  /// Builds the `$key` slot, with ${value.isEmpty ? 'no locals' : value.map((v) => '`$v`').join(', ')}.',
        )
        ..writeln(
          '  final Widget Function(${args.join(', ')})? ${key}Builder;',
        );
    }
    final bind = entry.bind;
    if (bind != null) {
      out
        ..writeln()
        ..writeln(
          '  /// The state the component reads and writes (its '
          '`${bind.$1}`).',
        )
        ..writeln('  final Ref<${bind.$3}>? bind;');
    }
    out
      ..writeln()
      ..writeln('  @override')
      ..writeln('  Widget build(BuildContext context) {');
    if (entry.check != null) out.writeln('    ${entry.check}');
    final props = [
      for (final member in members.values)
        if (member.kind == _Kind.prop) "'${member.name}': ${member.name}",
      for (final member in members.values)
        if (member.kind == _Kind.localProp)
          "'${member.name}': ${_exprTemplateCall(member)}",
      for (final key in entry.extraProps.keys) "'$key': $key",
    ];
    final events = [
      for (final member in members.values)
        if (member.kind == _Kind.event) "'${member.jsonName}': ${member.name}",
      for (final MapEntry(:key, :value) in entry.extraEvents.entries)
        "'$value': $key",
    ];
    final slots = [
      // The widgets of the decoration first: a builder with the same name
      // (the `errorBuilder` of a form field) takes the slot when set.
      if (entry.slotsFrom != null) '...?${entry.slotsFrom}?.slots',
      for (final member in members.values)
        if (member.kind == _Kind.slot) "'${member.jsonName}': ${member.name}",
      for (final member in members.values)
        if (member.kind == _Kind.builder)
          "'${member.jsonName}': ?${_builderCall(member, member.name)}",
      for (final MapEntry(:key, :value) in extraSlots.entries)
        "'$key': ${_extraSlotCall(key, value)}",
      for (final key in plainSlots) "'$key': $key",
    ];
    final lists = [
      for (final member in members.values)
        if (member.kind == _Kind.listSlot)
          "'${member.jsonName}': ?${member.name}",
      for (final member in members.values)
        if (member.kind == _Kind.listBuilder)
          fieldType(member).endsWith('?')
              ? "'${member.jsonName}': ?${member.name}?.call(context)"
              : "'${member.jsonName}': ${member.name}(context)",
    ];
    final childMember = members.values
        .where(
          (m) =>
              m.kind == _Kind.child ||
              m.kind == _Kind.children ||
              m.kind == _Kind.childBuilder,
        )
        .firstOrNull;
    final local = [
      for (final member in members.values)
        if (member.kind == _Kind.builder || member.kind == _Kind.childBuilder)
          'final ${member.name} = this.${member.name};',
      for (final key in extraSlots.keys)
        'final ${key}Builder = this.${key}Builder;',
      for (final member in members.values)
        if (member.kind == _Kind.localProp)
          'final ${member.name} = this.${member.name};',
    ];
    for (final line in local) {
      out.writeln('    $line');
    }
    out
      ..writeln('    return Node(')
      ..writeln('      ${entry.type}Spec,')
      ..writeln('      key: key,');
    if (hasVariants) out.writeln('      variant: _variant,');
    if (props.isNotEmpty) out.writeln('      props: {${props.join(', ')}},');
    if (events.isNotEmpty) out.writeln('      on: {${events.join(', ')}},');
    if (slots.isNotEmpty) out.writeln('      slots: {${slots.join(', ')}},');
    if (lists.isNotEmpty) {
      out.writeln('      listSlots: {${lists.join(', ')}},');
    }
    if (childMember != null) {
      out.writeln(
        childMember.kind == _Kind.childBuilder
            ? '      children: [${_builderCall(childMember, childMember.name)}],'
            : childMember.kind == _Kind.children
            ? '      children: ${childMember.name},'
            : fieldType(childMember).endsWith('?')
            ? '      children: [?${childMember.name}],'
            : '      children: [${childMember.name}],',
      );
    }
    if (bind != null) out.writeln('      bind: bind,');
    out
      ..writeln('    );')
      ..writeln('  }')
      ..writeln('}');
  }
  return out.toString();
}

String _exprTemplateCall(_Param param) {
  final locals = param.locals;
  final args = [for (var i = 0; i < locals.length; i++) 'locals[$i]'];
  return '${param.name} == null ? null : ExprTemplate(const ${_list(locals)}, '
      '(locals) => ${param.name}(${args.join(', ')}))';
}

/// The dartdoc of the props trama adds, by name.
const _extraPropDocs = {
  'enabled': [
    'A trama extra: whether the widget accepts input, where',
    'Flutter would get a `null` callback.',
  ],
  'feed': [
    'A trama extra: the feed whose items the list shows. Near the end of',
    'the list the next page loads by itself, and the slots `loading`,',
    '`error`, `empty`, `end`, `loadingMore` and `moreError` show by status.',
  ],
  'endReachedThreshold': [
    'A trama extra: how many items before the end `endReached` fires (and',
    'the next page of the `feed` loads); 3 when absent.',
  ],
};

String _extraSlotCall(String slot, List<String> locals) {
  final builder = '${slot}Builder';
  return "$builder == null ? null : BuilderTemplate(${locals.isEmpty ? 'const []' : 'const ${_list(locals)}'}, "
      '(locals) => $builder(context, '
      '${[for (var i = 0; i < locals.length; i++) 'locals[$i]'].join(', ')}))';
}

String _enums(Map<String, List<String>> enums) {
  final out = StringBuffer(_header)..writeln();
  out.writeln('// The enums of Flutter used by the generated components, with');
  out.writeln('// the same names and values; the JSON writes the value name.');
  for (final MapEntry(:key, :value)
      in (enums.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) {
    out
      ..writeln()
      ..writeln("/// Flutter's `$key`, written by value name.")
      ..writeln('enum $key {');
    for (final name in value) {
      out
        ..writeln('  /// Written as `$name`.')
        ..writeln('  $name,')
        ..writeln();
    }
    out.writeln('}');
  }
  return out.toString();
}

String _iconNames(List<String> icons) {
  final out = StringBuffer(_header)
    ..writeln(
      '// ignore_for_file: constant_identifier_names, '
      'public_member_api_docs',
    )
    ..writeln()
    ..writeln("import 'package:trama_core/widgets.dart';")
    ..writeln()
    ..writeln(
      '/// The names of every icon of Material (`Icons` of Flutter), the',
    )
    ..writeln('/// icon set `trama_components/material.dart` registers.')
    ..writeln('const materialIconNames = <String>[');
  for (final name in icons) {
    out.writeln("  '$name',");
  }
  out
    ..writeln('];')
    ..writeln()
    ..writeln('/// The icons of Material with the names of Flutter\'s `Icons`:')
    ..writeln(
      '/// `Icon(Icons.refresh)` writes `{"type": "icon", "icon": '
      '"refresh"}`.',
    )
    ..writeln('abstract final class Icons {');
  for (final name in icons) {
    out.writeln("  static const $name = IconData('$name');");
  }
  out.writeln('}');
  return out.toString();
}

String _iconSet(List<String> icons) {
  final out = StringBuffer(_header)
    ..writeln()
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln("import 'package:trama_flutter/trama_flutter.dart';")
    ..writeln()
    ..writeln(
      '/// Every icon of Material by the name of its constant in '
      '`Icons`, the',
    )
    ..writeln('/// icon set `materialComponents` registers.')
    ..writeln('const materialIcons = IconSet({');
  for (final name in icons) {
    out.writeln("  '$name': Icons.$name,");
  }
  out.writeln('});');
  return out.toString();
}

String _inventoryLine(_Component component) {
  final entry = component.entry;
  final parts = <String>[
    '- **`${entry.type}`** ← `${entry.flutter}`',
    if (entry.variants.isNotEmpty)
      'variantes: ${entry.variants.keys.map((v) => '`$v`').join(', ')}',
    'props: ${[for (final p in component.kind(_Kind.prop)) p.name, for (final p in component.kind(_Kind.localProp)) '${p.name} (expressão com ${p.locals.join(', ')})', ...entry.extraProps.keys].join(', ')}',
    if (entry.children == 'ChildPolicy.many')
      'filhos: muitos, mostra o primeiro visível'
    else if (component.kind(_Kind.children).isNotEmpty)
      'filhos: muitos'
    else if (component.kind(_Kind.child).isNotEmpty)
      'filhos: um'
    else if (component.kind(_Kind.childBuilder).isNotEmpty)
      'filhos: um, modelo com os locais '
          '${component.kind(_Kind.childBuilder).single.locals.join(', ')}',
    if (component.kind(_Kind.slot).isNotEmpty ||
        component.kind(_Kind.builder).isNotEmpty ||
        entry.extraSlots.isNotEmpty)
      'slots: ${[...component.kind(_Kind.slot).map((p) => p.jsonName), ...component.kind(_Kind.builder).map((p) => '${p.jsonName}*'), for (final MapEntry(:key, :value) in entry.extraSlots.entries) value.isEmpty ? key : '$key*'].join(', ')}',
    if (component.kind(_Kind.listSlot).isNotEmpty ||
        component.kind(_Kind.listBuilder).isNotEmpty)
      'slots de lista: ${[...component.kind(_Kind.listSlot).map((p) => p.jsonName), ...component.kind(_Kind.listBuilder).map((p) => p.jsonName)].join(', ')}',
    if (component.kind(_Kind.event).isNotEmpty || entry.extraEvents.isNotEmpty)
      'eventos: ${[...component.kind(_Kind.event).map((p) => p.jsonName), ...entry.extraEvents.values].join(', ')}',
    if (component.kind(_Kind.event).any((event) => event.answers))
      'respondem com return: ${[
        for (final event in component.kind(_Kind.event))
          if (event.answers) event.jsonName,
      ].join(', ')}',
    if (entry.bind != null) 'bind: `${entry.bind!.$1}`',
    if (entry.methods.isNotEmpty) 'métodos: ${entry.methods.keys.join(', ')}',
    if (entry.parent != null) 'pai: ${entry.parent!.join(', ')}',
    if (component.dropped.isNotEmpty)
      'ainda fora: ${component.dropped.entries.map((e) => '${e.key} (${e.value})').join('; ')}',
  ];
  return parts.join(' · ');
}

/// Writes [outputs] under [root] formatted with `dart format`; with
/// [check], compares instead and returns the paths out of date.
Future<List<String>> write(
  String root,
  Outputs outputs, {
  bool check = false,
}) async {
  final temp = Directory.systemTemp.createTempSync('catalog_gen');
  try {
    final files = <String, File>{};
    for (final MapEntry(:key, :value) in outputs.entries) {
      final file = File('${temp.path}/${files.length}.dart')
        ..writeAsStringSync(value);
      files[key] = file;
    }
    final format = await Process.run(Platform.resolvedExecutable, [
      'format',
      for (final file in files.values) file.path,
    ]);
    if (format.exitCode != 0) {
      throw StateError('dart format failed:\n${format.stderr}${format.stdout}');
    }
    final stale = <String>[];
    for (final MapEntry(:key, :value) in files.entries) {
      final target = File('$root/$key');
      final text = value.readAsStringSync();
      if (target.existsSync() && target.readAsStringSync() == text) continue;
      stale.add(key);
      if (!check) {
        target.parent.createSync(recursive: true);
        target.writeAsStringSync(text);
      }
    }
    return stale;
  } finally {
    temp.deleteSync(recursive: true);
  }
}
