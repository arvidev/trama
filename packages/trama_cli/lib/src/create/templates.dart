import '../package_files.dart';
import 'project.dart';
import 'publish.dart';

/// The folder of the templates in the `trama_cli` package.
const templatesFolder = 'templates';

/// The extension of every template file, so the analyzer and the formatter
/// leave the templates alone.
const templateExtension = '.tmpl';

/// The templates of [project], by the path of the file each one writes
/// (relative to the root of the project, with `/`) to the path of the
/// template (relative to [templatesFolder], without
/// [templateExtension]).
///
/// The files of the shop sample are every template under `sample/screens`
/// (into the screens) and `sample/app` (into `lib/sample/` of the app),
/// listed from [files].
Map<String, String> projectTemplates(Project project, PackageFiles files) {
  final p = project;
  return {
    if (p.three) ...{
      'pubspec.yaml': 'three/pubspec.yaml',
      '.gitignore': 'three/gitignore',
      'contracts/pubspec.yaml': 'three/contracts/pubspec.yaml',
      'contracts/analysis_options.yaml': 'three/member_analysis_options.yaml',
      'screens/pubspec.yaml': 'three/screens/pubspec.yaml',
      'screens/analysis_options.yaml': 'three/member_analysis_options.yaml',
      'screens/test/home_test.dart': 'screens/home_test.dart',
      'app/pubspec.yaml': 'three/app/pubspec.yaml',
      'app/analysis_options.yaml': 'three/app/analysis_options.yaml',
    } else ...{
      'pubspec.yaml': 'single/pubspec.yaml',
      'test/home_test.dart': 'screens/home_test.dart',
    },
    'analysis_options.yaml': 'analysis_options.yaml',
    'README.md': 'README.md',
    p.contract('contracts.dart'): 'contracts/contracts.dart',
    p.contract('widgets.dart'): 'contracts/widgets.dart',
    p.screen('home.dart'): 'screens/home.dart',
    p.screen('${p.namespace}_module.dart'): 'screens/module.dart',
    p.app('lib/main.dart'): 'app/main.dart',
    p.app('lib/trama/host.dart'): 'app/host.dart',
    p.app('lib/trama/badge.dart'): 'app/badge.dart',
    p.app('lib/trama/toast.dart'): 'app/toast.dart',
    if (p.ci == Ci.github) '.github/workflows/trama.yml': 'ci/github.yml',
    if (p.ci == Ci.gitlab) '.gitlab-ci.yml': 'ci/gitlab-ci.yml',
    if (p.localPackages != null)
      'pubspec_overrides.yaml': 'pubspec_overrides.yaml',
    if (p.publish != null) publishScriptPath: 'publish/trama_publish.sh',
    if (p.sample) ...{
      for (final file in _templatesIn(files, 'sample/screens'))
        p.screen(file): 'sample/screens/$file',
      for (final file in _templatesIn(files, 'sample/app'))
        p.app('lib/sample/$file'): 'sample/app/$file',
    },
  };
}

/// The templates under [folder] of [templatesFolder], by path relative to
/// it without [templateExtension].
Iterable<String> _templatesIn(PackageFiles files, String folder) => [
  for (final path
      in files
          .folder('$templatesFolder/$folder', extensions: {templateExtension})
          .keys)
    path.substring(0, path.length - templateExtension.length),
];

const _sdk = '^3.14.0';

/// What the templates of [project] read: the values of `{{name}}` and the
/// flags of `{{#flag}}` sections.
Map<String, Object> templateValues(Project project) {
  final p = project;
  final publish = p.publish;
  return {
    // The names.
    'name': p.name,
    'namespace': p.namespace,
    'prefix': p.prefix,
    'Prefix': p.pascal,
    'contracts': p.contractsUri,
    'screens': p.screensUri,
    // The versions.
    'sdk': _sdk,
    'trama': p.trama,
    // The paths.
    'home': p.screen('home.dart'),
    'app_assets': p.app('assets/trama'),
    'sample_dir': p.app('lib/sample/'),
    'assets': p.assetsFromScreens,
    'capabilities': p.capabilitiesFromScreens,
    'published_export':
        '${p.three ? 'screens/' : ''}build/publish/${p.namespace}',
    'packages': (p.localPackages ?? '').replaceAll("'", "''"),
    // The choices.
    'three': p.three,
    'sample': p.sample,
    'ci': p.ci != Ci.none,
    'local': p.localPackages != null,
    'publish': publish != null,
    'provider': publish?.name ?? '',
    'publish_label': publish?.label ?? '',
    for (final provider in Publish.values) provider.name: publish == provider,
  };
}

final _tag = RegExp(r'\{\{([#^/]?)([A-Za-z_][A-Za-z0-9_]*)\}\}');

/// A line that holds only a section tag: it goes away with its line
/// break.
final _standalone = RegExp(
  r'^[ \t]*(\{\{[#^/][A-Za-z_][A-Za-z0-9_]*\}\})[ \t]*(?:\n|$)',
  multiLine: true,
);

/// [template] with its tags filled from [values]:
///
/// - `{{name}}` is the string `values['name']`;
/// - `{{#flag}}...{{/flag}}` keeps what is between the tags when
///   `values['flag']` is `true`, and `{{^flag}}...{{/flag}}` when it is
///   `false`;
/// - a line that holds only a section tag goes away with its line break.
///
/// Any other text is kept as it is, `${{ vars.X }}` of GitHub Actions
/// included. A tag without its value, or a section not closed, is a
/// [StateError] that names [source].
String renderTemplate(
  String template,
  Map<String, Object> values, {
  String source = 'template',
}) {
  final text = template.replaceAllMapped(_standalone, (match) => match[1]!);
  final out = StringBuffer();
  final open = <(String, bool)>[];
  var keep = true;
  var at = 0;
  for (final match in _tag.allMatches(text)) {
    if (keep) out.write(text.substring(at, match.start));
    at = match.end;
    final kind = match[1]!;
    final name = match[2]!;
    final value = values[name];
    switch (kind) {
      case '#' || '^':
        if (value is! bool) {
          throw StateError('$source: {{$kind$name}} is not a flag');
        }
        open.add((name, keep));
        keep = keep && value == (kind == '#');
      case '/':
        if (open.isEmpty || open.last.$1 != name) {
          throw StateError('$source: {{/$name}} closes no section');
        }
        keep = open.removeLast().$2;
      default:
        if (value is! String) {
          throw StateError('$source: {{$name}} has no value');
        }
        if (keep) out.write(value);
    }
  }
  if (open.isNotEmpty) {
    throw StateError('$source: {{#${open.last.$1}}} is not closed');
  }
  if (keep) out.write(text.substring(at));
  return '$out';
}
