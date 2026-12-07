import 'dart:convert';

import '../errors.dart';

/// A place in the source of a screens package: a [file] relative to the
/// package (`lib/screens/cart.dart`), a 1-based [line] and [column].
final class TramaSourceLocation {
  /// The place [file]:[line]:[column].
  const TramaSourceLocation(this.file, this.line, this.column);

  /// The path of the file, relative to the screens package, with `/`.
  final String file;

  /// The line, from 1.
  final int line;

  /// The column, from 1.
  final int column;

  /// `[file, line, column]`, as the map file writes it.
  List<Object> toJson() => [file, line, column];

  @override
  bool operator ==(Object other) =>
      other is TramaSourceLocation &&
      other.file == file &&
      other.line == line &&
      other.column == column;

  @override
  int get hashCode => Object.hash(file, line, column);

  @override
  String toString() => '$file:$line:$column';
}

/// The source map of one exported screen: where, in the screens package,
/// each action step and each node with an `id` was written. The export
/// writes it next to the screen as `files/<name>.<hash12>.map.json`; it
/// holds paths, lines and columns, never source code.
///
/// The keys of [locations] are the `location` of the steps at run time
/// (the JSON path, as `root.children[1].on.pressed[0]` or
/// `actions.load[2]`) and `@node:<id>` for nodes. Each value lists up to
/// three places, innermost first: the line that wrote the step, then the
/// lines that called the helper that wrote it.
///
/// ```dart
/// final map = TramaSourceMap.parse(text);
/// map.stepAt('root.on.init[0]'); // lib/screens/home.dart:31:11
/// map.locationsAt('lib/screens/home.dart', 31); // [root.on.init[0]]
/// ```
final class TramaSourceMap {
  /// A source map of [screen], whose document has the SHA-256 [hash].
  TramaSourceMap({
    required this.screen,
    required this.hash,
    required this.package,
    Map<String, String> sourceHash = const {},
    Map<String, List<TramaSourceLocation>> locations = const {},
    this.screenSource,
  }) : sourceHash = Map.unmodifiable(sourceHash),
       locations = Map.unmodifiable({
         for (final MapEntry(:key, :value) in locations.entries)
           key: List<TramaSourceLocation>.unmodifiable(value),
       });

  /// Reads the JSON of a `.map.json` file; throws [TramaFormatException]
  /// when it is not a source map of a known format.
  factory TramaSourceMap.parse(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (error) {
      throw TramaFormatException('invalid JSON: ${error.message}', path: '');
    }
    return TramaSourceMap.fromJson(json);
  }

  /// Reads the decoded JSON of a `.map.json` file.
  factory TramaSourceMap.fromJson(Object? json) {
    if (json is! Map) {
      throw TramaFormatException('a source map is an object', path: '');
    }
    if (json['map'] != format) {
      throw TramaFormatException(
        'unknown source map format ${json['map']}; this SDK reads $format',
        path: 'map',
      );
    }
    String text(String key) => switch (json[key]) {
      final String value => value,
      _ => throw TramaFormatException('"$key" must be a text', path: key),
    };
    TramaSourceLocation place(Object? value, String path) => switch (value) {
      [final String file, final int line, final int column] =>
        TramaSourceLocation(
          file,
          line,
          column,
        ),
      _ => throw TramaFormatException(
        'a location is [file, line, column]',
        path: path,
      ),
    };
    final locations = <String, List<TramaSourceLocation>>{};
    if (json['locations'] case final Map<Object?, Object?> raw) {
      raw.forEach((key, value) {
        final path = 'locations.$key';
        if (value is! List) {
          throw TramaFormatException('expected a list', path: path);
        }
        locations['$key'] = [
          for (var i = 0; i < value.length; i++) place(value[i], '$path[$i]'),
        ];
      });
    }
    return TramaSourceMap(
      screen: text('screen'),
      hash: text('hash'),
      package: text('package'),
      sourceHash: {
        if (json['sourceHash'] case final Map<Object?, Object?> hashes)
          for (final MapEntry(:key, :value) in hashes.entries)
            if (value is String) '$key': value,
      },
      locations: locations,
      screenSource: json['source'] == null
          ? null
          : place(json['source'], 'source'),
    );
  }

  /// The format this SDK writes and reads.
  static const format = 1;

  /// The path of the source map of the screen file [file] of a manifest
  /// candidate: `files/home.6cd8.json` gives `files/home.6cd8.map.json`.
  static String pathFor(String file) => file.endsWith('.json')
      ? '${file.substring(0, file.length - '.json'.length)}.map.json'
      : '$file.map.json';

  /// The screen id.
  final String screen;

  /// The SHA-256 of the document the map describes, as in the manifest.
  final String hash;

  /// The screens package.
  final String package;

  /// The SHA-256 of each source file the map points to, when the map was
  /// written: a different hash of the local file means the map is stale.
  final Map<String, String> sourceHash;

  /// Where each step and node was written, by `location` or `@node:<id>`.
  final Map<String, List<TramaSourceLocation>> locations;

  /// Where the `Screen(...)` was written.
  final TramaSourceLocation? screenSource;

  /// Where the step at [location] was written (innermost first), or an
  /// empty list.
  List<TramaSourceLocation> step(String location) =>
      locations[location] ?? const [];

  /// The innermost place of the step at [location], or `null`.
  TramaSourceLocation? stepAt(String location) =>
      locations[location]?.firstOrNull;

  /// Where the node with the id [id] is: the first step of its events, or
  /// the screen, as an empty list when unknown.
  List<TramaSourceLocation> node(String id) =>
      locations['@node:$id'] ?? const [];

  /// The step locations written at [line] of [file] (any of their places
  /// counts), so a breakpoint on that line can match them. With [nearest],
  /// an empty line falls to the next line below that has steps.
  List<String> locationsAt(String file, int line, {bool nearest = false}) {
    List<String> at(int line) => [
      for (final MapEntry(:key, :value) in locations.entries)
        if (!key.startsWith('@node:') &&
            value.any((place) => place.file == file && place.line == line))
          key,
    ];
    final exact = at(line);
    if (exact.isNotEmpty || !nearest) return exact;
    final below = [
      for (final places in locations.values)
        for (final place in places)
          if (place.file == file && place.line > line) place.line,
    ]..sort();
    return below.isEmpty ? const [] : at(below.first);
  }

  /// Whether the local source of [file], with SHA-256 [localHash], differs
  /// from the one the map was written from.
  bool isStale(String file, String localHash) {
    final known = sourceHash[file];
    return known != null && known != localHash;
  }

  /// The JSON of the map file.
  Map<String, Object?> toJson() => {
    'map': format,
    'screen': screen,
    'hash': hash,
    'package': package,
    if (screenSource != null) 'source': screenSource!.toJson(),
    'sourceHash': sourceHash,
    'locations': {
      for (final MapEntry(:key, :value) in locations.entries)
        key: [for (final place in value) place.toJson()],
    },
  };
}
