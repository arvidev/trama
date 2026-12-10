/// Keeps the published packages of the workspace on one version.
///
/// Every member of the root `pubspec.yaml` `workspace` without
/// `publish_to: none` is published, and all of them share the same
/// `version`. A dependency of any member on a published package (in
/// `dependencies`, `dev_dependencies` or `dependency_overrides`) is
/// `^<version>`, and so are the snippets of the READMEs and of the pages
/// of the documentation site that show one (`trama: ^1.2.0`) and the
/// analysis options presets in `lib/*.yaml` of
/// the published packages, which name their own plugin (`trama_lint:` and
/// `version: ^1.2.0` on the next line). A published package that reads its own version at
/// run time keeps it in `lib/src/version.dart`
/// (`const packageVersion = '1.2.0';`), on the same version, and so does
/// the `extension/devtools/config.yaml` of a package with a DevTools
/// extension (`version: 1.2.0`).
///
/// [checkVersions] lists what breaks these rules; [setVersion] moves every
/// package to a new version and rewrites the constraints and snippets.
library;

import 'dart:io';

import 'package:yaml/yaml.dart';

/// A version as pub writes it: `1.2.3`, `1.2.3-dev.1`, `1.2.3+4`.
final versionPattern = RegExp(
  r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$',
);

const _dependencySections = {
  'dependencies',
  'dev_dependencies',
  'dependency_overrides',
};

/// A member of the workspace, as read from its `pubspec.yaml`.
final class Member {
  /// Creates the member read from [path].
  const Member({
    required this.path,
    required this.name,
    required this.version,
    required this.published,
    required this.dependencies,
  });

  /// The folder of the member, relative to the root, with `/`.
  final String path;

  /// The package name.
  final String name;

  /// The `version` of the pubspec, or `null` without one.
  final String? version;

  /// Whether the package is published (no `publish_to: none`).
  final bool published;

  /// Every dependency by name, with its constraint as written: a string,
  /// or a map for `path`, `git`, `sdk` and `hosted` dependencies.
  final Map<String, Object?> dependencies;

  /// The `pubspec.yaml` of the member under [root].
  File pubspec(String root) => File('$root/$path/pubspec.yaml');
}

/// The members of the workspace whose root is [root], in the order of the
/// root `pubspec.yaml`.
List<Member> readMembers(String root) {
  final workspace = loadYaml(File('$root/pubspec.yaml').readAsStringSync());
  final paths = workspace is YamlMap ? workspace['workspace'] : null;
  if (paths is! YamlList) {
    throw FormatException('$root/pubspec.yaml has no workspace list');
  }
  return [
    for (final path in paths)
      _member(
        '$path',
        loadYaml(File('$root/$path/pubspec.yaml').readAsStringSync()),
      ),
  ];
}

Member _member(String path, Object? yaml) {
  if (yaml is! YamlMap) throw FormatException('$path/pubspec.yaml is empty');
  final version = yaml['version'];
  return Member(
    path: path,
    name: '${yaml['name']}',
    version: version == null ? null : '$version',
    published: yaml['publish_to'] != 'none',
    dependencies: {
      for (final section in _dependencySections)
        if (yaml[section] case final YamlMap dependencies)
          for (final entry in dependencies.entries)
            '${entry.key}': entry.value is YamlMap
                ? Map<String, Object?>.from(entry.value as YamlMap)
                : entry.value?.toString(),
    },
  );
}

/// What breaks the version rules in the workspace at [root], one line per
/// problem; empty when everything agrees.
List<String> checkVersions(String root) {
  final members = readMembers(root);
  final published = {
    for (final member in members)
      if (member.published) member.name: member,
  };
  final problems = <String>[];
  final byVersion = <String?, List<String>>{};
  for (final member in published.values) {
    (byVersion[member.version] ??= []).add(member.name);
  }
  if (byVersion.length > 1) {
    final found = [
      for (final MapEntry(:key, :value) in byVersion.entries)
        '${key ?? 'no version'} (${value.join(', ')})',
    ];
    problems.add(
      'the published packages must share one version; found '
      '${found.join(' and ')}',
    );
  }
  for (final member in members) {
    for (final MapEntry(key: name, value: constraint)
        in member.dependencies.entries) {
      final target = published[name];
      if (target == null) continue;
      final expected = '^${target.version}';
      if (constraint != expected) {
        problems.add(
          '${member.path}/pubspec.yaml: $name must be "$expected", '
          'found ${constraint is String ? '"$constraint"' : constraint}',
        );
      }
    }
  }
  for (final member in published.values) {
    final file = _versionFile(root, member);
    if (file != null) {
      final found = _packageVersion.firstMatch(file.readAsStringSync());
      if (found?.group(2) != member.version) {
        problems.add(
          '${member.path}/lib/src/version.dart: packageVersion must be '
          "'${member.version}', found "
          "${found == null ? 'no packageVersion' : "'${found.group(2)}'"}",
        );
      }
    }
    final config = _extensionConfig(root, member);
    if (config == null) continue;
    final version = _configVersion.firstMatch(config.readAsStringSync());
    if (version?.group(2) != member.version) {
      problems.add(
        '${member.path}/$_extensionConfigPath: version must be '
        '${member.version}, found ${version?.group(2) ?? 'no version'}',
      );
    }
  }
  for (final readme in _snippetFiles(root, members)) {
    final relative = readme.path.substring(root.length + 1);
    for (final match in _snippet(published.keys).allMatches(
      readme.readAsStringSync(),
    )) {
      final name = match.group(1)!;
      final version = published[name]!.version;
      if (match.group(3) != version) {
        problems.add(
          '$relative: "$name: ^${match.group(3)}" must be '
          '"$name: ^$version"',
        );
      }
    }
  }
  return problems;
}

