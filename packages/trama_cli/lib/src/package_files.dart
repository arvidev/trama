import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

/// The files of `trama_cli` could not be read: the folder of the package
/// is unknown, or it misses one of its folders.
final class PackageFilesError implements Exception {
  /// The failure with [message].
  const PackageFilesError(this.message);

  /// What went wrong and how to fix it.
  final String message;

  @override
  String toString() => message;
}

/// The folders that ship in the `trama_cli` package next to `lib/`, read
/// while the CLI runs: `templates/` (what `trama create` writes),
/// `skills/` (what `trama create --skills` copies and `trama mcp`
/// searches) and `doc/` (the pages of the documentation site, which
/// `trama mcp` searches).
final class PackageFiles {
  /// The files of the package whose root folder is [root].
  PackageFiles(this.root);

  /// The files of the `trama_cli` this program runs from, found with
  /// [packageRoot]. Throws a [PackageFilesError] when there is none.
  factory PackageFiles.current() => _current ??= PackageFiles(packageRoot());

  static PackageFiles? _current;

  /// The root folder of the package, the one with `pubspec.yaml`.
  final String root;

  /// The text of the file at [path], relative to [root] with `/`.
  String read(String path) {
    final file = File(p.joinAll([root, ...path.split('/')]));
    if (!file.existsSync()) throw _missing(path);
    return _text(file);
  }

  /// The text of the files under [folder] (relative to [root] with `/`)
  /// whose names end with one of [extensions], by path relative to
  /// [folder] with `/`, sorted.
  Map<String, String> folder(String folder, {required Set<String> extensions}) {
    final directory = Directory(p.joinAll([root, ...folder.split('/')]));
    if (!directory.existsSync()) throw _missing(folder);
    final files = [
      for (final entity in directory.listSync(recursive: true))
        if (entity is File && extensions.any(entity.path.endsWith)) entity,
    ]..sort((a, b) => a.path.compareTo(b.path));
    return {
      for (final file in files)
        p.split(p.relative(file.path, from: directory.path)).join('/'): _text(
          file,
        ),
    };
  }

  PackageFilesError _missing(String path) => PackageFilesError(
    'trama: $path is missing from the trama_cli package at $root; '
    'install it again (dart pub global activate trama_cli)',
  );

  static String _text(File file) =>
      file.readAsStringSync().replaceAll('\r\n', '\n');
}

/// The root folder of the `trama_cli` package this program runs from: the
/// parent of the `lib/` that `package:trama_cli/` resolves to.
/// [resolve] stands in for [Isolate.resolvePackageUriSync] in tests.
///
/// It resolves under `dart run`, `dart pub global activate` (from pub.dev,
/// a path or Git) and a path or workspace dependency. A program compiled
/// ahead of time (`dart compile exe`) has no package config, so it throws
/// a [PackageFilesError] that says how to run `trama` instead.
String packageRoot({Uri? Function(Uri uri)? resolve}) {
  final uri = Uri.parse('package:trama_cli/');
  Uri? lib;
  try {
    lib = (resolve ?? Isolate.resolvePackageUriSync)(uri);
  } on UnsupportedError {
    lib = null;
  }
  if (lib == null || !lib.isScheme('file')) {
    throw const PackageFilesError(
      'trama: cannot find the files of trama_cli (templates, skills and '
      'docs): this program does not resolve package:trama_cli, as when it '
      'is compiled with dart compile exe. Run trama with '
      '`dart pub global activate trama_cli` and then `trama`, or with '
      '`dart run trama_cli:trama` in a project that depends on trama_cli',
    );
  }
  return p.dirname(p.fromUri(lib));
}
