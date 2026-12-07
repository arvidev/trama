import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'host.dart';
import 'pages/login_page.dart';

/// Tramarket: the root of [host] above a `MaterialApp` that opens on the
/// login screen.
class MarketApp extends StatelessWidget {
  /// The app of [host].
  const MarketApp({super.key, required this.host});

  /// The composition root.
  final MarketHost host;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: host.trama,
    child: TramaSharedScope(
      state: host.shared,
      child: MaterialApp(
        title: 'Tramarket',
        debugShowCheckedModeBanner: false,
        navigatorKey: host.navigatorKey,
        scaffoldMessengerKey: host.messengerKey,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D32)),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en', 'US')],
        onGenerateRoute: host.trama.onGenerateRoute,
        home: const LoginPage(),
      ),
    ),
  );
}
