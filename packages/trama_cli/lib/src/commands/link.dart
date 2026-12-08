import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../dependencies.dart';
import '../pubspec.dart';
import '../scan.dart';
import 'command.dart';

/// The first line of `lib/main_dev.dart`: what [UnlinkCommand] removes.
const mainDevMarker = '// Written by `trama link`';

const _begin = '  # trama link: begin';
const _end = '  # trama link: end';

/// `trama link [<base_sdui>]`: links a base_sdui to the Flutter app of the
/// current folder, in debug and out of git, so the app shows every saved
/// screen after a hot reload, with no `trama dev` server.
final class LinkCommand extends TramaCommand {
  /// The command over [context].
  LinkCommand(super.context);

  @override
  String get name => 'link';

  @override
  String get description =>
      'Links a base_sdui to the Flutter app of this folder, in debug and out '
      'of git: lib/main_dev.dart and, when the app cannot import it yet, a '
      'pubspec_overrides.yaml.';

  @override
  String get invocation => 'trama link [<base_sdui folder>]';

  @override
  final ArgParser argParser = ArgParser();

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length > 1) {
      context.err.writeln('trama: link takes one folder, the base_sdui');
      return 64;
    }
    return runLink(context, rest.isEmpty ? null : rest.single);
  }
}

/// `trama unlink`: undoes [LinkCommand].
final class UnlinkCommand extends TramaCommand {
  /// The command over [context].
  UnlinkCommand(super.context);

  @override
  String get name => 'unlink';

  @override
  String get description =>
      'Undoes trama link: removes lib/main_dev.dart and the override it '
      'added to pubspec_overrides.yaml.';

  @override
  final ArgParser argParser = ArgParser();

  @override
  Future<int> run() => runUnlink(context);
}

/// Links the base_sdui at [folder] (relative to the app; the app itself
/// when it declares a `TramaScreens`, as a single package) to the Flutter
/// app of [CliContext.workingDirectory]:
///
/// 1. when the app cannot import the base_sdui yet (it is not a member of
///    the same pub workspace), adds it to the `dependency_overrides` of
///    the `pubspec_overrides.yaml` of the app (or of its workspace), out of
///    git, and runs `flutter pub get`;
/// 2. writes `lib/main_dev.dart`, out of git, which calls `TramaDev.link`
///    with its `TramaScreens` and then the `main` of `lib/main.dart`;
/// 3. adds both files to the `.gitignore` of the app.
///
/// Returns 0, or 64 with what is missing.
Future<int> runLink(CliContext context, String? folder) async {
  final app = context.workingDirectory;
  final Pubspec? appPubspec;
  try {
    appPubspec = Pubspec.read(app);
  } on FormatException catch (error) {
    context.err.writeln('trama: ${error.message}');
    return 64;
  }
  if (appPubspec == null || !appPubspec.flutter) {
    context.err.writeln(
      'trama: run trama link in the folder of the Flutter app (the '
      'base_app), with the folder of the base_sdui: trama link ../base_sdui',
    );
    return 64;
  }
  if (!File(p.join(app, 'lib', 'main.dart')).existsSync()) {
    context.err.writeln(
      'trama: lib/main.dart not found in $app; lib/main_dev.dart calls its '
      'main after linking the screens',
    );
    return 64;
  }

  final sdui = folder == null ? app : context.resolve(folder);
  final Pubspec? sduiPubspec;
  try {
    sduiPubspec = Pubspec.read(sdui);
  } on FormatException catch (error) {
    context.err.writeln('trama: ${error.message}');
    return 64;
  }
  final entry = sduiPubspec == null ? null : scanPackage(sdui).entry;
  if (sduiPubspec == null || entry == null || !entry.isImportable) {
    context.err.writeln(
      folder == null
          ? 'trama: pass the folder of the base_sdui: trama link ../base_sdui'
          : 'trama: no TramaScreens in ${p.join(sdui, 'lib')}; trama link '
                'needs the class that lists every module of the base_sdui '
                '(final class AcmeScreens extends TramaScreens), public and '
                'in a library of lib/',
    );
    return 64;
  }

  final package = sduiPubspec.name;
  final samePackage = p.equals(sdui, app);
  if (!samePackage) {
    final known = packageFolders(app)?[package];
    if (known == null || !p.equals(known, sdui)) {
      final added = await _addOverride(context, app, package, sdui);
      if (added != 0) return added;
    }
  }

  final mainDev = File(p.join(app, 'lib', 'main_dev.dart'));
  if (mainDev.existsSync() &&
      !mainDev.readAsStringSync().startsWith(mainDevMarker)) {
    context.err.writeln(
      'trama: lib/main_dev.dart exists and trama link did not write it; '
      'rename it and run trama link again',
    );
    return 64;
  }
  final library = 'package:$package/${entry.library!.substring(4)}';
  final basic = sduiPubspec.dependencies.contains('trama');
  mainDev.writeAsStringSync('''
$mainDevMarker; out of git. `trama unlink` removes it.
//
// Links the base_sdui $package to the app in debug: run
// `flutter run -t lib/main_dev.dart` (or the launch configuration of your
// IDE with this target), and every saved screen shows up after the hot
// reload. Release builds start from lib/main.dart, which never imports it.
// ignore_for_file: trama_lint/app_imports_sdui, depend_on_referenced_packages
import '$library';
${basic ? "import 'package:trama/trama.dart' show basicCatalog;\n" : ''}import 'package:trama_flutter/trama_flutter.dart';

import 'main.dart' as app;

Future<void> main() async {
  TramaDev.link(${entry.name}.new${basic ? ', base: basicCatalog' : ''});
  await Future<void>.sync(app.main);
}
''');
  _ignore(app, '/lib/main_dev.dart');

  context.out
    ..writeln('trama: linked $package (${entry.name}) to ${appPubspec.name}.')
    ..writeln(
      'trama: run flutter run -t lib/main_dev.dart; each saved screen shows '
      'up after the hot reload. trama unlink undoes it.',
    );
  return 0;
}

