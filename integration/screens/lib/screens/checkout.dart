import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '_cart.dart';

/// The delivery address; starts with the one of the profile.
final address = state('address', '');

/// How far the address is from the store, from the native map picker.
final distanceKm = state<num?>('distanceKm', null);

/// The delivery day, ISO 8601, from the date picker.
final deliveryDate = state<String?>('deliveryDate', null);

/// `morning`, `afternoon` or `evening`.
final slot = state<String?>('slot', null);

/// `card`, `cash` or `voucher`.
final payment = state('payment', 'card');

/// A note for the courier.
final notes = state('notes', '');

/// The errors of the last `422`, by field.
final serverErrors = state<Map<String, Object?>>('serverErrors', {});

/// Why the order was not placed.
final message = state<String?>('message', null);

/// While the order is sent.
final placing = state('placing', false);

const _form = Key('checkout-form');

/// Opens the native map picker and keeps the address it gives back.
Action _pickOnMap() {
  final picked = local<Map<String, Object?>?>('picked');
  return Do.pushNamed(
    '/address-picker',
    arguments: {'current': address},
    into: picked,
  ).then(
    Do.when(
      picked.neq(null),
      then: Do.set(
        address,
        picked['address'],
      ).then(Do.set(distanceKm, picked['distanceKm'])),
    ),
  );
}

Action _pickDay() {
  final day = local<String?>('day');
  return Do.showDatePicker(
    initialDate: deliveryDate.orElse(env['today']),
    firstDate: env['today'],
    lastDate: env['lastDay'],
    helpText: 'Delivery day',
    into: day,
  ).then(Do.when(day.neq(null), then: Do.set(deliveryDate, day)));
}

Action _place() {
  final valid = local<bool?>('valid');
  final order = local<HttpResult>('order');
  return Do.all([
    Do.set(serverErrors, const <String, Object?>{}),
    Do.set(message, null),
    Do.method(_form, 'validate', const {}, valid),
    Do.when(
      valid,
      then: Do.set(placing, true)
          .then(
            Do.post(
              marketApi,
              '/orders',
              body: {
                'address': address,
                'deliveryDate': deliveryDate,
                'slot': slot,
                'payment': payment,
                'notes': notes,
              },
              into: order,
            ),
          )
          .onError(
            (e) => Do.when(
              e.status.eq(422),
              then: Do.set(
                serverErrors,
                e.body['errors'],
              ).then(Do.set(message, e.body['message'])),
              orElse: Do.set(message, 'Could not place the order (${e.type})'),
            ),
          )
          .whenComplete(Do.set(placing, false))
          .then(
            Do.when(
              order.ok,
              then: Do.set(cart, {
                'items': const <Object?>[],
                'count': 0,
                'total': 0,
              }).then(_confirmed(order)),
            ),
          ),
    ),
  ]);
}

/// Tells the user the order is placed, then closes with it.
Action _confirmed(Ref<HttpResult> order) => Do.showDialog(
  barrierDismissible: false,
  child: AlertDialog(
    title: const Text('Order placed'),
    content: Text(
      'Order ${order.body['number']} arrives on ${order.body['deliveryDate']}.',
      key: const Key('order-placed-text'),
    ),
    actions: [
      FilledButton(
        key: const Key('order-placed-ok'),
        onPressed: Do.pop(),
        child: const Text('Great'),
      ),
    ],
  ),
).then(Do.pop(order.body));

/// Asks before leaving with a day picked or a note written.
Action _confirmLeave() {
  final leave = local<bool?>('leave');
  return Do.showDialog(
    child: AlertDialog(
      title: const Text('Leave checkout?'),
      content: const Text('The delivery details you entered are lost.'),
      actions: [
        TextButton(
          key: const Key('stay'),
          onPressed: Do.pop(false),
          child: const Text('Stay'),
        ),
        FilledButton(
          key: const Key('leave'),
          onPressed: Do.pop(true),
          child: const Text('Leave'),
        ),
      ],
    ),
    into: leave,
  ).then(Do.returns(leave.eq(true)));
}

final Screen screen = Screen(
  id: 'market/checkout',
  shared: [cart],
  onInit: Do.set(address, env['user']['address'].orElse('')),
  canPop: deliveryDate.eq(null).and(notes.isEmpty),
  onPopRequest: _confirmLeave(),
  build: () => SingleChildScrollView(
    padding: const .all(16),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          Text(
            '${cartCount} items, ${money(cart['total'])}',
            key: const Key('checkout-summary'),
            style: const TextStyle.token('titleMedium'),
          ),
          TextFormField(
            key: const Key('address'),
            bind: address,
            decoration: const InputDecoration(labelText: 'Address'),
            validator: (value) => when(
              value.cast<String?>().orElse('').trim().isEmpty,
              'Enter the address',
              null,
            ),
            forceErrorText: serverErrors['address'],
          ),
          MapPreview(
            key: const Key('map'),
            label: address,
            distanceKm: distanceKm,
            onTap: _pickOnMap(),
          ),
          OutlinedButton(
            key: const Key('pick-on-map'),
            onPressed: _pickOnMap(),
            child: const Text('Pick on the map'),
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  when(
                    deliveryDate.eq(null),
                    'No delivery day yet',
                    'Delivery on $deliveryDate',
                  ),
                  key: const Key('delivery-date'),
                ),
              ),
              OutlinedButton(
                key: const Key('pick-day'),
                onPressed: _pickDay(),
                child: const Text('Pick a day'),
              ),
            ],
          ),
          Visibility(
            visible: serverErrors['deliveryDate'].neq(null),
            child: Text(
              '${serverErrors['deliveryDate']}',
              key: const Key('date-error'),
              style: const TextStyle(color: Color.token('error')),
            ),
          ),
          DropdownButtonFormField(
            key: const Key('slot'),
            bind: slot,
            decoration: const InputDecoration(labelText: 'Time slot'),
            validator: (value) =>
                when(value.eq(null), 'Pick a time slot', null),
            forceErrorText: serverErrors['slot'],
            items: const [
              DropdownMenuItem(value: 'morning', child: Text('Morning')),
              DropdownMenuItem(value: 'afternoon', child: Text('Afternoon')),
              DropdownMenuItem(value: 'evening', child: Text('Evening')),
            ],
          ),
          const Text('Payment', style: TextStyle.token('titleSmall')),
          RadioGroup(
            bind: payment,
            child: const Column(
              children: [
                RadioListTile(
                  key: Key('pay-card'),
                  value: 'card',
                  title: Text('Card on delivery'),
                ),
                RadioListTile(
                  key: Key('pay-cash'),
                  value: 'cash',
                  title: Text('Cash'),
                ),
                RadioListTile(
                  key: Key('pay-voucher'),
                  value: 'voucher',
                  title: Text('Meal voucher'),
                ),
              ],
            ),
          ),
          TextField(
            key: const Key('notes'),
            bind: notes,
            decoration: const InputDecoration(
              labelText: 'Note for the courier',
            ),
          ),
          Visibility(
            visible: message.neq(null),
            child: Text(
              message.orElse(''),
              key: const Key('checkout-message'),
              style: const TextStyle(color: Color.token('error')),
            ),
          ),
          FilledButton(
            key: const Key('place-order'),
            enabled: placing.not().and(cartCount > 0),
            onPressed: _place(),
            child: Text(when(placing, 'Placing...', 'Place order')),
          ),
        ],
      ),
    ),
  ),
);
