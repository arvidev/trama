import 'dart:convert';

import '../contract/specs.dart';
import '../errors.dart';
import '../protocol/screen_id.dart';
import 'capabilities.dart';
import 'requirements.dart';

int _int(Object? value, String path) {
  if (value is int) return value;
  throw TramaFormatException('expected an integer', path: path);
}

String _string(Object? value, String path) {
  if (value is String && value.isNotEmpty) return value;
  throw TramaFormatException('expected a non-empty string', path: path);
}

List<Object?> _list(Object? value, String path) {
  if (value is List) return value;
  throw TramaFormatException('expected a list', path: path);
}

Map<String, Object?> _object(Object? json, String path) {
  if (json is! Map) {
    throw TramaFormatException('expected an object', path: path);
  }
  return {for (final MapEntry(:key, :value) in json.entries) '$key': value};
}

/// One exported version of a screen: its file, hash, size and requirements.
///
/// ```json
/// {"bytes": 1286, "file": "files/confirm.6cd831aed7ad.json",
///  "hash": "6cd831aed7ad...", "requires": {"actions": {"pop": 1}, ...}}
/// ```
///
/// Files are named by their hash and never change; the repository checks
/// the SHA-256 of what it reads against [hash].
final class ManifestCandidate {
  /// Describes a candidate.
  const ManifestCandidate({
    required this.file,
    required this.hash,
    required this.bytes,
    required this.requires,
  });

  factory ManifestCandidate._parse(Object? json, String path) {
    final map = _object(json, path);
    return ManifestCandidate(
      file: _string(map['file'], '$path.file'),
      hash: _string(map['hash'], '$path.hash'),
      bytes: _int(map['bytes'], '$path.bytes'),
      requires: Requirements.fromJson(
        _object(map['requires'], '$path.requires'),
      ),
    );
  }

  /// The path relative to the manifest folder, as
  /// `files/home.456b61d88d35.json`.
  final String file;

  /// The SHA-256 of the file, in lowercase hex; also the cache key.
  final String hash;

  /// The size of the file, in bytes.
  final int bytes;

  /// What the app needs to open this version.
  final Requirements requires;

  /// The JSON form in the manifest.
  Map<String, Object?> toJson() => {
    'bytes': bytes,
    'file': file,
    'hash': hash,
    'requires': requires.toJson(),
  };
}

/// A screen of the manifest, with its candidates from newest to oldest.
///
/// `--previous` keeps older candidates (with other requirements) for apps
/// that cannot open the newest one; [select] picks the first that fits.
///
/// ```dart
/// final entry = manifest.entry('shop/home')!;
/// final candidate = entry.select(registry.capabilities);
/// if (candidate == null) {
///   print(entry.candidates.first.requires.missingFrom(registry.capabilities));
/// }
/// ```
final class ManifestEntry {
  /// Describes a screen.
  ManifestEntry({
    required this.id,
    required this.source,
    required List<ManifestCandidate> candidates,
    Map<String, Prop> params = const {},
  }) : candidates = List.unmodifiable(candidates),
       params = Map.unmodifiable(params);

  factory ManifestEntry._parse(Object? json, String path) {
    final map = _object(json, path);
    final candidates = _list(map['candidates'], '$path.candidates');
    if (candidates.isEmpty) {
      throw TramaFormatException(
        'the screen needs at least one candidate',
        path: '$path.candidates',
      );
    }
    return ManifestEntry(
      id: _string(map['id'], '$path.id'),
      source: _string(map['source'], '$path.source'),
      params: {
        for (final MapEntry(:key, :value) in _object(
          map['params'] ?? const <String, Object?>{},
          '$path.params',
        ).entries)
          key: Prop.fromJson(value, '$path.params.$key'),
      },
      candidates: [
        for (var i = 0; i < candidates.length; i++)
          ManifestCandidate._parse(candidates[i], '$path.candidates[$i]'),
      ],
    );
  }

  /// The screen id, such as `shop/home`.
  final String id;

  /// The Dart source the screen was generated from, as
  /// `lib/screens/home.dart`.
  final String source;

  /// The screen parameters in the newest version, for whoever opens it and
  /// for the navigation checks of `tramaValidate(screens:)`.
  final Map<String, Prop> params;

  /// From newest to oldest.
  final List<ManifestCandidate> candidates;

  /// The first candidate an app with [capabilities] can open (the newest
  /// compatible one), or `null` when none fits.
  ManifestCandidate? select(Capabilities capabilities) {
    for (final candidate in candidates) {
      final missing = candidate.requires.missingFrom(capabilities);
      if (missing.isEmpty) return candidate;
    }
    return null;
  }

