import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../context.dart';
import '../pubspec.dart';
import 'command.dart';

/// `trama capabilities`: writes what this build of the app opens to
/// `capabilities/<app version>.json`, the file `trama export
/// --capabilities` and `--keep-for` read.
final class CapabilitiesCommand extends TramaCommand {
  /// The command over [context].
  CapabilitiesCommand(super.context) {
    argParser
      ..addOption(
        'host',
        valueHelp: 'file:function',
        defaultsTo: 'lib/trama/host.dart:buildTrama',
        help:
            'The function that builds the TramaFlutter of the app (or its '
            'registry), without arguments.',
      )
      ..addOption(
        'app-version',
        valueHelp: 'version',
        help:
            'The name of the file, without .json (default: the version in '
            'pubspec.yaml).',
      )
      ..addOption(
        'out',
        valueHelp: 'dir',
        defaultsTo: 'capabilities',
        help: 'The folder of the capabilities files.',
      );
  }

  @override
  String get name => 'capabilities';

  @override
  String get description =>
      'Writes the capabilities of the app to capabilities/<version>.json.\n\n'
      'Generates .dart_tool/trama/capabilities_test.dart, which calls the '
      'function of --host, and runs it with flutter test at the root of the '
      'app (without pub get and the test assets when the packages are '
      'resolved).';

  @override
  Future<int> run() async {
    final results = argResults!;
    return writeCapabilities(
      context,
      host: results.option('host')!,
      appVersion: results.option('app-version'),
      out: results.option('out')!,
    );
  }
}

/// Runs `trama capabilities` at the root of the app: [host] is
/// `<file>:<function>`, [appVersion] names the file (the pubspec version
/// when `null`) and [out] is its folder. Returns 0 when the file was
/// written, 1 when `flutter test` failed and 64 on a usage error.
Future<int> writeCapabilities(
  CliContext context, {
  required String host,
  required String? appVersion,
  required String out,
}) async {
  int usage(String message) {
    context.err.writeln('trama: $message');
    return 64;
  }

  final Pubspec? pubspec;
  try {
    pubspec = Pubspec.read(context.workingDirectory);
  } on FormatException catch (error) {
    return usage(error.message);
  }
  if (pubspec == null) {
    return usage(
      'pubspec.yaml not found in ${context.workingDirectory}; run trama '
      'capabilities at the root of the app',
    );
  }
  final version = appVersion ?? pubspec.version;
  if (version == null || version.isEmpty) {
    return usage(
      'pubspec.yaml has no version; add one or pass --app-version <version>',
    );
  }
  if (version.contains('/') || version.contains(r'\')) {
    return usage('--app-version "$version" cannot contain a path separator');
  }

  final separator = host.lastIndexOf(':');
  final file = separator < 0 ? '' : host.substring(0, separator);
  final function = separator < 0 ? '' : host.substring(separator + 1);
  if (file.isEmpty ||
      !RegExp(r'^[A-Za-z_$][\w$]*$').hasMatch(function) ||
      !file.endsWith('.dart')) {
    return usage(
      '--host expects <file.dart>:<function>, as '
      'lib/trama/host.dart:buildTrama, and got "$host"',
    );
  }
  final hostFile = context.resolve(file);
  if (!File(hostFile).existsSync()) {
    return usage(
      '$file not found; create it with a $function() that returns the '
      'TramaFlutter of the app, or pass --host <file.dart>:<function>',
    );
  }

  final lib = context.resolve('lib');
  final import = p.isWithin(lib, hostFile)
      ? 'package:${pubspec.name}/'
            '${p.split(p.relative(hostFile, from: lib)).join('/')}'
      : p.toUri(hostFile).toString();
  final target = context.resolve(p.join(out, '$version.json'));
  final test = p.join('.dart_tool', 'trama', 'capabilities_test.dart');
  File(context.resolve(test))
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      generateCapabilitiesTest(
        import: import,
        function: function,
        output: target,
      ),
    );

  // The test needs neither `pub get` nor the assets of the app; both cost
  // seconds (minutes on a busy machine) on every run. With the packages
  // already resolved, try without them, and fall back to a plain
  // `flutter test` when that fails.
  final fast = _resolved(context.workingDirectory);
  ProcessOutcome? run;
  for (final arguments in [
    if (fast) ['test', '--no-pub', '--no-test-assets', test],
    ['test', test],
  ]) {
    try {
      run = await context.runProcess(
        context.flutter,
        arguments,
        workingDirectory: context.workingDirectory,
        capture: true,
      );
    } on ProcessException catch (error) {
      context.err.writeln(
        'trama: could not run ${context.flutter}: ${error.message}; put '
        'Flutter on the PATH (trama doctor)',
      );
      return 1;
    }
    if (run.exitCode == 0 && File(target).existsSync()) break;
  }
  run!;
  if (run.exitCode != 0 || !File(target).existsSync()) {
    context.err
      ..write(run.stdout)
      ..write(run.stderr)
      ..writeln(
        'trama: flutter test $test failed with exit code ${run.exitCode}; '
        'see the error above',
      );
    return 1;
  }
  context.out.writeln(
    'trama: wrote ${p.relative(target, from: context.workingDirectory)}',
  );
  return 0;
}

/// Whether the packages of the app in [folder] are already resolved: a
/// `.dart_tool/package_config.json` in it or in a folder above (a pub
/// workspace keeps it at its root).
bool _resolved(String folder) {
  var current = p.absolute(folder);
  while (true) {
    if (File(
      p.join(current, '.dart_tool', 'package_config.json'),
    ).existsSync()) {
      return true;
    }
    final parent = p.dirname(current);
    if (parent == current) return false;
    current = parent;
  }
}

/// Source of `.dart_tool/trama/capabilities_test.dart`: calls [function]
/// of [import] and writes the capabilities of what it returns (a
/// `TramaFlutter`, a `TramaRegistry`, its snapshot or the `Capabilities`
/// themselves, or a `Future` of one of them) to [output], as indented JSON.
String generateCapabilitiesTest({
  required String import,
  required String function,
  required String output,
}) {
  final path = jsonEncode(output).replaceAll(r'$', r'\$');
  return '''
// Generated by trama capabilities.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '$import' as host;

void main() {
  test('writes the capabilities of the app', () async {
    final Object root = await host.$function();
    final capabilities = switch (root) {
      TramaFlutter(:final registry) => registry.capabilities,
      RegistrySnapshot(:final capabilities) => capabilities,
      TramaRegistry(:final capabilities) => capabilities,
      Capabilities() => root,
      _ => throw StateError(
        '$function() returned \${root.runtimeType}; return the TramaFlutter '
        'of the app or its TramaRegistry',
      ),
    };
    File($path)
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '\${const JsonEncoder.withIndent('  ').convert(capabilities.toJson())}\\n',
      );
  });
}
''';
}
