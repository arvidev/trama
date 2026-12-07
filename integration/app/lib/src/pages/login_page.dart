import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The first page: the trama screen `market/login` in a native frame.
class LoginPage extends StatelessWidget {
  /// Creates the page.
  const LoginPage({super.key});

  /// The route of the page.
  static Route<Object?> route({RouteSettings? settings}) =>
      MaterialPageRoute<Object?>(
        settings: settings ?? const RouteSettings(name: '/login'),
        builder: (_) => const LoginPage(),
      );

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(child: TramaScreen('market/login')),
  );
}
