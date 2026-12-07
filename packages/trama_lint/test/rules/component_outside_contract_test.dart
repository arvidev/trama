import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/component_outside_contract.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ComponentOutsideContractTest);
  });
}

@reflectiveTest
class ComponentOutsideContractTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = ComponentOutsideContract();
    super.setUp();
  }

  Future<void> test_spec_in_place_without_contract() async {
    const code = r'''
import 'package:trama/widgets.dart' as dsl;

final map = dsl.Column(children: [
  const dsl.Node(dsl.ComponentSpec('shop.map'), props: {'zoom': 3}),
]);
''';
    await assertDiagnostics(code, [
      lintAt(code, "dsl.ComponentSpec('shop.map')"),
    ]);
  }

  Future<void> test_spec_declared_somewhere_visible() async {
    newFile(inPackage('lib/contracts.dart'), r'''
import 'package:trama/widgets.dart';

const mapSpec = ComponentSpec('shop.map');
final pinSpec = ComponentSpec('shop.pin');
''');
    newFile(inPackage('lib/catalog.dart'), r'''
export 'contracts.dart';
''');
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';
import 'package:test/catalog.dart';

const ratingSpec = ComponentSpec('shop.rating');
final a = Column(children: [
  Node(ComponentSpec('shop.map')),
  Node(ComponentSpec('shop.pin')),
  Node(ComponentSpec('shop.rating')),
  // The basic catalog, and names without a namespace.
  Node(ComponentSpec('text')),
  Node(ComponentSpec('card')),
  Node(ratingSpec),
]);
String name() => 'shop.dynamic';
final b = Node(ComponentSpec(name()));
final c = Node(mapSpec);
''');
  }
}
