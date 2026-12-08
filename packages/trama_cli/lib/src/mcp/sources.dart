import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/trama.dart'
    show Manifest, TramaSourceLocation, TramaSourceMap;

import 'workspace.dart';

/// A source map of the export of a screens package.
final class _Loaded {
  _Loaded(this.package, this.map);

  final ScreensPackage package;
  final TramaSourceMap map;
}

/// A step of a screen, found at a line of the DSL.
typedef SourceStep = ({String screen, String location});

/// The source maps the export of the project wrote (`files/*.map.json`
/// next to each screen of the `manifest.json` in the export folder of each
/// screens package), to turn the JSON paths of the steps a running app
/// reports into places of the DSL (`lib/home/home_screen.dart:42:7`), and back.
///
/// The maps are read again when a manifest changes. For each screen the
/// map of the newest candidate is used: the one `trama dev` serves.
final class SourceMaps {
  /// The maps of the screens packages of [workspace], with paths shown
  /// relative to [projectRoot].
  SourceMaps(this.workspace, this.projectRoot);

  /// The project whose exports hold the maps.
  final McpWorkspace? workspace;

  /// Where the paths shown start.
  final String projectRoot;

  String _stamp = '';
  Map<String, _Loaded> _maps = const {};
  final Map<String, (DateTime, String)> _hashes = {};

  /// The files of the DSL that changed since their map was written, from
  /// the last calls; cleared by [takeWarnings].
  final Set<String> _stale = {};

  Map<String, _Loaded> _load() {
    final packages = _packages();
    final manifests = <(ScreensPackage, File)>[];
    for (final package in packages) {
      final out = Directory(p.join(package.root, package.out));
      if (!out.existsSync()) continue;
      for (final entity in out.listSync()) {
        final manifest = File(p.join(entity.path, 'manifest.json'));
        if (entity is Directory && manifest.existsSync()) {
          manifests.add((package, manifest));
        }
      }
    }
    final stamp = [
      for (final (_, file) in manifests)
        '${file.path}@${file.lastModifiedSync().microsecondsSinceEpoch}',
    ].join('\n');
    if (stamp == _stamp) return _maps;
    final maps = <String, _Loaded>{};
    for (final (package, file) in manifests) {
      final Manifest manifest;
      try {
        manifest = Manifest.parse(file.readAsStringSync());
      } on Object {
        continue;
      }
      for (final screen in manifest.screens) {
        if (screen.candidates.isEmpty) continue;
        final path = p.join(
          file.parent.path,
          TramaSourceMap.pathFor(screen.candidates.first.file),
        );
        try {
          maps[screen.id] = _Loaded(
            package,
            TramaSourceMap.parse(File(path).readAsStringSync()),
          );
        } on Object {
          continue;
        }
      }
    }
    _stamp = stamp;
    return _maps = maps;
  }

  List<ScreensPackage> _packages() {
    try {
      return workspace?.packages() ?? const [];
    } on Object {
      return const [];
    }
  }

  String _shown(ScreensPackage package, String file) => p
      .split(p.relative(p.join(package.root, file), from: projectRoot))
      .join('/');

  bool _isStale(_Loaded loaded, String file) {
    final path = p.join(loaded.package.root, file);
    final source = File(path);
    if (!source.existsSync()) return false;
    final modified = source.lastModifiedSync();
    final cached = _hashes[path];
    final hash = cached != null && cached.$1 == modified
        ? cached.$2
        : sha256(source.readAsBytesSync());
    _hashes[path] = (modified, hash);
    return loaded.map.isStale(file, hash);
  }

  String _describe(_Loaded loaded, TramaSourceLocation place) {
    final shown = _shown(loaded.package, place.file);
    if (_isStale(loaded, place.file)) _stale.add(shown);
    return '$shown:${place.line}:${place.column}';
  }

  /// Where the step at [location] of [screen] was written, as
  /// `file:line:column` from the project, or `null` without a map.
  String? step(String? screen, Object? location) {
    if (screen == null || location is! String) return null;
    final loaded = _load()[screen];
    final place = loaded?.map.stepAt(location);
    return place == null ? null : _describe(loaded!, place);
  }

  /// Where the node [id] of [screen] is (the first step of its events), or
  /// `null`.
  String? node(String? screen, Object? id) {
    if (screen == null || id is! String) return null;
    final loaded = _load()[screen];
    final places = loaded?.map.node(id) ?? const [];
    return places.isEmpty ? null : _describe(loaded!, places.first);
  }

  /// The screens whose map has [location], when [screen] is not known.
  List<String> screensWith(String location) => [
    for (final MapEntry(:key, :value) in _load().entries)
      if (value.map.locations.containsKey(location)) key,
  ];

  /// The steps written at [line] of [file] (from the project or from its
  /// screens package), or at the next line below with steps, in every
  /// screen or only in [screen].
  List<SourceStep> stepsAt(String file, int line, {String? screen}) {
    final steps = <SourceStep>[];
    for (final MapEntry(key: id, value: loaded) in _load().entries) {
      if (screen != null && id != screen) continue;
      final absolute = p.normalize(p.join(projectRoot, file));
      final relative = p.isWithin(loaded.package.root, absolute)
          ? p.split(p.relative(absolute, from: loaded.package.root)).join('/')
          : file;
      for (final location in loaded.map.locationsAt(
        relative,
        line,
        nearest: true,
      )) {
        steps.add((screen: id, location: location));
      }
      final shown = _shown(loaded.package, relative);
      if (loaded.map.sourceHash.containsKey(relative) &&
          _isStale(loaded, relative)) {
        _stale.add(shown);
      }
    }
    return steps;
  }

  /// One warning per DSL file that changed since its map was written, met
  /// since the last call.
  List<String> takeWarnings() {
    final warnings = [
      for (final file in _stale)
        '$file changed since the export that wrote its source map: lines '
            'may be off; export again (trama dev does it on save)',
    ];
    _stale.clear();
    return warnings;
  }
}
