// Writes packages/trama_cli/doc: the documentation `trama mcp` searches
// (`trama_docs`), made for agents:
//
// - guide/ and tools/: every English page of the site (website/), as
//   Markdown, so the agent reads what people read;
// - api/: every public name of the documented libraries, with its whole
//   doc comment and the signature and summary of each member, so the agent
//   never has to guess an API;
// - README.md: the map of the pages.
import 'dart:io';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;

import 'entry.dart';

const _site = 'https://trama.arvidev.com';

/// Writes the doc folder of trama_cli from the site of the repository at
/// [root] and the public API ([libraries], [byLibrary]), leaving out the
/// libraries in [undocumented]. Returns how many pages it wrote.
int writeMcpDocs(
  String root,
  List<String> libraries,
  Map<String, List<Entry>> byLibrary,
  Set<String> undocumented,
) {
  final out = Directory(p.join(root, 'packages', 'trama_cli', 'doc'));
  if (out.existsSync()) out.deleteSync(recursive: true);
  final pages = <String, String>{}; // path in doc/ → title
  final website = p.join(root, 'website');
  for (final part in ['docs', 'tools']) {
    final dir = Directory(p.join(website, part));
    final files =
        dir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => p.basename(f.path) == 'index.html')
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final route = p.relative(p.dirname(file.path), from: website);
      final name = route == 'docs'
          ? 'guide/introduction.md'
          : route == 'tools'
          ? 'tools/overview.md'
          : '${route.replaceFirst(RegExp(r'^docs/'), 'guide/')}.md';
      final (title, markdown) = _page(file.readAsStringSync(), '/$route/');
      File(p.join(out.path, name))
        ..createSync(recursive: true)
        ..writeAsStringSync(markdown);
      pages[name] = title;
    }
  }
  // Each name once, on the page of the library people import for it.
  const order = [
    'package:trama/widgets.dart',
    'package:trama/export.dart',
    'package:trama/testing.dart',
    'package:trama_flutter/trama_flutter.dart',
    'package:trama_flutter/testing.dart',
    'package:trama_components/material.dart',
    'package:trama_components/widgets.dart',
    'package:trama_core/io.dart',
    'package:trama/trama.dart',
  ];
  final home = <Entry, String>{};
  for (final library in [...order, ...libraries]) {
    if (undocumented.contains(library)) continue;
    for (final entry in byLibrary[library] ?? const <Entry>[]) {
      home.putIfAbsent(entry, () => library);
    }
  }
  for (final library in libraries) {
    if (undocumented.contains(library)) continue;
    final all = byLibrary[library] ?? const <Entry>[];
    final entries = [
      for (final e in all)
        if (home[e] == library) e,
    ];
    if (entries.isEmpty) continue;
    final name =
        'api/${library.replaceFirst('package:', '').replaceAll('/', '_').replaceAll('.dart', '')}.md';
    File(p.join(out.path, name))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        _api(library, entries, {
          for (final e in all)
            if (home[e] != library) e.name: home[e]!,
        }),
      );
    pages[name] = 'API: $library';
  }
  final index = StringBuffer('''
# The documentation of trama, for agents

trama is a Server-Driven UI SDK for Flutter: screens are written in a Dart
DSL, exported to JSON by `trama export` and drawn by the app with its own
widgets. These pages are the documentation site (${_site}) as Markdown and
the complete public API, generated from the code.

Search them with `trama_docs` ("query"), or read one with "page". Before
writing a screen, look its components up with `trama_catalog`; after, run
`trama_check`.

''');
  String? section;
  for (final MapEntry(key: path, value: title) in pages.entries) {
    final current = path.split('/').first;
    if (current != section) {
      section = current;
      index.writeln(switch (current) {
        'guide' => '\n## Guide, in reading order\n',
        'tools' => '\n## Tools\n',
        _ => '\n## API, one page per library\n',
      });
    }
    index.writeln('- `docs/$path`: $title');
  }
  File(p.join(out.path, 'README.md')).writeAsStringSync(index.toString());
  return pages.length + 1;
}

/// The title and the Markdown of a page of the site.
(String, String) _page(String source, String route) {
  final document = html.parse(source);
  final article = document.querySelector('article')!;
  final title = article.querySelector('h1')?.text.trim() ?? route;
  final out = StringBuffer(
    '<!-- Generated from $_site$route; edit the site. -->\n\n',
  );
  for (final node in article.nodes) {
    out.write(_block(node, route));
  }
  out.writeln('\nSource: $_site$route');
  return (
    title,
    '${out.toString().replaceAll(RegExp(r'\n{3,}'), '\n\n').trim()}\n',
  );
}

String _block(Node node, String route) {
  if (node is Text) {
    return node.text.trim().isEmpty ? '' : '${node.text.trim()}\n\n';
  }
  if (node is! Element) return '';
  final tag = node.localName;
  final classes = node.classes;
  switch (tag) {
    case 'h1':
      return '# ${_inline(node, route)}\n\n';
    case 'h2':
      return '## ${_inline(node, route)}\n\n';
    case 'h3':
      return '### ${_inline(node, route)}\n\n';
    case 'p':
      if (classes.contains('chips')) {
        return '${node.querySelectorAll('code').map((c) {
          final marked = c.nextElementSibling?.localName == 'sup';
          return '`${c.text}`${marked ? ' (Material)' : ''}';
        }).join(', ')}\n\n';
      }
      return '${_inline(node, route)}\n\n';
    case 'ul':
    case 'ol':
      return '${_list(node, route, tag == 'ol', 0)}\n';
    case 'pre':
      return _code(node);
    case 'table':
      return _table(node, route);
    case 'details':
      final summary = node.querySelector('summary');
      final pre = node.querySelector('pre');
      return '${summary == null ? '' : '${_inline(summary, route)}:\n\n'}${pre == null ? '' : _code(pre)}';
    case 'aside':
      final text = node.children.map((c) => _inline(c, route)).join(' ');
      return '> ${text.replaceFirstMapped(RegExp(r'^\*\*(.+?)\*\*'), (m) => '**${m[1]}:** ')}\n\n';
    case 'figure':
      return node.classes.contains('diagram')
          ? '(A diagram on the site: $_site$route)\n\n'
          : node.nodes.map((n) => _block(n, route)).join();
    case 'div':
      if (classes.contains('paths')) {
        return node.children
            .where((c) => c.classes.contains('path'))
            .map(
              (c) =>
                  '**${c.attributes['data-label']}:**\n\n${c.nodes.map((n) => _block(n, route)).join()}',
            )
            .join();
      }
      if (classes.contains('compare')) {
        return node.querySelectorAll('pre').map(_code).join();
      }
      return node.nodes.map((n) => _block(n, route)).join();
    default:
      return '${_inline(node, route)}\n\n';
  }
}

