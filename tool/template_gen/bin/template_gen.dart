import 'dart:io';

import 'package:template_gen/template_gen.dart';

/// Writes the templates of `trama create --sample shop`; `--check` only
/// reports when they are out of date (exit 1).
Future<void> main(List<String> args) async {
  final root = Directory.current.path;
  if (!File('$root/tool/template_gen/pubspec.yaml').existsSync()) {
    stderr.writeln('run it from the root of the repository');
    exitCode = 64;
    return;
  }
  final check = args.contains('--check');
  final stale = await write(root, generate(root), check: check);
  if (stale) {
    stdout.writeln('${check ? 'out of date' : 'wrote'}: $outputPath');
    if (check) {
      stdout.writeln(
        'run: dart run tool/template_gen/bin/template_gen.dart',
      );
      exitCode = 1;
    }
  }
}
