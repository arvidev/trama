import '../contract/catalog.dart';
import '../contract/prop_type.dart';
import '../contract/sdk_action_specs.dart';
import '../errors.dart';
import '../expr/ast.dart';
import '../protocol/action_step.dart';
import '../protocol/document.dart';
import '../protocol/document_codec.dart';
import '../protocol/versions.dart';
import 'capabilities.dart';

/// What a document needs from the app: protocol, grammar and the minimum
/// version of each component, action, function and service it uses.
///
/// The export computes it with [requirementsOf] and writes it as the
/// `requires` of each manifest candidate; the app compares it with its
/// [Capabilities].
///
/// ```dart
/// final requires = requirementsOf(document, catalog);
/// requires.missingFrom(registry.capabilities);
/// // [] or, for an old app: [component shop.card v2, service shop.orders v1]
/// ```
final class Requirements {
  /// Creates the requirements of a document. [unknown] holds categories
  /// this SDK does not know, as [Requirements.fromJson] found them.
  Requirements({
    required this.sdui,
    required this.expr,
    Map<String, int> components = const {},
    Map<String, int> actions = const {},
    Map<String, int> functions = const {},
    Map<String, int> services = const {},
    Map<String, Object?> unknown = const {},
  }) : components = _sorted(components),
       actions = _sorted(actions),
       functions = _sorted(functions),
       services = _sorted(services),
       unknown = Map.unmodifiable({
         for (final name in unknown.keys.toList()..sort()) name: unknown[name],
       }) {
    for (final name in this.unknown.keys) {
      if (knownKeys.contains(name)) {
        throw ArgumentError.value(
          name,
          'unknown',
          'is a known requirement category',
        );
      }
    }
  }

  /// Reads the form written by [toJson]; a missing `services` is empty.
  ///
  /// A category this SDK does not know (say `templates`, added by a newer
  /// export) is kept in [unknown] and makes [missingFrom] fail closed: the
  /// app cannot tell whether it supports it, so it does not open the
  /// candidate.
  factory Requirements.fromJson(Map<String, Object?> json) => Requirements(
    sdui: _int(json['sdui'], 'requires.sdui'),
    expr: _int(json['expr'], 'requires.expr'),
    components: _versions(json['components'], 'requires.components'),
    actions: _versions(json['actions'], 'requires.actions'),
    functions: _versions(json['functions'], 'requires.functions'),
    services: json['services'] == null
        ? const {}
        : _versions(json['services'], 'requires.services'),
    unknown: {
      for (final MapEntry(:key, :value) in json.entries)
        if (!knownKeys.contains(key)) key: value,
    },
  );

  /// The categories of `requires` this SDK reads.
  static const knownKeys = {
    'actions',
    'components',
    'expr',
    'functions',
    'sdui',
    'services',
  };

  /// The protocol version of the document.
  final int sdui;

  /// The expression grammar version the document needs.
  final int expr;

  /// Component versions by name.
  final Map<String, int> components;

  /// Action versions by name.
  final Map<String, int> actions;

  /// Function versions by name.
  final Map<String, int> functions;

  /// Service versions by name.
  final Map<String, int> services;

  /// Categories of `requires` this SDK does not know, with their JSON
  /// values, sorted by name. Kept so [toJson] writes them back unchanged;
  /// any of them makes [missingFrom] report `unknown requirement <name>`.
  final Map<String, Object?> unknown;

  /// Lists what [capabilities] lacks, such as `component shop.card v2`
  /// (also `protocol` and `grammar` mismatches, and
  /// `unknown requirement templates` for each category in [unknown]);
  /// empty when it can open the document.
  List<String> missingFrom(Capabilities capabilities) => [
    if (sdui < capabilities.protocol.min || sdui > capabilities.protocol.max)
      'sdui $sdui',
    if (expr > capabilities.grammar) 'expr $expr',
    ..._missing('component', components, capabilities.components),
    ..._missing('action', actions, capabilities.actions),
    ..._missing('function', functions, capabilities.functions),
    ..._missing('service', services, capabilities.services),
    for (final name in unknown.keys) 'unknown requirement $name',
  ];

