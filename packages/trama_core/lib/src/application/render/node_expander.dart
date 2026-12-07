import '../../domain/errors.dart';
import '../../domain/protocol/document.dart';
import '../../domain/protocol/path.dart';
import '../../domain/values.dart';
import '../eval/scope.dart';
import '../session/session.dart';
import '../state/store.dart';

/// A node ready to become a component: the document node, its scope and
/// the key that is stable among siblings.
///
/// A renderer builds one component per instance: it resolves the props of
/// [node] in [scope], fires the events of [node] with [scope], and keys the
/// component by [key] so state survives reordering of a `for`.
final class NodeInstance {
  /// Pairs [node] with its [scope] and [key].
  const NodeInstance(this.node, this.scope, this.key);

  /// The node of the document.
  final TramaNode node;

  /// The local variables the node sees, such as the item of `for`.
  final Scope scope;

  /// The key of the instance, stable among siblings.
  final String key;
}

/// Expands [nodes] in [scope]: applies `if`, repeats `for` (with `as`,
/// `index` and a path alias for the item) and computes the key of each
/// instance. A repeated key is reported and gets the index. Whatever is read
/// goes to [tracker].
///
/// This is how `TramaView` turns the children of a node into widgets; a
/// renderer for another platform, or a test, does the same:
///
/// ```dart
/// final tracker = Tracker();
/// for (final instance in expandNodes(
///   session,
///   [session.document.root],
///   TramaSession.rootScope,
///   tracker,
/// )) {
///   final text = instance.node.props['text'];
///   if (text != null) print(session.resolve(text, instance.scope));
/// }
/// session.subscribe(tracker.deps, rebuild);
/// ```
List<NodeInstance> expandNodes(
  TramaSession session,
  Iterable<TramaNode> nodes,
  Scope scope,
  Tracker tracker,
) {
  final instances = <NodeInstance>[];

  bool passes(TramaNode node, Scope scope) {
    final condition = node.condition;
    if (condition == null) return true;
    return tramaTruthy(
      session.evaluateSafe(condition, scope, tracker: tracker, nodeId: node.id),
    );
  }

  for (final node in nodes) {
    final repeat = node.repeat;
    if (repeat == null) {
      if (passes(node, scope)) {
        instances.add(NodeInstance(node, scope, node.id));
      }
      continue;
    }
    final source = session.evaluateSafe(
      repeat.each,
      scope,
      tracker: tracker,
      nodeId: node.id,
    );
    if (source == null) continue;
    if (source is! List) {
      session.report(
        TramaError(
          kind: ErrorKind.expression,
          message: '"for.each" must result in a list',
          nodeId: node.id,
          source: repeat.each.source,
        ),
      );
      continue;
    }
    final base = session.tryPath(repeat.each, scope);
    final keyExpr = repeat.key;
    final items = <(Scope, String)>[];
    for (var i = 0; i < source.length; i++) {
      final itemScope = scope.child(
        {repeat.item: source[i], repeat.index: i},
        aliases: base == null
            ? const {}
            : {
                repeat.item: [...base, i],
              },
      );
      if (!passes(node, itemScope)) continue;
      final key = keyExpr == null
          ? '$i'
          : tramaString(
              session.evaluateSafe(
                keyExpr,
                itemScope,
                tracker: tracker,
                nodeId: node.id,
              ),
            );
      items.add((itemScope, key));
    }
    Set<String>? taken;
    final seen = <String>{};
    for (final (itemScope, given) in items) {
      var key = given;
      if (keyExpr != null && !seen.add(key)) {
        session.report(
          TramaError(
            kind: ErrorKind.build,
            message: 'repeated item key "$key"; using the index',
            nodeId: node.id,
            source: keyExpr.source,
          ),
        );
        final all = taken ??= {for (final (_, key) in items) key};
        key = '$given#${itemScope.lookup(repeat.index)}';
        while (all.contains(key) || !seen.add(key)) {
          key = '$key#';
        }
      }
      instances.add(NodeInstance(node, itemScope, '${node.id}/$key'));
    }
  }
  return instances;
}

/// Instantiates the template of a `use` node in [scope]: evaluates `with`
/// (with a path alias when the argument is a path) in a new scope and
/// expands the root of the template. `null` when the template does not exist
/// or its `if` does not pass.
NodeInstance? instantiateTemplate(
  TramaSession session,
  TramaNode use,
  Scope scope,
  Tracker tracker,
) {
  final name = use.template;
  if (name == null) return null;
  final template = session.document.templates[name];
  if (template == null) return null;
  final values = <String, Object?>{};
  final aliases = <String, TramaPath>{};
  use.withArgs.forEach((key, value) {
    values[key] = session.resolve(
      value,
      scope,
      tracker: tracker,
      nodeId: use.id,
    );
    if (value is TramaExprValue) {
      final path = session.tryPath(value.expr, scope);
      if (path != null) aliases[key] = path;
    }
  });
  final instances = expandNodes(
    session,
    [template],
    TramaSession.rootScope.child(values, aliases: aliases),
    tracker,
  );
  return instances.isEmpty ? null : instances.first;
}
