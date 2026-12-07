import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../host.dart';

/// A native page hosting the trama fragment `market/profile_card`: it
/// refreshes it with `dispatch`, writes its state, hears its events, and
/// opens the trama screen `market/feedback` in a bottom sheet.
class ProfilePage extends StatefulWidget {
  /// The profile of the user of [host].
  const ProfilePage({super.key, required this.host});

  /// The composition root.
  final MarketHost host;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  TramaController? _card;
  String _feedback = 'No rating yet';

  Future<void> _rate() async {
    final result = await showTramaModalBottomSheet(
      context,
      'market/feedback',
      isScrollControlled: true,
      showDragHandle: true,
    );
    if (!mounted || result is! Map) return;
    final text = 'You rated us ${result['stars']} stars';
    setState(() => _feedback = text);
    _card?.write('note', text);
  }

  void _onEvent(TramaEvent event) {
    if (event.name == 'profile.orders') Navigator.of(context).pop('orders');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Profile'),
      actions: [
        IconButton(
          key: const ValueKey('profile-refresh'),
          tooltip: 'Refresh',
          onPressed: _card == null ? null : () => _card!.dispatch('refresh'),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TramaScreen(
          'market/profile_card',
          onController: (controller) => setState(() => _card = controller),
          onEvent: _onEvent,
        ),
        const SizedBox(height: 16),
        ListTile(
          key: const ValueKey('rate-app'),
          leading: const Icon(Icons.star_outline),
          title: const Text('Rate the app'),
          subtitle: Text(_feedback, key: const ValueKey('native-feedback')),
          onTap: () => unawaited(_rate()),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('Screens release'),
          subtitle: Text('App ${widget.host.legacy ? '1.0' : '2.0'}'),
        ),
      ],
    ),
  );
}
