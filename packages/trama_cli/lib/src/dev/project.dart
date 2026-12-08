import 'dart:io';

import 'package:path/path.dart' as p;

import '../pubspec.dart';
import '../scan.dart';

/// A package whose screens `trama dev` exports: its [root], its name and
/// the folders whose `.dart` files change the export.
final class DevScreens {
  /// The screens package at [root], named [name], watching [watched].
  const DevScreens({
    required this.root,
    required this.name,
    required this.watched,
  });

  /// The folder of the package.
  final String root;

  /// The package name, as the `package` of its manifest.
  final String name;

  /// The folders watched for changes: the `lib` of the package (where its
  /// modules and screens are, in any folder) and the `lib` of every
  /// dependency given by path (the contracts).
  final List<String> watched;
}

/// What `trama dev` runs: the Flutter [app], its [screens] packages and
/// the folder the screens are exported to and served from ([assets]).
final class DevProject {
  /// A project with these parts.
  const DevProject({required this.app, required this.screens});

  /// The folder of the Flutter app, where `flutter run` runs.
  final String app;

  /// The screens packages, each exported to [assets].
  final List<DevScreens> screens;

  /// `assets/trama` of the [app]: one folder per namespace.
  String get assets => p.join(app, 'assets', 'trama');

  /// Finds the project from [directory], the way `trama create` lays it
  /// out. The first rule that fits wins:
  ///
  /// 1. `app/` and `screens/` in [directory]: three packages, from the root.
  /// 2. [directory] is a Flutter app whose `lib/` declares a `TramaModule`:
  ///    one package.
  /// 3. [directory] is a Flutter app and `../screens/` a screens package:
  ///    three packages, from `app/`.
  /// 4. [directory] is a screens package and `../app/` a Flutter app: three
  ///    packages, from `screens/`.
  /// 5. [directory] is a Flutter app with screens packages in its own
  ///    folders (as `examples/micro_apps` of the repository).
  ///
  /// A screens package has a `pubspec.yaml` and a class of `lib/` (in any
  /// folder) that extends `TramaModule`. Throws a [FormatException] that
  /// says what was looked for when nothing fits.
  static DevProject find(String directory) {
    final root = p.normalize(p.absolute(directory));
    final app = p.join(root, 'app');
    final screens = p.join(root, 'screens');
    if (_isApp(app) && _isScreens(screens)) {
      return DevProject(app: app, screens: [_screens(screens)]);
    }
    if (_isApp(root)) {
      if (hasModules(root)) {
        return DevProject(app: root, screens: [_screens(root)]);
      }
      final sibling = p.join(p.dirname(root), 'screens');
      if (_isScreens(sibling)) {
        return DevProject(app: root, screens: [_screens(sibling)]);
      }
      final inside = [
        for (final entity in Directory(root).listSync()..sort(_byPath))
          if (entity is Directory && _isScreens(entity.path)) entity.path,
      ];
      if (inside.isNotEmpty) {
        return DevProject(app: root, screens: [...inside.map(_screens)]);
      }
    }
    final sibling = p.join(p.dirname(root), 'app');
    if (_isScreens(root) && _isApp(sibling)) {
      return DevProject(app: sibling, screens: [_screens(root)]);
    }
    throw const FormatException(
      'no trama project here; run trama dev at the root of a project made '
      'by trama create (app/ and screens/, or one Flutter package whose lib/ '
      'declares a TramaModule), in its app/ or in its screens/',
    );
  }

  static int _byPath(FileSystemEntity a, FileSystemEntity b) =>
      a.path.compareTo(b.path);

  static bool _isApp(String directory) {
    try {
      return Pubspec.read(directory)?.flutter ?? false;
    } on FormatException {
      return false;
    }
  }

  static bool _isScreens(String directory) =>
      File(p.join(directory, 'pubspec.yaml')).existsSync() &&
      hasModules(directory);

  /// Whether a class of the `lib/` of the package at [directory] extends
  /// `TramaModule` (see [scanPackage]).
  static bool hasModules(String directory) =>
      scanPackage(directory).classes.any((found) => found.isModule);

  static DevScreens _screens(String root) {
    final pubspec = Pubspec.read(root)!;
    return DevScreens(
      root: root,
      name: pubspec.name,
      watched: [
        p.join(root, 'lib'),
        for (final path in pubspec.paths)
          if (Directory(p.join(root, path, 'lib')).existsSync())
            p.normalize(p.join(root, path, 'lib')),
      ],
    );
  }
}
