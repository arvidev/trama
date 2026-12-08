import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/assists/wrap_node.dart';
import 'package:trama_lint/src/rules/app_name_needs_namespace.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(WrapNodeTest);
  });
}

@reflectiveTest
class WrapNodeTest extends TramaAssistTest {
  static const _before = r'''
import 'package:trama/widgets.dart';

final items = state<List<Object?>>('items', []);
final a = Column(children: [const Text('a')]);
''';

  static String _after(String wrapped) =>
      '''
import 'package:trama/widgets.dart';

final items = state<List<Object?>>('items', []);
final a = Column(children: [$wrapped]);
''';

  @override
  void setUp() {
    rule = AppNameNeedsNamespace();
    super.setUp();
  }

  Future<void> test_wrap_with_visibility() async {
    await assertAssist(
      _before,
      _after(
        "Visibility(visible: const .literal(true), child: const Text('a'))",
      ),
      WrapWithVisibility.new,
      at: 'Text',
    );
  }

  Future<void> test_wrap_with_column_and_row() async {
    await assertAssist(
      _before,
      _after("Column(children: [const Text('a')])"),
      WrapWithColumn.new,
      at: 'const Text',
    );
    await assertAssist(
      _before,
      _after("Row(children: [const Text('a')])"),
      WrapWithRow.new,
      at: "const Text('a')",
      length: "const Text('a')".length,
    );
  }

  Future<void> test_wrap_with_padding_and_center() async {
    await assertAssist(
      _before,
      _after("Padding(padding: EdgeInsets.all(8), child: const Text('a'))"),
      WrapWithPadding.new,
      at: 'Text',
    );
    await assertAssist(
      _before,
      _after("Center(child: const Text('a'))"),
      WrapWithCenter.new,
      at: 'Text',
    );
  }

  Future<void> test_wrap_with_gesture_detector() async {
    await assertAssist(
      _before,
      _after("GestureDetector(onTap: Do.nothing, child: const Text('a'))"),
      WrapWithGestureDetector.new,
      at: 'Text',
    );
  }

  Future<void> test_wrap_with_for_each() async {
    await assertAssist(
      _before,
      _after(
        "ForEach(items, (item) => const Text('a'), "
        "key: (item) => item['id'])",
      ),
      WrapWithForEach.new,
      at: 'Text',
    );
  }

  Future<void> test_wrap_keeps_the_prefix() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart' as dsl;

final a = dsl.Center(child: dsl.Text('a'));
''',
      r'''
import 'package:trama/widgets.dart' as dsl;

final a = dsl.Center(child: dsl.Padding(padding: dsl.EdgeInsets.all(8), child: dsl.Text('a')));
''',
      WrapWithPadding.new,
      at: 'Text',
    );
  }

  Future<void> test_not_offered() async {
    // Inside the arguments, not on the widget.
    await assertAssist(_before, null, WrapWithColumn.new, at: "'a'");
    // A widget of Flutter.
    await assertAssist(
      r'''
import 'package:flutter/widgets.dart';

final a = Center(child: Text('a'));
''',
      null,
      WrapWithColumn.new,
      at: 'Text',
    );
    const constant = r'''
import 'package:trama/widgets.dart';

final items = state<List<Object?>>('items', []);
const a = Column(children: [Text('a')]);
final b = Center(child: Text('b'));
''';
    // `Do.nothing` and `ForEach` are not constant.
    await assertAssist(constant, null, WrapWithGestureDetector.new, at: 'Text');
    await assertAssist(constant, null, WrapWithForEach.new, at: 'Text');
    // A ForEach cannot be the only child.
    await assertAssist(
      constant,
      null,
      WrapWithForEach.new,
      at: 'Text',
      occurrence: 2,
    );
    // No list to repeat over.
    await assertAssist(
      r'''
import 'package:trama/widgets.dart';

final a = Column(children: [Text('a')]);
''',
      null,
      WrapWithForEach.new,
      at: 'Text',
    );
  }
}
