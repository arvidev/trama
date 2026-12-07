import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_flutter_example/journey/fake_cdn.dart';
import 'package:trama_flutter_example/journey/journey_app.dart';
import 'package:trama_flutter_example/journey/journey_trama.dart';
import 'package:trama_flutter_example/journey/local_form_screen.dart';
import 'package:trama_flutter_example/journey/step_frame.dart';

import 'support.dart';

/// The journey app over the exported files on disk, with what it reports.
final class _Journey {
  /// A fake CDN over `assets/trama` with a [latency] per read.
  _Journey() : cdn = FakeCdn(files: remoteFiles(), latency: latency) {
    trama = createJourneyTrama(cdn: cdn, onError: errors.add, log: logs.add);
  }

  /// The time the fake CDN takes for each read.
  static const latency = Duration(milliseconds: 300);

  /// The simulated CDN, with the paths it served.
  final FakeCdn cdn;

  /// The errors of every screen.
  final List<TramaError> errors = [];

  /// The log lines of the `LoggingObserver`.
  final List<String> logs = [];

  /// The composition root under test.
  late final TramaFlutter trama;

  /// Pumps the app at the Start page.
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(JourneyApp(trama: trama, shopHost: testHost));
    await settle(tester);
  }
}

void main() {
  test('the server screen and the local form both validate against the '
      'journey registry', () async {
    final journey = _Journey();
    final loaded = await journey.trama.repository!.load(
      ScreenId.parse('journey/offer'),
    );
    expect(loaded.origin, ScreenOrigin.remote);
    expect(journey.trama.registry.validate(loaded.document), isEmpty);
    expect(
      journey.trama.registry.validate(buildLocalForm(customer: 'Ada')),
      isEmpty,
    );
  });

  testWidgets('the journey goes Start → server screen → native details → '
      'local form and the value comes back all the way', (tester) async {
    final journey = _Journey();
    await journey.pump(tester);
    expect(appBarTitle(StepTitles.start), findsOneWidget);
    expect(find.text('Nothing came back yet.'), findsOneWidget);

    await tester.tap(find.text('Open the server screen'));
    await advance(tester, _Journey.latency ~/ 2);
    expect(appBarTitle(StepTitles.server), findsOneWidget);
    expect(find.byKey(const Key('cdn-loading')), findsOneWidget);
    expect(
      find.text('Downloading journey/offer from the CDN…'),
      findsOneWidget,
    );

    await settle(tester);
    expect(find.byKey(const Key('cdn-loading')), findsNothing);
    expect(find.text('Team plan for Ada'), findsOneWidget);
    expect(find.text('USD 12 per seat'), findsOneWidget);
    expect(find.text('Seats: 1'), findsOneWidget);
    expect(find.text('Total: USD 12'), findsOneWidget);
    expect(journey.cdn.downloads, [
      'journey/manifest.json',
      startsWith('journey/files/offer.'),
    ]);

    await tapText(tester, '+');
    await tapText(tester, '+');
    expect(find.text('Seats: 3'), findsOneWidget);
    expect(find.text('Total: USD 36'), findsOneWidget);
    await tapText(tester, '−');
    expect(find.text('Seats: 2'), findsOneWidget);
    await tapText(tester, '+');

    await tapText(tester, 'Open the native details page');
    expect(appBarTitle(StepTitles.details), findsOneWidget);
    for (final (key, value) in [
      ('customer', 'Ada'),
      ('seats', '3'),
      ('total', '36'),
    ]) {
      expect(
        find.descendant(
          of: find.byKey(Key('arg-$key')),
          matching: find.text(value),
        ),
        findsOneWidget,
        reason: key,
      );
    }

    await tapText(tester, 'Fill the local trama form');
    expect(appBarTitle(StepTitles.local), findsOneWidget);
    expect(find.text('Where should we send the receipt, Ada?'), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, 'Confirm');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(field('Email'), 'ada');
    await tester.pump();
    expect(find.text('Type an email such as ada@example.com'), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(field('Email'), ' ada@example.com ');
    await tester.pump();
    expect(find.text('Type an email such as ada@example.com'), findsNothing);
    await tapText(tester, 'Confirm');

    expect(appBarTitle(StepTitles.server), findsOneWidget);
    expect(
      find.text('Back from details: details ← local form: ada@example.com'),
      findsOneWidget,
    );
    expect(find.text('Seats: 3'), findsOneWidget);

    await tapText(tester, 'Accept and go back to Start');
    expect(appBarTitle(StepTitles.start), findsOneWidget);
    expect(
      find.text('Start ← offer ← details ← local form: ada@example.com'),
      findsOneWidget,
    );
    expect(journey.errors, isEmpty);
    expect(
      journey.logs,
      contains(startsWith('[trama] journey/offer loaded from remote')),
    );
  });

  testWidgets('going back without a value reaches every caller as null; '
      'the second open comes from the cache, without downloads', (
    tester,
  ) async {
    final journey = _Journey();
    await journey.pump(tester);
    await tapText(tester, 'Open the server screen');
    await tapText(tester, 'Open the native details page');
    await tapText(tester, 'Fill the local trama form');

    await systemBack(tester);
    expect(appBarTitle(StepTitles.details), findsOneWidget);
    await systemBack(tester);
    expect(appBarTitle(StepTitles.server), findsOneWidget);
    expect(find.byKey(const Key('from-details')), findsNothing);
    await systemBack(tester);
    expect(find.text('You came back without a result.'), findsOneWidget);
    expect(journey.cdn.downloads, hasLength(2));

    await tester.tap(find.text('Open the server screen'));
    await settle(tester);
    expect(find.byKey(const Key('cdn-loading')), findsNothing);
    expect(find.text('Seats: 1'), findsOneWidget);
    await tapText(tester, 'Accept and go back to Start');
    expect(
      find.text('Start ← offer: 1 seats, details skipped'),
      findsOneWidget,
    );
    expect(journey.cdn.downloads, hasLength(2));
    expect(journey.errors, isEmpty);
  });

  testWidgets('the advanced shop opens from Start with its own trama root '
      'and comes back', (tester) async {
    final journey = _Journey();
    await journey.pump(tester);
    await tapText(tester, 'More examples (advanced shop)');
    expect(appBarTitle('trama shop'), findsOneWidget);
    expect(find.text('Hello, Ada'), findsOneWidget);

    await tapText(tester, 'Counter');
    expect(appBarTitle('Counter'), findsOneWidget);
    await tapText(tester, '+1');
    await tapText(tester, 'Done');
    expect(find.text('Counter returned 1'), findsOneWidget);

    await tapText(tester, 'Profile');
    await tapText(tester, 'My tasks');
    expect(appBarTitle('Tasks'), findsOneWidget);
    await tapText(tester, 'How does this work?');
    await tapText(tester, 'Try the counter');
    expect(appBarTitle('Counter'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await systemBack(tester);
    }
    expect(appBarTitle('trama shop'), findsOneWidget);

    await systemBack(tester);
    expect(appBarTitle(StepTitles.start), findsOneWidget);
    expect(journey.errors, isEmpty);
  });
}