/// Undoes [runLink] in the Flutter app of [CliContext.workingDirectory].
Future<int> runUnlink(CliContext context) async {
  final app = context.workingDirectory;
  var changed = false;
  final mainDev = File(p.join(app, 'lib', 'main_dev.dart'));
  if (mainDev.existsSync() &&
      mainDev.readAsStringSync().startsWith(mainDevMarker)) {
    mainDev.deleteSync();
    changed = true;
  }
  final overrides = File(
    p.join(_resolutionRoot(app), 'pubspec_overrides.yaml'),
  );
  if (overrides.existsSync()) {
    final text = overrides.readAsStringSync();
    final start = text.indexOf(_begin);
    final end = text.indexOf(_end);
    if (start >= 0 && end > start) {
      final rest =
          text.substring(0, start) + text.substring(end + _end.length + 1);
      if (rest.trim() == 'dependency_overrides:') {
        overrides.deleteSync();
      } else {
        overrides.writeAsStringSync(rest);
      }
      changed = true;
      final get = await context.runProcess(context.flutter, [
        'pub',
        'get',
      ], workingDirectory: app);
      if (get.exitCode != 0) {
        context.err.writeln('trama: flutter pub get failed; run it again');
        return get.exitCode;
      }
    }
  }
  context.out.writeln(
    changed ? 'trama: unlinked.' : 'trama: nothing linked here.',
  );
  return 0;
}

/// Adds [package] at [folder] to the `dependency_overrides` of the
/// `pubspec_overrides.yaml` that resolves [app], between the markers
/// [runUnlink] looks for, and runs `flutter pub get`.
Future<int> _addOverride(
  CliContext context,
  String app,
  String package,
  String folder,
) async {
  final root = _resolutionRoot(app);
  final file = File(p.join(root, 'pubspec_overrides.yaml'));
  ProcessOutcome tracked;
  try {
    tracked = await context.runProcess(
      'git',
      ['ls-files', '--error-unmatch', 'pubspec_overrides.yaml'],
      workingDirectory: root,
      capture: true,
    );
  } on ProcessException {
    tracked = const ProcessOutcome(1); // No git: nothing is tracked.
  }
  if (tracked.exitCode == 0) {
    context.err.writeln(
      'trama: ${file.path} is in git, so the link would be committed; '
      'move its overrides elsewhere (or out of git) and run trama link again',
    );
    return 64;
  }
  final relative = p.split(p.relative(folder, from: root)).join('/');
  final block = '$_begin\n  $package:\n    path: $relative\n$_end\n';
  if (!file.existsSync()) {
    file.writeAsStringSync('dependency_overrides:\n$block');
  } else {
    final text = file.readAsStringSync();
    if (text.contains(_begin)) {
      context.err.writeln(
        'trama: ${file.path} already links a base_sdui; run trama unlink '
        'first',
      );
      return 64;
    }
    final match = RegExp(
      r'^dependency_overrides:[ \t]*\n',
      multiLine: true,
    ).firstMatch(text);
    file.writeAsStringSync(
      match == null
          ? '${text.endsWith('\n') || text.isEmpty ? text : '$text\n'}'
                'dependency_overrides:\n$block'
          : text.replaceRange(match.end, match.end, block),
    );
  }
  _ignore(root, '/pubspec_overrides.yaml');
  final get = await context.runProcess(context.flutter, [
    'pub',
    'get',
  ], workingDirectory: app);
  if (get.exitCode != 0) {
    context.err.writeln(
      'trama: flutter pub get failed with the base_sdui linked; check that '
      'the app and the base_sdui accept the same contracts version',
    );
    return get.exitCode;
  }
  return 0;
}

/// The folder whose `pubspec_overrides.yaml` resolves [app]: the root of
/// its pub workspace, or [app] itself.
String _resolutionRoot(String app) {
  final pubspec = File(p.join(app, 'pubspec.yaml'));
  if (!pubspec.existsSync() ||
      !RegExp(
        r'^resolution:\s*workspace\s*$',
        multiLine: true,
      ).hasMatch(pubspec.readAsStringSync())) {
    return app;
  }
  for (var folder = p.dirname(app); ; folder = p.dirname(folder)) {
    final candidate = File(p.join(folder, 'pubspec.yaml'));
    if (candidate.existsSync() &&
        RegExp(
          r'^workspace:',
          multiLine: true,
        ).hasMatch(candidate.readAsStringSync())) {
      return folder;
    }
    if (p.dirname(folder) == folder) return app;
  }
}

/// Adds [entry] to the `.gitignore` of [folder] when it is not there.
void _ignore(String folder, String entry) {
  final file = File(p.join(folder, '.gitignore'));
  final text = file.existsSync() ? file.readAsStringSync() : '';
  if (text.split('\n').any((line) => line.trim() == entry)) return;
  file.writeAsStringSync(
    '${text.isEmpty || text.endsWith('\n') ? text : '$text\n'}'
    '# trama link: debug only, never in git\n$entry\n',
  );
}
