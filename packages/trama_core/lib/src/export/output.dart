import 'dart:convert';

import '../domain/manifest/manifest.dart';
import '../domain/manifest/source_map.dart';
import 'planner.dart';

/// Where an export is written: the folder of one namespace
/// (`<out>/<namespace>`), with paths relative to it and `/` as separator.
abstract interface class ExportOutput {
  /// Every file under the folder.
  Set<String> list();

  /// The bytes of [path], or `null` when it does not exist.
  List<int>? read(String path);

  /// Creates or replaces [path], creating the folders it needs.
  void write(String path, List<int> bytes);

  /// Removes [path] and the folders it leaves empty.
  void delete(String path);
}

/// An [ExportOutput] in memory, for tests and tools.
final class MemoryExportOutput implements ExportOutput {
  /// Output starting with a copy of [files].
  MemoryExportOutput([Map<String, List<int>> files = const {}])
    : files = {...files};

  /// The files written so far, by path.
  final Map<String, List<int>> files;

  @override
  Set<String> list() => files.keys.toSet();

  @override
  List<int>? read(String path) => files[path];

  @override
  void write(String path, List<int> bytes) => files[path] = List.of(bytes);

  @override
  void delete(String path) => files.remove(path);
}

/// What `--check` found: the files that are missing, differ or are left
/// over in the output, as `path (missing)`. A file of an older candidate
/// the manifest keeps is not left over.
final class ExportCheck {
  /// A check result with [differences].
  const ExportCheck(this.differences);

  /// One line per file that is missing, different or left over, sorted.
  final List<String> differences;

  /// Whether the output matches the plan.
  bool get upToDate => differences.isEmpty;
}

/// Compares [plan] with [output] without writing; it is what
/// `trama export --check` runs in CI to fail when the committed
/// output is stale.
///
/// ```dart
/// final check = checkExport(plan, FileSystemOutput(Directory('assets/shop')));
/// if (!check.upToDate) check.differences.forEach(print);
/// ```
ExportCheck checkExport(ExportPlan plan, ExportOutput output) {
  final existing = output.list();
  final differences = <String>[];
  // The files of older candidates the manifest keeps (with --previous),
  // and their source maps, are not written by this export, but
  // [writeExport] leaves them.
  final kept = {
    for (final screen in plan.manifest?.screens ?? const <ManifestEntry>[])
      for (final candidate in screen.candidates)
        if (!plan.files.containsKey(candidate.file)) ...[
          candidate.file,
          TramaSourceMap.pathFor(candidate.file),
        ],
  };
  for (final MapEntry(key: path, value: bytes) in plan.files.entries) {
    final current = existing.contains(path) ? output.read(path) : null;
    if (current == null) {
      differences.add('$path (missing)');
    } else if (!_same(current, bytes)) {
      differences.add('$path (different)');
    }
  }
  for (final path in existing) {
    if (path.startsWith('files/') &&
        !plan.files.containsKey(path) &&
        !kept.contains(path)) {
      differences.add('$path (left over)');
    }
  }
  differences.sort();
  return ExportCheck(differences);
}

/// What [writeExport] did, or why it refused to.
final class ExportWrite {
  const ExportWrite._({
    this.written = 0,
    this.removed = const [],
    this.refused,
  });

  /// Files created or replaced (unchanged ones are not rewritten).
  final int written;

  /// Files of the previous manifest that no candidate uses anymore.
  final List<String> removed;

  /// Why nothing was written: the folder is not an export of this
  /// namespace.
  final String? refused;
}

/// The manifest already in [output], or `null` when there is none or it
/// is not a trama manifest.
Manifest? existingManifest(ExportOutput output) {
  final bytes = output.read('manifest.json');
  if (bytes == null) return null;
  try {
    return Manifest.parse(utf8.decode(bytes));
  } on Object {
    return null;
  }
}

/// Writes [plan] to [output]: deletes the files that only the old manifest
/// listed, writes what changed and the manifest last. Refuses a folder that
/// has files but no manifest of the same namespace, so it never deletes
/// what it did not write. [shown] names the folder in the messages.
ExportWrite writeExport(ExportPlan plan, ExportOutput output, String shown) {
  final manifest = plan.manifest;
  if (manifest == null) {
    throw StateError('the plan has errors; nothing to write');
  }
  final existing = output.list();
  final stale = <String>[];
  if (existing.isNotEmpty) {
    final old = existingManifest(output);
    if (old == null) {
      return ExportWrite._(
        refused:
            'trama: $shown is not empty and has no trama manifest.json; '
            'the export only deletes what a previous manifest listed. '
            'Use a folder only for the output (for example --out build/trama) '
            'or empty $shown',
      );
    }
    if (old.namespace != manifest.namespace) {
      return ExportWrite._(
        refused:
            'trama: $shown/manifest.json belongs to namespace '
            '"${old.namespace}", not "${manifest.namespace}"; check --out',
      );
    }
    final keep = {
      for (final screen in manifest.screens)
        for (final candidate in screen.candidates) candidate.file,
    };
    for (final screen in old.screens) {
      for (final candidate in screen.candidates) {
        final path = candidate.file;
        if (keep.contains(path) || !_isSafe(path)) continue;
        // A screen file that goes away takes its source map with it.
        for (final file in [path, TramaSourceMap.pathFor(path)]) {
          if (existing.contains(file)) stale.add(file);
        }
      }
    }
    // A source map of a screen still listed, which this export no longer
    // writes (--no-source-map), goes away too.
    for (final file in keep) {
      final map = TramaSourceMap.pathFor(file);
      if (existing.contains(map) &&
          !plan.files.containsKey(map) &&
          plan.files.containsKey(file)) {
        stale.add(map);
      }
    }
  }
  for (final path in stale) {
    output.delete(path);
  }
  var written = 0;
  final ordered = [
    for (final path in plan.files.keys)
      if (path != 'manifest.json') path,
    'manifest.json',
  ];
  for (final path in ordered) {
    final bytes = plan.files[path]!;
    final current = existing.contains(path) ? output.read(path) : null;
    if (current != null && _same(current, bytes)) continue;
    output.write(path, bytes);
    written++;
  }
  return ExportWrite._(written: written, removed: stale);
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _isSafe(String path) {
  if (!path.startsWith('files/') || path.contains(r'\')) return false;
  return !path
      .split('/')
      .any((part) => part.isEmpty || part == '.' || part == '..');
}
