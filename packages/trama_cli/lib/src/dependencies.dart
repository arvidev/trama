import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'pubspec.dart';
import 'scan.dart';

/// A package that a base_sdui depends on and that declares screens: a
/// micro_sdui, as [scanDependencies] finds it.
final class DependencyScan {
  /// The scan of the package [package], whose folder is [root].
  const DependencyScan(this.package, this.root, this.scan, {String? folder})
    : folder = folder ?? root;

  /// This scan with [folder] relative to the package at [from], with `/`
  /// (`../wallet`), as the source maps write it.
  DependencyScan relativeTo(String from) => DependencyScan(
    package,
    root,
    scan,
    folder: p.split(p.relative(root, from: from)).join('/'),
  );

  /// [root] as the export script writes it: relative to the base_sdui
  /// after [relativeTo], else absolute.
  final String folder;

  /// The package name, as `wallet_sdui`.
  final String package;

  /// The folder of the package, with its `pubspec.yaml`.
  final String root;

  /// The classes of its `lib/`.
  final PackageScan scan;
}

/// The packages of trama itself, never a micro_sdui.
const _tramaPackages = {
  'trama',
  'trama_cli',
  'trama_components',
  'trama_core',
  'trama_devtools_tab',
  'trama_flutter',
  'trama_lint',
  'trama_server',
};

/// The packages that the package at [root] depends on, directly or not,
/// by path or git: by package name, their folder.
///
/// It follows the `dependencies` of each `pubspec.yaml` through the
/// `.dart_tool/package_config.json` of `dart pub get` (in [root] or in a
/// parent folder, as in a pub workspace), so a member of the workspace
/// that the package does not depend on is left out. Packages from a hosted
/// repository (`pub.dev` or a private one) and the packages of trama are
/// left out, and so is what they depend on. Empty when there is no
/// package config yet.
Map<String, ({String folder, Pubspec pubspec})> localDependencies(
  String root,
) {
  final config = packageFolders(root);
  if (config == null) return const {};
  final self = Pubspec.read(root);
  if (self == null) return const {};

  final found = <String, ({String folder, Pubspec pubspec})>{};
  final seen = <String>{self.name};
  final queue = [...self.dependencies];
  while (queue.isNotEmpty) {
    final name = queue.removeAt(0);
    if (!seen.add(name) || _tramaPackages.contains(name)) continue;
    final folder = config[name];
    if (folder == null || _isHosted(folder)) continue;
    final Pubspec? pubspec;
    try {
      pubspec = Pubspec.read(folder);
    } on FormatException {
      continue;
    }
    if (pubspec == null) continue;
    found[name] = (folder: folder, pubspec: pubspec);
    queue.addAll(pubspec.dependencies);
  }
  return found;
}

/// The [localDependencies] of the package at [root] whose `lib/` declares
/// a `Screen`, a `TramaModule` or a `TramaScreens`: the micro_sdui of a
/// base_sdui, by package name. A micro_sdui comes by path or git, without
/// a version.
List<DependencyScan> scanDependencies(String root) {
  final found = <DependencyScan>[];
  for (final MapEntry(key: name, value: (:folder, :pubspec))
      in localDependencies(root).entries) {
    if (!pubspec.dependencies.contains('trama') &&
        !pubspec.dependencies.contains('trama_core')) {
      continue;
    }
    final scan = scanPackage(folder);
    if (scan.classes.isNotEmpty) found.add(DependencyScan(name, folder, scan));
  }
  found.sort((a, b) => a.package.compareTo(b.package));
  return found;
}

/// The folder of each package of the nearest
/// `.dart_tool/package_config.json` (in [root] or in a parent folder, as in
/// a pub workspace), by name; `null` without one.
Map<String, String>? packageFolders(String root) {
  var folder = p.absolute(root);
  while (true) {
    final file = File(p.join(folder, '.dart_tool', 'package_config.json'));
    if (file.existsSync()) {
      final Object? json;
      try {
        json = jsonDecode(file.readAsStringSync());
      } on FormatException {
        return null;
      }
      if (json case {'packages': final List<Object?> packages}) {
        final base = Uri.directory(p.dirname(file.path));
        return {
          for (final package in packages)
            if (package case {
              'name': final String name,
              'rootUri': final String rootUri,
            })
              name: p.normalize(base.resolve(rootUri).toFilePath()),
        };
      }
      return null;
    }
    final parent = p.dirname(folder);
    if (parent == folder) return null;
    folder = parent;
  }
}

/// Whether [folder] is in the `hosted` folder of a pub cache.
bool _isHosted(String folder) => p.split(folder).contains('hosted');
