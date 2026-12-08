import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/dsl_import_needs_prefix.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(DslImportNeedsPrefixTest);
  });
}

@reflectiveTest
class DslImportNeedsPrefixTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = DslImportNeedsPrefix();
    super.setUp();
  }

  Future<void> test_flutter_and_dsl_without_prefix() async {
    const code = r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart';

final count = state('count', 0);
const Placeholder? none = null;
''';
    await assertDiagnostics(code, [
      lintAt(code, "'package:trama/widgets.dart'"),
    ]);
  }

  Future<void> test_prefixed_or_shown() async {
    await assertNoDiagnostics(r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart' as dsl;
import 'package:trama/widgets.dart' show state;

final count = state('count', 0);
final text = dsl.Text('$count');
final Widget? none = null;
''');
  }

  Future<void> test_fix_adds_the_prefix() async {
    await assertFix(
      r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart';

final count = state('count', 0);
final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');
}
final Widget? none = null;
''',
      r'''
import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart' as dsl;

final count = dsl.state('count', 0);
final class HomeScreen extends dsl.Screen {
  HomeScreen() : super('shop/home');
}
final Widget? none = null;
''',
      AddDslPrefix.new,
    );
  }
}
