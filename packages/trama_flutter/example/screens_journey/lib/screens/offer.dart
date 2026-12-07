/// Step 2 of the journey: the screen the server sends.
///
/// It is written in Dart with Flutter-like widget names, but it never runs
/// in the app as Dart: `trama export --out ../assets/trama` turns
/// it into `assets/trama/journey/manifest.json` and one JSON file, which a
/// real app would upload to its CDN. The app only downloads and renders
/// that JSON.
///
/// What it shows, from top to bottom:
/// - [customer] and [pricePerSeat]: `params` sent by the native Start page;
/// - [seats] and [fromDetails]: state that lives in the screen;
/// - [total]: a function of the document, evaluated on the device;
/// - [changeSeats]: a named action, reused by the − and + buttons;
/// - `Do.pushNamed('/flutter-details', into: details)`: a native page,
///   whose `pop` value comes back in [details];
/// - `Do.pop(value)`: hands a value back to whoever opened the screen.
library;

import 'package:trama/widgets.dart';

/// Who the offer is for. Required: opening the screen without it fails
/// with a readable error instead of showing a broken screen.
final customer = param<String>('customer');

/// The price of one seat, in USD.
final pricePerSeat = param<int>('pricePerSeat');

/// How many seats the user picked; starts at one.
final seats = state('seats', 1);

/// What the native details page answered, shown once it is not empty.
final fromDetails = state('fromDetails', '');

/// The total price: a function written once and called from two places,
/// the total line and the `args` of the details page.
final total = DocFunction<num>(
  'total',
  (Expr<num> price, Expr<num> count) => price * count,
);

/// Adds `delta` to [seats], never going below one. A named action keeps
/// the rule in one place for both buttons.
final changeSeats = NamedAction(
  'changeSeats',
  params: ['delta'],
  build: (p) => Do.set(seats, maxOf(1, seats + p<int>('delta'))),
);

/// What the native details page pops, valid after it closes.
final details = local<Object?>('details');

/// The screen `journey/offer`.
final screen = Screen(
  id: 'journey/offer',
  params: [customer, pricePerSeat],
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        const Text(
          'This screen is JSON downloaded from the server.',
          key: Key('origin'),
          style: TextStyle(color: Color(0xFF616161)),
        ),
        Text(
          'Team plan for $customer',
          key: const Key('headline'),
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Text('USD $pricePerSeat per seat', key: const Key('price')),
        Row(
          mainAxisAlignment: .center,
          spacing: 16,
          children: [
            OutlinedButton(
              key: const Key('fewer-seats'),
              enabled: seats > 1,
              onPressed: Do.run(changeSeats, {'delta': -1}),
              child: const Text('−'),
            ),
            Text('Seats: $seats', key: const Key('seats')),
            FilledButton(
              key: const Key('more-seats'),
              onPressed: Do.run(changeSeats, {'delta': 1}),
              child: const Text('+'),
            ),
          ],
        ),
        Text(
          'Total: USD ${total(pricePerSeat, seats)}',
          key: const Key('total'),
          style: const TextStyle(fontSize: 18, fontWeight: .w500),
        ),
        OutlinedButton(
          key: const Key('open-details'),
          onPressed:
              Do.pushNamed(
                '/flutter-details',
                arguments: {
                  'customer': customer,
                  'seats': seats,
                  'total': total(pricePerSeat, seats),
                },
                into: details,
              ).then(
                Do.when(details.neq(null), then: Do.set(fromDetails, details)),
              ),
          child: const Text('Open the native details page'),
        ),
        Visibility(
          visible: fromDetails.isNotEmpty,
          child: Text(
            'Back from details: $fromDetails',
            key: const Key('from-details'),
            style: const TextStyle(color: Color(0xFF2E7D32)),
          ),
        ),
        FilledButton(
          key: const Key('accept'),
          onPressed: Do.pop(
            when(
              fromDetails.isEmpty,
              'offer: $seats seats, details skipped',
              'offer ← $fromDetails',
            ),
          ),
          child: const Text('Accept and go back to Start'),
        ),
      ],
    ),
  ),
);
