import 'dart:io';

import 'package:trama_cli/src/runner.dart';

Future<void> main(List<String> args) async {
  exitCode = await runTrama(args);
}
