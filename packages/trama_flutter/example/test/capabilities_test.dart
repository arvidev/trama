import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter_example/shop/host.dart';

void main() {
  // What this build of the app opens. Kept with the app versions still
  // served, it feeds the export: `--keep-for capabilities/app.json
  // --require-compatible`.
  test('writes the capabilities of the app', () {
    File('capabilities/app.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(ShopHost(printLogs: false).registry.capabilities.toJson())}\n',
      );
  });
}
