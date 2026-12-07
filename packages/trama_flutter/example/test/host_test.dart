import 'dart:io';

import 'package:example_contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_flutter_example/shop/host.dart';
import 'package:trama_flutter_example/shop/shop_api.dart';

import 'support.dart';

void main() {
  test('every screen of the remote and bundled manifests has a compatible '
      'candidate and validates', () async {
    for (final (label, host, origin) in [
      ('remote', testHost(), ScreenOrigin.remote),
      ('bundled', testHost()..remote.online = false, ScreenOrigin.bundled),
    ]) {
      var screens = 0;
      for (final namespace in ['shop', 'promo']) {
        final manifest = await host.repository.manifest(namespace);
        for (final entry in manifest.screens) {
          final loaded = await host.repository.load(ScreenId.parse(entry.id));
          expect(loaded.origin, origin, reason: '$label ${entry.id}');
          expect(loaded.hash, entry.select(host.registry.capabilities)!.hash);
          expect(
            host.registry.validate(loaded.document),
            isEmpty,
            reason: '$label ${entry.id}',
          );
          screens++;
        }
      }
      expect(screens, label == 'remote' ? 8 : 2, reason: label);
    }
  });

  test('the bundled snapshot is the current export of the screens it '
      'ships', () {
    for (final namespace in ['shop', 'promo']) {
      final remote = Manifest.parse(
        File('assets/trama/$namespace/manifest.json').readAsStringSync(),
      );
      final bundled = Manifest.parse(
        File('assets/bundled/$namespace/manifest.json').readAsStringSync(),
      );
      expect(bundled.screens, isNotEmpty);
      for (final entry in bundled.screens) {
        final current = remote.entry(entry.id)!.candidates.first;
        expect(
          entry.candidates.single.hash,
          current.hash,
          reason:
              '${entry.id}: copy its manifest entry and '
              '${current.file} from assets/trama to assets/bundled',
        );
        expect(
          File('assets/bundled/$namespace/${current.file}').existsSync(),
          isTrue,
          reason: '${entry.id}: ${current.file} is missing in assets/bundled',
        );
      }
    }
  });

  testWidgets('PersistedState restores the checkout draft when the form '
      'opens again, also after a restart', (tester) async {
    final drafts = MemoryStorage();
    final host = testHost(drafts: drafts);
    await pumpShop(tester, host);
    await tapText(tester, 'Checkout');
    await tester.enterText(field('Full name'), 'Ada');
    await tester.enterText(field('Address'), '12 Engine St');
    await tester.pump();
    await systemBack(tester);
    await tapText(tester, 'Leave');
    expect(await drafts.keys(prefix: 'trama.state/'), [
      'trama.state/checkoutDraft',
    ]);

    await tapText(tester, 'Checkout');
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('12 Engine St'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final restarted = testHost(drafts: drafts);
    await pumpShop(tester, restarted);
    await tapText(tester, 'Checkout');
    expect(find.text('Ada'), findsOneWidget);
    await tapText(tester, 'Place order');
    expect(await drafts.read('trama.state/checkoutDraft'), isNotNull);
    await tapText(tester, 'Checkout');
    expect(find.text('Ada'), findsNothing);
    expect(host.errors, isEmpty);
    expect(restarted.errors, isEmpty);
  });

  testWidgets('the example middlewares run: observer, analytics and the '
      'auth header reaching the service', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    await tapText(tester, 'Catalog');
    await tapText(tester, 'Ceramic mug');
    await tapText(tester, 'Add to cart');

    expect(host.api.requests.map((r) => r.headers['authorization']).toSet(), {
      'Bearer ada-token',
    });
    expect(host.analytics, [
      'shop/home push',
      'shop/catalog fetch',
      'shop/catalog push',
      'shop/product fetch',
      'shop/product pop',
      'shop/catalog shop.toast',
    ]);
    expect(host.logs, contains('[trama] shop/home opened'));
    expect(
      host.logs,
      contains(startsWith('[trama] shop.api GET /products 200')),
    );
    expect(
      host.logs,
      contains(startsWith('[trama] shop.api POST /cart/p3 200')),
    );
    expect(host.errors, isEmpty);
  });

  test('a fetch of shop.api gets 401 from a registry without the auth '
      'middleware and 200 from the host registry', () async {
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': {'status': 0},
      'root': {'type': 'text', 'data': 'x'},
      'on': {
        'init': [
          {
            'do': 'fetch',
            'service': 'shop.api',
            'method': 'GET',
            'path': '/products',
            'as': 'r',
            'onError': [
              {
                'do': 'set',
                'path': 'status',
                'value': {r'$': 'error.data.status'},
              },
            ],
          },
          {
            'do': 'set',
            'path': 'status',
            'value': {r'$': 'r == null ? status : r.status'},
          },
        ],
      },
    });
    Future<Object?> statusWith(RegistrySnapshot<Object?> registry) async {
      final session = TramaSession(
        document: document,
        functions: registry.functions,
        actions: registry.actions,
        extensions: registry.extensions,
      );
      await session.start();
      final status = session.read('status');
      session.dispose();
      return status;
    }

    final bare = ShopApi(latency: Duration.zero);
    final withoutAuth =
        (TramaRegistry<void>()
              ..use(coreFunctions)
              ..use(sdkActions)
              ..service(shopApi, bare))
            .freeze();
    expect(await statusWith(withoutAuth), 401);
    expect(bare.requests.single.headers['authorization'], isNull);

    final host = testHost(latency: Duration.zero);
    expect(await statusWith(host.registry), 200);
    expect(
      host.api.requests.single.headers['authorization'],
      'Bearer ada-token',
    );
  });

  test('screen titles cover the screens opened as pages', () {
    expect(screenTitles.keys, containsAll(['shop/counter', 'shop/product']));
  });
}
