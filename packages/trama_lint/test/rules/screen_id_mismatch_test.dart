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

final class ItemScreen extends Screen {
  ItemScreen() : super('$id');

  @override
  Widget build() => const Text('x');
}
''';

  void _module(String path, String namespace) => newFile(inPackage(path), '''
import 'package:trama/widgets.dart';

final class ${namespace[0].toUpperCase()}${namespace.substring(1)}Module
    extends TramaModule {
  @override
  String get namespace => '$namespace';

  @override
  List<Screen> get screens => [];
}
''');

  Future<void> test_namespace_of_no_module() async {
    _module('lib/shop_module.dart', 'shop');
    final code = _screen('promo/product');
    final path = inPackage('lib/features/product/item.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [lintAt(code, "'promo/product'")]);
  }

  Future<void> test_namespace_of_a_module_in_any_folder() async {
    _module('lib/micro/shop/shop_module.dart', 'shop');
    _module('lib/micro/promo/promo_module.dart', 'promo');
    for (final id in ['shop/item', 'promo/cart/summary']) {
      final path = inPackage('lib/x/${id.replaceAll('/', '_')}.dart');
      newFile(path, _screen(id));
      await assertNoDiagnosticsInFile(path);
    }
  }

  Future<void> test_without_modules_nothing_to_compare() async {
    final path = inPackage('lib/item.dart');
    newFile(path, _screen('any/item'));
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_fix_changes_the_namespace() async {
    _module('lib/shop_module.dart', 'shop');
    await assertFix(
      _screen('promo/item'),
      _screen('shop/item'),
      FixScreenId.new,
      path: inPackage('lib/item.dart'),
    );
  }
}
