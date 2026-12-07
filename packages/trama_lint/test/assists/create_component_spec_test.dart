import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/assists/create_component_spec.dart';
import 'package:trama_lint/src/rules/component_outside_contract.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(CreateComponentSpecTest);
  });
}

@reflectiveTest
class CreateComponentSpecTest extends TramaAssistTest {
  @override
  void setUp() {
    rule = ComponentOutsideContract();
    super.setUp();
  }

  Future<void> test_infers_the_contract() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart';

final title = state('title', '');
final a = Column(children: [
  Node(
    ComponentSpec('shop.map_view'),
    props: {'zoom': 3, 'label': title, 'center': [0, 0], 'x': 1.5},
    on: {'tap': Do.nothing},
    children: [const Text('a')],
  ),
]);
''',
      r'''
import 'package:trama/widgets.dart';

final title = state('title', '');
const mapViewSpec = ComponentSpec('shop.map_view', props: {'zoom': Prop(PropType.integer), 'label': Prop(PropType.string), 'center': Prop(PropType.list), 'x': Prop(PropType.number)}, events: {'tap'}, children: ChildPolicy.many);

final a = Column(children: [
  Node(
    mapViewSpec,
    props: {'zoom': 3, 'label': title, 'center': [0, 0], 'x': 1.5},
    on: {'tap': Do.nothing},
    children: [const Text('a')],
  ),
]);
''',
      CreateComponentSpec.new,
      at: 'shop.map_view',
    );
  }

  Future<void> test_moves_a_spec_with_more_than_the_name() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart' as dsl;

const a = dsl.Node(dsl.ComponentSpec('shop.pin', events: {'tap'}));
''',
      r'''
import 'package:trama/widgets.dart' as dsl;

const pinSpec = dsl.ComponentSpec('shop.pin', events: {'tap'});

const a = dsl.Node(pinSpec);
''',
      CreateComponentSpec.new,
      at: 'Node',
    );
  }

  Future<void> test_not_offered() async {
    const code = r'''
import 'package:trama/widgets.dart';

const mapSpec = ComponentSpec('shop.map');
String name() => 'shop.dynamic';
final a = Column(children: [
  Node(mapSpec, props: {'zoom': 3}),
  Node(ComponentSpec(name())),
]);
''';
    await assertAssist(code, null, CreateComponentSpec.new, at: 'Node(mapSpec');
    await assertAssist(
      code,
      null,
      CreateComponentSpec.new,
      at: 'ComponentSpec(name',
    );
    // Inside the props of the node.
    await assertAssist(code, null, CreateComponentSpec.new, at: "'zoom'");
  }
}
