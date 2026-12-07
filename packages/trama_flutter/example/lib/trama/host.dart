import 'package:trama_flutter/trama_flutter.dart';

import '../shop/host.dart';

/// The composition root `trama capabilities` reads: the shop, whose
/// capabilities are in `capabilities/app.json`
/// (`trama capabilities --app-version app`).
TramaFlutter buildTrama() => ShopHost(printLogs: false).trama;
