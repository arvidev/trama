import 'package:flutter/foundation.dart';

import 'package:trama_core/plan.dart';
import 'package:trama_core/trama.dart';

import 'hub.dart';

/// The screens of a base_sdui linked to the app in debug
/// (`TramaDev.link`): planned in memory, as `trama export` would, and
/// planned again on every hot reload.
///
/// A module whose plan fails keeps its last good files and reports a
/// [DevProblem]; the other modules go on.
final class LocalScreens implements DevPlanner {
  /// The screens [create] returns, validated against [base] (the
  /// `coreCatalog` by default; pass the `basicCatalog` of `package:trama`
  /// when the screens use its components) plus the catalog of each module.
  LocalScreens(this.create, {TramaCatalog? base}) : base = base ?? coreCatalog;

  /// A new [TramaScreens], with the code of the last hot reload.
  final TramaScreens Function() create;

  /// The catalog every module is merged with.
  final TramaCatalog base;

  final Map<String, List<int>> _files = {};
  final Map<String, Map<String, String>> _hashes = {};
  Map<String, DevProblem> _problems = const {};

  /// The modules whose last plan failed, by namespace (or by class when the
  /// namespace could not be read).
  @override
  Map<String, DevProblem> get problems => _problems;

  /// The bytes of [path] (`shop/manifest.json`, `shop/files/...`) of the
  /// last good plan of its namespace, or `null`.
  List<int>? read(String path) => _files[path];

  /// Plans every module again and returns what changed since the last
  /// plan, one [DevChange] per namespace.
  @override
  List<DevChange> plan() {
    final List<TramaModule> modules;
    try {
      modules = create().modules;
    } on Object catch (error) {
      _report({
        'TramaScreens': DevProblem(
          package: 'TramaScreens',
          namespace: null,
          message: 'the modules could not be created: $error',
        ),
      });
      return const [];
    }

    final problems = <String, DevProblem>{};
    final changes = <DevChange>[];
    final planned = <String>{};
    for (final module in modules) {
      final ExportPlan plan;
      try {
        plan = ExportPlanner(module, base: base).plan();
      } on Object catch (error) {
        final key = '${module.runtimeType}';
        problems[key] = DevProblem(
          package: key,
          namespace: null,
          message: '$key: $error',
        );
        continue;
      }
      final namespace = plan.namespace;
      final key = namespace ?? '${module.runtimeType}';
      if (namespace == null || plan.hasErrors) {
        final errors = plan.errors;
        problems[key] = DevProblem(
          package: key,
          namespace: namespace,
          message: errors.isEmpty
              ? '${module.runtimeType}: the plan failed'
              : _withoutPrefix(errors.first.format()) +
                    (errors.length > 1 ? ' (+${errors.length - 1} more)' : ''),
        );
        for (final error in errors) {
          debugPrint(error.format());
        }
        // The last good files of the namespace stay.
        if (namespace != null) planned.add(namespace);
        continue;
      }
      if (!planned.add(namespace)) {
        problems['$key#${module.runtimeType}'] = DevProblem(
          package: '${module.runtimeType}',
          namespace: namespace,
          message:
              'two modules have the namespace $namespace; give '
              '${module.runtimeType} a namespace of its own',
        );
        continue;
      }
      for (final warning in plan.warnings) {
        debugPrint(warning.format());
      }
      final hashes = {
        for (final screen in plan.screens) screen.id: screen.hash,
      };
      final before = _hashes[namespace] ?? const <String, String>{};
      _files.removeWhere((path, _) => path.startsWith('$namespace/'));
      plan.files.forEach((path, bytes) => _files['$namespace/$path'] = bytes);
      _hashes[namespace] = hashes;
      final changed = {
        for (final MapEntry(:key, :value) in hashes.entries)
          if (before[key] != value) key,
      };
      final removed = {
        for (final id in before.keys)
          if (!hashes.containsKey(id)) id,
      };
      if (changed.isNotEmpty || removed.isNotEmpty) {
        changes.add(DevChange(namespace, screens: changed, removed: removed));
      }
    }

    // A module the TramaScreens no longer lists: its screens are gone.
    for (final namespace in [..._hashes.keys]) {
      if (planned.contains(namespace)) continue;
      final removed = _hashes.remove(namespace)!.keys.toSet();
      _files.removeWhere((path, _) => path.startsWith('$namespace/'));
      changes.add(DevChange(namespace, removed: removed));
    }
    _report(problems);
    return changes;
  }

  void _report(Map<String, DevProblem> problems) {
    _problems = Map.unmodifiable(problems);
  }
}

/// The [TramaSource] of `TramaDev.sourceOr` when a base_sdui is linked:
/// reads the screens [screens] planned in memory and, for what they do not
/// have (a namespace of another package), [fallback].
final class LocalDevSource implements TramaSource {
  /// A source over [screens], linking the [DevHub] to them.
  LocalDevSource(this.screens, this.fallback, {DevHub? hub}) {
    (hub ?? DevHub.instance).link(screens);
  }

  /// The linked screens.
  final LocalScreens screens;

  /// Where reads go when [screens] do not have the path.
  final TramaSource fallback;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final bytes = screens.read(request.path);
    if (bytes == null) return fallback.read(request);
    return SourceResponse(bytes, metadata: const {'trama-dev': 'linked'});
  }
}

/// [line] without the `trama: ` of the terminal, for the warning on the
/// screen.
String _withoutPrefix(String line) =>
    line.startsWith('trama: ') ? line.substring('trama: '.length) : line;
