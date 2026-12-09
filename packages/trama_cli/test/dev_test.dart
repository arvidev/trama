@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/commands/dev.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/dev/project.dart';
import 'package:trama_core/trama.dart' show Manifest;

import 'support.dart';

/// A Flutter app at [root] (its pubspec only: `flutter run` is played).
void _app(String root, [String extra = '']) {
  Directory(root).createSync(recursive: true);
  File(p.join(root, 'pubspec.yaml')).writeAsStringSync(
    'name: app\ndependencies:\n  flutter:\n    sdk: flutter\n$extra',
  );
}

/// A module in [file] of the package at [root], as `trama dev` finds it.
void _module(String root, [String file = 'lib/module.dart']) =>
    File(p.join(root, file))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'final class AModule extends TramaModule {\n'
        "  String get namespace => 'a';\n"
        '  List<Screen> get screens => [];\n'
        '}\n',
      );

/// A screens package at [root] (no export): a module in any folder of
/// `lib/`.
void _screens(String root, {String name = 'screens', String paths = ''}) {
  _module(root, 'lib/features/a/module.dart');
  File(
    p.join(root, 'pubspec.yaml'),
  ).writeAsStringSync('name: $name\ndependencies:\n$paths');
}

/// The events of `/events` at [url], one `(event, data)` at a time.
final class _Events {
  _Events(String url) {
    unawaited(_open(url));
  }

  final HttpClient _client = HttpClient();
  final List<(String, Map<String, Object?>)> _ready = [];
  final List<Completer<(String, Map<String, Object?>)>> _waiting = [];

  Future<void> _open(String url) async {
    final request = await _client.getUrl(Uri.parse('$url/events'));
    final response = await request.close();
    var name = '';
    response.transform(utf8.decoder).transform(const LineSplitter()).listen((
      line,
    ) {
      if (line.startsWith('event: ')) name = line.substring(7);
      if (!line.startsWith('data: ')) return;
      final event = (
        name,
        jsonDecode(line.substring(6)) as Map<String, Object?>,
      );
      if (_waiting.isNotEmpty) {
        _waiting.removeAt(0).complete(event);
      } else {
        _ready.add(event);
      }
    }, onError: (Object _) {});
  }

  Future<(String, Map<String, Object?>)> next() {
    if (_ready.isNotEmpty) return Future.value(_ready.removeAt(0));
    final completer = Completer<(String, Map<String, Object?>)>();
    _waiting.add(completer);
    return completer.future.timeout(const Duration(seconds: 60));
  }

  void close() => _client.close(force: true);
}

Future<List<int>> _get(String url) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(Uri.parse(url))).close();
    expect(response.statusCode, 200, reason: url);
    return [...await response.expand((chunk) => chunk).toList()];
  } finally {
    client.close();
  }
}

/// `flutter run`, played: it ends when the test says.
final class _FakeProcess implements Process {
  final Completer<int> _exit = Completer();

  void exit(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
  }

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    exit(-15);
    return true;
  }

  @override
  int get pid => 0;

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => const Stream.empty();
}

