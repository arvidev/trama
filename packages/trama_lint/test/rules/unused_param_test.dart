import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/unused_declarations.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedParamTest);
  });
}

@reflectiveTest
class UnusedParamTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = UnusedParam();
    super.setUp();
  }

  Future<void> test_param_only_declared() async {
    const code = r'''
import 'package:trama/widgets.dart';

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final productId = param<String>('id');

  @override
  List<ParamRef<Object?>> get params => [productId];

  @override
  Widget build() => const Text('product');
}
''';
    await assertDiagnostics(code, [lintAt(code, 'productId')]);
  }

  Future<void> test_param_read() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final productId = param<String>('id');

  @override
  List<ParamRef<Object?>> get params {
    return [productId];
  }

  @override
  Widget build() => Text('$productId');
}
''');
  }

  Future<void> test_top_level_private_param() async {
    const code = r'''
import 'package:trama/widgets.dart';

final _id = param<String>('id');

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  @override
  List<ParamRef<Object?>> get params => [_id];

  @override
  Widget build() => const Text('product');
}
''';
    await assertDiagnostics(code, [lintAt(code, '_id')]);
  }

  Future<void> test_fix_removes_the_param_and_its_entry() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final productId = param<String>('id');
  late final tab = param<int?>('tab');

  @override
  List<ParamRef<Object?>> get params => [productId, tab];

  @override
  Widget build() => Text('$tab');
}
''',
      r'''
import 'package:trama/widgets.dart';

final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final tab = param<int?>('tab');

  @override
  List<ParamRef<Object?>> get params => [tab];

  @override
  Widget build() => Text('$tab');
}
''',
      RemoveUnusedDeclaration.new,
    );
  }
}
