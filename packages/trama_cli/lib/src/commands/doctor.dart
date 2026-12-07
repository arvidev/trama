import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../context.dart';
import '../pubspec.dart';
import '../version.dart';
import 'command.dart';

/// How a [DoctorCheck] went; only [error] fails `trama doctor`.
enum DoctorStatus {
  /// Everything is in place.
  ok,

  /// Nothing to fix; something to know.
  info,

  /// Works, but something is missing.
  warning,

  /// Breaks a command or the app.
  error,
}

/// One line of `trama doctor`.
final class DoctorCheck {
  /// The result of the check [name].
  const DoctorCheck(this.name, this.status, this.message);

  /// What was checked: `flutter`, `pub-cache`, `assets`, `trama_lint` or
  /// `mcp`.
  final String name;

  /// How it went.
  final DoctorStatus status;

  /// What was found and, when something is missing, how to fix it.
  final String message;

  @override
  String toString() => '[${status.name}] $name: $message';
}

/// `trama doctor`: checks the setup of the machine and of the project in
/// the current folder.
final class DoctorCommand extends TramaCommand {
  /// The command over [context].
  DoctorCommand(super.context);

  @override
  String get name => 'doctor';

  @override
  String get description =>
      'Checks Flutter and the pub cache on the PATH, the assets of the '
      'exported screens and the lint plugin, and says how to register '
      'trama mcp in an MCP client.';

  @override
  Future<int> run() async => runDoctor(context);
}

/// Prints every check of [doctor] and returns 1 when one is an error, 0
/// otherwise.
int runDoctor(CliContext context) {
  final checks = doctor(context);
  context.out.writeln('trama doctor (trama_cli $packageVersion)');
  for (final check in checks) {
    context.out.writeln(check);
  }
  final errors = checks.where((c) => c.status == DoctorStatus.error).length;
  final warnings = checks.where((c) => c.status == DoctorStatus.warning).length;
  context.out.writeln(
    '${_count(errors, 'error')}, ${_count(warnings, 'warning')}',
  );
  return errors == 0 ? 0 : 1;
}

/// The checks of `trama doctor` in [context], in order: Flutter on the
/// `PATH`, the bin folder of the pub cache on the `PATH`, the folders of
/// exported screens declared as assets, the `trama_lint` plugin and how
/// to register `trama mcp` in an MCP client.
List<DoctorCheck> doctor(CliContext context) => [
  _flutter(context),
  _pubCache(context),
  _assets(context),
  _lint(context),
  _mcp(context),
];

/// How to register `trama mcp` for the project of [context]: always
/// [DoctorStatus.info], with the entry of the `mcpServers` of a client.
DoctorCheck _mcp(CliContext context) {
  final root = p.normalize(p.absolute(context.workingDirectory));
  final entry = jsonEncode({
    'mcpServers': {
      'trama': {
        'command': 'trama',
        'args': ['mcp', '--project', root],
      },
    },
  });
  return DoctorCheck(
    'mcp',
    DoctorStatus.info,
    'to give an AI agent the tools of trama (screens, catalog, check, '
        'export, docs), register trama mcp in its MCP client: $entry',
  );
}

String _count(int count, String noun) =>
    '$count ${count == 1 ? noun : '${noun}s'}';

List<String> _path(CliContext context) => [
  for (final folder in (context.environment['PATH'] ?? '').split(
    context.isWindows ? ';' : ':',
  ))
    if (folder.trim().isNotEmpty) folder.trim(),
];

String _normalize(CliContext context, String folder) {
  final normalized = p.normalize(folder);
  return context.isWindows ? normalized.toLowerCase() : normalized;
}

DoctorCheck _flutter(CliContext context) {
  final names = context.isWindows
      ? ['flutter.bat', 'flutter.exe']
      : ['flutter'];
  for (final folder in _path(context)) {
    for (final name in names) {
      final file = p.join(folder, name);
      if (File(file).existsSync()) {
        return DoctorCheck('flutter', DoctorStatus.ok, file);
      }
    }
  }
  return const DoctorCheck(
    'flutter',
    DoctorStatus.error,
    'flutter is not on the PATH; install Flutter and add its bin folder to '
        'the PATH (trama capabilities runs flutter test)',
  );
}

DoctorCheck _pubCache(CliContext context) {
  final environment = context.environment;
  final cache = environment['PUB_CACHE'];
  final String? bin;
  if (cache != null && cache.isNotEmpty) {
    bin = p.join(cache, 'bin');
  } else if (context.isWindows) {
    final local = environment['LOCALAPPDATA'];
    bin = local == null ? null : p.join(local, 'Pub', 'Cache', 'bin');
  } else {
    final home = environment['HOME'];
    bin = home == null ? null : p.join(home, '.pub-cache', 'bin');
  }
  if (bin == null) {
    return const DoctorCheck(
      'pub-cache',
      DoctorStatus.warning,
      'could not find the pub cache (no HOME or PUB_CACHE)',
    );
  }
  final expected = _normalize(context, bin);
  if (_path(context).any((folder) => _normalize(context, folder) == expected)) {
    return DoctorCheck('pub-cache', DoctorStatus.ok, '$bin is on the PATH');
  }
  return DoctorCheck(
    'pub-cache',
    DoctorStatus.warning,
    '$bin is not on the PATH; add it to run trama after '
        'dart pub global activate trama_cli',
  );
}

