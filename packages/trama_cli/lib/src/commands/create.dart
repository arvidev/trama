import 'dart:io';

import 'package:path/path.dart' as p;

import '../context.dart';
import '../create/project.dart';
import '../create/publish.dart';
import '../package_files.dart';
import 'command.dart';
import 'export.dart';

const _options = '''
  --layout three|single   three packages (app, contracts, screens) or one
  --ci github|gitlab|none the CI file to write''';

/// `trama create <name>`: a new Flutter project whose screens are written
/// with trama, ready to run.
final class CreateCommand extends TramaCommand {
  /// The command over [context].
  CreateCommand(super.context) {
    argParser
      ..addOption(
        'layout',
        allowed: ['three', 'single'],
        allowedHelp: {
          'three': 'app, contracts and screens in a pub workspace',
          'single':
              'one package, with lib/trama/contracts and '
              'lib/trama/screens',
        },
        help: 'The layout of the project (asked when missing).',
      )
      ..addOption(
        'ci',
        allowed: ['github', 'gitlab', 'none'],
        help: 'The CI file to write (asked when missing).',
      )
      ..addOption(
        'org',
        valueHelp: 'com.example',
        help: 'The organization of the app, as flutter create --org.',
      )
      ..addOption(
        'platforms',
        valueHelp: 'ios,android,...',
        help:
            'The platforms of the app, as flutter create --platforms '
            '(default: those of flutter create).',
      )
      ..addOption(
        'sample',
        allowed: ['shop'],
        help:
            'Adds a sample: shop is a catalog with a fake API, a product '
            'screen, a form with an exit guard and trama fragments in a '
            'Flutter page.',
      )
      ..addOption(
        'publish',
        allowed: [for (final value in Publish.values) value.name],
        allowedHelp: {
          for (final value in Publish.values) value.name: value.help,
        },
        help:
            'Adds scripts/trama_publish.sh, which publishes the exported '
            'screens (files first, the manifest last) and rolls them back, '
            'and, with --ci, a job that publishes on the main branch. A '
            'starting point for usability tests: review and adapt it.',
      )
      ..addFlag(
        'skills',
        negatable: false,
        help:
            'Adds the skills for AI agents that write trama screens to '
            '$skillsFolder (the DSL, actions and services, forms, lists, '
            'hybrid pages, testing and trama mcp).',
      )
      // The trama packages from a clone of the repository instead of
      // pub.dev, for the tests of trama (see CONTRIBUTING.md).
      ..addOption('local-packages', hide: true);
  }

  @override
  String get name => 'create';

  @override
  String get description =>
      'Creates a Flutter project whose screens are written with trama.';

  @override
  String get invocation => 'trama create <name> [options]';

  @override
  Future<int> run() async {
    final results = argResults!;
    if (results.rest.length != 1) {
      usageException('trama create takes the folder of the project');
    }
    final local = results.option('local-packages');
    return createProject(
      context,
      results.rest.single,
      layout: switch (results.option('layout')) {
        final String value => Layout.values.byName(value),
        null => null,
      },
      ci: switch (results.option('ci')) {
        final String value => Ci.values.byName(value),
        null => null,
      },
      org: results.option('org'),
      platforms: results.option('platforms'),
      sample: results.option('sample') != null,
      skills: results.flag('skills'),
      publish: switch (results.option('publish')) {
        final String value => Publish.values.byName(value),
        null => null,
      },
      localPackages: local == null ? null : context.resolve(local),
    );
  }
}