void main() {
  group('DevProject.find', () {
    test('three packages from the root, from app/ and from screens/', () {
      final root = temporary('trama_dev_three').path;
      _app(p.join(root, 'app'));
      _screens(
        p.join(root, 'screens'),
        paths: '  contracts:\n    path: ../contracts\n',
      );
      Directory(p.join(root, 'contracts', 'lib')).createSync(recursive: true);
      for (final from in [root, p.join(root, 'app'), p.join(root, 'screens')]) {
        final project = DevProject.find(from);
        expect(project.app, p.join(root, 'app'), reason: from);
        expect(project.assets, p.join(root, 'app', 'assets', 'trama'));
        final screens = project.screens.single;
        expect(screens.root, p.join(root, 'screens'));
        expect(screens.name, 'screens');
        expect(screens.watched, [
          p.join(root, 'screens', 'lib'),
          p.join(root, 'contracts', 'lib'),
        ]);
      }
    });

    test('one package, and an app with screens packages inside', () {
      final single = temporary('trama_dev_single').path;
      _app(single);
      _module(single, 'lib/anywhere/shop_module.dart');
      final project = DevProject.find(single);
      expect(project.app, single);
      expect(project.screens.single.root, single);
      expect(project.screens.single.watched, [p.join(single, 'lib')]);

      final example = temporary('trama_dev_example').path;
      _app(example);
      _screens(p.join(example, 'screens_promo'), name: 'promo');
      _screens(p.join(example, 'screens'), name: 'shop');
      // A folder without a module is no screens package.
      File(p.join(example, 'other', 'pubspec.yaml'))
        ..createSync(recursive: true)
        ..writeAsStringSync('name: other\n');
      Directory(p.join(example, 'lib')).createSync();
      expect(
        [for (final screens in DevProject.find(example).screens) screens.name],
        ['shop', 'promo'],
      );
    });

    test('an app with a base_sdui inside exports only the base_sdui, not '
        'the micro_sdui it lists (examples/micro_sdui)', () {
      final example = p.join(repositoryRoot, 'examples', 'micro_sdui');
      final project = DevProject.find(example);
      expect(project.app, example);
      final screens = project.screens.single;
      expect(screens.name, 'base_sdui');
      expect(
        screens.watched,
        containsAll([
          p.join(example, 'base_sdui', 'lib'),
          p.join(example, 'profile', 'lib'),
          p.join(example, 'wallet', 'lib'),
        ]),
      );
    });

    test('nothing to run: a FormatException, and trama dev exits 64', () async {
      final empty = temporary('trama_dev_empty').path;
      expect(() => DevProject.find(empty), throwsFormatException);
      final run = await runInProcess(empty, ['dev']);
      expect(run.exitCode, 64);
      expect(run.err, contains('no trama project here'));
    });
  });

  test('trama dev --no-run: exports with source maps and serves, never '
      'runs flutter, and stops when asked', () async {
    final root = temporary('trama_dev_no_run').path;
    final app = p.join(root, 'app');
    _app(app);
    await prepareScreens('screens_ok', p.join(root, 'screens'));
    final assets = p.join(app, 'assets', 'trama', 'ok');

    final system = CliContext.system();
    final flutterCalls = <List<String>>[];
    Future<ProcessOutcome> runProcess(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
      Map<String, String> environment = const {},
      bool capture = false,
    }) async {
      if (executable == system.flutter) {
        flutterCalls.add(arguments);
        return const ProcessOutcome(0, stdout: '[]');
      }
      return system.runProcess(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        capture: capture,
      );
    }

    Future<Process> startProcess(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
    }) async {
      fail('--no-run started $executable $arguments');
    }

    final out = StringBuffer();
    final stop = Completer<void>();
    final dev = runDev(
      CliContext(
        workingDirectory: root,
        environment: const {},
        out: out,
        err: StringBuffer(),
        runProcess: runProcess,
        startProcess: startProcess,
        dart: system.dart,
        flutter: system.flutter,
      ),
      port: 0,
      runApp: false,
      stop: stop.future,
    );

    final end = DateTime.now().add(const Duration(seconds: 90));
    while (!out.toString().contains('--no-run')) {
      if (DateTime.now().isAfter(end)) fail('never served:\n$out');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final url = RegExp(
      r'TRAMA_DEV_URL=(http://localhost:\d+)',
    ).firstMatch(out.toString())!.group(1)!;
    final manifest = Manifest.parse(
      utf8.decode(await _get('$url/ok/manifest.json')),
    );
    expect(manifest.screens, isNotEmpty);
    // The source maps the VS Code extension reads sit next to the files.
    expect(
      Directory(p.join(assets, 'files'))
          .listSync()
          .where((f) => f.path.endsWith('.map.json')),
      isNotEmpty,
    );
    expect(flutterCalls, isEmpty);

    stop.complete();
    expect(await dev.timeout(const Duration(seconds: 30)), 0);
  });

  test('trama dev: exports, serves, tells the app about a change and an '
      'error, runs flutter run and cleans up', () async {
    final root = temporary('trama_dev_run').path;
    final app = p.join(root, 'app');
    _app(app);
    final screens = await prepareScreens(
      'screens_ok',
      p.join(root, 'screens'),
    );
    final assets = p.join(app, 'assets', 'trama', 'ok');

    final system = CliContext.system();
    final calls = <List<String>>[];
    Future<ProcessOutcome> runProcess(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
      Map<String, String> environment = const {},
      bool capture = false,
    }) async {
      calls.add([executable, ...arguments]);
      if (executable == system.flutter) {
        return const ProcessOutcome(0, stdout: '[]');
      }
      return system.runProcess(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        capture: capture,
      );
    }

    final flutterRun = Completer<List<String>>();
    final flutter = _FakeProcess();
    Future<Process> startProcess(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
    }) async {
      expect(executable, system.flutter);
      expect(workingDirectory, app);
      flutterRun.complete(arguments);
      return flutter;
    }

    final out = StringBuffer();
    final err = StringBuffer();
    final dev = runDev(
      CliContext(
        workingDirectory: root,
        environment: const {},
        out: out,
        err: err,
        runProcess: runProcess,
        startProcess: startProcess,
        dart: system.dart,
        flutter: system.flutter,
      ),
      port: 0,
      flutterArgs: ['-d', 'web-server'],
    );

    final arguments = await flutterRun.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () => fail('flutter run never started:\n$out\n$err'),
    );
    final define = arguments.firstWhere(
      (arg) => arg.startsWith('--dart-define=TRAMA_DEV_URL='),
    );
    final url = define.substring('--dart-define=TRAMA_DEV_URL='.length);
    expect(url, matches(RegExp(r'^http://localhost:\d+$')));
    expect(arguments, [
      'run',
      define,
      '--vmservice-out-file=${p.join(app, '.dart_tool', 'trama', 'vm_service_uri')}',
      '-d',
      'web-server',
    ]);
    expect(File(p.join(assets, 'manifest.json')).existsSync(), isTrue);
    expect(out.toString(), contains('trama: serving'));

    final events = _Events(url);
    addTearDown(events.close);
    final (ready, readyData) = await events.next();
    expect(ready, 'ready');
    expect(readyData['namespaces'], ['ok']);

    // Save a screen: the app hears about it and reads the new file.
    final home = File(
      p.join(screens, 'lib', 'features', 'home', 'home_screen.dart'),
    );
    final original = home.readAsStringSync();
    final saved = Stopwatch()..start();
    home.writeAsStringSync(original.replaceFirst('Welcome', 'Hello'));
    final (change, changeData) = await events.next();
    final elapsed = saved.elapsedMilliseconds;
    expect(change, 'change');
    expect(changeData, {
      'namespace': 'ok',
      'screens': ['ok/home'],
      'removed': <Object?>[],
    });
    final manifest = Manifest.parse(
      utf8.decode(await _get('$url/ok/manifest.json')),
    );
    final file = manifest.entry('ok/home')!.candidates.single.file;
    expect(utf8.decode(await _get('$url/ok/$file')), contains('Hello'));
    printOnFailure('save to change event: $elapsed ms');

    // An invalid screen: an error event, and the last good version stays.
    home.writeAsStringSync(
      original
          .replaceFirst(
            "import '../../contracts.dart';",
            "import '../../contracts.dart';\n\n"
                'final class _Map extends TramaWidget {\n'
                '  const _Map();\n'
                '  @override\n'
                "  String get type => 'ok.map';\n"
                '  @override\n'
                '  void encode(NodeWriter w) {}\n'
                '}',
          )
          .replaceFirst("const Text('Welcome'),", "const Text('x'), _Map(),"),
    );
    final (error, errorData) = await events.next();
    expect(error, 'error');
    expect(errorData['package'], 'screens_ok');
    expect(errorData['namespace'], 'ok');
    expect(errorData['exitCode'], 2);
    expect(
      [
        for (final problem in errorData['problems']! as List)
          (problem as Map)['code'],
      ],
      contains('unknown-component'),
    );
    expect(err.toString(), contains('the app keeps the last good version'));
    expect(utf8.decode(await _get('$url/ok/manifest.json')), contains(file));

    // Fixed: fixed, then the change back to the original text.
    home.writeAsStringSync(original);
    expect((await events.next()).$1, 'fixed');
    expect((await events.next()).$1, 'change');

    flutter.exit(3);
    expect(await dev, 3, reason: 'the exit code of flutter run');
    expect(
      calls.where((call) => call.contains('compilation-server')),
      hasLength(1),
      reason: 'the resident compiler is stopped',
    );
    await expectLater(
      HttpClient().getUrl(Uri.parse('$url/ok/manifest.json')),
      throwsA(isA<SocketException>()),
      reason: 'the server is closed',
    );
  });
}
