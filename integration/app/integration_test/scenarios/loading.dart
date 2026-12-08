// Where screens come from: the server, its 304, the cache, the bundled
// copy, the SHA-256 check, the candidates of each app version and the
// pruning of the cache after a new release.
import 'package:flutter_test/flutter_test.dart';
import 'package:market_server/market_server.dart'
    show homeMarkerV1, homeMarkerV2;
import 'package:trama_flutter/trama_flutter.dart';

import '../support/harness.dart';

/// The hash of the candidate of [id] that the manifest of [repository]
/// selects for this app.
Future<String> selectedHash(TramaRepository repository, String id) async {
  final manifest = await repository.manifest('market');
  return manifest.entry(id)!.select(repository.capabilities)!.hash;
}

void loadingScenarios() {
  group('loading', () {
    setUp(server.reset);

    testWidgets('the first load comes from the server', (tester) async {
      final run = AppRun();
      await run.launch(tester);

      final login = run.loadsOf('market/login').single;
      expect(login.origin, ScreenOrigin.remote);
      expect(login.manifestOrigin, ScreenOrigin.remote);
      final manifest = await server.requestsTo('market/manifest.json');
      expect(manifest.first['status'], 200);
      expect(manifest.first['ifNoneMatch'], isNull);
      final files = await server.requestsTo('.json');
      expect(
        files.where((r) => '${r['path']}'.contains('/files/login.')),
        hasLength(1),
      );
      expect(run.host.errors, isEmpty);
    });

    testWidgets('a manifest read again is a 304 and keeps the screen', (
      tester,
    ) async {
      final run = AppRun();
      await run.launch(tester);
      final first = run.loadsOf('market/login').single;

      run.host.repository.expire();
      final again = await run.host.repository.load(
        ScreenId.parse('market/login'),
      );

      final manifest = await server.requestsTo('market/manifest.json');
      expect(manifest.map((r) => r['status']), [200, 304]);
      expect(manifest.last['ifNoneMatch'], isNotNull);
      expect(again.hash, first.hash);
      expect(again.manifestOrigin, ScreenOrigin.remote);
      // The file is named by its hash: the cache answers, not the server.
      expect(again.origin, ScreenOrigin.cache);
      final logins = (await server.requestsTo('.json')).where(
        (r) => '${r['path']}'.contains('/files/login.'),
      );
      expect(logins, hasLength(1));
    });

    testWidgets('the next start asks for the manifest with the cached ETag '
        'and gets a 304', (tester) async {
      final first = AppRun();
      await first.launch(tester);
      final restarted = AppRun(cacheDir: first.cacheDir);
      await restarted.launch(tester);

      final manifest = await server.requestsTo('market/manifest.json');
      expect(manifest.map((r) => r['status']), [200, 304]);
      expect(manifest.last['ifNoneMatch'], isNotNull);
      final login = restarted.loadsOf('market/login').single;
      expect(login.manifestOrigin, ScreenOrigin.remote);
      expect(login.origin, ScreenOrigin.cache);
      expect(restarted.host.errors, isEmpty);
    });

    testWidgets('with the server down, the next start opens the cache', (
      tester,
    ) async {
      final online = AppRun();
      await online.launch(tester);
      await online.signIn(tester);
      expect(online.loadsOf('market/home').single.origin, ScreenOrigin.remote);

      server.faults = const TestFaults(offline: true);
      final restarted = AppRun(cacheDir: online.cacheDir);
      await restarted.launch(tester);
      final login = restarted.loadsOf('market/login').single;
      expect(login.origin, ScreenOrigin.cache);
      expect(login.manifestOrigin, ScreenOrigin.cache);
      expect(login.hash, online.loadsOf('market/login').single.hash);
      expect(restarted.host.errors, isEmpty);
    });

    testWidgets('a fresh install without network opens the bundled copy', (
      tester,
    ) async {
      server.faults = const TestFaults(offline: true);
      final run = AppRun();
      await run.launch(tester);

      final login = run.loadsOf('market/login').single;
      expect(login.origin, ScreenOrigin.bundled);
      expect(login.attempts, isNotEmpty);
      expect(find.text('Tramarket'), findsOneWidget);
      expect(run.host.errors, isEmpty);
    });

    testWidgets('a file whose SHA-256 does not match is refused', (
      tester,
    ) async {
      server.faults = const TestFaults(
        corrupt: true,
        path: '/trama/market/files/login.',
      );
      final run = AppRun();
      await run.launch(tester);

      final login = run.loadsOf('market/login').single;
      expect(login.origin, ScreenOrigin.bundled);
      expect(
        login.attempts.map((a) => '$a').join('\n'),
        contains('SHA-256'),
      );
      final cached = await run.host.cache.files();
      expect(cached.map((h) => h.toLowerCase()), isNot(contains(login.hash)));
      // A bundled screen is never written to the cache either.
      expect(byKey('sign-in'), findsOneWidget);
    });

    testWidgets('each app version opens the candidate it supports', (
      tester,
    ) async {
      final current = AppRun();
      final legacy = AppRun(legacy: true);
      await current.authorize();
      await legacy.authorize();
      final product = ScreenId.parse('market/product');

      final newest = await current.host.repository.load(product);
      final older = await legacy.host.repository.load(product);
      expect(newest.hash, isNot(older.hash));
      final entry = (await current.host.repository.manifest(
        'market',
      )).entry('market/product')!;
      expect(entry.candidates, hasLength(2));
      expect(entry.candidates.first.hash, newest.hash);
      expect(entry.candidates.last.hash, older.hash);
      expect(
        entry.candidates.first.requires.missingFrom(
          legacy.host.repository.capabilities,
        ),
        ['component market.deliveryEta v1'],
      );

      // App 1.0 shows the delivery time as text, app 2.0 with its chip.
      await legacy.launch(tester);
      await legacy.signIn(tester);
      await tapText(tester, 'Strawberries', expected: byKey('legacy-eta'));
      expect(find.text('Delivery in about 43 min'), findsOneWidget);
      expect(byKey('delivery-eta'), findsNothing);
      expect(legacy.host.errors, isEmpty);
    });

    testWidgets('with negotiation, the server sends each app only the '
        'candidate it opens', (tester) async {
      final plain = AppRun();
      await plain.authorize();
      final all = (await plain.host.repository.manifest(
        'market',
      )).entry('market/product')!;
      expect(all.candidates, hasLength(2));

      final legacy = AppRun(legacy: true, negotiate: true);
      final current = AppRun(negotiate: true);
      await legacy.authorize();
      await current.authorize();
      final forLegacy = (await legacy.host.repository.manifest(
        'market',
      )).entry('market/product')!;
      final forCurrent = (await current.host.repository.manifest(
        'market',
      )).entry('market/product')!;
      expect(forLegacy.candidates.single.hash, all.candidates.last.hash);
      expect(forCurrent.candidates.single.hash, all.candidates.first.hash);

      final sent = [
        for (final r in await server.requestsTo('market/manifest.json'))
          r['capabilities'],
      ];
      expect(sent, [
        null,
        legacy.host.trama.registry.capabilities.hash,
        current.host.trama.registry.capabilities.hash,
      ]);
      final product = await legacy.host.repository.load(
        ScreenId.parse('market/product'),
      );
      expect(product.hash, all.candidates.last.hash);
    });

    testWidgets('a new release prunes the files the app no longer needs', (
      tester,
    ) async {
      final before = AppRun();
      await before.launch(tester);
      await before.signIn(tester);
      expect(find.text(homeMarkerV1), findsOneWidget);
      final v1 = await selectedHash(before.host.repository, 'market/home');
      expect(
        (await before.host.cache.files()).map((h) => h.toLowerCase()),
        contains(v1),
      );

      await server.publishRelease2();
      final after = AppRun(cacheDir: before.cacheDir);
      await after.launch(tester);
      await after.signIn(tester);
      await waitFor(tester, find.text(homeMarkerV2));
      final v2 = after.loadsOf('market/home').single.hash;
      expect(v2, isNot(v1));

      await waitUntil(
        tester,
        () async => !(await after.host.cache.files())
            .map((h) => h.toLowerCase())
            .contains(v1),
        reason: 'the old home file leaves the cache',
      );
      final files = (await after.host.cache.files()).map(
        (h) => h.toLowerCase(),
      );
      expect(files, contains(v2));
      expect(
        after.observer.of<ErrorReported>(),
        isEmpty,
        reason: 'pruning reports its failures as ErrorReported',
      );
    });
  });
}
