import 'dart:io';

import 'package:version_sync/version_sync.dart';

const _usage = '''
Usage (from the root of the repository):
  dart run tool/version_sync/bin/version_sync.dart check
      fails (exit 1) when the published packages have different versions,
      or a dependency on one of them, or a README or preset snippet, is not
      ^<its version>, or a lib/src/version.dart is not on the version of
      its package
  dart run tool/version_sync/bin/version_sync.dart set <version>
      moves every published package to <version> and rewrites those
      dependencies, snippets, presets and version files''';

/// `check` reports what disagrees (exit 1); `set <version>` moves every
/// published package to that version.
void main(List<String> args) {
  final root = Directory.current.path;
  if (!File('$root/tool/version_sync/pubspec.yaml').existsSync()) {
    stderr.writeln('run it from the root of the repository');
    exitCode = 64;
    return;
  }
  switch (args) {
    case ['check']:
      final problems = checkVersions(root);
      for (final problem in problems) {
        stderr.writeln(problem);
      }
      if (problems.isEmpty) {
        final version = readMembers(root).firstWhere((m) => m.published);
        stdout.writeln('every published package is on ${version.version}');
      } else {
        exitCode = 1;
      }
    case ['set', final version] when versionPattern.hasMatch(version):
      for (final path in setVersion(root, version)) {
        stdout.writeln('wrote: $path');
      }
      final problems = checkVersions(root);
      for (final problem in problems) {
        stderr.writeln(problem);
      }
      if (problems.isNotEmpty) exitCode = 1;
    default:
      stderr.writeln(_usage);
      exitCode = 64;
  }
}
