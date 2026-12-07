import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/host.dart';
import 'package:market_server/market_server.dart';

/// Writes what [host] opens to [path] and closes it.
void _write(String path, MarketHost host) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(host.trama.registry.capabilities.toJson())}\n',
    );
  host.close();
}

void main() {
  // The app versions still served. The export keeps, for each one, the
  // newest candidate it opens: `--keep-for capabilities/app-1.0.json,
  // capabilities/app-2.0.json --require-compatible` (see run.sh).
  test('writes the capabilities of app 1.0 and app 2.0', () {
    _write('capabilities/app-2.0.json', MarketHost(printLogs: false));
    _write(
      'capabilities/app-1.0.json',
      MarketHost(printLogs: false, legacy: true),
    );
    final old = File('capabilities/app-1.0.json').readAsStringSync();
    final current = File('capabilities/app-2.0.json').readAsStringSync();
    expect(old, isNot(contains('market.deliveryEta')));
    expect(current, contains('market.deliveryEta'));
  });

  test('the server computes the same capabilities hash as the app', () {
    for (final legacy in [false, true]) {
      final host = MarketHost(printLogs: false, legacy: legacy);
      final capabilities = host.trama.registry.capabilities;
      expect(
        Negotiator.hashOf(
          jsonDecode(jsonEncode(capabilities.toJson())) as Map<String, Object?>,
        ),
        capabilities.hash,
      );
      host.close();
    }
  });
}
