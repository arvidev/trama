part of 'author.dart';

/// A place of the screen the Flutter page that shows it fills with a
/// widget of its own, by [name].
///
/// Generates `{"type": "hostSlot", "name": ..., "children": [child]}`. The
/// page passes the widget in `TramaView(hostSlots:)` or
/// `TramaScreen(hostSlots:)`; when it passes none for [name], [child] is
/// shown, so the screen works alone, in tests and in apps that do not have
/// the widget.
///
/// ```dart
/// Column(children: [
///   const Text('Your order'),
///   HostSlot(name: 'promo', child: const Text('No offers today')),
/// ])
/// ```
final class HostSlot extends StatelessWidget {
  /// The slot [name], showing [child] when the page does not fill it.
  const HostSlot({super.key, required this.name, this.child});

  /// The name the page fills, such as `promo`.
  final String name;

  /// Shown when the page has no widget for [name]; nothing when `null`.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (name.isEmpty) _fail('HostSlot(name:) cannot be empty');
    final child = this.child;
    return Node(
      hostSlotSpec,
      key: key,
      props: {'name': name},
      children: [?child],
    );
  }
}
