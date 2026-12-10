import 'dart:io';

import 'package:test/test.dart';

void main() {
  test(
    'server/trama_server is a copy of packages/trama_server',
    () async {
      final result = await Process.run(Platform.resolvedExecutable, [
        'run',
        'tool/sync_server.dart',
        '--check',
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    },
    skip: Directory('../trama_server').existsSync()
        ? false
        : 'outside the repository',
  );
}
