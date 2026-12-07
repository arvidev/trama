import 'dart:io';

import 'package:catalog_gen/catalog_gen.dart';

/// Writes the generated catalog files; `--check` only reports the stale
/// ones (exit 1), `--inventory` prints a line per component.
Future<void> main(List<String> args) async {
  final root = Directory.current.path;
  if (!File('$root/tool/catalog_gen/pubspec.yaml').existsSync()) {
    stderr.writeln('run it from the root of the repository');
    exitCode = 64;
    return;
  }
  final (outputs, inventory) = await generate(root);
  if (args.contains('--inventory')) stdout.write(inventory);
  final check = args.contains('--check');
  final stale = await write(root, outputs, check: check);
  for (final path in stale) {
    stdout.writeln('${check ? 'out of date' : 'wrote'}: $path');
  }
  if (check && stale.isNotEmpty) exitCode = 1;
}
