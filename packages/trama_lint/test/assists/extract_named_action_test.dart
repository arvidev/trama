import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/assists/extract_named_action.dart';
import 'package:trama_lint/src/rules/app_name_needs_namespace.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ExtractNamedActionTest);
  });
}

@reflectiveTest
class ExtractNamedActionTest extends TramaAssistTest {
  @override
  void setUp() {
    rule = AppNameNeedsNamespace();
    super.setUp();
  }

  Future<void> test_extracts_the_chain() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final orders = state<Object?>('orders', null);
final response = local<HttpResult?>('response');

final a = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .onError((e) => Do.set(orders, e.message))
      .then(Do.set(orders, response))
      .debounce(const Duration(seconds: 1)),
);
''',
      r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final orders = state<Object?>('orders', null);
final response = local<HttpResult?>('response');

final newAction = NamedAction<void>('newAction', build: (_) => Do.get(api, '/orders', into: response)
    .onError((e) => Do.set(orders, e.message))
    .then(Do.set(orders, response)));

final a = FilledButton(
  onPressed: Do.run(newAction)
      .debounce(const Duration(seconds: 1)),
);
''',
      ExtractNamedAction.new,
      at: 'get(',
    );
  }

  Future<void> test_extracts_with_the_prefix() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart' as dsl;

final newAction = dsl.state('newAction', 0);
final a = dsl.FilledButton(onPressed: dsl.Do.set(newAction, .literal(1)));
''',
      r'''
import 'package:trama/widgets.dart' as dsl;

final newAction = dsl.state('newAction', 0);
final newAction2 = dsl.NamedAction<void>('newAction2', build: (_) => dsl.Do.set(newAction, .literal(1)));

final a = dsl.FilledButton(onPressed: dsl.Do.run(newAction2));
''',
      ExtractNamedAction.new,
      at: 'Do.set',
    );
  }

  Future<void> test_not_offered() async {
    const code = r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final items = state<List<Object?>>('items', []);
final picked = state<Object?>('picked', null);
final response = local<HttpResult?>('response');

final a = ForEach(items, (item) => FilledButton(
  onPressed: Do.set(picked, item),
));
final b = FilledButton(
  onPressed: Do.get(api, '/a', into: response)
      .onErrorDo(Do.nothing)
      .then(Do.set(picked, response)),
);
final c = NamedAction<Object?>('c', build: (p) => Do.returns(1));
final d = NamedAction<void>('d', build: (p) => Do.set(picked, p));
''';
    // The item of a ForEach, a local filled before, Do.returns, and a
    // parameter of the action around.
    await assertAssist(
      code,
      null,
      ExtractNamedAction.new,
      at: 'set(picked, item',
    );
    await assertAssist(
      code,
      null,
      ExtractNamedAction.new,
      at: 'set(picked, response',
    );
    await assertAssist(code, null, ExtractNamedAction.new, at: 'returns');
    await assertAssist(code, null, ExtractNamedAction.new, at: 'set(picked, p');
    // Not on a call of Do.
    await assertAssist(code, null, ExtractNamedAction.new, at: "'/a'");
  }
}
