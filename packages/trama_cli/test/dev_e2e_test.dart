// Creates a project with `trama create`, over the trama packages of this
// repository, and runs the real `trama dev` in it: the app runs in debug in
// headless Chrome (`-d web-server`) and on the headless Flutter test device
// (`-d flutter-tester`). A probe added to its main.dart prints the texts on
// screen after every frame, so the test sees what the app shows: a save
// appears in the app keeping the state, an invalid screen keeps the last
// good version under the warning, and `q` ends everything. It also checks
// that a release build carries nothing of trama dev. Slow: run with
// `dart test -P dev`.
@Tags(['dev'])
@Timeout(Duration(minutes: 20))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';

import 'support.dart';

final _flutter = CliContext.system().flutter;

/// Prints the texts on screen after every frame in which they changed, and
/// writes `Ada` in the field of the home screen once it opens.
const _probe = '''
void main() {
  runApp(App(trama: buildTrama()));
  var last = '';
  WidgetsBinding.instance.addPersistentFrameCallback((_) {
    final texts = <String>[];
    void visit(Element element) {
      final widget = element.widget;
      if (widget is RichText) texts.add(widget.text.toPlainText());
      element.visitChildElements(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildElements(visit);
    final line = texts.join('|');
    if (line != last) {
      last = line;
      debugPrint('E2E_TEXTS \$line');
    }
  });
}''';

/// The Chrome to run the web app in, or `null`.
String? _chrome() {
  final candidates = [
    ?Platform.environment['CHROME_EXECUTABLE'],
    if (Platform.isMacOS)
      '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    if (Platform.isLinux) ...['/usr/bin/google-chrome', '/usr/bin/chromium'],
  ];
  for (final candidate in candidates) {
    if (File(candidate).existsSync()) return candidate;
  }
  return null;
}

Future<int> _freePort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

/// The lines of a process, kept, with a way to wait for one.
final class _Lines {
  _Lines(Stream<List<int>> stream, {this.echo = ''}) {
    stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_add, onError: (Object _) {});
  }

  final String echo;
  final List<String> lines = [];
  final List<(bool Function(String), Completer<String>)> _waiting = [];

  void _add(String line) {
    lines.add(line);
    if (echo.isNotEmpty) printOnFailure('$echo$line');
    for (final waiting in [..._waiting]) {
      if (waiting.$1(line)) {
        _waiting.remove(waiting);
        waiting.$2.complete(line);
      }
    }
  }

  /// The first line from now on that passes [test].
  Future<String> next(
    bool Function(String line) test, {
    required String reason,
    Duration timeout = const Duration(seconds: 30),
  }) {
    final completer = Completer<String>();
    _waiting.add((test, completer));
    return completer.future.timeout(
      timeout,
      onTimeout: () => fail('timed out waiting for $reason'),
    );
  }
}

/// The texts the probe prints, from [lines].
String? _texts(String line) {
  final match = RegExp(r'E2E_TEXTS (.*?)(", source:.*)?$').firstMatch(line);
  return match?.group(1);
}

