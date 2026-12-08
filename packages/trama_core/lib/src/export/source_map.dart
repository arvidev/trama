import '../author/author.dart' show GeneratedScreen;
import '../domain/manifest/source_map.dart';
import '../domain/support/sha256.dart';

/// How many places of a step the map keeps: the line that wrote it and the
/// helpers that called it, innermost first.
const sourceMapDepth = 3;

final _frame = RegExp(r'\(([^()\s]+?):(\d+)(?::(\d+))?\)\s*$');

/// Builds the source map of [generated], the screen [screen] whose document
/// has the SHA-256 [hash], from the stacks the DSL recorded.
///
/// Only frames of the screens [package] are kept: `package:<package>/x`
/// becomes `lib/x`, and a `file:` frame under [root] (the folder of the
/// package) becomes its relative path; then only the files [include]
/// accepts (those under `lib/` by default) stay, so the SDK, other
/// packages, the generated export script and whoever called the export are
/// left out. [packages] adds the micro_sdui of a base_sdui: by package
/// name, its folder relative to [root] with `/` (`../wallet`), so
/// `package:wallet_sdui/x` becomes `../wallet/lib/x` and is kept too.
/// [readSource] gives the bytes of a file of the package, for its
/// `sourceHash`.
TramaSourceMap buildSourceMap(
  GeneratedScreen generated, {
  required String screen,
  required String hash,
  required String package,
  String? root,
  List<int>? Function(String file)? readSource,
  bool Function(String file)? include,
  Map<String, String> packages = const {},
}) {
  final folders = {
    for (final MapEntry(:key, :value) in packages.entries)
      key: value.endsWith('/') ? value.substring(0, value.length - 1) : value,
  };
  final accept =
      include ??
      (file) =>
          file.startsWith('lib/') ||
          folders.values.any((folder) => file.startsWith('$folder/lib/'));
  final rootUri = root == null
      ? null
      : Uri.directory(root.endsWith('/') ? root : '$root/');
  String? relative(String uri) {
    if (uri.startsWith('package:$package/')) {
      return 'lib/${uri.substring('package:$package/'.length)}';
    }
    for (final MapEntry(:key, :value) in folders.entries) {
      if (uri.startsWith('package:$key/')) {
        return '$value/lib/${uri.substring('package:$key/'.length)}';
      }
    }
    if (rootUri != null && uri.startsWith('file:')) {
      final path = Uri.parse(uri).path;
      final base = rootUri.path;
      if (path.startsWith(base)) return path.substring(base.length);
      for (final folder in folders.values) {
        final dependency = rootUri.resolve('$folder/').path;
        if (path.startsWith(dependency)) {
          return '$folder/${path.substring(dependency.length)}';
        }
      }
    }
    return null;
  }

  List<TramaSourceLocation> places(StackTrace stack) {
    final out = <TramaSourceLocation>[];
    for (final line in '$stack'.split('\n')) {
      final match = _frame.firstMatch(line);
      if (match == null) continue;
      final file = relative(match.group(1)!);
      if (file == null || !accept(file)) continue;
      out.add(
        TramaSourceLocation(
          file,
          int.parse(match.group(2)!),
          int.parse(match.group(3) ?? '1'),
        ),
      );
      if (out.length == sourceMapDepth) break;
    }
    return out;
  }

  final locations = <String, List<TramaSourceLocation>>{};
  generated.steps.forEach((location, stack) {
    final found = places(stack);
    if (found.isNotEmpty) locations[location] = found;
  });
  final screenStack = generated.screen;
  final screenPlaces = screenStack == null
      ? const <TramaSourceLocation>[]
      : places(screenStack);

  // A node with an id points to the first step of its events, or to the
  // screen: DSL widgets are const, so their own line is not recorded.
  void nodes(Object? value, String path) {
    if (value is Map) {
      if (value case {'type': String(), 'id': final String id}) {
        final prefix = '$path.on.';
        final first = locations.entries
            .where((entry) => entry.key.startsWith(prefix))
            .firstOrNull;
        final where = first?.value ?? screenPlaces;
        if (where.isNotEmpty) locations['@node:$id'] ??= where;
      }
      value.forEach((key, child) {
        nodes(child, path.isEmpty ? '$key' : '$path.$key');
      });
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        nodes(value[i], '$path[$i]');
      }
    }
  }

  nodes(generated.json, '');

  final files = {
    for (final place in [...screenPlaces, ...locations.values.expand((p) => p)])
      place.file,
  };
  final sourceHash = <String, String>{};
  if (readSource != null) {
    for (final file in files.toList()..sort()) {
      final bytes = readSource(file);
      if (bytes != null) sourceHash[file] = sha256(bytes);
    }
  }
  return TramaSourceMap(
    screen: screen,
    hash: hash,
    package: package,
    sourceHash: sourceHash,
    locations: locations,
    screenSource: screenPlaces.firstOrNull,
  );
}