String _code(Element pre) {
  final code = pre.querySelector('code');
  final lang =
      code?.classes
          .firstWhere(
            (c) => c.startsWith('language-'),
            orElse: () => 'language-',
          )
          .substring('language-'.length) ??
      '';
  final file =
      pre.attributes['data-file'] ??
      (pre.attributes['data-label'] == null
          ? null
          : html.parseFragment(pre.attributes['data-label']!).text);
  final text = (code ?? pre).text.replaceFirst(RegExp(r'^\n'), '').trimRight();
  return '${file == null ? '' : '`$file`:\n\n'}```$lang\n$text\n```\n\n';
}

String _list(Element list, String route, bool ordered, int depth) {
  final out = StringBuffer();
  var n = 0;
  for (final item in list.children.where((c) => c.localName == 'li')) {
    n++;
    final marker = ordered ? '$n.' : '-';
    final indent = '  ' * depth;
    final own = <String>[];
    final nested = <String>[];
    for (final child in item.nodes) {
      if (child is Element &&
          (child.localName == 'ul' || child.localName == 'ol')) {
        nested.add(_list(child, route, child.localName == 'ol', depth + 1));
      } else if (child is Element && child.localName == 'pre') {
        nested.add(
          _code(child)
              .split('\n')
              .map((l) => l.isEmpty ? l : '$indent   $l')
              .join('\n'),
        );
      } else if (child is Element && child.localName == 'p') {
        own.add(_inline(child, route));
      } else if (child is Element) {
        own.add(_inline(child, route));
      } else if (child is Text) {
        own.add(child.text.trim());
      }
    }
    out.writeln('$indent$marker ${own.where((s) => s.isNotEmpty).join(' ')}');
    for (final block in nested) {
      out.write(block);
    }
  }
  return out.toString();
}

String _table(Element table, String route) {
  final rows = table.querySelectorAll('tr');
  if (rows.isEmpty) return '';
  String cells(Element row) =>
      '| ${row.children.map((c) => _inline(c, route).replaceAll('|', r'\|')).join(' | ')} |';
  final head = table.querySelector('thead tr');
  final body = head == null ? rows : rows.where((r) => r != head).toList();
  final width = rows.first.children.length;
  final header = head == null
      ? '| ${List.filled(width, ' ').join(' | ')} |'
      : cells(head);
  return '$header\n| ${List.filled(width, '---').join(' | ')} |\n${body.map(cells).join('\n')}\n\n';
}

String _inline(Node node, String route) {
  if (node is Text) return node.text.replaceAll(RegExp(r'\s+'), ' ');
  if (node is! Element) return '';
  final inner = node.nodes.map((n) => _inline(n, route)).join();
  switch (node.localName) {
    case 'code':
      return '`${node.text}`';
    case 'strong':
      return '**${inner.trim()}**';
    case 'sup':
      return ' (Material)';
    case 'br':
      return ' ';
    case 'small':
      return ' $inner';
    case 'a':
      final href = node.attributes['href'] ?? '';
      final url = href.startsWith('/') ? '$_site$href' : href;
      return '[$inner]($url)';
    default:
      return inner;
  }
}

/// The page of the public names of [library].
String _api(
  String library,
  List<Entry> entries,
  Map<String, String> elsewhere,
) {
  final pagesOf = <String, List<String>>{};
  for (final MapEntry(key: name, value: lib) in elsewhere.entries) {
    (pagesOf[lib] ??= []).add(name);
  }
  final out = StringBuffer('''
<!-- Generated from the code by tool/api_inventory; edit the doc comments. -->

# API: `$library`

Import: `import '$library';`. ${entries.length} names are documented on
this page${elsewhere.isEmpty ? '' : ', and ${elsewhere.length} more it exports are documented on the page of another library: ${pagesOf.entries.map((e) => '${e.value.length} on `${e.key}`').join(', ')}'}.

''');
  for (final entry in entries) {
    out.writeln('## `${entry.name}`\n');
    out.writeln(
      '${entry.kind}, declared in `${entry.declaredIn}`'
      '${entry.deprecated ? ', **deprecated**' : ''}'
      '${entry.libraries.length > 1 ? '; also exported by ${entry.libraries.where((l) => l != library).map((l) => '`$l`').join(', ')}' : ''}.\n',
    );
    final doc = entry.documentation;
    if (doc.isNotEmpty) out.writeln('$doc\n');
    final members = entry.documentedMembers;
    if (members.isNotEmpty) {
      out.writeln('Members:\n');
      for (final (signature, summary) in members) {
        out.writeln('- `$signature`${summary.isEmpty ? '' : ': $summary'}');
      }
      out.writeln();
    }
  }
  return out.toString();
}
