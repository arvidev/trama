import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/screen_imports_flutter.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ScreenImportsFlutterTest);
  });
}

@reflectiveTest
class ScreenImportsFlutterTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = ScreenImportsFlutter();
    super.setUp();
  }

  Future<void> test_screen_importing_flutter_and_io() async {
    const code = r'''
import 'dart:io';

import 'package:flutter/widgets.dart' as flutter;
import 'package:trama/widgets.dart';

final screen = Screen(id: 'shop/home', build: () => const Text('home'));
final flutter.Widget? native = null;
final exists = File('a').existsSync();
''';
    final path = inPackage('lib/screens/home.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [
      lintAt(code, "'dart:io'"),
      lintAt(code, "'package:flutter/widgets.dart'"),
    ]);
  }

  Future<void> test_contract_importing_flutter() async {
    const code = r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart' as dsl;

const card = dsl.ComponentSpec('shop.card');
const Placeholder? none = null;
''';
    final path = inPackage('lib/contracts.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [
      lintAt(code, "'package:flutter/widgets.dart'"),
    ]);
  }

  Future<void> test_app_files_and_tests_may_import_flutter() async {
    const app = r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart' as dsl;

final count = dsl.state('count', 0);
const Placeholder? none = null;
''';
    final page = inPackage('lib/page.dart');
    newFile(page, app);
    await assertNoDiagnosticsInFile(page);
    const test = r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart' as dsl;

const card = dsl.ComponentSpec('shop.card');
const Placeholder? none = null;
''';
    final path = inPackage('test/card_test.dart');
    newFile(path, test);
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_fix_removes_the_import() async {
    await assertFix(
      r'''
import 'package:flutter/widgets.dart' as flutter;
import 'package:trama/widgets.dart';

final screen = Screen(id: 'shop/home', build: () => const Text('home'));
''',
      r'''
import 'package:trama/widgets.dart';

final screen = Screen(id: 'shop/home', build: () => const Text('home'));
''',
      RemoveFlutterImport.new,
      path: inPackage('lib/screens/home.dart'),
    );
  }
}
