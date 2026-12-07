import '../domain/manifest/capabilities.dart';
import '../domain/manifest/manifest.dart';
import '../domain/manifest/requirements.dart';

/// What changed between the published manifest and the new one, for the
/// command line and for a pull request comment
/// (`trama export --summary summary.md`).
///
/// ```dart
/// final summary = summarize(plan.manifest!, published);
/// summary.lines().forEach(print);
/// File('summary.md').writeAsStringSync(summary.markdown());
/// ```
final class ExportSummary {
  /// A summary with the given counts; [summarize] builds one.
  const ExportSummary({
    required this.added,
    required this.changed,
    required this.removed,
    required this.unchanged,
    required this.newRequirements,
    required this.bytes,
    required this.previousBytes,
    required this.screenBytes,
    required this.hasBaseline,
  });

  /// Screens that are only in the new manifest.
  final List<String> added;

  /// Screens whose newest candidate has another hash.
  final List<String> changed;

  /// Screens that left the package.
  final List<String> removed;

  /// How many screens kept the same newest candidate.
  final int unchanged;

  /// Requirements of the newest candidates that the baseline did not have,
  /// as `component exemplo.cartao@2` or `service exemplo.api@1`.
  final List<String> newRequirements;

  /// Total size of the newest candidates.
  final int bytes;

  /// Total size of the newest candidates of the baseline.
  final int previousBytes;

  /// Size of the newest candidate of each added or changed screen, with the
  /// previous size (`null` for added ones).
  final Map<String, (int, int?)> screenBytes;

  /// Whether there was a manifest to compare with.
  final bool hasBaseline;

  /// Whether no screen was added, changed or removed.
  bool get isEmpty => added.isEmpty && changed.isEmpty && removed.isEmpty;

  /// Plain text lines, as the command line prints them.
  List<String> lines() {
    final delta = bytes - previousBytes;
    return [
      'trama: summary: ${added.length} new, ${changed.length} changed, '
          '${removed.length} removed, $unchanged unchanged; $bytes bytes'
          '${hasBaseline ? ' (${delta >= 0 ? '+' : ''}$delta)' : ''}',
      for (final id in added) '  + $id (${screenBytes[id]!.$1} bytes)',
      for (final id in changed)
        '  ~ $id (${screenBytes[id]!.$2} → ${screenBytes[id]!.$1} bytes)',
      for (final id in removed) '  - $id',
      if (newRequirements.isNotEmpty)
        '  new requirements: ${newRequirements.join(', ')}',
    ];
  }

  /// Markdown, for a pull request comment.
  String markdown() {
    final delta = bytes - previousBytes;
    final buffer = StringBuffer()
      ..writeln('### trama export')
      ..writeln()
      ..writeln(
        '${added.length} new, ${changed.length} changed, '
        '${removed.length} removed, $unchanged unchanged; **$bytes bytes**'
        '${hasBaseline ? ' (${delta >= 0 ? '+' : ''}$delta)' : ''}',
      );
    if (!isEmpty) {
      buffer
        ..writeln()
        ..writeln('| screen | change | bytes |')
        ..writeln('|---|---|---|');
      for (final id in added) {
        buffer.writeln('| `$id` | new | ${screenBytes[id]!.$1} |');
      }
      for (final id in changed) {
        final (now, before) = screenBytes[id]!;
        buffer.writeln('| `$id` | changed | $before → $now |');
      }
      for (final id in removed) {
        buffer.writeln('| `$id` | removed | |');
      }
    }
    if (newRequirements.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('New requirements: ')
        ..writeln()
        ..writeAll([for (final item in newRequirements) '- `$item`\n']);
    }
    return '$buffer';
  }
}

