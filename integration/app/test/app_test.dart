import 'dart:convert';

// The app with its server in memory: the same screens, the same API rules
// and the same releases as the Docker image, on the fake clock of
// flutter_test. Runs on any CI, without a simulator or Docker.
import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/pages/shell_page.dart';
import 'package:market_server/market_server.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support.dart';

void main() {
  testWidgets('the login answers 422 under the fields, then signs in', (
    tester,
  ) async {
    final app = TestApp();
    await app.launch(tester);
    expect(app.loadsOf('market/login').single.origin, ScreenOrigin.remote);

    await type(tester, 'email', 'ada@tramarket.test');
    await type(tester, 'password', 'not-her-password');
    await tap(tester, 'sign-in');
    expect(fieldError('password', 'Wrong password'), findsOneWidget);
    expect(app.host.session.signedIn, isFalse);

    await type(tester, 'password', MarketBackend.users.first.password);
    await tap(tester, 'sign-in');
    expect(find.byType(ShellPage), findsOneWidget);
    expect(find.text('Hi, Ada'), findsOneWidget);
    expect(app.host.errors, isEmpty);
  });

  testWidgets('the cart is shared by the deferred part, the cart tab and the '
      'native badge', (tester) async {
    final app = TestApp();
    await app.launch(tester);
    await app.signIn(tester);

    await tester.tap(find.byTooltip('Add Strawberries'));
    await tester.pumpAndSettle();
    expect(app.host.shared.read('cart.count'), 1);
    expect(find.text('1'), findsWidgets);

    await openTab(tester, 'Cart');
    expect(find.text('Strawberries'), findsOneWidget);
    expect(byKey('delivery-pass'), findsOneWidget);
    expect(app.host.errors, isEmpty);
  });

  testWidgets('checkout: the date picker, the native map picker and the '
      'order placed', (tester) async {
    final app = TestApp();
    await app.launch(tester);
    await app.signIn(tester);
    await tester.tap(find.byTooltip('Add Strawberries'));
    await tester.pumpAndSettle();
    await clearSnackBars(tester, app);
    await openTab(tester, 'Cart');
    await tap(tester, 'go-checkout');

    await tap(tester, 'pick-on-map');
    await tapText(tester, '48 Orchard Avenue');
    expect(find.text('48 Orchard Avenue · 1.2 km'), findsOneWidget);

    await tap(tester, 'pick-day');
    await tapText(tester, '9');
    await tapText(tester, 'OK');
    expect(find.text('Delivery on 2026-12-09'), findsOneWidget);

    await tap(tester, 'slot');
    await tester.tap(find.text('Evening').last);
    await tester.pumpAndSettle();
    await tap(tester, 'place-order');
    expect(find.text('Order placed'), findsOneWidget);
    await tap(tester, 'order-placed-ok');
    expect(byKey('cart-empty'), findsOneWidget);
    final order = app.backend.orders['ada@tramarket.test']!.first;
    expect(order['address'], '48 Orchard Avenue');
    expect(order['deliveryDate'], '2026-12-09');
    expect(order['slot'], 'evening');
    expect(app.host.errors, isEmpty);
  });

  testWidgets('offline: the cache of the last run, then the bundled copy', (
    tester,
  ) async {
    final first = TestApp();
    await first.launch(tester);
    final online = first.loadsOf('market/login').single;

    final again = TestApp(store: first.store, storage: first.storage);
    again.remote.online = false;
    await again.launch(tester);
    expect(again.loadsOf('market/login').single.origin, ScreenOrigin.cache);
    expect(again.loadsOf('market/login').single.hash, online.hash);

    final fresh = TestApp();
    fresh.remote.online = false;
    await fresh.launch(tester);
    expect(fresh.loadsOf('market/login').single.origin, ScreenOrigin.bundled);
    expect(byKey('sign-in'), findsOneWidget);
  });

  testWidgets('the cache is encrypted, and another key finds it '
      'unreadable and reads the server again', (tester) async {
    final first = TestApp();
    await first.launch(tester);
    final storage = first.storage as MemoryStorage;
    final login = first.loadsOf('market/login').single;
    final stored = storage.entries['trama.cache/file/${login.hash}']!;
    expect(utf8.decode(stored, allowMalformed: true), isNot(contains('sdui')));

    final rotated = TestApp(
      store: first.store,
      storage: first.storage,
      cacheKey: EncryptedStorage.newKey(),
    );
    await rotated.launch(tester);
    final again = rotated.loadsOf('market/login').single;
    expect(again.origin, ScreenOrigin.remote);
    expect(again.attempts, isEmpty);
    expect(rotated.host.errors, isEmpty);
  });

  testWidgets('a corrupted file is refused for the bundled copy', (
    tester,
  ) async {
    final app = TestApp();
    app.store.corrupt.add('market/login');
    await app.launch(tester);
    final login = app.loadsOf('market/login').single;
    expect(login.origin, ScreenOrigin.bundled);
    expect(login.attempts.join('\n'), contains('SHA-256'));
  });

  testWidgets('release 2 replaces the home and prunes the old file', (
    tester,
  ) async {
    final first = TestApp();
    await first.launch(tester);
    await first.signIn(tester);
    expect(find.text(homeMarkerV1), findsOneWidget);
    final v1 = first.loadsOf('market/home').single.hash;

    first.store.release = 2;
    final second = TestApp(store: first.store, storage: first.storage);
    await second.launch(tester);
    await second.signIn(tester);
    expect(find.text(homeMarkerV2), findsOneWidget);
    final cached = await second.host.cache.files();
    expect(cached, isNot(contains(v1)));
    expect(cached, contains(second.loadsOf('market/home').single.hash));
  });

  testWidgets('app 1.0 opens the bundled product when the server has no '
      'candidate for it', (tester) async {
    final app = TestApp(legacy: true);
    await app.launch(tester);
    await app.signIn(tester);
    await tapText(tester, 'Strawberries');
    // The bundled export has only the newest candidate, which needs
    // market.deliveryEta: nothing fits app 1.0.
    expect(byKey('update-app'), findsOneWidget);
    final error = app.host.errors.whereType<TramaLoadError>().single;
    expect(error.kind, ErrorKind.version);
    expect(error.missing, ['component market.deliveryEta v1']);
  });

  testWidgets('observers never see the password or the token', (tester) async {
    final app = TestApp();
    await app.launch(tester);
    await app.signIn(tester);
    final token = app.host.session.token!;
    final seen = [
      ...app.host.logs,
      for (final e in app.observer.events) '$e',
    ].join('\n');
    expect(seen, isNot(contains(MarketBackend.users.first.password)));
    expect(seen, isNot(contains(token)));
    expect(app.host.logs.join('\n'), contains('[REDACTED]'));
  });
}
