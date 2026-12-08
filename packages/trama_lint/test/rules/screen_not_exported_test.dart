import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/screen_not_exported.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ScreenNotExportedTest);
  });
}

@reflectiveTest
class ScreenNotExportedTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = ScreenNotExported();
    super.setUp();
  }

  static const _screens = r'''
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => const Text('home');
}

final class DraftScreen extends Screen {
  DraftScreen() : super('shop/draft');

  @override
  Widget build() => const Text('draft');
}

/// A base of other screens: abstract, never listed.
abstract class BaseScreen extends Screen {
  BaseScreen(super.id);
}
''';

  static const _module = r'''
import 'package:trama/widgets.dart';

import '../features/home/screens.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  List<Screen> get screens => [HomeScreen()];
}
''';

  Future<void> test_a_screen_no_module_lists() async {
    newFile(inPackage('lib/modules/shop_module.dart'), _module);
    final path = inPackage('lib/features/home/screens.dart');
    newFile(path, _screens);
    await assertDiagnosticsInFile(path, [
      lintAt(_screens, 'DraftScreen', length: 'DraftScreen'.length),
    ]);
  }

  Future<void> test_listed_screens_in_any_folder() async {
    const listed = r'''
import 'package:trama/widgets.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  List<Screen> get screens => [_Private(), OtherScreen()];
}

final class _Private extends Screen {
  _Private() : super('shop/private');

  @override
  Widget build() => const Text('p');
}

final class OtherScreen extends Screen {
  OtherScreen() : super('shop/other');

  @override
  Widget build() => const Text('o');
}
''';
    final path = inPackage('lib/a/b/c/module.dart');
    newFile(path, listed);
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_a_package_without_modules_is_not_exported() async {
    // An app that builds its screens on the device has no module.
    final path = inPackage('lib/hybrid/summary.dart');
    newFile(path, _screens);
    await assertNoDiagnosticsInFile(path);
  }
}
