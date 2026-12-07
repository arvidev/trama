import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/screen_id_mismatch.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ScreenIdMismatchTest);
  });
}

@reflectiveTest
class ScreenIdMismatchTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = ScreenIdMismatch();
    super.setUp();
  }

  String _screen(String id) =>
      '''
import 'package:trama/widgets.dart';

final screen = Screen(id: '$id', build: () => const Text('x'));
''';

  void _otherScreens() {
    newFile(inPackage('lib/screens/home.dart'), _screen('shop/home'));
    newFile(inPackage('lib/screens/cart.dart'), _screen('shop/cart'));
  }

  Future<void> test_other_namespace() async {
    _otherScreens();
    final code = _screen('promo/product');
    final path = inPackage('lib/screens/product.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [
      lintAt(code, "'promo/product'"),
    ]);
  }

  Future<void> test_name_differs_from_file() async {
    final code = _screen('shop/details');
    final path = inPackage('lib/screens/cart/summary.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [lintAt(code, "'shop/details'")]);
  }

  Future<void> test_screens_of_an_app_in_lib_trama() async {
    newFile(inPackage('lib/trama/screens/home.dart'), _screen('shop/home'));
    final matching = inPackage('lib/trama/screens/cart/summary.dart');
    newFile(matching, _screen('shop/cart/summary'));
    await assertNoDiagnosticsInFile(matching);
    final code = _screen('promo/item');
    final path = inPackage('lib/trama/screens/item.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [lintAt(code, "'promo/item'")]);
  }

  Future<void> test_matching_ids() async {
    _otherScreens();
    final path = inPackage('lib/screens/cart/summary.dart');
    newFile(path, _screen('shop/cart/summary'));
    await assertNoDiagnosticsInFile(path);
    await assertNoDiagnosticsInFile(inPackage('lib/screens/home.dart'));
  }

  Future<void> test_fix_changes_the_id() async {
    _otherScreens();
    await assertFix(
      _screen('promo/item'),
      _screen('shop/product'),
      FixScreenId.new,
      path: inPackage('lib/screens/product.dart'),
    );
  }
}