  /// Why [select] picks what it picks: one [CandidateChoice] per candidate,
  /// from newest to oldest, telling what [capabilities] lacks to open it
  /// and which one is selected (none, when no candidate fits).
  ///
  /// ```dart
  /// for (final choice in entry.explainSelection(registry.capabilities)) {
  ///   final why = choice.selected ? 'opened' : choice.missing;
  ///   print('${choice.candidate.file}: $why');
  /// }
  /// // files/cart.9f0e1d2c3b4a.json: [component shop.carousel v2]
  /// // files/cart.6cd831aed7ad.json: opened
  /// ```
  List<CandidateChoice> explainSelection(Capabilities capabilities) {
    final choices = <CandidateChoice>[];
    var found = false;
    for (final candidate in candidates) {
      final missing = candidate.requires.missingFrom(capabilities);
      final selected = !found && missing.isEmpty;
      found = found || selected;
      choices.add(
        CandidateChoice(
          candidate: candidate,
          missing: List.unmodifiable(missing),
          selected: selected,
        ),
      );
    }
    return List.unmodifiable(choices);
  }

  /// The JSON form in the manifest.
  Map<String, Object?> toJson() => {
    'candidates': [for (final candidate in candidates) candidate.toJson()],
    'id': id,
    if (params.isNotEmpty)
      'params': {
        for (final MapEntry(:key, :value) in params.entries)
          key: value.toJson(),
      },
    'source': source,
  };
}

/// A candidate of a [ManifestEntry] and why it was or was not opened, as
/// [ManifestEntry.explainSelection] tells.
final class CandidateChoice {
  /// Creates the explanation of [candidate].
  const CandidateChoice({
    required this.candidate,
    this.missing = const [],
    this.selected = false,
  });

  /// The candidate.
  final ManifestCandidate candidate;

  /// What the app lacks to open it, as `Requirements.missingFrom` writes
  /// it (`component shop.carousel v2`); empty when the app can open it.
  final List<String> missing;

  /// Whether it is the one opened: the newest the app can open. A
  /// candidate the app can open but is not [selected] lost to a newer one.
  final bool selected;

  /// Whether the app can open it.
  bool get compatible => missing.isEmpty;
}

/// The index of the screens of a namespace published to the blob: what
/// `trama export` writes to `<out>/<namespace>/manifest.json`.
///
/// ```json
/// {"manifest": 1, "namespace": "shop", "package": "shop_screens",
///  "screens": [{"candidates": [{"bytes": 1286, "file": "files/confirm.6cd831aed7ad.json",
///    "hash": "6cd8...", "requires": {...}}],
///   "id": "shop/confirm", "params": {"message": {"required": true, "type": "string"}},
///   "source": "lib/screens/confirm.dart"}]}
/// ```
///
/// Only the manifest is rewritten on each export; files are immutable, so
/// a CDN can cache them forever and the manifest briefly.
///
/// ```dart
/// final manifest = Manifest.parse(await File('shop/manifest.json').readAsString());
/// manifest.entry('shop/confirm')?.select(capabilities);
/// ```
final class Manifest {
  /// Creates a manifest; a repeated screen or one from another namespace is
  /// an [ArgumentError].
  Manifest({
    required this.namespace,
    required this.package,
    required List<ManifestEntry> screens,
  }) : screens = List<ManifestEntry>.unmodifiable(
         List<ManifestEntry>.of(screens)..sort((a, b) => a.id.compareTo(b.id)),
       ) {
    final ids = <String>{};
    for (final screen in this.screens) {
      if (!ids.add(screen.id)) {
        throw ArgumentError.value(screen.id, 'screens', 'repeated screen');
      }
      if (namespaceOf(screen.id) != namespace) {
        throw ArgumentError.value(
          screen.id,
          'screens',
          'the screen does not belong to namespace "$namespace"',
        );
      }
    }
  }

  /// Reads a manifest from a JSON string or a decoded value; an invalid
  /// shape is a [TramaFormatException].
  factory Manifest.parse(Object source) {
    Object? json = source;
    if (source is String) {
      try {
        json = jsonDecode(source);
      } on FormatException catch (error) {
        throw TramaFormatException('invalid JSON: ${error.message}');
      }
    }
    final map = _object(json, '');
    final version = map['manifest'];
    if (version != format) {
      throw TramaFormatException(
        'manifest version "$version" is not supported (accepted: $format)',
        path: 'manifest',
        kind: ErrorKind.version,
      );
    }
    final screens = _list(map['screens'], 'screens');
    final entries = [
      for (var i = 0; i < screens.length; i++)
        ManifestEntry._parse(screens[i], 'screens[$i]'),
    ];
    try {
      return Manifest(
        namespace: _string(map['namespace'], 'namespace'),
        package: _string(map['package'], 'package'),
        screens: entries,
      );
    } on ArgumentError catch (error) {
      throw TramaFormatException(
        '${error.message}: ${error.invalidValue}',
        path: 'screens',
      );
    }
  }

  /// The manifest format this SDK reads and writes.
  static const format = 1;

