import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/app_name_needs_namespace.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AppNameNeedsNamespaceTest);
  });
}

@reflectiveTest
class AppNameNeedsNamespaceTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = AppNameNeedsNamespace();
    super.setUp();
  }

  Future<void> test_names_without_namespace() async {
    const code = r'''
import 'package:trama/widgets.dart';

const card = ComponentSpec('card');
const toast = ActionSpec('toast');
const money = FunctionSpec('money');
''';
    await assertDiagnostics(code, [
      lintAt(code, "'card'"),
      lintAt(code, "'toast'"),
      lintAt(code, "'money'"),
    ]);
  }

  Future<void> test_names_with_namespace() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

const card = ComponentSpec('shop.card');
const toast = ActionSpec('shop.toast');
const money = FunctionSpec('shop.money');
const orders = ServiceSpec('orders');
''');
  }

  Future<void> test_fix_uses_the_namespace_of_the_file() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

const orders = ServiceSpec('shop.orders');
const card = ComponentSpec('card');
''',
      r'''
import 'package:trama/widgets.dart';

const orders = ServiceSpec('shop.orders');
const card = ComponentSpec('shop.card');
''',
      AddNamespace.new,
    );
  }
}
