import 'dart:convert';

import '../domain/contract/catalog.dart';
import '../domain/contract/specs.dart';

/// The contracts of [catalog] as JSON, for tools and agents that write
/// screens: what `trama export --describe` writes.
///
/// ```json
/// {"version": 1,
///  "components": {"filledButton": {"version": 1, "children": "one",
///    "props": {"style": {"type": "buttonStyle"}},
///    "variants": {"tonal": {}, "icon": {"icon": {"type": "node"}}},
///    "events": ["pressed", "longPress"], "slots": [], "listSlots": [],
///    "locals": {}, "methods": {}}},
///  "actions": {"shop.pay": {"version": 1,
///    "args": {"amount": {"type": "number", "required": true}}}},
///  "functions": {"upper": {"version": 1, "minArgs": 1, "maxArgs": 1}},
///  "services": {"shop.api": {"version": 1}},
///  "icons": ["add"]}
/// ```
///
/// Prop types are written as `Prop.toJson` writes them. Keys of a spec
/// that are empty or at their default are left out, except `props`,
/// `events` and `children` of the components.
Map<String, Object?> describeCatalog(TramaCatalog catalog) {
  List<String> sorted(Iterable<String> names) => names.toList()..sort();
  Map<String, Object?> props(Map<String, Prop> props) => {
    for (final name in sorted(props.keys)) name: props[name]!.toJson(),
  };

  return {
    'version': 1,
    'components': {
      for (final name in sorted(catalog.components.keys))
        name: _component(catalog.components[name]!, props, sorted),
    },
    'actions': {
      for (final name in sorted(catalog.actions.keys))
        name: {
          'version': catalog.actions[name]!.version,
          'args': props(catalog.actions[name]!.args),
          if (catalog.actions[name]!.sensitive) 'sensitive': true,
          if (catalog.actions[name]!.timeout case final Duration timeout)
            'timeoutMs': timeout.inMilliseconds,
        },
    },
    'functions': {
      for (final name in sorted(catalog.functions.keys))
        name: {
          'version': catalog.functions[name]!.version,
          'minArgs': ?catalog.functions[name]!.minArgs,
          'maxArgs': ?catalog.functions[name]!.maxArgs,
        },
    },
    'services': {
      for (final name in sorted(catalog.services.keys))
        name: {
          'version': catalog.services[name]!.version,
          if (catalog.services[name]!.sensitive) 'sensitive': true,
          if (catalog.services[name]!.timeout case final Duration timeout)
            'timeoutMs': timeout.inMilliseconds,
        },
    },
    'icons': sorted(catalog.icons),
  };
}

Map<String, Object?> _component(
  ComponentSpec spec,
  Map<String, Object?> Function(Map<String, Prop>) props,
  List<String> Function(Iterable<String>) sorted,
) => {
  'version': spec.version,
  'children': spec.children.name,
  'props': props(spec.props),
  if (spec.variants.isNotEmpty)
    'variants': {
      for (final name in sorted(spec.variants.keys))
        name: props(spec.variants[name]!),
    },
  'events': sorted(spec.events),
  if (spec.answers.isNotEmpty) 'answers': sorted(spec.answers),
  if (spec.slots.isNotEmpty) 'slots': sorted(spec.slots),
  if (spec.listSlots.isNotEmpty) 'listSlots': sorted(spec.listSlots),
  if (spec.locals.isNotEmpty)
    'locals': {
      for (final name in sorted(spec.locals.keys))
        name: sorted(spec.locals[name]!),
    },
  if (spec.childTypes case final Set<String> types) 'childTypes': sorted(types),
  if (spec.parent case final Set<String> types) 'parent': sorted(types),
  if (spec.ancestor case final Set<String> types) 'ancestor': sorted(types),
  if (spec.methods.isNotEmpty)
    'methods': {
      for (final name in sorted(spec.methods.keys))
        name: {'args': props(spec.methods[name]!.args)},
    },
  if (spec.bind case final bind?) 'bind': bind.toJson(),
  if (spec.sensitive) 'sensitive': true,
};

/// [describeCatalog] as indented JSON with a trailing newline.
String formatCatalogDescription(TramaCatalog catalog) =>
    '${const JsonEncoder.withIndent('  ').convert(describeCatalog(catalog))}\n';
