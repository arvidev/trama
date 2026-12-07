import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:trama_core/trama.dart' show Manifest;

import '../commands/check.dart';
import '../commands/export.dart';
import '../context.dart';
import '../dev/project.dart';
import '../pubspec.dart';
import 'server.dart';

/// A screens package `trama mcp` works on.
final class ScreensPackage {
  /// The package [name] at [root], exported to [out].
  const ScreensPackage({
    required this.root,
    required this.name,
    required this.out,
    required this.watched,
  });

  /// The folder of the package.
  final String root;

  /// The package name.
  final String name;

  /// Where `trama export` writes, relative to [root] with `/`: the
  /// `assets/trama` of the app in a project of `trama create`,
  /// `build/trama` otherwise.
  final String out;

  /// The folders whose `.dart` files change the screens or the catalog.
  final List<String> watched;

  /// The folder of the screens, relative to [root]: `lib/screens` or
  /// `lib/trama/screens`.
  String get folder => screensFolder(root);

  /// `{"name", "root", "screensFolder", "out"}`.
  Map<String, Object?> toJson() => {
    'name': name,
    'root': root,
    'screensFolder': folder,
    'out': out,
  };
}

/// The project of `trama mcp` and how its tools run the commands of
/// `trama` there, with every output captured: the standard output of the
/// server is the channel of the protocol.
final class McpWorkspace {
  /// The project found from [context] (its working directory).
  McpWorkspace(this.context);

  /// Where the server runs; its output is never written to.
  final CliContext context;

  final Map<String, (String, Map<String, Object?>)> _catalogs = {};

  /// The last command started: commands run one at a time, as they share
  /// the generated script and the files of `.dart_tool/trama`, and an
  /// agent may call tools in parallel.
  Future<void> _last = Future.value();