DoctorCheck _assets(CliContext context) {
  final Pubspec? pubspec;
  try {
    pubspec = Pubspec.read(context.workingDirectory);
  } on FormatException catch (error) {
    return DoctorCheck('assets', DoctorStatus.error, error.message);
  }
  if (pubspec == null) {
    return const DoctorCheck(
      'assets',
      DoctorStatus.info,
      'no pubspec.yaml here; run trama doctor at the root of the app to '
          'check its assets',
    );
  }
  if (!pubspec.flutter) {
    return DoctorCheck(
      'assets',
      DoctorStatus.info,
      '${pubspec.name} is not a Flutter app; nothing to check',
    );
  }
  final assets = Directory(context.resolve('assets'));
  final exports = <String>[
    if (assets.existsSync())
      for (final entity in assets.listSync(recursive: true))
        if (entity is File &&
            p.basename(entity.path) == 'manifest.json' &&
            Directory(p.join(entity.parent.path, 'files')).existsSync())
          p
              .split(
                p.relative(entity.parent.path, from: context.workingDirectory),
              )
              .join('/'),
  ]..sort();
  if (exports.isEmpty) {
    return const DoctorCheck(
      'assets',
      DoctorStatus.info,
      'no exported screens under assets/ (a folder with manifest.json and '
          'files/)',
    );
  }
  final declared = {
    for (final asset in pubspec.assets) asset.endsWith('/') ? asset : '$asset/',
  };
  final missing = [
    for (final folder in exports)
      for (final asset in ['$folder/', '$folder/files/'])
        if (!declared.contains(asset)) asset,
  ];
  if (missing.isEmpty) {
    return DoctorCheck(
      'assets',
      DoctorStatus.ok,
      '${_count(exports.length, 'folder')} of exported screens declared in '
          'pubspec.yaml',
    );
  }
  return DoctorCheck(
    'assets',
    DoctorStatus.error,
    'declare under flutter: assets: in pubspec.yaml (the app cannot read '
        'them otherwise): ${missing.join(', ')}',
  );
}

DoctorCheck _lint(CliContext context) {
  for (
    var folder = p.absolute(context.workingDirectory);
    ;
    folder = p.dirname(folder)
  ) {
    final file = File(p.join(folder, 'analysis_options.yaml'));
    if (file.existsSync()) {
      final shown = p.relative(file.path, from: context.workingDirectory);
      Object? yaml;
      try {
        yaml = loadYaml(file.readAsStringSync());
      } on YamlException catch (error) {
        return DoctorCheck(
          'trama_lint',
          DoctorStatus.warning,
          '$shown is not valid YAML: ${error.message}',
        );
      }
      if (_enablesLint(yaml, folder)) {
        return DoctorCheck(
          'trama_lint',
          DoctorStatus.ok,
          'plugin enabled in $shown',
        );
      }
      return DoctorCheck(
        'trama_lint',
        DoctorStatus.info,
        'plugin not enabled in $shown',
      );
    }
    if (p.dirname(folder) == folder) {
      return const DoctorCheck(
        'trama_lint',
        DoctorStatus.info,
        'no analysis_options.yaml; the plugin is not enabled',
      );
    }
  }
}

/// Whether the analysis options [yaml], of a file in [folder], enable
/// `trama_lint`: through one of its presets (`include:
/// package:trama_lint/strict.yaml`), in `plugins:` or through a file it
/// includes by path (`include: ../analysis_options.yaml`, as the packages
/// of a workspace do).
bool _enablesLint(Object? yaml, String folder, [int depth = 0]) {
  if (yaml is! YamlMap) return false;
  final include = yaml['include'];
  final includes = include is YamlList ? include.toList() : [include];
  for (final uri in includes) {
    if (uri is! String) continue;
    if (uri.startsWith('package:trama_lint/')) return true;
    if (uri.contains(':') || depth >= 8) continue;
    final file = File(p.normalize(p.join(folder, uri)));
    if (!file.existsSync()) continue;
    try {
      if (_enablesLint(
        loadYaml(file.readAsStringSync()),
        file.parent.path,
        depth + 1,
      )) {
        return true;
      }
    } on YamlException {
      continue;
    }
  }
  final plugins = yaml['plugins'];
  return plugins is YamlMap && plugins.containsKey('trama_lint');
}
