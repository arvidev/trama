import 'dart:io';

import 'package:example_contracts/contracts.dart';
import 'package:example_screens/screens/catalog.dart' as catalog;
import 'package:example_screens/screens/checkout_form.dart' as checkout_form;
import 'package:example_screens/screens/counter.dart' as counter;
import 'package:example_screens/screens/home.dart' as home;
import 'package:example_screens/screens/orders.dart' as orders;
import 'package:example_screens/screens/product.dart' as product;
import 'package:example_screens/screens/tasks.dart' as tasks;
import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/trama.dart' show Manifest;

final _entries = [
  ScreenEntry('lib/screens/catalog.dart', () => catalog.screen),
  ScreenEntry('lib/screens/checkout_form.dart', () => checkout_form.screen),
  ScreenEntry('lib/screens/counter.dart', () => counter.screen),
  ScreenEntry('lib/screens/home.dart', () => home.screen),
  ScreenEntry('lib/screens/orders.dart', () => orders.screen),
  ScreenEntry('lib/screens/product.dart', () => product.screen),
  ScreenEntry('lib/screens/tasks.dart', () => tasks.screen),
];

void main() {
  test('every screen exports without diagnostics', () {
    final plan = ExportPlanner(
      catalog: shopCatalog,
      base: basicCatalog,
    ).plan(_entries);
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    final manifest = plan.manifest!;
    expect(manifest.entry('shop/product')!.params.keys, [
      'id',
      'name',
      'price',
    ]);
    for (final id in [
      'shop/catalog',
      'shop/product',
      'shop/counter',
      'shop/orders',
    ]) {
      expect(manifest.entry(id)!.candidates.single.requires.services, {
        'shop.api': 1,
      }, reason: id);
    }
    final documents = {for (final s in plan.screens) s.id: s.document};
    expect(documents['shop/tasks']!.functions.keys, ['pending', 'summary']);
    expect(documents['shop/counter']!.functions.keys, ['label']);
    expect(documents['shop/checkout_form']!.guardsPop, isTrue);
    expect(
      documents['shop/orders']!.feeds.keys,
      unorderedEquals(['open', 'done']),
    );
  });

  test('the published manifest lists the seven shop screens', () {
    final manifest = Manifest.parse(
      File('../assets/trama/shop/manifest.json').readAsStringSync(),
    );
    expect(manifest.screens.map((s) => s.id), [
      'shop/catalog',
      'shop/checkout_form',
      'shop/counter',
      'shop/home',
      'shop/orders',
      'shop/product',
      'shop/tasks',
    ]);
  });
}
