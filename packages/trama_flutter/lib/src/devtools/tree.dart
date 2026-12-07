import 'package:trama_core/renderer.dart';

/// The JSON of [node] as the document has it, without its child nodes
/// (`children`, slots and `fallback` list the ids of theirs) and with each
/// handler of `on` reduced to its number of steps.
Map<String, Object?> nodeSource(TramaNode node) => {
  if (!node.id.startsWith('@')) 'id': node.id,
  'type': ?node.type,
  'variant': ?node.variant,
  'use': ?node.template,
  if (node.withArgs.isNotEmpty)
    'with': {
      for (final MapEntry(:key, :value) in node.withArgs.entries)
        key: valueSource(value),
    },
  if (node.condition case final condition?) 'if': condition.source,
  if (node.repeat case final repeat?)
    'for': {
      'each': repeat.each.source,
      'as': repeat.item,
      'index': repeat.index,
      if (repeat.key case final key?) 'key': key.source,
    },
  if (node.bind case final bind?) 'bind': bind.source,
  for (final MapEntry(:key, :value) in node.props.entries)
    key: valueSource(value),
  if (node.on.isNotEmpty)
    'on': {
      for (final MapEntry(:key, :value) in node.on.entries)
        key: '${value.steps.length} steps',
    },
  if (node.children.isNotEmpty)
    'children': [for (final child in node.children) '#${child.id}'],
  for (final MapEntry(:key, :value) in node.slots.entries) key: '#${value.id}',
  for (final MapEntry(:key, :value) in node.listSlots.entries)
    key: [for (final child in value) '#${child.id}'],
  if (node.fallback case final fallback?) 'fallback': '#${fallback.id}',
};

/// The JSON form of [value]: expressions as `{"$": source}`.
Object? valueSource(TramaValue value) => switch (value) {
  TramaConstant(:final value) => value,
  TramaExprValue(:final expr) => {r'$': expr.source},
  TramaListValue(:final items) => [for (final item in items) valueSource(item)],
  TramaMapValue(:final entries) => {
    for (final MapEntry(:key, :value) in entries.entries)
      key: valueSource(value),
  },
};

/// The nodes under [node], each with the slot it fills (`null` for
/// `children`).
Iterable<(TramaNode, String?)> childNodes(TramaNode node) sync* {
  for (final child in node.children) {
    yield (child, null);
  }
  for (final MapEntry(:key, :value) in node.slots.entries) {
    yield (value, key);
  }
  for (final MapEntry(:key, :value) in node.listSlots.entries) {
    for (final child in value) {
      yield (child, key);
    }
  }
  if (node.fallback case final fallback?) yield (fallback, 'fallback');
}

/// The node [id] of [document], in its tree or its templates.
TramaNode? findNode(TramaDocument document, String id) {
  TramaNode? search(TramaNode node) {
    if (node.id == id) return node;
    for (final (child, _) in childNodes(node)) {
      final found = search(child);
      if (found != null) return found;
    }
    return null;
  }

  return search(document.root) ??
      document.templates.values.map(search).nonNulls.firstOrNull;
}

/// A path a build read, as the state changes name it: `cart.items`
/// (relative to the state), `env.locale` or `params.id`.
String readPath(TramaPath path) =>
    path.isNotEmpty && path.first == Protocol.stateRoot
    ? formatPath(path.sublist(1))
    : formatPath(path);

/// Whether a write to [written] changes what reads [read]: one is the
/// other or contains it.
bool overlaps(String written, String read) =>
    written.isEmpty ||
    read.isEmpty ||
    written == read ||
    _inside(written, read) ||
    _inside(read, written);

bool _inside(String path, String parent) =>
    path.startsWith(parent) &&
    (path[parent.length] == '.' || path[parent.length] == '[');
