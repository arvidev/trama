import '../ai/skills.g.dart';
import '../version.dart';
import 'publish.dart';
import 'sample.g.dart';
import 'templates.dart';

/// How `trama create` lays out a project.
enum Layout {
  /// Three packages in a pub workspace: `app/` (Flutter), `contracts/` and
  /// `screens/` (pure Dart).
  three('Three packages (app, contracts, screens)'),

  /// One Flutter package at the root of the project, with the contracts in
  /// `lib/trama/contracts/` and the screens in `lib/trama/screens/`.
  single('One package');

  const Layout(this.label);

  /// How the question of `trama create` shows it.
  final String label;
}

/// The CI file `trama create` writes.
enum Ci {
  /// `.github/workflows/trama.yml`.
  github('GitHub Actions'),

  /// `.gitlab-ci.yml`.
  gitlab('GitLab CI'),

  /// No CI file.
  none('None');

  const Ci(this.label);

  /// How the question of `trama create` shows it.
  final String label;
}

/// Dart reserved words, which cannot name a package.
final _reserved = {
  ...'abstract as assert async await base break case catch class const '
          'continue covariant default deferred do dynamic else enum export '
          'extends extension external factory false final finally for '
          'function get hide if implements import in interface is late '
          'library mixin new null of on operator part required rethrow '
          'return sealed set show static super switch sync this throw true '
          'try type typedef var void when while with yield'
      .split(' '),
};

/// Packages a project cannot be named after: it depends on them.
const _taken = {
  'flutter',
  'flutter_test',
  'material_ui',
  'test',
  'trama',
  'trama_cli',
  'trama_components',
  'trama_core',
  'trama_flutter',
  'trama_lint',
};

/// Why [name] cannot name a project, or `null` when it can: a Dart package
/// name (lowercase letters, digits and `_`, starting with a letter) that
/// is not a reserved word nor a package the project depends on.
String? invalidProjectName(String name) {
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name)) {
    return '"$name" is not a valid package name: use lowercase letters, '
        'digits and _, starting with a letter';
  }
  if (_reserved.contains(name)) return '"$name" is a reserved word of Dart';
  if (_taken.contains(name)) {
    return '"$name" is the name of a package the project depends on';
  }
  return null;
}

/// What `trama create` generates: the name and the answers.
final class Project {
  /// The project [name] with these choices. [localPackages] is the
  /// `packages` folder of a clone of the trama repository: the project
  /// then takes the trama packages from it (for the tests of trama, before
  /// they are on pub.dev).
  const Project({
    required this.name,
    required this.layout,
    required this.ci,
    this.sample = false,
    this.skills = false,
    this.publish,
    this.localPackages,
  });

  /// The package name of the app, and the namespace of its screens.
  final String name;

  /// The layout.
  final Layout layout;

  /// The CI file.
  final Ci ci;

  /// Whether `--sample shop` adds the mini store.
  final bool sample;

  /// Whether `--skills` adds the skills for AI agents to
  /// [skillsFolder].
  final bool skills;

  /// Where `--publish` publishes the screens: it adds
  /// `scripts/trama_publish.sh` and, with a CI, a job that publishes on the
  /// main branch. `null` without the option.
  final Publish? publish;

  /// Where the trama packages come from instead of pub.dev, or `null`.
  final String? localPackages;

  /// Whether the project has three packages.
  bool get three => layout == Layout.three;

  /// The namespace of the screens: the name of the project.
  String get namespace => name;

  /// The name in lowerCamelCase: the namespace of the components, actions
  /// and services (`myShop.badge`) and the start of their constants
  /// (`myShopBadge`).
  String get prefix {
    final words = name.split('_').where((word) => word.isNotEmpty).toList();
    return [
      words.first,
      for (final word in words.skip(1))
        '${word[0].toUpperCase()}${word.substring(1)}',
    ].join();
  }

  /// The name in UpperCamelCase, for classes (`MyShopBadge`).
  String get pascal => '${prefix[0].toUpperCase()}${prefix.substring(1)}';

  /// The constraint of the trama packages: the version of this CLI.
  String get trama => '^$packageVersion';

  /// The folder of the Flutter app, relative to the root of the project
  /// (`.` for the root itself).
  String get appDir => three ? 'app' : '.';

  /// The folder of the package with the screens.
  String get screensDir => three ? 'screens' : '.';

  /// The folder of the exported screens, relative to [screensDir].
  String get assetsFromScreens =>
      three ? '../app/assets/trama' : 'assets/trama';

