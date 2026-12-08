import 'package:trama/widgets.dart';

/// The settings of the profile.
final class SettingsScreen extends Screen {
  /// The screen `profile/settings`.
  SettingsScreen() : super('profile/settings');

  /// Whether the person gets notifications.
  late final notifications = state('notifications', true);

  @override
  Widget build() => Scaffold(
    appBar: const AppBar(title: Text('Settings')),
    body: ListView(
      children: [
        SwitchListTile(
          key: const Key('notifications'),
          bind: notifications,
          title: const Text('Notifications'),
          subtitle: Text(
            when(
              notifications,
              const .literal('On'),
              const .literal('Off'),
            ).asText,
          ),
        ),
      ],
    ),
  );
}
