import 'package:material_ui/material_ui.dart';

import '../components.dart';

/// The addresses the picker offers, with their distance from the store.
const pickerAddresses = [
  ('221 Baker Lane', 2.4),
  ('7 Harbor Road', 5.1),
  ('48 Orchard Avenue', 1.2),
];

/// A native page a trama screen opens with `Do.pushNamed('/address-picker')`.
/// It pops `{address, distanceKm}`, or nothing when the user goes back.
class AddressPickerPage extends StatelessWidget {
  /// A picker showing [current] as the address in use.
  const AddressPickerPage({super.key, required this.current});

  /// The address the checkout has now.
  final String current;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pick the address')),
    body: ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: MapPreviewWidget(
            label: current.isEmpty ? 'No address' : current,
          ),
        ),
        for (final (address, km) in pickerAddresses)
          ListTile(
            key: ValueKey('address-$address'),
            leading: const Icon(Icons.place),
            title: Text(address),
            subtitle: Text('${km.toStringAsFixed(1)} km from the store'),
            onTap: () =>
                Navigator.pop(context, {'address': address, 'distanceKm': km}),
          ),
      ],
    ),
  );
}