/// Creates the project in [folder] (relative to the working directory),
/// named after its last segment. [layout] and [ci] are asked on an
/// interactive terminal when `null`; without one, that is a usage error.
/// Returns 0 when the project is ready, 1 when a step failed and 64 on a
/// usage error.
Future<int> createProject(
  CliContext context,
  String folder, {
  Layout? layout,
  Ci? ci,
  String? org,
  String? platforms,
  bool sample = false,
  bool skills = false,
  Publish? publish,
  String? localPackages,
}) async {
  int usage(String message) {
    context.err.writeln('trama: $message');
    return 64;
  }

  final root = context.resolve(folder);
  final name = p.basename(root);
  if (invalidProjectName(name) case final problem?) return usage(problem);
  final directory = Directory(root);
  if (directory.existsSync() && directory.listSync().isNotEmpty) {
    return usage('$folder already exists and is not empty');
  }
  if (layout == null || ci == null) {
    if (!context.hasTerminal) {
      return usage(
        'the layout and the CI are asked only on an interactive terminal; '
        'pass them:\n$_options',
      );
    }
    layout ??= _ask(context, 'Project layout', Layout.values, (l) => l.label);
    if (layout == null) return usage('no answer; pass them:\n$_options');
    ci ??= _ask(context, 'CI', Ci.values, (c) => c.label);
    if (ci == null) return usage('no answer; pass them:\n$_options');
  }

  final project = Project(
    name: name,
    layout: layout,
    ci: ci,
    sample: sample,
    skills: skills,
    publish: publish,
    localPackages: localPackages,
  );
  // The templates and the skills are files of trama_cli: read them before
  // anything is created.
  final Map<String, String> files;
  try {
    files = projectFiles(project);
  } on PackageFilesError catch (error) {
    context.err.writeln(error);
    return 1;
  }
  context.out.writeln(
    'trama: creating $name (${layout.label.toLowerCase()}, '
    '${ci.label}${sample ? ', shop sample' : ''}'
    '${skills ? ', skills for AI agents' : ''}'
    '${publish == null ? '' : ', publish to ${publish.label}'})',
  );
  directory.createSync(recursive: true);
  final app = project.three ? p.join(root, 'app') : root;

  if (!await _step(context, 'flutter create', context.flutter, [
    'create',
    '--empty',
    '--no-pub',
    '--project-name',
    name,
    if (org != null) ...['--org', org],
    if (platforms != null) ...['--platforms', platforms],
    app,
  ], root)) {
    return 1;
  }
  if (project.three) {
    // A member of a workspace has no lock of its own, and the README is the
    // one at the root.
    for (final file in ['pubspec.lock', 'README.md']) {
      final created = File(p.join(app, file));
      if (created.existsSync()) created.deleteSync();
    }
  }
  for (final MapEntry(key: path, value: text) in files.entries) {
    File(p.joinAll([root, ...path.split('/')]))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(text);
  }

  _allowNetworkInDebug(app);

  // The templates are formatted for a short name; a longer one moves
  // lines past the page width.
  if (!await _step(context, 'dart format', context.dart, [
    'format',
    '.',
  ], root)) {
    return 1;
  }

  if (!await _step(context, 'flutter pub get', context.flutter, [
    'pub',
    'get',
  ], root)) {
    return 1;
  }

  context.out.writeln('trama: exporting the screens');
  final export = await exportOnce(
    context.at(p.join(root, project.screensDir)),
    ['--out', project.assetsFromScreens],
    capture: true,
  );
  if (export.exitCode != 0) {
    context.err
      ..write(export.stdout)
      ..write(export.stderr)
      ..writeln(
        'trama: the first export failed with exit code ${export.exitCode}',
      );
    return 1;
  }

  final relative = p.relative(root, from: context.workingDirectory);
  context.out
    ..writeln()
    ..writeln('Created $name. Run the app:')
    ..writeln('  cd $relative')
    ..writeln('  dart run trama_cli:trama dev')
    ..writeln()
    ..writeln(
      'Then edit ${project.screen('home.dart')} and save: the app shows '
      'the change.',
    );
  if (skills) {
    context.out.writeln(
      'The skills for AI agents are in $skillsFolder; trama doctor shows '
      'how to register trama mcp, the tools that go with them.',
    );
  }
  final infrastructure = [
    if (ci != Ci.none) 'The CI file',
    if (publish != null) publishScriptPath,
  ];
  if (infrastructure.isNotEmpty) {
    context.out.writeln(
      '${infrastructure.join(' and ')}: a starting point for usability '
      'tests, not a production setup. Review and adapt them; see "Before '
      'you rely on it" in README.md.',
    );
  }
  return 0;
}

