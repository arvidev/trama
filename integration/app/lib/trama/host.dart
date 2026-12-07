import 'package:trama_flutter/trama_flutter.dart';

import '../src/host.dart';

/// The composition root without arguments, for `trama capabilities`.
TramaFlutter buildTrama() => MarketHost(printLogs: false).trama;

/// App 1.0, released before `market.deliveryEta`, for
/// `trama capabilities --host lib/trama/host.dart:buildLegacyTrama`.
TramaFlutter buildLegacyTrama() =>
    MarketHost(printLogs: false, legacy: true).trama;
