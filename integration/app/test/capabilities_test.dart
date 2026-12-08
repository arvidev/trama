import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/src/host.dart';
import 'package:trama_core/trama.dart' show Capabilities;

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

  test('trama_server reads the same capabilities hash as the app', () {
    // trama_server negotiates with the files of capabilities/, read with
    // Capabilities.fromJson: their hash must be the one the app sends.
    for (final (legacy, file) in [
      (false, 'capabilities/app-2.0.json'),
      (true, 'capabilities/app-1.0.json'),
    ]) {
      final host = MarketHost(printLogs: false, legacy: legacy);
      final fromFile = Capabilities.fromJson(
        jsonDecode(File(file).readAsStringSync()) as Map<String, Object?>,
      );
      expect(fromFile.hash, host.trama.registry.capabilities.hash);
      host.close();
    }
  });
}