  /// The folder of the capabilities files, relative to [screensDir].
  String get capabilitiesFromScreens =>
      three ? '../app/capabilities' : 'capabilities';

  /// The package of the contracts (`shop_contracts`, or the app).
  String get contractsPackage => three ? '${name}_contracts' : name;

  /// The URI of the folder of the contract libraries, as
  /// `package:shop_contracts`.
  String get contractsUri =>
      three ? 'package:${name}_contracts' : 'package:$name/trama/contracts';

  /// The URI of the folder of the screens, as `package:shop_screens/screens`.
  String get screensUri =>
      three ? 'package:${name}_screens/screens' : 'package:$name/trama/screens';

  /// The path of a contract library, relative to the root of the project.
  String contract(String file) =>
      three ? 'contracts/lib/$file' : 'lib/trama/contracts/$file';

  /// The path of a screen, relative to the root of the project.
  String screen(String file) =>
      three ? 'screens/lib/screens/$file' : 'lib/trama/screens/$file';

  /// The path of a file of the app, relative to the root of the project.
  String app(String path) => three ? 'app/$path' : path;

  /// [template] with the placeholders of the sample filled for this
  /// project.
  String fill(String template) => template
      .replaceAll('{{contracts}}', contractsUri)
      .replaceAll('{{ns}}', namespace)
      .replaceAll('{{prefix}}', prefix)
      .replaceAll('{{Prefix}}', pascal);
}

/// Where `--skills` puts the skills for AI agents, relative to the root of
/// the project: the folder Claude Code loads skills from; other agents
/// that read `SKILL.md` folders load them after a copy.
const skillsFolder = '.claude/skills';

/// The files of [project], by path relative to its root (with `/`),
/// written over what `flutter create --empty` made.
Map<String, String> projectFiles(Project project) {
  final p = project;
  final files = <String, String>{
    if (p.three) ...{
      'pubspec.yaml': workspacePubspec(p),
      'analysis_options.yaml': rootAnalysisOptions(p),
      '.gitignore': workspaceGitignore,
      'contracts/pubspec.yaml': contractsPubspec(p),
      'contracts/analysis_options.yaml': memberAnalysisOptions,
      'screens/pubspec.yaml': screensPubspec(p),
      'screens/analysis_options.yaml': memberAnalysisOptions,
      'screens/lib/catalog.dart': catalogFile(p),
      'screens/test/home_test.dart': homeTest(p),
      'app/pubspec.yaml': appPubspec(p),
      'app/analysis_options.yaml': appAnalysisOptions,
    } else ...{
      'pubspec.yaml': singlePubspec(p),
      'analysis_options.yaml': rootAnalysisOptions(p),
      'lib/trama/catalog.dart': catalogFile(p),
      'test/home_test.dart': homeTest(p),
    },
    'README.md': readme(p),
    p.contract('contracts.dart'): contractsFile(p),
    p.contract('widgets.dart'): widgetsFile(p),
    p.screen('home.dart'): homeScreen(p),
    p.app('lib/main.dart'): p.sample ? sampleMain(p) : mainFile(p),
    p.app('lib/trama/host.dart'): hostFile(p),
    p.app('lib/trama/badge.dart'): badgeFile(p),
    p.app('lib/trama/toast.dart'): toastFile(p),
    if (p.ci == Ci.github) '.github/workflows/trama.yml': githubWorkflow(p),
    if (p.ci == Ci.gitlab) '.gitlab-ci.yml': gitlabCi(p),
    if (p.localPackages case final packages?)
      'pubspec_overrides.yaml': localOverrides(packages),
  };
  if (p.sample) {
    for (final MapEntry(:key, :value) in sampleScreens.entries) {
      files[p.screen(key)] = p.fill(value);
    }
    for (final MapEntry(:key, :value) in sampleApp.entries) {
      var text = p.fill(value);
      if (key == 'api.dart') text = '$text\n${p.fill(sampleAuthHeader)}';
      files[p.app('lib/sample/$key')] = text;
    }
  }
  if (p.publish != null) files[publishScriptPath] = publishScript(p);
  if (p.skills) {
    for (final MapEntry(:key, :value) in tramaSkills.entries) {
      // The README of the folder explains the skills to whoever copies
      // them; inside the project each skill stands alone.
      if (key.contains('/')) files['$skillsFolder/$key'] = value;
    }
  }
  return files;
}