/// Lets the debug build of the app of [app] reach the server of `trama
/// dev`, a plain HTTP server, on the platforms `flutter create` generated:
///
/// - macOS: `flutter create` gives the debug build the entitlement to
///   listen (`network.server`), not the one to connect (`network.client`).
/// - Android: since Android 9 cleartext HTTP is blocked unless the app
///   allows it; only `android/app/src/debug/AndroidManifest.xml` does,
///   never the main or profile manifests.
void _allowNetworkInDebug(String app) {
  final entitlements = File(
    p.join(app, 'macos', 'Runner', 'DebugProfile.entitlements'),
  );
  if (entitlements.existsSync()) {
    const key = '<key>com.apple.security.network.client</key>';
    final text = entitlements.readAsStringSync();
    if (!text.contains(key) && text.contains('</dict>')) {
      entitlements.writeAsStringSync(
        text.replaceFirst('</dict>', '\t$key\n\t<true/>\n</dict>'),
      );
    }
  }

  final manifest = File(
    p.join(app, 'android', 'app', 'src', 'debug', 'AndroidManifest.xml'),
  );
  if (manifest.existsSync()) {
    const attribute = 'android:usesCleartextTraffic="true"';
    final text = manifest.readAsStringSync();
    if (!text.contains('usesCleartextTraffic')) {
      final application = RegExp(r'<application\b').firstMatch(text);
      if (application != null) {
        manifest.writeAsStringSync(
          text.replaceRange(
            application.start,
            application.end,
            '<application $attribute',
          ),
        );
      } else if (text.contains('</manifest>')) {
        // The debug manifest of flutter create has no <application>; the
        // build merges this one into the application of the main manifest.
        manifest.writeAsStringSync(
          text.replaceFirst(
            '</manifest>',
            '    <!-- trama dev serves the screens over plain HTTP. -->\n'
                '    <application $attribute/>\n'
                '</manifest>',
          ),
        );
      }
    }
  }
}

/// Asks [question] with numbered [options] until the answer is one of
/// them; Enter takes the first. `null` when the input ends.
T? _ask<T>(
  CliContext context,
  String question,
  List<T> options,
  String Function(T) label,
) {
  context.out.writeln('? $question');
  for (var i = 0; i < options.length; i++) {
    context.out.writeln('  ${i + 1}) ${label(options[i])}');
  }
  while (true) {
    context.out.write('Choose 1-${options.length} [1]: ');
    final line = context.readLine();
    if (line == null) return null;
    final answer = line.trim();
    if (answer.isEmpty) return options.first;
    final index = int.tryParse(answer);
    if (index != null && index >= 1 && index <= options.length) {
      return options[index - 1];
    }
  }
}

/// Runs [executable] with [arguments] in [directory], quietly; on failure,
/// prints its output and says which [step] failed.
Future<bool> _step(
  CliContext context,
  String step,
  String executable,
  List<String> arguments,
  String directory,
) async {
  context.out.writeln('trama: $step');
  final ProcessOutcome run;
  try {
    run = await context.runProcess(
      executable,
      arguments,
      workingDirectory: directory,
      capture: true,
    );
  } on ProcessException catch (error) {
    context.err.writeln(
      'trama: could not run $executable: ${error.message}; put Flutter on '
      'the PATH (trama doctor)',
    );
    return false;
  }
  if (run.exitCode == 0) return true;
  context.err
    ..write(run.stdout)
    ..write(run.stderr)
    ..writeln('trama: $step failed with exit code ${run.exitCode}');
  return false;
}
