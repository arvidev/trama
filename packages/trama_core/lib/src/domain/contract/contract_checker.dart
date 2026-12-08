import 'dart:convert';

import 'catalog.dart';
import 'issue.dart';
import 'specs.dart';

/// The shape of a node as the [ContractChecker] sees it: what a node read
/// from JSON and a node built by the DSL have in common.
///
/// ```dart
/// const shape = NodeShape(
///   props: {'title': 'Coffee', 'price': ContractChecker.computed},
///   events: ['tap'],
/// );
/// ```
final class NodeShape {
  /// Describes a node.
  const NodeShape({
    this.props = const {},
    this.variant,
    this.events = const [],
    this.slots = const [],
    this.listSlots = const [],
    this.children = 0,
    this.childTypes = const [],
    this.repeatedChild = false,
    this.bind = false,
    this.fallback = false,
  });

  /// The `variant` of the node, or `null` for the unnamed constructor.
  final String? variant;

  /// The names of the slots filled with a list of nodes.
  final Iterable<String> listSlots;

  /// The types of the child nodes that are components (template nodes,
  /// with `use`, are left out).
  final Iterable<String> childTypes;

  /// The constant value of each prop, or [ContractChecker.computed] when it
  /// comes from an expression. `null` is the same as a missing prop.
  final Map<String, Object?> props;

  /// The names of the handled events.
  final Iterable<String> events;

  /// The names of the filled slots.
  final Iterable<String> slots;

  /// How many child nodes, counting each `for` as one.
  final int children;

  /// Whether some child has `for`.
  final bool repeatedChild;

  /// Whether the node has `bind`.
  final bool bind;

  /// The node has a `fallback`: an unknown component is only a warning.
  final bool fallback;
}

/// The contract rules of components, actions and functions, used by the
/// document validation and by the authoring DSL.
///
/// It is the single source of these rules: `tramaValidate` collects every
/// issue, the DSL fails on the first one. Tools can use it directly:
///
/// ```dart
/// final checker = ContractChecker(catalog);
/// checker.node('shop.productCard', shape, 'root');
/// checker.call('shop.pay', {'amount': 'ten'}, 'root.on.tap[0]');
/// // [error arg-type at root.on.tap[0].amount: ...]
/// ```
///
/// Codes: `unknown-component`, `missing-prop`, `prop-type`,
/// `unknown-prop` (warning), `unknown-variant`, `variant-prop` (warning),
/// `unknown-event`, `unknown-slot`, `slot-shape`, `children`,
/// `child-type`, `parent`, `bind-unsupported`, `unknown-action`,
/// `missing-arg`, `arg-type`, `unknown-arg` (warning), `method-unknown`,
/// `unknown-function` and `function-arity`.
final class ContractChecker {
  /// A checker of the specs in [catalog].
  const ContractChecker(this.catalog);

  /// The specs the checks use.
  final TramaCatalog catalog;

  /// Marks a value only known when an expression is evaluated: required
  /// checks pass and type checks are skipped.
  static const Object computed = _Computed();

  /// Checks a node of [type] against its spec in [catalog]; an unknown
  /// type is an `unknown-component` issue (a warning when the node has a
  /// fallback).
  List<TramaIssue> node(String type, NodeShape shape, String path) {
    final spec = catalog.components[type];
    if (spec == null) {
      return [
        TramaIssue(
          'unknown-component',
          path,
          'component "$type" is not in the catalog',
          severity: shape.fallback ? Severity.warning : Severity.error,
        ),
      ];
    }
    return component(spec, shape, path);
  }

  /// Checks a call to [action] with constant [args] (computed ones as
  /// [computed]); an action missing from [catalog] is `unknown-action`.
  List<TramaIssue> call(String action, Map<String, Object?> args, String path) {
    final spec = catalog.actions[action];
    if (spec == null) {
      return [
        TramaIssue(
          'unknown-action',
          path,
          'action "$action" is not in the catalog',
        ),
      ];
    }
    return ContractChecker.action(spec, args, path);
  }

  /// Checks that [function] exists in [catalog] and accepts [count]
  /// arguments (`unknown-function`, `function-arity`).
  List<TramaIssue> arity(String function, int count, String path) {
    final spec = catalog.functions[function];
    if (spec == null) {
      return [
        TramaIssue(
          'unknown-function',
          path,
          'function "$function" is neither in the document nor in the catalog',
        ),
      ];
    }
    if (spec.acceptsArity(count)) return const [];
    return [
      TramaIssue(
        'function-arity',
        path,
        'function "$function" got $count argument(s); expects ${_arity(spec)}',
      ),
    ];
  }

