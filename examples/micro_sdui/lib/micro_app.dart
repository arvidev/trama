import 'package:material_ui/material_ui.dart';

/// A micro-app the base_app hosts: how the base_app lists it and the id of
/// the trama screen that opens it, from the contracts. Everything past
/// that screen belongs to its micro_sdui.
final class MicroApp {
  /// The micro-app listed as [title] with [icon], opened at [entry].
  const MicroApp({
    required this.title,
    required this.icon,
    required this.entry,
  });

  /// The name the base app shows.
  final String title;

  /// The icon the base app shows.
  final IconData icon;

  /// The id of the first screen, as `wallet/balance`.
  final String entry;
}
