import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// The parts of a `pubspec.yaml` the commands read.
final class Pubspec {
  /// A pubspec with these parts.
  const Pubspec({
    required this.name,
    this.version,
    this.dependencies = const {},
    this.flutter = false,
    this.assets = const [],
    this.paths = const [],
  });

  /// The `pubspec.yaml` in [directory], or `null` when there is none.
  /// Throws [FormatException] when it is not a pubspec with a valid
  /// `name`.
  static Pubspec? read(String directory) {
    final file = File(p.join(directory, 'pubspec.yaml'));
    if (!file.existsSync()) return null;
    final Object? yaml;
    try {
      yaml = loadYaml(file.readAsStringSync());
    } on YamlException catch (error) {
      throw FormatException('pubspec.yaml is not valid YAML: ${error.message}');
    }
    final name = yaml is YamlMap ? yaml['name'] : null;
    if (yaml is! YamlMap ||
        name is! String ||
        !RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
      throw const FormatException('pubspec.yaml has no valid `name:`');
    }
    final dependencies = <String>{};
    final paths = <String>[];
    for (final section in ['dependencies', 'dev_dependencies']) {
      if (yaml[section] case final YamlMap map) {
        dependencies.addAll(map.keys.map((key) => '$key'));
        if (section == 'dependencies') {
          for (final value in map.values) {
            if (value case {'path': final String path}) paths.add(path);
          }
        }
      }
    }
    final runtime = yaml['dependencies'];
    final section = yaml['flutter'];
    return Pubspec(
      name: name,
      version: yaml['version'] == null ? null : '${yaml['version']}',
      dependencies: dependencies,
      flutter: runtime is YamlMap && runtime.containsKey('flutter'),
      assets: [
        if (section is YamlMap && section['assets'] is YamlList)
          for (final asset in section['assets'] as YamlList)
            if (asset is String)
              asset
            else if (asset is YamlMap && asset['path'] is String)
              asset['path'] as String,
      ],
      paths: paths,
    );
  }

  /// The package name.
  final String name;

  /// The `version`, or `null` without one.
  final String? version;

  /// The names in `dependencies` and `dev_dependencies`.
  final Set<String> dependencies;

  /// Whether it depends on the Flutter SDK.
  final bool flutter;

  /// The entries of `flutter: assets:`, as written.
  final List<String> assets;

  /// The `path:` of the `dependencies` given by path, as written
  /// (relative to the package).
  final List<String> paths;
}

/// The version of [package] in the `pubspec.lock` nearest to [directory]
/// (in it or in a parent folder, as in a workspace), or `null` when that
/// lock does not list [package] or there is no lock.
String? lockedVersion(String directory, String package) {
  for (var folder = p.absolute(directory); ; folder = p.dirname(folder)) {
    final lock = File(p.join(folder, 'pubspec.lock'));
    if (lock.existsSync()) {
      try {
        if (loadYaml(lock.readAsStringSync()) case {
          'packages': final YamlMap packages,
        }) {
          if (packages[package] case {'version': final Object version}) {
            return '$version';
          }
        }
      } on YamlException {
        return null;
      }
      return null;
    }
    if (p.dirname(folder) == folder) return null;
  }
}
