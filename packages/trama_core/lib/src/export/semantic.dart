import '../domain/contract/catalog.dart';
import '../domain/contract/issue.dart';
import '../domain/expr/ast.dart';
import '../domain/protocol/action_step.dart';
import '../domain/protocol/document.dart';
import '../domain/protocol/route_match.dart';
import '../domain/protocol/screen_id.dart';

/// The checks of one screen that need what only the export sees: the
/// document as the runtime expands it and the screens of the package.
/// [tramaValidate] covers the contract (props, events, slots, actions,
/// functions, services); these come on top of it.
///
/// | Code | Severity | Meaning |
/// |---|---|---|
/// | `duplicate-node-id` | warning | an `id` the runtime repeats: on a node with `for` (unless the `for` has a `key` and no step targets the node), inside one, or inside a template used more than once |
/// | `duplicate-item-key` | warning (error when the list is a constant of two or more items) | the `for.key` does not depend on the item nor the index, so every item gets the same key |
/// | `unknown-screen` | error for `screen`, warning for `until` | a constant target of the namespace of the package that the export does not produce |
///
/// [screens] are the ids the package exports; without it, the navigation
/// is not checked. Targets of another namespace are skipped: another
/// package publishes them. `route` targets are routes of the app, never
/// checked.
List<TramaIssue> semanticIssues(
  TramaDocument document,
  TramaCatalog catalog, {
  Set<String>? screens,
}) {
  final issues = <TramaIssue>[];
  _repeatedIds(document, issues);
  _itemKeys(document, issues);
  final id = document.id;
  if (screens != null && id != null && ScreenId.isValid(id)) {
    _navigation(document, catalog, screens, _namespace(id), issues);
  }
  return issues;
}

String _namespace(String screen) => screen.substring(0, screen.indexOf('/'));

void _repeatedIds(TramaDocument document, List<TramaIssue> issues) {
  final targets = <String, String>{};
  document.visitActions((step) {
    if (step is MethodStep) {
      targets.putIfAbsent(step.target, () => step.location);
    }
  });

  // Where each template is used: the template the use is in (null for the
  // tree of the root) and whether the use itself repeats.
  final uses = <String, List<(String?, bool)>>{};
  void collect(TramaNode node, String? owner, bool repeated) {
    final inside = repeated || node.repeat != null;
    final template = node.template;
    if (template != null) (uses[template] ??= []).add((owner, inside));
    for (final child in _children(node)) {
      collect(child, owner, inside);
    }
  }

  collect(document.root, null, false);
  document.templates.forEach((name, node) => collect(node, name, false));

  final copies = <String, int>{};
  int count(String name, Set<String> seen) {
    final known = copies[name];
    if (known != null) return known;
    if (!seen.add(name)) return 1;
    var total = 0;
    for (final (owner, repeated) in uses[name] ?? const <(String?, bool)>[]) {
      final outer = owner == null ? 1 : count(owner, seen);
      total += repeated && outer > 0 ? 2 : outer;
      if (total >= 2) break;
    }
    return copies[name] = total > 2 ? 2 : total;
  }

  void visit(TramaNode node, String? why) {
    final repeat = node.repeat;
    final reason =
        why ??
        (repeat == null ? null : 'it has a "for" (at ${node.location}.for)');
    // The node of a ForEach with a key: and a Key of its own is fine while
    // no step targets it: each item is a widget keyed `<id>/<item key>`,
    // the way tests find one item.
    final keyedItem =
        why == null && repeat?.key != null && targets[node.id] == null;
    if (reason != null && !node.id.startsWith('@') && !keyedItem) {
      final target = targets[node.id];
      issues.add(
        TramaIssue(
          'duplicate-node-id',
          '${node.location}.id',
          'the id "${node.id}" repeats on screen: $reason; ids name one node '
              '(errors and tests cite it, steps with "target" call it)'
              '${target == null ? '' : ', and the step at $target fails while '
                        'more than one copy is shown'}. Remove the Key; to keep the '
              'state of each item, give the ForEach a key: instead',
          severity: Severity.warning,
        ),
      );
    }
    final inner =
        why ??
        (repeat == null
            ? null
            : 'it is inside a "for" (at '
                  '${node.location}.for)');
    for (final child in _children(node)) {
      visit(child, inner);
    }
  }

  visit(document.root, null);
  document.templates.forEach((name, node) {
    visit(
      node,
      count(name, {}) >= 2
          ? 'it is in the template "$name", shown more than once'
          : null,
    );
  });
}

Iterable<TramaNode> _children(TramaNode node) => [
  ...node.children,
  ...node.slots.values,
  for (final list in node.listSlots.values) ...list,
  ?node.fallback,
];

void _itemKeys(TramaDocument document, List<TramaIssue> issues) {
  document.visitNodes((node) {
    final repeat = node.repeat;
    final key = repeat?.key;
    if (repeat == null || key == null) return;
    var depends = false;
    key.visitIdentifiers((name) {
      if (name == repeat.item || name == repeat.index) depends = true;
    });
    if (depends) return;
    final size = switch (repeat.each.root) {
      ListNode(:final items) => items.length,
      LiteralNode(value: final List<Object?> items) => items.length,
      _ => null,
    };
    final certain = size != null && size >= 2;
    issues.add(
      TramaIssue(
        'duplicate-item-key',
        '${node.location}.for.key',
        'the key "${key.source}" does not use "${repeat.item}" nor '
            '"${repeat.index}", so every item gets the same key'
            '${certain ? ' (the list has $size items)' : ''}; the runtime '
            'reports it and falls back to the index, and items lose their '
            'state when the list changes. Return something unique of the '
            'item, as key: (item) => item[\'id\']',
        severity: certain ? Severity.error : Severity.warning,
      ),
    );
  });
}

void _navigation(
  TramaDocument document,
  TramaCatalog catalog,
  Set<String> screens,
  String namespace,
  List<TramaIssue> issues,
) {
  String? missing(TramaValue? value) {
    if (value case TramaConstant(value: final String target)
        when ScreenId.isValid(target) &&
            _namespace(target) == namespace &&
            !screens.contains(target)) {
      return target;
    }
    return null;
  }

  final known = screens.toList()..sort();
  document.visitActions((step) {
    if (step is! CallStep) return;
    final declared = catalog.actions[step.name]?.args ?? const {};
    final path = step.location;
    if (declared.containsKey('screen') && declared.containsKey('route')) {
      final target = missing(step.args['screen']);
      if (target != null) {
        issues.add(
          TramaIssue(
            'unknown-screen',
            '$path.screen',
            '"${step.name}" opens "$target", a screen of "$namespace" this '
                'package does not export (a screen that leaves the package '
                'leaves the manifest too); exported: ${known.join(', ')}. Fix '
                'the id, or create a screen with that id and list it in the '
                '`screens` of the module',
          ),
        );
      }
    }
    if (declared.containsKey('until')) {
      final until = step.args['until'];
      final target =
          until is TramaConstant && until.value == RouteMatch.firstName
          ? null
          : missing(until);
      if (target != null) {
        issues.add(
          TramaIssue(
            'unknown-screen',
            '$path.until',
            '"${step.name}" stops at "$target", a screen of "$namespace" '
                'this package does not export; unless the app names one of '
                'its own routes "$target", no route matches it and the step '
                'fails with route-match. Fix the id or use "first"',
            severity: Severity.warning,
          ),
        );
      }
    }
  });
}