/// Moves every published package of the workspace at [root] to [version]
/// and rewrites the dependencies on them, the README snippets and the
/// presets as
/// `^<version>`. Returns the files it changed, relative to [root].
///
/// Throws [ArgumentError] when [version] is not a version.
List<String> setVersion(String root, String version) {
  if (!versionPattern.hasMatch(version)) {
    throw ArgumentError.value(version, 'version', 'not a version (1.2.3)');
  }
  final members = readMembers(root);
  final published = {
    for (final member in members)
      if (member.published) member.name,
  };
  final changed = <String>[];
  void save(File file, String text) {
    if (file.readAsStringSync() == text) return;
    file.writeAsStringSync(text);
    changed.add(file.path.substring(root.length + 1));
  }

  for (final member in members) {
    final file = member.pubspec(root);
    save(
      file,
      _rewritePubspec(
        file.readAsStringSync(),
        version: member.published ? version : null,
        dependencies: published,
        constraint: '^$version',
      ),
    );
    final versionFile = member.published ? _versionFile(root, member) : null;
    if (versionFile != null) {
      save(
        versionFile,
        versionFile.readAsStringSync().replaceAllMapped(
          _packageVersion,
          (match) => "${match.group(1)}'$version'",
        ),
      );
    }
    final config = member.published ? _extensionConfig(root, member) : null;
    if (config != null) {
      save(
        config,
        config.readAsStringSync().replaceAllMapped(
          _configVersion,
          (match) => '${match.group(1)}$version',
        ),
      );
    }
  }
  final snippet = _snippet(published);
  for (final readme in _snippetFiles(root, members)) {
    save(
      readme,
      readme.readAsStringSync().replaceAllMapped(
        snippet,
        (match) => '${match.group(1)}${match.group(2)}^$version',
      ),
    );
  }
  return changed;
}

/// [text] of a pubspec with `version` set to [version] (when given) and
/// every dependency on one of [dependencies] set to [constraint]. Only the
/// lines that change are touched: comments, order and blank lines stay.
String _rewritePubspec(
  String text, {
  required String? version,
  required Set<String> dependencies,
  required String constraint,
}) {
  final lines = text.split('\n');
  String? section;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final top = RegExp(r'^([A-Za-z_][\w-]*):(.*)$').firstMatch(line);
    if (top != null) {
      section = top.group(1);
      if (section == 'version' && version != null) {
        lines[i] = 'version: $version';
      }
      continue;
    }
    if (!_dependencySections.contains(section)) continue;
    final entry = RegExp(
      r'^  ([\w-]+):[ \t]*([^#\s][^#]*?)?([ \t]+#.*)?$',
    ).firstMatch(line);
    if (entry == null || !dependencies.contains(entry.group(1))) continue;
    if (entry.group(2) == null) continue;
    lines[i] = '  ${entry.group(1)}: $constraint${entry.group(3) ?? ''}';
  }
  return lines.join('\n');
}

/// `const packageVersion = '1.2.3';` in `lib/src/version.dart`.
final _packageVersion = RegExp(
  r"""(\bpackageVersion\s*=\s*)['"]([^'"]*)['"]""",
);

/// The `lib/src/version.dart` of [member], when it has one.
File? _versionFile(String root, Member member) {
  final file = File('$root/${member.path}/lib/src/version.dart');
  return file.existsSync() ? file : null;
}

const _extensionConfigPath = 'extension/devtools/config.yaml';

/// `version: 1.2.3` at the top of a DevTools extension `config.yaml`.
final _configVersion = RegExp(r'^(version:[ \t]*)(\S+)', multiLine: true);

/// The `extension/devtools/config.yaml` of [member], when it has one.
File? _extensionConfig(String root, Member member) {
  final file = File('$root/${member.path}/$_extensionConfigPath');
  return file.existsSync() ? file : null;
}

/// `name: ^1.2.3` for one of [names], in a code block or inline code, or
/// `name:` with `version: ^1.2.3` on the next line, as a plugin in analysis
/// options: the name, what separates it from the `^` and the version.
RegExp _snippet(Iterable<String> names) => RegExp(
  '(?<![\\w-])(${names.map(RegExp.escape).join('|')})'
  r'(: |:[ \t]*\n[ \t]+version: )'
  r'\^(\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.+-]*[0-9A-Za-z])?)',
);

/// The README of the root and of every member that has one, the Markdown
/// pages of the documentation site (the HTML of `website/`, and the
/// Markdown still in `packages/trama_cli/doc`) and the analysis options presets
/// (`lib/*.yaml`) of the published members.
List<File> _snippetFiles(String root, List<Member> members) => [
  for (final folder in ['', for (final member in members) '/${member.path}'])
    if (File('$root$folder/README.md') case final file when file.existsSync())
      file,
  for (final folder in ['packages/trama_cli/doc', 'website'])
    if (Directory('$root/$folder') case final pages when pages.existsSync())
      ...pages
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (file) =>
                file.path.endsWith('.md') ||
                file.path.endsWith('.mdx') ||
                file.path.endsWith('.html'),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path)),
  for (final member in members)
    if (member.published)
      if (Directory('$root/${member.path}/lib') case final lib
          when lib.existsSync())
        ...lib
            .listSync()
            .whereType<File>()
            .where(
              (file) => file.path.endsWith('.yaml'),
            )
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path)),
];