  /// The namespace of every screen, such as `shop`.
  final String namespace;

  /// The Dart package the screens were exported from.
  final String package;

  /// The screens, sorted by `id`.
  final List<ManifestEntry> screens;

  /// The `params` each screen declares, by id, for `tramaValidate(screens:)`,
  /// so a `push` to a published screen checks its parameters.
  Map<String, Map<String, Prop>> get screenParams => {
    for (final entry in screens) entry.id: entry.params,
  };

  /// The screen [id], or `null` when it is not listed.
  ManifestEntry? entry(String id) {
    for (final screen in screens) {
      if (screen.id == id) return screen;
    }
    return null;
  }

  /// The first segment of a screen id: `example/cards/bill` → `example`.
  static String namespaceOf(String screenId) =>
      ScreenId.parse(screenId).namespace;

  /// Merges this manifest (the new one) with the one published before, as
  /// `--previous` does. For each screen, the new candidates come first;
  /// then the old ones with a `requires` signature not seen yet. An old
  /// candidate with the hash of a new one stays when its `requires` differ:
  /// raising the `version` of a spec without changing the screen gives the
  /// same file with more requirements, and the apps that opened it before
  /// still open the old entry. Screens that no longer exist are dropped.
  ///
  /// Without [keepFor], the first [keep] of them stay. With [keepFor] (the
  /// capabilities of the app versions still served, as `--keep-for`
  /// reads them), [keep] is not used: the newest candidate stays, and so
  /// does the newest one each of [keepFor] opens, and nothing else.
  /// Dropping an app version from [keepFor] frees its candidates in the
  /// next merge.
  ///
  /// ```dart
  /// final merged = current.merge(published, keepFor: [app31, app40]);
  /// ```
  Manifest merge(
    Manifest previous, {
    int keep = 5,
    List<Capabilities> keepFor = const [],
  }) {
    if (keep < 1) throw RangeError.value(keep, 'keep', 'must be at least 1');
    if (previous.namespace != namespace) {
      throw ArgumentError.value(
        previous.namespace,
        'previous',
        'namespace differs from "$namespace"',
      );
    }
    return Manifest(
      namespace: namespace,
      package: package,
      screens: [
        for (final screen in screens)
          ManifestEntry(
            id: screen.id,
            source: screen.source,
            params: screen.params,
            candidates: _mergeCandidates(
              screen.candidates,
              previous.entry(screen.id)?.candidates ?? const [],
              keep,
              keepFor,
            ),
          ),
      ],
    );
  }

  static List<ManifestCandidate> _mergeCandidates(
    List<ManifestCandidate> current,
    List<ManifestCandidate> previous,
    int keep,
    List<Capabilities> keepFor,
  ) {
    final distinct = <ManifestCandidate>[];
    final signatures = <String>{};
    for (final candidate in [...current, ...previous]) {
      // One candidate per set of requirements, the newest; the same file
      // may serve two of them.
      if (!signatures.add(jsonEncode(candidate.requires.toJson()))) continue;
      distinct.add(candidate);
    }
    if (keepFor.isEmpty) return distinct.take(keep).toList();
    final kept = <ManifestCandidate>{distinct.first};
    for (final capabilities in keepFor) {
      for (final candidate in distinct) {
        if (candidate.requires.missingFrom(capabilities).isEmpty) {
          kept.add(candidate);
          break;
        }
      }
    }
    return [
      for (final candidate in distinct)
        if (kept.contains(candidate)) candidate,
    ];
  }

  /// This manifest as an app with [capabilities] needs it: for each
  /// screen, only the candidate that app opens ([ManifestEntry.select]).
  /// A screen it cannot open keeps only its newest candidate, so the app
  /// reports what it lacks (a `TramaLoadError` of kind `version`) and can
  /// ask the user to update.
  ///
  /// It is the selection a server makes when it chooses the screens
  /// itself: the app sends the hash of its capabilities
  /// (`CapabilitiesHeader`), the server finds them among the capabilities
  /// files of the released versions and answers with this manifest.
  ///
  /// ```dart
  /// final byHash = {for (final app in releasedApps) app.hash: app};
  /// final app = byHash[request.headers['x-trama-capabilities']];
  /// final body = app == null ? manifest : manifest.select(app);
  /// ```
  Manifest select(Capabilities capabilities) => Manifest(
    namespace: namespace,
    package: package,
    screens: [
      for (final screen in screens)
        ManifestEntry(
          id: screen.id,
          source: screen.source,
          params: screen.params,
          candidates: [
            screen.select(capabilities) ?? screen.candidates.first,
          ],
        ),
    ],
  );

  /// The JSON form of `manifest.json`.
  Map<String, Object?> toJson() => {
    'manifest': format,
    'namespace': namespace,
    'package': package,
    'screens': [for (final screen in screens) screen.toJson()],
  };
}