void main() {
  late String root;
  late File home;
  late String original;

  setUpAll(() async {
    final parent = Directory.systemTemp.createTempSync('trama_dev_e2e');
    addTearDown(() => parent.deleteSync(recursive: true));
    final watch = Stopwatch()..start();
    final create = await runInProcess(parent.path, [
      'create',
      'shop',
      '--layout=three',
      '--ci=none',
      '--platforms=web',
      '--local-packages',
      packagesRoot,
    ]);
    expect(create.exitCode, 0, reason: '${create.out}\n${create.err}');
    stdout.writeln('trama create: ${watch.elapsed.inSeconds} s');
    root = p.join(parent.path, 'shop');
    home = File(p.join(root, 'screens', 'lib', 'home.dart'));
    original = home.readAsStringSync();
    final main = File(p.join(root, 'app', 'lib', 'main.dart'));
    main.writeAsStringSync(
      main
          .readAsStringSync()
          .replaceFirst(
            'void main() => runApp(App(trama: buildTrama()));',
            _probe,
          )
          .replaceFirst(
            "body: const SafeArea(child: TramaScreen('shop/home')),",
            "body: SafeArea(child: TramaScreen('shop/home', "
                "onController: (c) => c?.write('name', 'Ada'))),",
          ),
    );
  });

  /// Runs `trama dev` with [flutterArgs]; [texts] are the lines that carry
  /// the probe (the output of `trama dev` itself, or of Chrome), and
  /// [open] opens the app once Flutter serves it.
  Future<void> run(
    List<String> flutterArgs, {
    _Lines Function(_Lines dev)? texts,
    Future<void> Function()? open,
  }) async {
    home.writeAsStringSync(original);
    final started = Stopwatch()..start();
    final dev = await Process.start(Platform.resolvedExecutable, [
      'run',
      '--packages=${p.join(repositoryRoot, '.dart_tool', 'package_config.json')}',
      p.join(cliRoot, 'bin', 'trama.dart'),
      'dev',
      '--port',
      '${await _freePort()}',
      '--',
      ...flutterArgs,
    ], workingDirectory: root);
    var exited = false;
    addTearDown(() {
      if (!exited) dev.kill();
    });
    final out = _Lines(dev.stdout, echo: 'out: ');
    _Lines(dev.stderr, echo: 'err: ');
    if (open != null) {
      await out.next(
        (line) => line.contains('is being served at'),
        reason: 'flutter run to serve the app',
        timeout: const Duration(minutes: 5),
      );
      await open();
    }
    final probe = texts?.call(out) ?? out;

    bool shows(String line, String text) =>
        _texts(line)?.contains(text) ?? false;
    await probe.next(
      (line) => shows(line, 'Hello, Ada!'),
      reason: 'the first frame of the home screen',
      timeout: const Duration(minutes: 5),
    );
    stdout.writeln(
      '${flutterArgs.join(' ')}: trama dev to the first frame: '
      '${started.elapsed.inSeconds} s',
    );

    // A save shows up keeping the state (the name typed).
    final saved = Stopwatch()..start();
    home.writeAsStringSync(
      original.replaceFirst("'Hello, \$name!')", "'Welcome, \$name!')"),
    );
    await probe.next(
      (line) => shows(line, 'Welcome, Ada!'),
      reason: 'the saved screen in the app',
    );
    final reload = saved.elapsedMilliseconds;
    stdout.writeln(
      '${flutterArgs.join(' ')}: save to the new screen: $reload ms',
    );
    expect(reload, lessThan(2000), reason: 'save to reload under 2 s');

    // An invalid screen: the last good version stays, under the warning.
    home.writeAsStringSync(
      original
          .replaceFirst("'Hello, \$name!')", "'Welcome, \$name!')")
          .replaceFirst(
            "child: const Text('Say hello'),\n        ),",
            "child: const Text('Say hello'),\n        ),\n"
                '        const _Nope(),',
          )
          .replaceFirst(
            'final class HomeScreen',
            'final class _Nope extends TramaWidget {\n'
                '  const _Nope();\n'
                '  @override\n'
                "  String get type => 'shop.nope';\n"
                '  @override\n'
                '  void encode(NodeWriter w) {}\n'
                '}\n\n'
                'final class HomeScreen',
          ),
    );
    final warned = await probe.next(
      (line) => shows(line, 'trama dev: '),
      reason: 'the warning',
    );
    expect(_texts(warned), contains('Welcome, Ada!'));
    expect(_texts(warned), contains('shop.nope'));

    // Fixed: the warning goes, the new text comes, the name stays.
    home.writeAsStringSync(
      original.replaceFirst("'Hello, \$name!')", "'Good to see you, \$name!')"),
    );
    final fixed = await probe.next(
      (line) => shows(line, 'Good to see you, Ada!'),
      reason: 'the fixed screen',
    );
    expect(_texts(fixed), isNot(contains('trama dev: ')));

    // q goes to flutter run, which quits; trama dev ends with it.
    dev.stdin.writeln('q');
    await dev.stdin.flush();
    final code = await dev.exitCode.timeout(
      const Duration(minutes: 1),
      onTimeout: () => fail('trama dev did not end after q'),
    );
    exited = true;
    expect(code, 0, reason: out.lines.join('\n'));
  }

  final chrome = _chrome();
  test('web: the app in headless Chrome', () async {
    final port = await _freePort();
    final profile = Directory.systemTemp.createTempSync('trama_dev_chrome');
    Process? browser;
    addTearDown(() {
      browser?.kill();
      // Chrome may still hold the folder for a moment.
      Future<void>.delayed(const Duration(seconds: 2)).then((_) {
        if (profile.existsSync()) profile.deleteSync(recursive: true);
      }).ignore();
    });
    late _Lines console;
    await run(
      ['-d', 'web-server', '--web-port', '$port'],
      open: () async {
        browser = await Process.start(chrome!, [
          '--headless=new',
          '--no-sandbox',
          '--disable-gpu',
          '--no-first-run',
          '--no-default-browser-check',
          '--user-data-dir=${profile.path}',
          '--enable-logging=stderr',
          '--v=0',
          'http://localhost:$port/',
        ]);
        console = _Lines(browser!.stderr);
        browser!.stdout.drain<void>().ignore();
      },
      texts: (_) => console,
    );
  }, skip: chrome == null ? 'Chrome not found (set CHROME_EXECUTABLE)' : null);

  test('the headless Flutter test device', () {
    return run(['-d', 'flutter-tester']);
  });

  test(
    'a release build carries nothing of trama dev; a debug one does',
    () async {
      final app = p.join(root, 'app');
      final js = File(p.join(app, 'build', 'web', 'main.dart.js'));
      Future<String> build(String mode) async {
        final run = await Process.run(_flutter, [
          'build',
          'web',
          '--$mode',
          // The icons of the screens are code points: keep the whole font.
          '--no-tree-shake-icons',
          '--dart-define=TRAMA_DEV_URL=http://localhost:7357',
        ], workingDirectory: app);
        expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
        return js.readAsStringSync();
      }

      final debug = await build('debug');
      expect(debug, contains('EventSource'));
      final release = await build('release');
      expect(release, isNot(contains('EventSource')));
      expect(release, isNot(contains('Showing the last good version')));
      expect(release, isNot(contains('trama-dev')));
    },
  );
}
