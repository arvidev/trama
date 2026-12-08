import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ActionDefinition, ComponentDefinition, RegistryDefinitions;
import 'package:trama_flutter/src/component.dart' show TramaContext;

import 'support/plain_widgets.dart';

Widget _empty(TramaContext c) => const SizedBox.shrink();

Object? _noop(ActionCall call) => null;

Object? _first(List<Object?> args) => args.first;

const _card = ComponentSpec(
  'app.card',
  props: {'title': Prop(PropType.string, required: true)},
  events: {'tap'},
  version: 2,
);

const _toast = ActionSpec('app.toast', version: 3);

void main() {
  test('coreWidgets registers the functions, the SDK effects, defer, hostSlot and builderChild', () {
    final snapshot = (TramaWidgets()..use(coreWidgets)).freeze();
    expect(snapshot.components.keys, ['defer', 'hostSlot', 'builderChild']);
    expect(snapshot.catalog.components['defer'], same(deferSpec));
    expect(snapshot.catalog.components['hostSlot'], same(hostSlotSpec));
    expect(
      snapshot.functions.keys,
      unorderedEquals(basicCatalog.functions.keys),
    );
    expect(
      snapshot.actions.names,
      unorderedEquals([for (final spec in sdkActionSpecs) spec.name]),
    );
    expect(snapshot.presenters.keys, ['generalDialog']);
    for (final spec in sdkActionSpecs) {
      expect(
        snapshot.catalog.actions[spec.name],
        same(spec),
        reason: spec.name,
      );
    }
  });

  test('deferWidgets registers only defer', () {
    final snapshot = (TramaWidgets()..use(deferWidgets)).freeze();
    expect(snapshot.components.keys, ['defer']);
    expect(snapshot.functions, isEmpty);
  });

  test('coreWidgets twice collides', () {
    final registry = TramaWidgets()..use(coreWidgets);
    expect(() => registry.use(coreWidgets), throwsStateError);
  });

  test('a basic component enters with the trama spec and its own builder', () {
    final snapshot = (TramaWidgets()..use(plainWidgets)).freeze();
    expect(
      snapshot.catalog.components['filledButton'],
      same(basicCatalog.components['filledButton']),
    );
    expect(snapshot.components['switch'], isNull);
  });

  test('capabilities as name to version maps', () {
    final registry = TramaWidgets()
      ..component(const ComponentDefinition(_card, _empty))
      ..action(const ActionDefinition(_toast, _noop))
      ..function(const FunctionDefinition(FunctionSpec('app.brl'), _first));
    expect(registry.capabilities.toJson(), {
      'actions': {'app.toast': 3},
      'components': {'app.card': 2},
      'expr': 1,
      'functions': {'app.brl': 1},
      'sdui': [1, 1],
      'services': <String, int>{},
    });
  });

  test('the controller validate uses the registry catalog', () {
    final registry = TramaWidgets()
      ..use(plainWidgets)
      ..component(const ComponentDefinition(_card, _empty));
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'column',
          'children': [
            {'type': 'app.card'},
            {
              'type': 'app.card',
              'title': 'ok',
              'on': {
                'press': [
                  {'do': 'app.missing'},
                ],
              },
            },
          ],
        },
      }),
      registry: registry.freeze(),
    );
    addTearDown(controller.dispose);
    expect(
      [for (final issue in controller.validate()) (issue.code, issue.path)],
      unorderedEquals([
        ('missing-prop', 'root.children[0]'),
        ('unknown-event', 'root.children[1].on.press'),
        ('unknown-action', 'root.children[1].on.press[0]'),
      ]),
    );
  });

  test('lib/src has no import cycles', () {
    final directive = RegExp(
      r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );
    final graph = <String, List<String>>{};
    for (final file in Directory('lib/src').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = Uri.file(file.path).normalizePath().toFilePath();
      graph[path] = [
        for (final match in directive.allMatches(file.readAsStringSync()))
          if (!match.group(1)!.contains(':'))
            Uri.file('${file.parent.path}/${match.group(1)}')
                .normalizePath()
                .toFilePath(),
      ];
    }
    final done = <String>{};
    final open = <String>[];
    final cycles = <String>[];
    void walk(String path) {
      if (done.contains(path)) return;
      final at = open.indexOf(path);
      if (at >= 0) {
        cycles.add([...open.sublist(at), path].join(' → '));
        return;
      }
      open.add(path);
      graph[path]?.forEach(walk);
      open.removeLast();
      done.add(path);
    }

    graph.keys.forEach(walk);
    expect(graph, isNotEmpty);
    expect(cycles, isEmpty);
  });

  test('lib does not import Material nor depend on material_ui', () {
    final directive = RegExp(
      r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );
    const forbidden = ['package:material_ui/', 'package:flutter/material.dart'];
    final found = <String>[];
    var files = 0;
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      files++;
      for (final match in directive.allMatches(file.readAsStringSync())) {
        final uri = match.group(1)!;
        if (forbidden.any(uri.startsWith)) found.add('${file.path}: $uri');
      }
    }
    expect(files, greaterThan(0));
    expect(found, isEmpty);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('material_ui')),
    );
  });
}
