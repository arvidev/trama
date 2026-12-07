import '../ai/docs.g.dart';
import '../ai/skills.g.dart';

/// One section of a page of [DocsIndex]: the text under a heading.
final class DocsSection {
  /// The section [heading] of [page], with its [text].
  const DocsSection(this.page, this.title, this.heading, this.text);

  /// The page, as `docs/guides/forms-and-lists.md` or
  /// `skills/trama-forms/SKILL.md`.
  final String page;

  /// The title of the page.
  final String title;

  /// The heading of the section; the title for the text before the first
  /// one.
  final String heading;

  /// The text of the section, heading included.
  final String text;
}

/// The documentation of trama and its skills, as `trama mcp` searches
/// them: every page of the site (`docs/...`) and every file of the skills
/// (`skills/...`), split into sections at `##` and `###` headings.
final class DocsIndex {
  /// The index of [pages], by path.
  DocsIndex(Map<String, String> pages) : pages = Map.unmodifiable(pages) {
    for (final MapEntry(key: page, value: text) in pages.entries) {
      _split(page, text);
    }
  }

  /// The pages embedded in `trama_cli`: the site and the skills.
  factory DocsIndex.embedded() => DocsIndex({
    for (final MapEntry(:key, :value) in tramaDocs.entries) 'docs/$key': value,
    for (final MapEntry(:key, :value) in tramaSkills.entries)
      'skills/$key': value,
  });

  /// The text of each page, by path.
  final Map<String, String> pages;

  final List<DocsSection> _sections = [];

  /// Every section of every page.
  List<DocsSection> get sections => List.unmodifiable(_sections);

  void _split(String page, String text) {
    final title =
        RegExp(
          r'^title:\s*(.+)$',
          multiLine: true,
        ).firstMatch(text)?.group(1) ??
        RegExp(r'^#\s+(.+)$', multiLine: true).firstMatch(text)?.group(1) ??
        RegExp(r'^name:\s*(.+)$', multiLine: true).firstMatch(text)?.group(1) ??
        page;
    var heading = title.trim();
    var buffer = StringBuffer();
    var fenced = false;
    void flush() {
      final body = '$buffer'.trim();
      if (body.isNotEmpty) {
        _sections.add(DocsSection(page, title.trim(), heading, body));
      }
      buffer = StringBuffer();
    }

    for (final line in text.split('\n')) {
      if (line.trimLeft().startsWith('```')) fenced = !fenced;
      final match = fenced ? null : RegExp(r'^#{2,3}\s+(.+)$').firstMatch(line);
      if (match != null) {
        flush();
        heading = match.group(1)!.replaceAll(RegExp(r'\s*\{#[^}]*\}$'), '');
      }
      buffer.writeln(line);
    }
    flush();
  }

  /// The sections that best match [query], at most [limit]: each word of
  /// the query counts where it appears, more in the heading and the title.
  List<DocsSection> search(String query, {int limit = 5}) {
    final words = [
      for (final word in query.toLowerCase().split(RegExp(r'[^\w.$-]+')))
        if (word.length > 1) word,
    ];
    if (words.isEmpty) return const [];
    final scored = <(double, DocsSection)>[];
    for (final section in _sections) {
      final text = section.text.toLowerCase();
      final heading = section.heading.toLowerCase();
      final title = section.title.toLowerCase();
      var score = 0.0;
      var matched = 0;
      for (final word in words) {
        final count = word.allMatchesIn(text);
        if (count == 0 && !heading.contains(word) && !title.contains(word)) {
          continue;
        }
        matched++;
        score += count.clamp(0, 10);
        if (heading.contains(word)) score += 8;
        if (title.contains(word)) score += 4;
      }
      if (matched == 0) continue;
      // Every word found counts more than many hits of one of them.
      score *= matched / words.length;
      if (section.page.startsWith('skills/')) score *= 1.1;
      scored.add((score, section));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final (_, section) in scored.take(limit)) section];
  }
}

extension on String {
  int allMatchesIn(String text) {
    var count = 0;
    for (
      var at = text.indexOf(this);
      at >= 0;
      at = text.indexOf(this, at + 1)
    ) {
      count++;
    }
    return count;
  }
}