/// Compares [current] with [baseline] (the published manifest, or the one
/// already in the output folder).
ExportSummary summarize(Manifest current, Manifest? baseline) {
  final before = {
    for (final screen in baseline?.screens ?? const <ManifestEntry>[])
      screen.id: screen.candidates.first,
  };
  final added = <String>[];
  final changed = <String>[];
  var unchanged = 0;
  final sizes = <String, (int, int?)>{};
  var bytes = 0;
  for (final screen in current.screens) {
    final newest = screen.candidates.first;
    bytes += newest.bytes;
    final old = before[screen.id];
    if (old == null) {
      added.add(screen.id);
      sizes[screen.id] = (newest.bytes, null);
    } else if (old.hash != newest.hash) {
      changed.add(screen.id);
      sizes[screen.id] = (newest.bytes, old.bytes);
    } else {
      unchanged++;
    }
  }
  final ids = {for (final screen in current.screens) screen.id};
  final removed = [
    for (final id in before.keys)
      if (!ids.contains(id)) id,
  ];
  final known = {
    for (final candidate in before.values)
      ...requirementLabels(candidate.requires),
  };
  final required = {
    for (final screen in current.screens)
      ...requirementLabels(screen.candidates.first.requires),
  };
  return ExportSummary(
    added: added,
    changed: changed,
    removed: removed,
    unchanged: unchanged,
    newRequirements: [
      for (final label in required.toList()..sort())
        if (!known.contains(label)) label,
    ],
    bytes: bytes,
    previousBytes: before.values.fold(0, (sum, c) => sum + c.bytes),
    screenBytes: sizes,
    hasBaseline: baseline != null,
  );
}

/// [requires] as labels: `sdui@1`, `expr@1`, `component exemplo.cartao@2`
/// and, for a category this SDK does not know, `unknown templates`.
Set<String> requirementLabels(Requirements requires) => {
  'sdui@${requires.sdui}',
  'expr@${requires.expr}',
  for (final MapEntry(:key, :value) in requires.components.entries)
    'component $key@$value',
  for (final MapEntry(:key, :value) in requires.actions.entries)
    'action $key@$value',
  for (final MapEntry(:key, :value) in requires.functions.entries)
    'function $key@$value',
  for (final MapEntry(:key, :value) in requires.services.entries)
    'service $key@$value',
  for (final name in requires.unknown.keys) 'unknown $name',
};

/// The capabilities of one released version of the app, named after its
/// file (`app-1.4.json` → `app-1.4`). The file is the
/// `registry.capabilities.toJson()` of that version, saved at release.
///
/// ```dart
/// final apps = [
///   AppVersion('app-2.0', current.capabilities),
///   AppVersion('app-1.0', Capabilities.fromJson(oldJson)),
/// ];
/// compatibilityLines(compatibility(manifest, apps), apps).forEach(print);
/// ```
final class AppVersion {
  /// A version called [name] with [capabilities].
  const AppVersion(this.name, this.capabilities);

  /// How the report names the version.
  final String name;

  /// What that version of the app supports.
  final Capabilities capabilities;
}

/// Which candidate of a screen one app version opens.
final class CompatibilityCell {
  const CompatibilityCell._(this.index, this.candidate, this.missing);

  /// 0 for the newest candidate, 1 for the one before and so on; `null`
  /// when no candidate fits.
  final int? index;

  /// The candidate the version opens, or `null` when none fits.
  final ManifestCandidate? candidate;

  /// What the newest candidate needs and the app lacks.
  final List<String> missing;

  /// Whether some candidate fits.
  bool get opens => candidate != null;
}

/// For each screen of [manifest] and each of [apps], the candidate that
/// version would open or, when none fits, what it lacks. Throws
/// [ArgumentError] when two [apps] have the same name, since one column
/// would hide the other.
Map<String, Map<String, CompatibilityCell>> compatibility(
  Manifest manifest,
  List<AppVersion> apps,
) {
  final names = <String>{};
  for (final app in apps) {
    if (!names.add(app.name)) {
      throw ArgumentError.value(
        app.name,
        'apps',
        'two app versions with the same name',
      );
    }
  }
  return {
    for (final screen in manifest.screens)
      screen.id: {
        for (final app in apps) app.name: _cell(screen, app.capabilities),
      },
  };
}

CompatibilityCell _cell(ManifestEntry screen, Capabilities capabilities) {
  final missing = screen.candidates.first.requires.missingFrom(capabilities);
  for (var i = 0; i < screen.candidates.length; i++) {
    final candidate = screen.candidates[i];
    if (candidate.requires.missingFrom(capabilities).isEmpty) {
      return CompatibilityCell._(i, candidate, missing);
    }
  }
  return CompatibilityCell._(null, null, missing);
}

