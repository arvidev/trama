import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

Widget _vazio(TramaContext c) => const SizedBox.shrink();

Object? _nada(ActionCall call) => null;

Object? _dobro(List<Object?> args) => args.first;

const _cartao = ComponentSpec(
  'app.cartao',
  props: {'titulo': Prop(PropType.string, required: true)},
  events: {'tap'},
  version: 2,
);

const _toast = ActionSpec('app.toast', version: 3);

void main() {
  test('coreWidgets registra as funções, os efeitos do SDK, o defer, o hostSlot e o builderChild', () {
    final snapshot = (TramaWidgets()..use(coreWidgets)).freeze();
    expect(snapshot.components.keys, ['defer', 'hostSlot', 'builderChild']);
    expect(snapshot.catalog.components['defer'], same(deferSpec));
    expect(snapshot.catalog.components['hostSlot'], same(hostSlotSpec));
    expect(
      snapshot.functions.keys,
      unorderedEquals(basicCatalog.functions.keys),
    );
    expect(
      snapshot.actions.keys,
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

  test('deferWidgets registra só o defer', () {
    final snapshot = (TramaWidgets()..use(deferWidgets)).freeze();
    expect(snapshot.components.keys, ['defer']);
    expect(snapshot.functions, isEmpty);
  });

  test('coreWidgets duas vezes colide', () {
    final registry = TramaWidgets()..use(coreWidgets);
    expect(() => registry.use(coreWidgets), throwsStateError);
  });

  test('componente básico entra com o spec do trama e builder próprio', () {
    final snapshot = (TramaWidgets()..use(plainWidgets)).freeze();
    expect(
      snapshot.catalog.components['filledButton'],
      same(filledButtonSpec),
    );
    expect(snapshot.components['switch'], isNull);
  });

  test('capabilities em mapas nome → versão', () {
    final registry = TramaWidgets()
      ..component(const ComponentDefinition(_cartao, _vazio))
      ..action(const ActionDefinition(_toast, _nada))
      ..function(const FunctionDefinition(FunctionSpec('app.brl'), _dobro));
    expect(registry.capabilities.toJson(), {
      'actions': {'app.toast': 3},
      'components': {'app.cartao': 2},
      'expr': 1,
      'functions': {'app.brl': 1},
      'sdui': [1, 1],
      'services': <String, int>{},
    });
  });

  test('validate do controlador usa o catálogo do registro', () {
    final registry = TramaWidgets()
      ..use(plainWidgets)
      ..component(const ComponentDefinition(_cartao, _vazio));
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'column',
          'children': [
            {'type': 'app.cartao'},
            {
              'type': 'app.cartao',
              'titulo': 'ok',
              'on': {
                'press': [
                  {'do': 'app.inexistente'},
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

  test('lib/src não tem ciclos de import', () {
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

  test('lib não importa Material nem depende de material_ui', () {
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
