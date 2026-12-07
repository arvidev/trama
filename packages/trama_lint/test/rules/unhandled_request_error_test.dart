import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/unhandled_request_error.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnhandledRequestErrorTest);
  });
}

@reflectiveTest
class UnhandledRequestErrorTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = UnhandledRequestError();
    super.setUp();
  }

  Future<void> test_request_without_on_error() async {
    const code = r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final saving = state('saving', false);

final save = FilledButton(onPressed: Do.post(api, '/orders'));
final then = FilledButton(
  onPressed: Do.get(api, '/a').then(Do.set(saving, false)).onError(
    (e) => Do.nothing,
  ),
);
final old = FilledButton(onPressed: fetch(api, path: '/b'));
''';
    await assertDiagnostics(code, [
      lintAt(code, 'post(api', length: 4),
      // `onError` after `then` handles the `set`, not the request.
      lintAt(code, 'get(api', length: 3),
      lintAt(code, 'fetch(api', length: 5),
    ]);
  }

  Future<void> test_request_handled() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final saving = state('saving', false);

final a = FilledButton(
  onPressed: Do.post(api, '/orders').onError((e) => Do.nothing),
);
final b = FilledButton(
  onPressed: Do.set(saving, true)
      .then(Do.get(api, '/a'))
      .whenComplete(Do.set(saving, false))
      .onErrorDo(Do.nothing),
);
final c = FilledButton(
  onPressed: Do.all([Do.get(api, '/a'), Do.set(saving, false)])
      .onErrorDo(Do.nothing),
);
final d = FilledButton(
  onPressed: fetch(api, path: '/b', onError: Do.nothing),
);
final e = feed<Object?>('items', load: (page) => Do.get(api, '/items'));
Action helper() => Do.get(api, '/c');
''');
  }

  Future<void> test_request_of_a_helper_used_without_on_error() async {
    const code = r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final profile = state<Object?>('profile', null);

Action refresh() {
  return Do.get(api, '/me').then(Do.set(profile, null));
}

final reload = Do.get(api, '/profile');

final a = FilledButton(onPressed: refresh().policy(.restart));
final b = FilledButton(onPressed: reload);
''';
    await assertDiagnostics(code, [
      lintAt(code, "get(api, '/me'", length: 3),
      lintAt(code, "get(api, '/profile'", length: 3),
    ]);
  }

  Future<void> test_request_of_a_helper_handled_where_it_is_used() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');

Action load() => Do.get(api, '/items');
final again = Do.get(api, '/again');

final a = FilledButton(onPressed: load().onErrorDo(Do.nothing));
final b = FilledButton(onPressed: again.onError((e) => Do.nothing));
''');
  }

  Future<void> test_fix_adds_on_error() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final saving = state('saving', false);
final save = FilledButton(
  onPressed: Do.post(api, '/orders').then(Do.set(saving, false)),
);
''',
      r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final saving = state('saving', false);
final save = FilledButton(
  onPressed: Do.post(api, '/orders').onError((error) => Do.nothing).then(Do.set(saving, false)),
);
''',
      AddOnError.new,
    );
  }
}