  Future<T> _serial<T>(Future<T> Function() command) {
    final run = _last.then((_) => command());
    _last = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  /// The screens packages of the project: those `trama dev` finds (the
  /// layouts of `trama create`), or the package of the working directory
  /// when it has screens.
  List<ScreensPackage> packages() {
    final root = context.workingDirectory;
    try {
      final project = DevProject.find(root);
      return [
        for (final screens in project.screens)
          ScreensPackage(
            root: screens.root,
            name: screens.name,
            out: p
                .split(p.relative(project.assets, from: screens.root))
                .join('/'),
            watched: screens.watched,
          ),
      ];
    } on FormatException {
      // Not a project of trama create; maybe a screens package alone.
    }
    final Pubspec? pubspec;
    try {
      pubspec = Pubspec.read(root);
    } on FormatException catch (error) {
      throw McpToolError('${error.message} in $root');
    }
    if (pubspec != null &&
        Directory(p.join(root, screensFolder(root))).existsSync()) {
      return [
        ScreensPackage(
          root: root,
          name: pubspec.name,
          out: 'build/trama',
          watched: [p.join(root, 'lib')],
        ),
      ];
    }
    throw McpToolError(
      'no trama project in $root: run trama mcp at the root of a project '
      'made by trama create, in its app/ or screens/, or in a screens '
      'package (a pubspec.yaml and lib/screens/), or pass --project <dir>',
    );
  }

  /// The package named [name], or the only one when [name] is `null`.
  ScreensPackage package(String? name) {
    final all = packages();
    if (name == null) {
      if (all.length == 1) return all.single;
      throw McpToolError(
        'the project has ${all.length} screens packages; pass "package": '
        '${all.map((package) => '"${package.name}"').join(' or ')}',
      );
    }
    for (final package in all) {
      if (package.name == name) return package;
    }
    throw McpToolError(
      'no screens package "$name"; the project has '
      '${all.map((package) => package.name).join(', ')}',
    );
  }

  /// The screens of [package]: the files `trama export` reads, with the id
  /// written in each one and whether the export in [ScreensPackage.out]
  /// has it.
  List<Map<String, Object?>> screens(ScreensPackage package) {
    final folder = Directory(p.join(package.root, package.folder));
    if (!folder.existsSync()) return const [];
    final exported = <String>{};
    final out = Directory(p.join(package.root, package.out));
    if (out.existsSync()) {
      for (final entity in out.listSync()) {
        final manifest = File(p.join(entity.path, 'manifest.json'));
        if (entity is! Directory || !manifest.existsSync()) continue;
        try {
          exported.addAll(
            Manifest.parse(
              manifest.readAsStringSync(),
            ).screens.map((screen) => screen.id),
          );
        } on Object {
          continue;
        }
      }
    }
    final result = <Map<String, Object?>>[];
    final files = [
      for (final entity in folder.listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart')) entity,
    ]..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final relative = p
          .split(p.relative(file.path, from: package.root))
          .join('/');
      final text = file.readAsStringSync();
      if (p.basename(file.path).startsWith('_') || _partOf.hasMatch(text)) {
        continue;
      }
      final id = _id.firstMatch(text)?.group(1);
      result.add({
        'file': relative,
        'id': ?id,
        'declaresScreen': _screen.hasMatch(text),
        if (id != null) 'exported': exported.contains(id),
      });
    }
    return result;
  }

  /// `trama check --format json` in [package], writing to [out] (the
  /// default of the package when `null`).
  Future<Map<String, Object?>> check(ScreensPackage package, String? out) =>
      _serial(() async {
        final buffer = StringBuffer();
        await runCheckCommand(_at(package, buffer), [
          '--format',
          'json',
          '--out',
          out ?? package.out,
        ]);
        return jsonDecode('$buffer') as Map<String, Object?>;
      });

  /// `trama export` in [package] with [args], plus a `--report`. Returns
  /// the exit code, what it printed and the problems.
  Future<Map<String, Object?>> export(
    ScreensPackage package,
    List<String> args,
  ) => _serial(() => _export(package, args));

  Future<Map<String, Object?>> _export(
    ScreensPackage package,
    List<String> args,
  ) async {
    final report = _scratch(package, 'report.json');
    if (report.existsSync()) report.deleteSync();
    final run = await exportOnce(_at(package, StringBuffer()), [
      ...args,
      '--report',
      report.path,
    ], capture: true);
    final parsed = report.existsSync()
        ? CheckReport.read(run.exitCode, report.readAsStringSync(), run.stderr)
        : CheckReport.parse(run.exitCode, run.stderr);
    return {
      'exitCode': run.exitCode,
      'output': run.stdout.trim(),
      'problems': [for (final problem in parsed.problems) problem.toJson()],
    };
  }

  /// The contracts of the catalog of [package] (`trama export
  /// --describe`), computed again only when a file of
  /// [ScreensPackage.watched] or the lock changed.
  Future<Map<String, Object?>> catalog(ScreensPackage package) =>
      _serial(() => _catalog(package));

  Future<Map<String, Object?>> _catalog(ScreensPackage package) async {
    final stamp = _stamp(package);
    final cached = _catalogs[package.root];
    if (cached != null && cached.$1 == stamp) return cached.$2;
    final file = _scratch(package, 'catalog.json');
    if (file.existsSync()) file.deleteSync();
    final run = await _export(package, ['--describe', file.path]);
    if (run['exitCode'] != 0 || !file.existsSync()) {
      throw McpToolError(
        'could not read the catalog of ${package.name} (exit code '
        '${run['exitCode']}): '
        '${const JsonEncoder.withIndent('  ').convert(run['problems'])}',
      );
    }
    final catalog = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    _catalogs[package.root] = (stamp, catalog);
    return catalog;
  }

  /// Checks [document] (a screen as JSON) against the catalog of
  /// [package] (`trama export --validate`).
  Future<Map<String, Object?>> validate(
    ScreensPackage package,
    Object? document,
  ) => _serial(() async {
    final file = _scratch(package, 'document.json')
      ..writeAsStringSync(document is String ? document : jsonEncode(document));
    final run = await _export(package, ['--validate', file.path]);
    file.deleteSync();
    final problems = [
      for (final problem in run['problems']! as List<Object?>)
        if (problem case final Map<String, Object?> map)
          {
            ...map,
            // The file is a copy made for the check; it means nothing to
            // the agent.
            if (map['source'] == file.path) 'source': 'document',
          },
    ];
    return {
      'valid': run['exitCode'] == 0,
      'exitCode': run['exitCode'],
      'problems': problems,
    };
  });

  /// A context in [package] that writes its output to [out].
  CliContext _at(ScreensPackage package, StringSink out) => CliContext(
    workingDirectory: package.root,
    environment: context.environment,
    out: out,
    err: out,
    runProcess: context.runProcess,
    dart: context.dart,
    flutter: context.flutter,
    isWindows: context.isWindows,
  );

  File _scratch(ScreensPackage package, String name) =>
      File(p.join(package.root, '.dart_tool', 'trama', 'mcp', name))
        ..parent.createSync(recursive: true);

  /// The paths and modification times of the files that change the
  /// catalog of [package].
  String _stamp(ScreensPackage package) {
    final parts = <String>[];
    for (final folder in [...package.watched, package.root]) {
      final directory = Directory(folder);
      if (!directory.existsSync()) continue;
      final recursive = folder != package.root;
      for (final entity in directory.listSync(recursive: recursive)) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (entity.path.endsWith('.dart') ||
            name == 'pubspec.yaml' ||
            name == 'pubspec.lock') {
          parts.add(
            '${entity.path}@${entity.lastModifiedSync().microsecondsSinceEpoch}',
          );
        }
      }
    }
    final lock = _lock(package.root);
    if (lock != null) {
      parts.add(
        '$lock@${File(lock).lastModifiedSync().microsecondsSinceEpoch}',
      );
    }
    parts.sort();
    return parts.join('\n');
  }

  static String? _lock(String root) {
    for (var folder = p.absolute(root); ; folder = p.dirname(folder)) {
      final lock = p.join(folder, 'pubspec.lock');
      if (File(lock).existsSync()) return lock;
      if (p.dirname(folder) == folder) return null;
    }
  }
}

final _partOf = RegExp(r'^\s*part\s+of\b', multiLine: true);
final _screen = RegExp(r'^final\s+(?:Screen\s+)?screen\s*=', multiLine: true);
final _id = RegExp(r'''Screen\(\s*(?:[^)]*?\s)?id:\s*['"]([^'"]+)['"]''');
