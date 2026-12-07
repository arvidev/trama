import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/dev/target.dart';

const _android = {
  'name': 'Pixel 9',
  'id': 'R5CT1234',
  'targetPlatform': 'android-arm64',
  'emulator': false,
};
const _emulator = {
  'name': 'sdk gphone64',
  'id': 'emulator-5554',
  'targetPlatform': 'android-arm64',
  'emulator': true,
};
const _iphone = {
  'name': 'My iPhone',
  'id': '00008140-AAAA',
  'targetPlatform': 'ios',
  'emulator': false,
};
const _simulator = {
  'name': 'iPhone 18 Pro',
  'id': 'CEDF39FD',
  'targetPlatform': 'ios',
  'emulator': true,
};
const _macos = {
  'name': 'macOS',
  'id': 'macos',
  'targetPlatform': 'darwin',
  'emulator': false,
};
const _chrome = {
  'name': 'Chrome',
  'id': 'chrome',
  'targetPlatform': 'web-javascript',
  'emulator': false,
};

/// A context whose processes are played by [devices] (what
/// `flutter devices --machine` prints) and [adb] (the exit code of each
/// `adb`, by executable; missing ones do not exist). Every call lands in
/// [calls].
CliContext _context(
  List<Object?> calls, {
  Object? devices = const <Object?>[],
  Map<String, int> adb = const {'adb': 0},
  Map<String, String> environment = const {},
}) => CliContext(
  workingDirectory: Directory.systemTemp.path,
  environment: environment,
  out: StringBuffer(),
  err: StringBuffer(),
  dart: 'dart',
  flutter: 'flutter',
  runProcess:
      (
        executable,
        arguments, {
        required workingDirectory,
        environment = const {},
        capture = false,
      }) async {
        calls.add([executable, ...arguments].join(' '));
        if (executable == 'flutter') {
          if (devices is int) return ProcessOutcome(devices);
          return ProcessOutcome(
            0,
            stdout: 'Waiting for devices...\n${jsonEncode(devices)}\n',
          );
        }
        final code = adb[executable];
        if (code == null) throw ProcessException(executable, arguments);
        return ProcessOutcome(code);
      },
);

Future<DevTarget> _target(
  CliContext context,
  List<String> args, {
  String? lan = '192.168.0.10',
}) => devTarget(context, '/app', args, 7357, lanAddress: () async => lan);

void main() {
  test('deviceArgument reads -d, -dX, --device-id and --device-id=', () {
    expect(deviceArgument([]), isNull);
    expect(deviceArgument(['--release']), isNull);
    expect(deviceArgument(['-d', 'chrome']), 'chrome');
    expect(deviceArgument(['-dchrome']), 'chrome');
    expect(deviceArgument(['--device-id', 'macos']), 'macos');
    expect(deviceArgument(['--flavor', 'x', '--device-id=R5CT']), 'R5CT');
  });

  test('matchDevices: exact id or name first, then a prefix, any case', () {
    final devices = [
      for (final json in [_android, _emulator, _iphone])
        DevDevice.fromJson(json)!,
    ];
    expect(matchDevices(devices, 'emulator-5554').single.id, 'emulator-5554');
    expect(matchDevices(devices, 'my iphone').single.id, '00008140-AAAA');
    expect(matchDevices(devices, 'r5ct').single.id, 'R5CT1234');
    expect(matchDevices(devices, 'nothing'), isEmpty);
  });

  test('web and desktop ids are localhost without asking Flutter', () async {
    for (final id in ['chrome', 'web-server', 'macos', 'linux', 'windows']) {
      final calls = <String>[];
      final target = await _target(_context(calls), ['-d', id]);
      expect(target.host, 'localhost', reason: id);
      expect(target.lan, isFalse);
      expect(calls, isEmpty, reason: id);
    }
  });

  test('the only device decides; the iOS simulator and desktop are '
      'localhost', () async {
    for (final device in [_simulator, _macos, _chrome]) {
      final calls = <String>[];
      final target = await _target(_context(calls, devices: [device]), []);
      expect(target.host, 'localhost', reason: '${device['name']}');
      expect(calls, ['flutter devices --machine']);
    }
  });

  test('Android emulator is 10.0.2.2', () async {
    final calls = <String>[];
    final target = await _target(
      _context(calls, devices: [_emulator, _android]),
      ['-d', 'emulator-5554'],
    );
    expect(target.host, '10.0.2.2');
    expect(target.reversed, isNull);
    expect(calls, ['flutter devices --machine']);
  });

  test(
    'Android phone: adb reverse, then localhost; undone at the end',
    () async {
      final calls = <String>[];
      final context = _context(
        calls,
        devices: [_android],
        adb: {'/sdk/platform-tools/adb': 0},
        environment: {'ANDROID_HOME': '/sdk'},
      );
      final target = await _target(context, []);
      expect(target.host, 'localhost');
      expect(target.lan, isFalse);
      expect(target.reversed, 'R5CT1234');
      expect(
        calls.last,
        '/sdk/platform-tools/adb -s R5CT1234 reverse tcp:7357 tcp:7357',
      );

      await undoReverse(context, target, 7357);
      expect(
        calls.last,
        '/sdk/platform-tools/adb -s R5CT1234 reverse --remove tcp:7357',
      );
    },
  );

  test(
    'Android phone without adb: the local network, with a warning',
    () async {
      final calls = <String>[];
      final target = await _target(
        _context(calls, devices: [_android], adb: const {}),
        ['-d', 'R5CT1234'],
      );
      expect(target.host, '192.168.0.10');
      expect(target.lan, isTrue);
      expect(target.reversed, isNull);
      expect(target.notes.single, contains('adb was not found'));
      expect(calls, [
        'flutter devices --machine',
        'adb -s R5CT1234 reverse tcp:7357 tcp:7357',
      ]);

      // adb that fails counts as missing.
      final failed = await _target(
        _context(<String>[], devices: [_android], adb: const {'adb': 1}),
        [],
      );
      expect(failed.lan, isTrue);
    },
  );

  test('iPhone: the local network with a warning; without one, '
      'localhost', () async {
    final target = await _target(
      _context(<String>[], devices: [_iphone, _simulator]),
      ['-d', '00008140-AAAA'],
    );
    expect(target.host, '192.168.0.10');
    expect(target.lan, isTrue);
    expect(target.notes.single, contains('same network'));

    final offline = await _target(
      _context(<String>[], devices: [_iphone]),
      [],
      lan: null,
    );
    expect(offline.host, 'localhost');
    expect(offline.lan, isFalse);
    expect(offline.notes.single, contains('no address on a local network'));
  });

  test(
    'several devices: localhost, with a note unless all are local',
    () async {
      final mixed = await _target(
        _context(<String>[], devices: [_emulator, _simulator]),
        [],
      );
      expect(mixed.host, 'localhost');
      expect(mixed.notes.single, contains('-d <id>'));

      final local = await _target(
        _context(<String>[], devices: [_macos, _chrome, _simulator]),
        [],
      );
      expect(local.host, 'localhost');
      expect(local.notes, isEmpty);
    },
  );

  test(
    'no device, an unknown one or flutter devices failing: localhost',
    () async {
      expect((await _target(_context(<String>[]), [])).host, 'localhost');
      expect(
        (await _target(_context(<String>[], devices: [_iphone]), [
          '-d',
          'x',
        ])).host,
        'localhost',
      );
      final failed = await _target(_context(<String>[], devices: 1), []);
      expect(failed.host, 'localhost');
      expect(failed.notes.single, contains('could not list the devices'));
    },
  );
}