  /// Checks props, variant, events, slots, children and `bind` of a node
  /// against [spec].
  static List<TramaIssue> component(
    ComponentSpec spec,
    NodeShape shape,
    String path,
  ) {
    final type = spec.name;
    final issues = <TramaIssue>[];
    final variant = shape.variant;
    var props = spec.props;
    if (variant != null) {
      final declared = spec.variants[variant];
      if (declared == null) {
        issues.add(
          TramaIssue(
            'unknown-variant',
            '$path.variant',
            'variant "$variant" is not declared in "$type"; '
                '${_declared(spec.variants.keys)}',
          ),
        );
      } else {
        props = declared;
      }
    }
    shape.props.forEach((key, value) {
      final prop = props[key];
      if (prop == null) {
        final elsewhere =
            spec.props.containsKey(key) ||
            spec.variants.values.any((props) => props.containsKey(key));
        issues.add(
          elsewhere
              ? TramaIssue(
                  'variant-prop',
                  '$path.$key',
                  'prop "$key" of "$type" does not belong to '
                      '${variant == null ? 'the unnamed constructor' : 'the variant "$variant"'}; '
                      '${_declared(props.keys)}',
                  severity: Severity.warning,
                )
              : TramaIssue(
                  'unknown-prop',
                  '$path.$key',
                  'prop "$key" is not declared in "$type"; '
                      '${_declared(props.keys)}',
                  severity: Severity.warning,
                ),
        );
      } else if (identical(value, computed)) {
        if (prop.config) {
          issues.add(
            TramaIssue(
              'prop-type',
              '$path.$key',
              'prop "$key" of "$type" is configuration and takes a constant '
                  '${jsonEncode(prop.type.toJson())}, not an expression: on the '
                  'device it would read as null',
            ),
          );
        }
      } else if (!prop.type.accepts(value)) {
        issues.add(
          TramaIssue(
            'prop-type',
            '$path.$key',
            'prop "$key" of "$type" expects ${jsonEncode(prop.type.toJson())} '
                'and got ${jsonEncode(value)}',
          ),
        );
      }
    });
    props.forEach((key, prop) {
      if (prop.required && shape.props[key] == null) {
        issues.add(
          TramaIssue(
            'missing-prop',
            path,
            'required prop "$key" is missing in "$type"',
          ),
        );
      }
    });
    for (final event in shape.events) {
      if (!spec.events.contains(event)) {
        issues.add(
          TramaIssue(
            'unknown-event',
            '$path.on.$event',
            'event "$event" is not declared in "$type"; '
                '${_declared(spec.events)}',
          ),
        );
      }
    }
    final allSlots = {...spec.slots, ...spec.listSlots};
    void slot(String name, {required bool list}) {
      if (!allSlots.contains(name)) {
        issues.add(
          TramaIssue(
            'unknown-slot',
            '$path.slots.$name',
            'slot "$name" is not declared in "$type"; '
                '${_declared(allSlots)}',
          ),
        );
      } else if (spec.listSlots.contains(name) != list) {
        issues.add(
          TramaIssue(
            'slot-shape',
            '$path.slots.$name',
            list
                ? 'slot "$name" of "$type" takes a single node, not a list'
                : 'slot "$name" of "$type" takes a list of nodes',
          ),
        );
      }
    }

    for (final name in shape.slots) {
      slot(name, list: false);
    }
    for (final name in shape.listSlots) {
      slot(name, list: true);
    }
    final children = switch (spec.children) {
      ChildPolicy.none when shape.children > 0 => '"$type" accepts no children',
      ChildPolicy.one when shape.repeatedChild =>
        '"$type" accepts a single child, without "for": only the first item would show',
      ChildPolicy.one when shape.children > 1 =>
        '"$type" accepts a single child and got ${shape.children} nodes',
      ChildPolicy() => null,
    };
    if (children != null) {
      issues.add(TramaIssue('children', '$path.children', children));
    }
    final accepted = spec.childTypes;
    if (accepted != null) {
      for (final child in shape.childTypes) {
        if (!accepted.contains(child)) {
          issues.add(
            TramaIssue(
              'child-type',
              '$path.children',
              '"$type" accepts only ${_names(accepted)} as children, not '
                  '"$child"',
            ),
          );
        }
      }
    }
    if (shape.bind && spec.bind == null) {
      issues.add(
        TramaIssue(
          'bind-unsupported',
          '$path.bind',
          '"$type" does not accept bind',
        ),
      );
    }
    return issues;
  }

