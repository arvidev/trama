// Lists every public name the published packages of trama export, and the
// ones the documentation site does not mention yet.
//
//   dart run tool/api_inventory list [--out inventory.md]
//   dart run tool/api_inventory coverage
//
// `list` writes, for each public library (`package:<p>/<lib>.dart`), every
// name it exports: its kind, the package that declares it, the first
// sentence of its doc comment and, for types, the public constructors and
// members. `coverage` prints the exported names no page of `website/`
// mentions, leaving out the libraries in [undocumented], and exits with 1
// when there is one.
//
// Run it from the root of the repository, after `flutter pub get`.
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:api_inventory/entry.dart';
import 'package:api_inventory/mcp_docs.dart';

/// The libraries the documentation leaves out: they are used only by other
/// packages of trama (the renderer, the plan, the authoring helpers, the
/// export runner), and the Dart API of trama_server, which the site
/// documents as a program (its environment variables), not as a library.
const undocumented = {
  'package:trama_core/renderer.dart',
  'package:trama_core/plan.dart',
  'package:trama_core/authoring.dart',
  'package:trama_core/export.dart',
  'package:trama_server/trama_server.dart',
};

/// The published packages whose libraries are the API of trama.
const packages = [
  'trama_core',
  'trama',
  'trama_flutter',
  'trama_components',
  'trama_server',
];

Future<void> main(List<String> args) async {
  final command = args.isEmpty ? 'list' : args.first;
  final root = Directory.current.path;
  final libraries = <String, String>{}; // uri → path
  for (final p in packages) {
    final lib = Directory('$root/packages/$p/lib');
    for (final file in lib.listSync().whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      libraries['package:$p/${file.uri.pathSegments.last}'] = file.path;
    }
  }
  final sorted = libraries.keys.toList()..sort();

  final collection = AnalysisContextCollection(
    includedPaths: [for (final p in packages) '$root/packages/$p'],
  );
  final entries = <String, Entry>{}; // declaration key → entry
  final byLibrary = <String, List<Entry>>{};
  for (final uri in sorted) {
    final path = libraries[uri]!;
    final session = collection.contextFor(path).currentSession;
    final result = await session.getLibraryByUri(uri);
    if (result is! LibraryElementResult) {
      stderr.writeln('$uri: could not be resolved ($result)');
      exitCode = 2;
      continue;
    }
    final names = result.element.exportNamespace.definedNames2;
    final list = <Entry>[];
    for (final MapEntry(key: name, value: element) in names.entries) {
      if (name.startsWith('_') || name.endsWith('=')) continue;
      final key = '${element.library?.uri}#$name';
      final entry = entries.putIfAbsent(key, () => Entry(name, element));
      entry.libraries.add(uri);
      list.add(entry);
    }
    list.sort((a, b) => a.name.compareTo(b.name));
    byLibrary[uri] = list;
  }

  switch (command) {
    case 'list':
      final out = StringBuffer('# Public API of trama\n\n');
      out.writeln(
        '${entries.length} names, exported by ${sorted.length} libraries.\n',
      );
      for (final uri in sorted) {
        final list = byLibrary[uri] ?? const [];
        out.writeln('## `$uri` (${list.length})\n');
        out.writeln('| Name | Kind | Declared in | Also in | Summary |');
        out.writeln('|---|---|---|---|---|');
        for (final e in list) {
          final also = e.libraries
              .where((l) => l != uri)
              .map((l) => l.replaceFirst('package:', ''))
              .join(', ');
          final dep = e.deprecated ? ' *(deprecated)*' : '';
          out.writeln(
            '| `${e.name}`$dep | ${e.kind} | ${e.declaredIn} | $also | ${e.summary.replaceAll('|', r'\|')} |',
          );
        }
        out.writeln();
      }
      out.writeln('# Members\n');
      final all = entries.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      for (final e in all) {
        final m = e.members;
        if (m.isEmpty) continue;
        out.writeln('### `${e.name}` (${e.kind}, ${e.declaredIn})\n');
        for (final line in m) {
          out.writeln('- `$line`');
        }
        out.writeln();
      }
      final at = args.indexOf('--out');
      if (at >= 0 && at + 1 < args.length) {
        File(args[at + 1]).writeAsStringSync(out.toString());
        stdout.writeln('${entries.length} names written to ${args[at + 1]}');
      } else {
        stdout.write(out);
      }
    case 'coverage':
      final site = StringBuffer();
      final dir = Directory('$root/website');
      if (dir.existsSync()) {
        for (final f in dir.listSync(recursive: true).whereType<File>()) {
          if (f.path.endsWith('.html')) site.writeln(f.readAsStringSync());
        }
      }
      final text = site.toString();
      final missing = [
        for (final e in entries.values)
          if (!e.deprecated &&
              e.libraries.any((l) => !undocumented.contains(l)) &&
              !RegExp('\\b${RegExp.escape(e.name)}\\b').hasMatch(text))
            e,
      ]..sort((a, b) => a.name.compareTo(b.name));
      for (final uri in sorted) {
        final here = missing
            .where(
              (e) =>
                  e.libraries.firstWhere((l) => !undocumented.contains(l)) ==
                  uri,
            )
            .toList();
        if (here.isEmpty) continue;
        stdout.writeln(
          '$uri (${here.length}): ${here.map((e) => e.name).join(', ')}',
        );
      }
      final documented = entries.values
          .where((e) => e.libraries.any((l) => !undocumented.contains(l)))
          .length;
      stdout.writeln(
        '\n${missing.length} of $documented documented names are not on '
        'the site.',
      );
      if (missing.isNotEmpty) exitCode = 1;
    case 'mcp-docs':
      final written = writeMcpDocs(root, sorted, byLibrary, undocumented);
      stdout.writeln('$written pages written to packages/trama_cli/doc');
    default:
      stderr.writeln(
        'usage: api_inventory list [--out file] | coverage | mcp-docs',
      );
      exitCode = 64;
  }
}
