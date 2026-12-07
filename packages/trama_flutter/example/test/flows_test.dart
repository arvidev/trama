import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_flutter_example/shop/host.dart';
import 'package:trama_flutter_example/shop/shop_app.dart';

import 'support.dart';

/// The `debounce` of the search field of `shop/catalog`.
const searchDebounce = Duration(milliseconds: 300);

/// Opens the catalog page from the shop home.
Future<void> openCatalog(WidgetTester tester) async {
  await tester.tap(find.text('Catalog'));
  await settle(tester);
}

void main() {
  group('flow 1: loading through the repository', () {
    testWidgets('the app opens shop/home from the remote assets', (
      tester,
    ) async {
      final host = ShopHost(printLogs: false);
      await tester.pumpWidget(ShopApp(host: host));
      await waitForAssets(tester, find.text('Deals for Ada'));

      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(find.text('Deals for Ada'), findsOneWidget);
      expect(host.remote.reads, contains('shop/manifest.json'));
      expect(
        host.logs,
        contains(startsWith('[trama] shop/home loaded from remote')),
      );
      expect(host.errors, isEmpty);
    });

    testWidgets('with the remote down it falls back to the cache, then to '
        'the bundled screens', (tester) async {
      final cache = StorageCache(MemoryStorage());
      final online = ShopHost(
        remote: remoteFiles(),
        bundled: bundledFiles(),
        cache: cache,
        printLogs: false,
      );
      final first = await online.repository.load(ScreenId.parse('shop/home'));
      expect(first.origin, ScreenOrigin.remote);

      online.remote.online = false;
      online.repository.expire();
      final cached = await online.repository.load(ScreenId.parse('shop/home'));
      expect(cached.origin, ScreenOrigin.cache);
      expect(cached.manifestOrigin, ScreenOrigin.cache);
      expect(cached.hash, first.hash);

      final offline = testHost();
      offline.remote.online = false;
      await pumpShop(tester, offline);
      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(find.text('Deals for Ada'), findsOneWidget);
      expect(
        offline.logs,
        contains(startsWith('[trama] shop/home loaded from bundled')),
      );
      expect(offline.errors, isEmpty);
    });
  });

  testWidgets('flow 2: trama opens a native route; its pop(value) comes back '
      'in "as" and changes the state and the text', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    await tapText(tester, 'Counter');
    expect(find.text('0 taps'), findsOneWidget);
    expect(find.text('Step: 1 (change)'), findsOneWidget);

    await tapText(tester, 'Step: 1 (change)');
    expect(find.text('1 (current)'), findsOneWidget);
    await tapText(tester, '5');

    expect(find.text('Step: 5 (change)'), findsOneWidget);
    await tapText(tester, '+5');
    expect(find.text('5 taps'), findsOneWidget);
    expect(find.text('Worth \$7.50'), findsOneWidget);
    expect(find.text('Three taps or more!'), findsOneWidget);
    expect(host.logs, contains(contains('route /step in')));
    expect(host.errors, isEmpty);
  });

  testWidgets('flow 3: trama opens trama with params; pop(value) comes back '
      'and updates the first screen', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    await openCatalog(tester);
    expect(find.text('Your cart is empty'), findsOneWidget);

    await tapText(tester, 'Coffee beans');
    expect(appBarTitle('Product'), findsOneWidget);
    expect(find.text('Subtotal: \$12.50'), findsOneWidget);
    await tapText(tester, '+');
    expect(find.text('Subtotal: \$25.00'), findsOneWidget);
    await tapText(tester, 'Add to cart');

    expect(appBarTitle('Catalog'), findsOneWidget);
    expect(find.text('2 items in your cart'), findsOneWidget);
    expect(find.text('Added 2 × Coffee beans'), findsOneWidget);
    expect(host.api.cart, {'p1': 2});
    expect(host.logs, contains(contains('push screen shop/product in')));
    expect(host.errors, isEmpty);
  });

  testWidgets('flow 4: a native page opens trama screens and receives the '
      'pop value through the Future of the push', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    await tapText(tester, 'Profile');
    expect(appBarTitle('Profile'), findsOneWidget);

    await tapText(tester, 'Checkout');
    await tester.enterText(field('Full name'), 'Ada Lovelace');
    await tester.enterText(field('Address'), '12 Engine St');
    await tester.pump();
    await tapText(tester, 'Place order');
    expect(appBarTitle('Profile'), findsOneWidget);
    expect(find.text('Last order: Ada Lovelace, 12 Engine St'), findsOneWidget);

    final profile = tester.element(find.byKey(const Key('order')));
    final result = Navigator.of(profile)
        .push(TramaPage.route('shop/counter', trama: host.trama));
    await settle(tester);
    await tapText(tester, '+1');
    await tapText(tester, '+1');
    await tapText(tester, 'Done');
    expect(await result, 2);

    final again = openTramaScreen(profile, 'shop/counter');
    await settle(tester);
    await tapText(tester, '+1');
    await tapText(tester, 'Done');
    expect(await again, 1);
    expect(appBarTitle('Profile'), findsOneWidget);
    expect(host.errors, isEmpty);
  });

  testWidgets('flow 5: native → trama → native → trama goes back in order, '
      'including the system back button', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    await tapText(tester, 'Profile');
    await tapText(tester, 'My tasks');
    expect(appBarTitle('Tasks'), findsOneWidget);
    await tester.enterText(field('New task'), 'Ship the example');
    await tapText(tester, 'Add');
    expect(find.text('3 pending'), findsOneWidget);

    await tapText(tester, 'How does this work?');
    expect(appBarTitle('Help'), findsOneWidget);
    await tapText(tester, 'Try the counter');
    expect(appBarTitle('Counter'), findsOneWidget);
    await tapText(tester, '+1');
    expect(find.text('1 tap'), findsOneWidget);

    await systemBack(tester);
    expect(appBarTitle('Help'), findsOneWidget);
    expect(find.text('The counter was left without "Done".'), findsOneWidget);

    await tapText(tester, 'Try the counter');
    expect(find.text('0 taps'), findsOneWidget);
    await tapText(tester, '+1');
    await tapText(tester, '+1');
    await tapText(tester, 'Done');
    expect(find.text('The counter closed at 2.'), findsOneWidget);

    await systemBack(tester);
    expect(appBarTitle('Tasks'), findsOneWidget);
    expect(find.text('Ship the example'), findsOneWidget);
    expect(find.text('3 pending'), findsOneWidget);

    await systemBack(tester);
    expect(appBarTitle('Profile'), findsOneWidget);
    await systemBack(tester);
    expect(find.text('Hello, Ada'), findsOneWidget);
    expect(
      host.logs.where((l) => l.contains(' closed')).map((l) => l.split(' ')[1]),
      ['shop/counter', 'shop/counter', 'shop/tasks', 'promo/banner'],
    );
    expect(host.errors, isEmpty);
  });

  group('flow 6: exit guard', () {
    testWidgets('with an empty draft the back button just closes', (
      tester,
    ) async {
      final host = testHost();
      await pumpShop(tester, host);
      await tester.tap(find.text('Checkout'));
      await settle(tester);
      expect(find.text('Shipping details'), findsOneWidget);
      await systemBack(tester);
      expect(find.text('Shipping details'), findsNothing);
      expect(find.text('Leave checkout?'), findsNothing);
      expect(find.text('Hello, Ada'), findsOneWidget);
    });

    testWidgets('canPop false blocks; onPopRequest asks the native '
        'confirmation and its true/false decides', (tester) async {
      final host = testHost();
      await pumpShop(tester, host);
      await tester.tap(find.text('Checkout'));
      await settle(tester);
      await tester.enterText(field('Full name'), 'Ada');
      await tester.pump();

      await systemBack(tester);
      expect(find.text('Leave checkout?'), findsOneWidget);
      await tapText(tester, 'Stay');
      expect(find.text('Leave checkout?'), findsNothing);
      expect(find.text('Shipping details'), findsOneWidget);

      final form = tester.element(find.text('Shipping details'));
      expect(await Navigator.of(form).maybePop(), isTrue);
      await settle(tester);
      expect(find.text('Leave checkout?'), findsOneWidget);
      await tapText(tester, 'Leave');
      expect(find.text('Shipping details'), findsNothing);
      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(find.byKey(const Key('last-result')), findsNothing);
      expect(
        host.logs.where((l) => l.contains('route /confirm in')),
        hasLength(2),
      );
      expect(host.errors, isEmpty);
    });

    testWidgets('the close of the screen itself skips the guard: placing the '
        'order with a dirty draft asks nothing', (tester) async {
      final host = testHost();
      await pumpShop(tester, host);
      await tapText(tester, 'Checkout');
      await tester.enterText(field('Full name'), 'Ada');
      await tester.enterText(field('Address'), '12 Engine St');
      await tester.pump();
      await tapText(tester, 'Place order');
      expect(find.text('Leave checkout?'), findsNothing);
      expect(find.text('Shipping details'), findsNothing);
      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(host.logs.where((l) => l.contains('route /confirm in')), isEmpty);
      expect(host.errors, isEmpty);
    });
  });

  testWidgets('the checkout form validates before placing the order', (
    tester,
  ) async {
    final host = testHost();
    await pumpShop(tester, host);
    await tapText(tester, 'Checkout');
    await tapText(tester, 'Place order');
    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter the address'), findsOneWidget);
    expect(find.text('Shipping details'), findsOneWidget);

    await tester.enterText(field('Full name'), 'Ada');
    await tester.enterText(field('Address'), '12 Engine St');
    await tester.pump();
    await tapText(tester, 'Place order');
    expect(find.text('Shipping details'), findsNothing);
    expect(host.errors, isEmpty);
  });

  group('flow 7: fetch', () {
    testWidgets('success: the loading bar shows while the request runs and '
        'whenComplete hides it', (tester) async {
      const latency = Duration(milliseconds: 500);
      final host = testHost(latency: latency);
      await pumpShop(tester, host);
      await tester.tap(find.text('Catalog'));
      await advance(tester, latency ~/ 2);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Coffee beans'), findsNothing);

      await settle(tester);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Coffee beans'), findsOneWidget);
      expect(find.text('Tea sampler'), findsOneWidget);
      expect(host.api.requestsTo('GET', '/products').single.query, {'q': ''});
      expect(host.errors, isEmpty);
    });

    testWidgets('an HTTP error goes to onError with type http and the '
        'status, and whenComplete still runs', (tester) async {
      final host = testHost();
      host.api.outage = 503;
      await pumpShop(tester, host);
      await openCatalog(tester);
      expect(find.text('Could not load products (http 503)'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(host.errors, isEmpty);
    });

    testWidgets('a network exception goes to onError with type network', (
      tester,
    ) async {
      final host = testHost();
      host.api.offline = true;
      await pumpShop(tester, host);
      await openCatalog(tester);
      expect(find.text('Could not load products (network)'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(host.errors, isEmpty);
    });

    testWidgets('leaving the screen in the middle of the request cancels it; '
        'the service sees it and nothing breaks', (tester) async {
      const latency = Duration(seconds: 2);
      final host = testHost(latency: latency);
      await pumpShop(tester, host);
      await tester.tap(find.text('Catalog'));
      await advance(tester, latency ~/ 4);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(host.api.requests, hasLength(1));

      await systemBack(tester);
      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(host.api.cancelled, hasLength(1));
      expect(host.api.cancelled.single.path, '/products');
      await advance(tester, latency);
      expect(tester.takeException(), isNull);
      expect(host.errors, isEmpty);
      expect(host.logs, contains(contains('action fetch cancelled')));
    });
  });

  group('flow 8: event policies', () {
    testWidgets('a double tap on a drop handler runs once', (tester) async {
      final host = testHost(latency: const Duration(milliseconds: 400));
      await pumpShop(tester, host);
      await openCatalog(tester);
      await tapText(tester, 'Tea sampler');

      final add = find.text('Add to cart');
      await tester.tap(add);
      await tester.tap(add);
      await settle(tester);

      expect(host.api.requestsTo('POST', '/cart/p2'), hasLength(1));
      expect(host.api.cart, {'p2': 1});
      expect(find.text('1 item in your cart'), findsOneWidget);
      expect(host.errors, isEmpty);
    });

    testWidgets('debounce groups the typing of the search into one request', (
      tester,
    ) async {
      final host = testHost();
      await pumpShop(tester, host);
      await openCatalog(tester);
      expect(host.api.requestsTo('GET', '/products'), hasLength(1));

      for (final text in ['m', 'mu', 'mug']) {
        await tester.enterText(field('Search'), text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(host.api.requestsTo('GET', '/products'), hasLength(1));
      await advance(tester, searchDebounce);
      await settle(tester);

      final searches = host.api.requestsTo('GET', '/products');
      expect(searches, hasLength(2));
      expect(searches.last.query, {'q': 'mug'});
      expect(find.text('Ceramic mug'), findsOneWidget);
      expect(find.text('Coffee beans'), findsNothing);
      expect(host.errors, isEmpty);
    });
  });

  group('flow 9: the app talks to screens', () {
    testWidgets('controller.dispatch from the native app bar runs on.refresh '
        'with policy restart', (tester) async {
      final host = testHost(latency: const Duration(milliseconds: 300));
      await pumpShop(tester, host);
      await openCatalog(tester);
      expect(host.api.requestsTo('GET', '/products'), hasLength(1));

      host.api.products.add({'id': 'p4', 'name': 'Milk frother', 'price': 30});
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byTooltip('Refresh'));
      await settle(tester);

      expect(host.api.requestsTo('GET', '/products'), hasLength(3));
      expect(host.api.cancelled, hasLength(1));
      expect(find.text('Milk frother'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(host.errors, isEmpty);
    });

    testWidgets('emit reaches the app', (tester) async {
      final host = testHost();
      await pumpShop(tester, host);
      await tester.tap(find.text('Checkout'));
      await settle(tester);
      await tester.enterText(field('Full name'), 'Grace Hopper');
      await tester.enterText(field('Address'), '1 Compiler Way');
      await tester.pump();
      await tapText(tester, 'Place order');

      final event = host.events.single;
      expect(event.name, 'checkout.submitted');
      expect(event.data, {'name': 'Grace Hopper', 'address': '1 Compiler Way'});
      expect(find.text('Order placed for Grace Hopper'), findsOneWidget);
      expect(find.textContaining('Checkout returned'), findsOneWidget);
      expect(host.errors, isEmpty);
    });

    testWidgets('switching the user updates env, down to the deferred deals', (
      tester,
    ) async {
      final host = testHost();
      await pumpShop(tester, host);
      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(find.text('Deals for Ada'), findsOneWidget);

      await tapText(tester, 'Profile');
      await tapText(tester, 'Switch user');
      expect(find.text('Signed in as Grace'), findsOneWidget);
      expect(find.text('Deals for Grace'), findsOneWidget);
      await systemBack(tester);

      expect(find.text('Hello, Grace'), findsOneWidget);
      expect(find.text('Deals for Grace'), findsOneWidget);
      await openCatalog(tester);
      expect(
        host.api.requests.last.headers['authorization'],
        'Bearer grace-token',
      );
      expect(host.errors, isEmpty);
    });
  });

  testWidgets('flow 10: a native widget inside a trama screen and a trama '
      'screen inside a native page keep independent state', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    final home = find.byType(TramaScreen);
    expect(
      find.descendant(of: home, matching: find.byType(Card)),
      findsNWidgets(6),
    );
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Counter'),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );
    expect(find.text('1 of 2 active'), findsOneWidget);

    await tapText(tester, 'Profile');
    expect(find.byType(TramaView), findsOneWidget);
    expect(find.text('1 of 2 active'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('5% cashback'),
          matching: find.byType(Row),
        ),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(find.text('2 of 2 active'), findsOneWidget);
    expect(find.text('Native likes: 0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('like')));
    await tester.pump();
    expect(find.text('Native likes: 1'), findsOneWidget);
    expect(find.text('2 of 2 active'), findsOneWidget);

    await systemBack(tester);
    expect(find.text('1 of 2 active'), findsOneWidget);
    expect(host.errors, isEmpty);
  });

  testWidgets('flow 12: a feed pages through the service, near the end of the '
      'list, with search and tabs', (tester) async {
    final host = testHost();
    await pumpShop(tester, host);
    await tester.ensureVisible(find.text('Orders'));
    await tapText(tester, 'Orders');
    expect(appBarTitle('Orders'), findsOneWidget);
    expect(find.text('Order #1060'), findsOneWidget);
    List<Map<String, String>> orders() => [
      for (final request in host.api.requestsTo('GET', '/orders'))
        request.query,
    ];
    expect(orders().first, {'status': 'open', 'q': '', 'limit': '10'});
    expect(orders().every((query) => query['status'] == 'open'), isTrue);

    final list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('That is all'),
      400,
      scrollable: list,
    );
    await settle(tester);
    expect(find.text('That is all'), findsOneWidget);
    expect(orders(), hasLength(3));
    expect(orders().last['cursor'], '20');

    await tester.enterText(find.byType(TextField), '105');
    await tester.pump(searchDebounce);
    await settle(tester);
    expect(orders().last, {'status': 'open', 'q': '105', 'limit': '10'});
    expect(find.text('Order #1058'), findsOneWidget);
    expect(find.text('Order #1060'), findsNothing);
    expect(find.text('That is all'), findsOneWidget);
    // The tab of done orders never opened: it asked for nothing.
    expect(orders().where((query) => query['status'] == 'done'), isEmpty);

    await tapText(tester, 'Done');
    expect(orders().last, {'status': 'done', 'q': '105', 'limit': '10'});
    expect(find.text('Order #1059'), findsOneWidget);
    expect(host.errors, isEmpty);
  });

  group('flow 11: an incompatible screen', () {
    /// [candidate] also requiring [component], which the app lacks.
    Map<String, Object?> withRequirement(
      Map<String, Object?> candidate,
      String component,
    ) {
      final requires = Map<String, Object?>.of(
        candidate['requires']! as Map<String, Object?>,
      );
      requires['components'] = {
        ...requires['components']! as Map<String, Object?>,
        component: 1,
      };
      return {...candidate, 'requires': requires};
    }

    /// The remote files with the candidates of `shop/home` replaced by
    /// what [build] returns from the current one.
    MapSource remoteWithHome(
      List<Map<String, Object?>> Function(Map<String, Object?> current) build,
    ) {
      final manifest = manifestJson('shop');
      final screens = [
        for (final screen in manifest['screens']! as List<Object?>)
          if ((screen! as Map<String, Object?>)['id'] == 'shop/home')
            {
              ...screen as Map<String, Object?>,
              'candidates': build(
                (screen['candidates']! as List<Object?>).single!
                    as Map<String, Object?>,
              ),
            }
          else
            screen,
      ];
      final source = remoteFiles();
      source.put(
        'shop/manifest.json',
        utf8.encode(jsonEncode({...manifest, 'screens': screens})),
      );
      return source;
    }

    test('the newest candidate needs a component the app lacks: the app '
        'opens the previous candidate', () async {
      final host = testHost(
        remote: remoteWithHome(
          (current) => [withRequirement(current, 'shop.rating'), current],
        ),
      );
      final loaded = await host.repository.load(ScreenId.parse('shop/home'));
      expect(loaded.origin, ScreenOrigin.remote);
      expect(
        loaded.candidate.requires.components.keys,
        isNot(contains('shop.rating')),
      );
    });

    test(
      'no remote candidate fits: the app opens the bundled screen',
      () async {
        final host = testHost(
          remote: remoteWithHome(
            (current) => [withRequirement(current, 'shop.rating')],
          ),
        );
        final loaded = await host.repository.load(ScreenId.parse('shop/home'));
        expect(loaded.origin, ScreenOrigin.bundled);
        expect(loaded.document.id, 'shop/home');
      },
    );

    testWidgets('nothing fits: a readable version error on screen', (
      tester,
    ) async {
      final host = testHost(withCard: false);
      await pumpShop(tester, host);
      final error = host.errors.single as TramaLoadError;
      expect(error.kind, ErrorKind.version);
      expect(error.missing, hasLength(1));
      expect(find.text('Update the app to open this screen'), findsOneWidget);
      expect(find.textContaining('shop.card'), findsOneWidget);
      expect(find.textContaining('shop/home'), findsOneWidget);
    });
  });
}