/// The compatibility report as text lines.
List<String> compatibilityLines(
  Map<String, Map<String, CompatibilityCell>> report,
  List<AppVersion> apps,
) {
  final lines = [
    'trama: compatibility with ${apps.length} app '
        '${apps.length == 1 ? 'version' : 'versions'}:',
  ];
  var blocked = 0;
  report.forEach((id, cells) {
    lines.add('  $id');
    cells.forEach((app, cell) {
      final candidate = cell.candidate;
      if (candidate == null) {
        blocked++;
        lines.add('    $app: no candidate; missing ${cell.missing.join(', ')}');
      } else {
        final which = cell.index == 0 ? 'newest' : 'older #${cell.index}';
        final lacks = cell.index == 0
            ? ''
            : ' (newest needs ${cell.missing.join(', ')})';
        lines.add('    $app: $which, ${candidate.hash.substring(0, 12)}$lacks');
      }
    });
  });
  if (blocked > 0) {
    lines.add(
      'trama: $blocked screen/app ${blocked == 1 ? 'pair has' : 'pairs have'} '
      'no compatible candidate; that app version shows the bundled screen or '
      'a version error',
    );
  }
  return lines;
}

/// A screen an app version opened in the manifest published before and
/// cannot open in the new one, as `--require-compatible` reports it.
final class CompatibilityLoss {
  /// The loss of [screen] by [app].
  const CompatibilityLoss(this.app, this.screen, {this.missing = const []});

  /// The name of the app version.
  final String app;

  /// The screen id.
  final String screen;

  /// What the newest candidate needs and the version lacks; empty when the
  /// screen left the manifest.
  final List<String> missing;

  /// Whether the screen is no longer in the manifest.
  bool get removed => missing.isEmpty;

  @override
  String toString() => removed
      ? '$app: $screen left the manifest'
      : '$app: $screen has no candidate it opens; missing ${missing.join(', ')}';
}

/// The screens each of [apps] opened in [before] and opens no candidate of
/// in [after]: a screen whose candidates no longer fit it, or that left
/// the manifest. Empty when every version keeps what it had.
///
/// The company decides what to do with each one: keep an older candidate
/// (`--keep-for` with that version), keep the screen in the package, stop
/// serving that version (remove its capabilities file) or ask its users to
/// update.
///
/// ```dart
/// final losses = compatibilityLosses(published, plan.manifest!, apps);
/// for (final loss in losses) print(loss);
/// ```
List<CompatibilityLoss> compatibilityLosses(
  Manifest before,
  Manifest after,
  List<AppVersion> apps,
) {
  final losses = <CompatibilityLoss>[];
  for (final screen in before.screens) {
    final now = after.entry(screen.id);
    for (final app in apps) {
      if (screen.select(app.capabilities) == null) continue;
      if (now == null) {
        losses.add(CompatibilityLoss(app.name, screen.id));
      } else if (now.select(app.capabilities) == null) {
        losses.add(
          CompatibilityLoss(
            app.name,
            screen.id,
            missing: now.candidates.first.requires.missingFrom(
              app.capabilities,
            ),
          ),
        );
      }
    }
  }
  return losses;
}

/// The screens of [before] whose newest candidate asked for less than
/// what [after] serves: an app that opened that candidate (one with
/// exactly its `requires`) opens no candidate of the screen in [after].
/// Each comes with the published candidate and what the newest one of
/// [after] needs beyond it. `runExport` reports them as `requires-grew`
/// warnings when no app version is listed; with app versions at hand
/// (`--capabilities`, `--keep-for`) it reports [compatibilityLosses]
/// instead, which is exact.
List<(ManifestEntry, ManifestCandidate, List<String>)> requirementGrowth(
  Manifest before,
  Manifest after,
) => [
  for (final screen in before.screens)
    if (after.entry(screen.id) case final now?)
      if (_openedBy(screen.candidates.first.requires) case final opened?)
        if (now.select(opened) == null)
          (
            now,
            screen.candidates.first,
            now.candidates.first.requires.missingFrom(opened),
          ),
];

/// The capabilities of an app that has exactly what [requires] asks;
/// `null` when it asks for a category this SDK does not know.
Capabilities? _openedBy(Requirements requires) => requires.unknown.isNotEmpty
    ? null
    : Capabilities(
        protocol: (min: requires.sdui, max: requires.sdui),
        grammar: requires.expr,
        components: requires.components,
        actions: requires.actions,
        functions: requires.functions,
        services: requires.services,
      );
