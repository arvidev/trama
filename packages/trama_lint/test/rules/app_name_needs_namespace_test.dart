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

final class Card extends TramaWidget {
  const Card();

  @override
  String get type => 'card';

  @override
  void encode(NodeWriter w) {}
}

final class Toast extends TramaAction {
  Toast();

  @override
  String get name {
    return 'toast';
  }

  @override
  void encode(ArgsWriter w) {}
}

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

final class Card extends TramaWidget {
  const Card();

  @override
  String get type => 'shop.card';

  @override
  void encode(NodeWriter w) {}
}

final class Toast extends TramaAction {
  Toast();

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) {}
}

const money = FunctionSpec('shop.money');
const orders = ServiceSpec('orders');
''');
  }

  Future<void> test_other_getters_are_not_names() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final class Card extends TramaWidget {
  const Card();

  String get label => 'card';

  @override
  String get type => 'shop.card';

  @override
  void encode(NodeWriter w) {}
}

final class Plain {
  String get type => 'card';
}
''');
  }

  Future<void> test_fix_uses_the_namespace_of_the_file() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

const orders = ServiceSpec('shop.orders');

final class Card extends TramaWidget {
  const Card();

  @override
  String get type => 'card';

  @override
  void encode(NodeWriter w) {}
}
''',
      r'''
import 'package:trama/widgets.dart';

const orders = ServiceSpec('shop.orders');

final class Card extends TramaWidget {
  const Card();

  @override
  String get type => 'shop.card';

  @override
  void encode(NodeWriter w) {}
}
''',
      AddNamespace.new,
    );
  }
}
