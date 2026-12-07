import 'package:trama/widgets.dart';

extension type Draft(Ref<Map<String, Object?>> ref) {
  Ref<String> get name => ref.field('name');
  Ref<String> get address => ref.field('address');
}

final checkoutDraft = state<Map<String, Object?>>('checkoutDraft', {
  'name': '',
  'address': '',
});

Draft get draft => Draft(checkoutDraft);

final takeOrder = NamedAction<Map<String, Object?>>(
  'takeOrder',
  build: (_) =>
      Do.returns({'name': draft.name.trim(), 'address': draft.address.trim()}),
);

final leave = local<bool?>('leave');
final order = local<Map<String, Object?>?>('order');
final valid = local<bool?>('valid');

const shipping = Key('shipping');

/// The validator of a required field: the error text when [value] is blank.
Object? Function(Expr<Object?> value) required(String message) =>
    (value) => when(value.cast<String?>().trim().isEmpty, message, null);

final Screen screen = Screen(
  id: 'shop/checkout_form',
  canPop: draft.name.isEmpty.and(draft.address.isEmpty),
  onPopRequest: Do.pushNamed(
    '/confirm',
    arguments: {
      'title': 'Leave checkout?',
      'message': 'Your draft is kept for next time.',
      'confirm': 'Leave',
      'cancel': 'Stay',
    },
    into: leave,
  ).then(Do.returns(leave.eq(true))),
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Form(
      key: shipping,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          const Text(
            'Shipping details',
            style: TextStyle(fontSize: 24, fontWeight: .bold),
          ),
          TextFormField(
            key: const Key('name'),
            bind: draft.name,
            decoration: const InputDecoration(labelText: 'Full name'),
            validator: required('Enter your full name'),
          ),
          TextFormField(
            key: const Key('address'),
            bind: draft.address,
            decoration: const InputDecoration(labelText: 'Address'),
            validator: required('Enter the address'),
          ),
          FilledButton(
            key: const Key('place-order'),
            onPressed: Do.all([
              Do.method(shipping, 'validate', const {}, valid),
              Do.when(
                valid,
                then: Do.all([
                  Do.run(takeOrder, const {}, order),
                  Do.emit('checkout.submitted', order),
                  Do.set(checkoutDraft, {'name': '', 'address': ''}),
                  Do.pop(order),
                ]),
              ),
            ]),
            child: const Text('Place order'),
          ),
        ],
      ),
    ),
  ),
);