  /// Checks that a node of [spec] may be a child (or slot) of a node of
  /// [parentType]: the `parent` rule of the spec.
  static List<TramaIssue> parentOf(
    ComponentSpec spec,
    String parentType,
    String path,
  ) {
    final allowed = spec.parent;
    if (allowed == null || allowed.contains(parentType)) return const [];
    return [
      TramaIssue(
        'parent',
        path,
        '"${spec.name}" must be a child of ${_names(allowed)}, not of '
            '"$parentType"',
      ),
    ];
  }

  /// Checks that one of [ancestors] (the types of every node above, the
  /// nearest last) satisfies the `ancestor` rule of [spec].
  static List<TramaIssue> ancestorOf(
    ComponentSpec spec,
    Iterable<String> ancestors,
    String path,
  ) {
    final required = spec.ancestor;
    if (required == null || ancestors.any(required.contains)) return const [];
    return [
      TramaIssue(
        'ancestor',
        path,
        '"${spec.name}" must be inside ${_names(required)}',
      ),
    ];
  }

  /// Checks a call to the method [method] of a node of [spec] with the
  /// constant [args]: `method-unknown` when the component does not declare
  /// it, then the arguments as those of an action.
  static List<TramaIssue> method(
    ComponentSpec spec,
    String method,
    Map<String, Object?> args,
    String path,
  ) {
    final declared = spec.methods[method];
    if (declared == null) {
      return [
        TramaIssue(
          'method-unknown',
          '$path.do',
          '"${spec.name}" has no method "$method"; '
              '${_declared(spec.methods.keys)}',
        ),
      ];
    }
    return _args(
      'method "$method" of "${spec.name}"',
      declared.args,
      args,
      path,
    );
  }

  /// Checks the constant [args] of a call against [spec].
  static List<TramaIssue> action(
    ActionSpec spec,
    Map<String, Object?> args,
    String path,
  ) => _args('action "${spec.name}"', spec.args, args, path);

  static List<TramaIssue> _args(
    String owner,
    Map<String, Prop> declared,
    Map<String, Object?> args,
    String path,
  ) {
    final issues = <TramaIssue>[];
    args.forEach((key, value) {
      final prop = declared[key];
      if (prop == null) {
        issues.add(
          TramaIssue(
            'unknown-arg',
            '$path.$key',
            '$owner does not declare the argument "$key"; '
                '${_declared(declared.keys)}',
            severity: Severity.warning,
          ),
        );
      } else if (identical(value, computed)) {
        if (prop.config) {
          issues.add(
            TramaIssue(
              'arg-type',
              '$path.$key',
              'argument "$key" of $owner is configuration and takes a '
                  'constant ${jsonEncode(prop.type.toJson())}, not an '
                  'expression: on the device it would read as null',
            ),
          );
        }
      } else if (!prop.type.accepts(value)) {
        issues.add(
          TramaIssue(
            'arg-type',
            '$path.$key',
            'argument "$key" of $owner expects '
                '${jsonEncode(prop.type.toJson())} and got ${jsonEncode(value)}',
          ),
        );
      }
    });
    declared.forEach((key, prop) {
      if (prop.required && args[key] == null) {
        issues.add(
          TramaIssue(
            'missing-arg',
            path,
            'required argument "$key" is missing in $owner',
          ),
        );
      }
    });
    return issues;
  }

  static String _names(Iterable<String> names) =>
      (names.map((name) => '"$name"').toList()..sort()).join(' or ');

  static String _declared(Iterable<String> names) =>
      names.isEmpty ? 'none declared' : 'declared: ${names.join(', ')}';

  static String _arity(FunctionSpec spec) {
    final min = spec.minArgs;
    final max = spec.maxArgs;
    if (min != null && min == max) return 'exactly $min';
    if (max == null) return 'at least $min';
    if (min == null) return 'at most $max';
    return 'from $min to $max';
  }
}

final class _Computed {
  const _Computed();

  @override
  String toString() => 'computed value';
}