  /// The JSON form of `requires` in the manifest, with the [unknown]
  /// categories as they were read.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{
      'actions': actions,
      'components': components,
      'expr': expr,
      'functions': functions,
      'sdui': sdui,
      'services': services,
      ...unknown,
    };
    return {for (final key in json.keys.toList()..sort()) key: json[key]};
  }

  static Iterable<String> _missing(
    String kind,
    Map<String, int> required,
    Map<String, int> available,
  ) sync* {
    for (final MapEntry(:key, :value) in required.entries) {
      final version = available[key];
      if (version == null || version < value) yield '$kind $key v$value';
    }
  }

  static Map<String, int> _sorted(Map<String, int> versions) =>
      Map.unmodifiable({
        for (final name in versions.keys.toList()..sort()) name: versions[name],
      });

  static Map<String, int> _versions(Object? json, String path) {
    if (json is! Map) {
      throw TramaFormatException(
        'expected a name → version object',
        path: path,
      );
    }
    return {
      for (final MapEntry(:key, :value) in json.entries)
        '$key': _int(value, '$path.$key'),
    };
  }
}

int _int(Object? value, String path) {
  if (value is int) return value;
  throw TramaFormatException('expected an integer', path: path);
}

/// Computes the requirements of [document] with the versions of [catalog]
/// (the catalog the export validates against). A node with `fallback` does
/// not require its own component. Each `fetch` requires the service it
/// names (always a constant), with the version of the catalog
/// `ServiceSpec`.
///
/// `sdui` is the version written in the document, which the export sets
/// to the smallest one the document needs. `expr` is the smallest grammar
/// version its expressions need, not the newest this SDK reads: a screen
/// that uses nothing new keeps opening in older apps.
Requirements requirementsOf(TramaDocument document, TramaCatalog catalog) {
  final components = <String, int>{};
  final actions = <String, int>{};
  final services = <String, int>{};
  final functions = <String, int>{};
  void component(TramaNode node) {
    final type = node.type;
    if (type != null && node.fallback == null) {
      components[type] = catalog.components[type]?.version ?? 1;
    }
  }

  void expression(TramaExpr expr) {
    expr.visitCalls((name) {
      if (!document.functions.containsKey(name)) {
        functions[name] = catalog.functions[name]?.version ?? 1;
      }
    });
  }

  late final void Function(ActionStep step) action;

  // A node passed to an action (the `child` of a dialog) is not part of the
  // tree: its components, actions and functions are visited here.
  void nodeArgument(TramaNode root) => root.visit((node) {
    component(node);
    if (node.condition case final condition?) expression(condition);
    if (node.bind case final bind?) expression(bind);
    if (node.repeat case final repeat?) {
      expression(repeat.each);
      if (repeat.key case final key?) expression(key);
    }
    for (final value in [...node.props.values, ...node.withArgs.values]) {
      value.visitExpressions(expression);
    }
    for (final handler in node.on.values) {
      for (final step in handler.steps) {
        step.visit(action);
        step.visitExpressions(expression);
      }
    }
  });

  action = (step) {
    if (step is! CallStep) return;
    final spec = catalog.actions[step.name];
    actions[step.name] = spec?.version ?? 1;
    spec?.args.forEach((key, prop) {
      if (prop.type is! NodeType || step.rawArgs[key] == null) return;
      try {
        nodeArgument(
          DocumentCodec.node(step.rawArgs[key], '${step.location}.$key'),
        );
      } on TramaFormatException {
        // Validation reports it as `node-arg`.
      }
    });
    if (step.name == SdkActionSpecs.fetch.name) {
      if (step.args['service'] case TramaConstant(
        value: final String service,
      )) {
        services[service] = catalog.services[service]?.version ?? 1;
      }
    }
  };

  document.visitNodes(component);
  document.visitActions(action);
  document.visitExpressions(expression);
  return Requirements(
    sdui: document.version,
    expr: minimumGrammarVersion(document),
    components: components,
    actions: actions,
    functions: functions,
    services: services,
  );
}
