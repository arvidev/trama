import 'dart:convert';

import 'package:trama_core/renderer.dart';
import 'package:trama_core/widgets.dart' show Screen;

import 'catalog.dart';

import '../../support/core_functions.dart';

final class Entry {
  const Entry(this.node, this.scope);

  final TramaNode node;
  final Scope scope;
}

final class Harness {
  Harness(Map<String, Object?> json, {Map<String, Object?> env = const {}})
    : document = TramaDocument.parse(jsonDecode(jsonEncode(json)) as Object) {
    session = TramaSession(
      document: document,
      env: env,
      functions: {
        ...coreFunctionMap,
        'app.brl': (args) =>
            'R\$ ${(args.first! as num).toStringAsFixed(2).replaceAll('.', ',')}',
      },
      actions: tramaActions({
        'app.toast': ActionDefinition(
          const ActionSpec('app.toast'),
          (call) => toasts.add(call.string('message')!),
        ),
        'app.navigate': ActionDefinition(
          const ActionSpec('app.navigate'),
          (call) => navigations.add(call.string('screen')!),
        ),
      }),
      onError: errors.add,
    );
  }

  factory Harness.of(Screen screen, {Map<String, Object?> env = const {}}) =>
      Harness(screen.toJson(), env: env);

  final TramaDocument document;
  late final TramaSession session;
  final List<String> toasts = [];
  final List<String> navigations = [];
  final List<TramaError> errors = [];

  List<TramaIssue> validate() => tramaValidate(document, catalog);

  List<Entry> entries() {
    final out = <Entry>[];
    void walk(TramaNode node, Scope scope) {
      bool passes(Scope s) =>
          node.condition == null ||
          tramaTruthy(session.evaluate(node.condition!, s));
      void visit(Scope s) {
        out.add(Entry(node, s));
        for (final child in node.children) {
          walk(child, s);
        }
        for (final slot in node.slots.values) {
          walk(slot, s);
        }
      }

      final repeat = node.repeat;
      if (repeat == null) {
        if (passes(scope)) visit(scope);
        return;
      }
      final items = session.evaluate(repeat.each, scope);
      if (items is! List) return;
      final base = session.tryPath(repeat.each, scope);
      for (var i = 0; i < items.length; i++) {
        final itemScope = scope.child(
          {repeat.item: items[i], repeat.index: i},
          aliases: base == null
              ? const {}
              : {
                  repeat.item: [...base, i],
                },
        );
        if (passes(itemScope)) visit(itemScope);
      }
    }

    walk(document.root, TramaSession.rootScope);
    return out;
  }

  List<Entry> all(bool Function(TramaNode node) test) => [
    for (final entry in entries())
      if (test(entry.node)) entry,
  ];

  Entry byId(String id) => all((node) => node.id == id).single;

  bool has(String id) => all((node) => node.id == id).isNotEmpty;

  Object? prop(Entry entry, String name) {
    final value = entry.node.props[name];
    return value == null ? null : session.resolve(value, entry.scope);
  }

  Object? text(String id) => prop(byId(id), 'data');

  /// Fires [event]; `tap` on a button is its `pressed` (onPressed).
  Future<void> fire(Entry entry, String event, [Object? payload]) {
    final on = entry.node.on;
    final handler =
        on[event] ??
        on[switch (event) {
          'tap' => 'pressed',
          'change' => 'changed',
          'submit' => 'submitted',
          _ => event,
        }];
    return session.handle(handler!, entry.scope.child({'event': payload}));
  }

  void write(Entry entry, Object? value) =>
      session.assign(entry.node.bind!, entry.scope, value);

  Object? read(String path) => session.read(path);
}
