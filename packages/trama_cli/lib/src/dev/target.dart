import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../context.dart';

/// A device of `flutter devices --machine`, with the parts `trama dev`
/// reads.
final class DevDevice {
  /// A device [id] named [name] of [targetPlatform].
  const DevDevice({
    required this.id,
    required this.name,
    required this.targetPlatform,
    this.emulator = false,
  });

  /// Reads one entry of `flutter devices --machine`, or `null` when it is
  /// not a device.
  static DevDevice? fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'targetPlatform': final String targetPlatform,
    }) {
      return DevDevice(
        id: id,
        name: name,
        targetPlatform: targetPlatform,
        emulator: json['emulator'] == true,
      );
    }
    return null;
  }

  /// The id `flutter run -d` takes.
  final String id;

  /// The name shown to people.
  final String name;

  /// As `android-arm64`, `ios`, `web-javascript`, `darwin`, `linux-x64`.
  final String targetPlatform;

  /// Whether it is an emulator or a simulator.
  final bool emulator;

  /// Whether it runs Android.
  bool get android => targetPlatform.startsWith('android');

  /// Whether it runs iOS.
  bool get ios => targetPlatform == 'ios';
}

/// How the app reaches the server of `trama dev`: the [host] of
/// `TRAMA_DEV_URL`, whether the server listens on the network ([lan]),
/// the Android device whose port is forwarded with `adb reverse`
/// ([reversed]) and what to tell the developer ([notes]).
final class DevTarget {
  /// A target with these parts.
  const DevTarget(
    this.host, {
    this.lan = false,
    this.reversed,
    this.adb,
    this.notes = const [],
  });

  /// The host of the URL, as `localhost` or `10.0.2.2`.
  final String host;

  /// Whether the server listens on every IPv4 address, not only on the
  /// loopback.
  final bool lan;

  /// The id of the Android device with `adb reverse`, or `null`.
  final String? reversed;

  /// The `adb` that made [reversed], to undo it.
  final String? adb;

  /// Warnings and notes for the terminal.
  final List<String> notes;
}

/// The devices `flutter run -d` knows without asking, and that reach the
/// computer as `localhost` (`flutter-tester` is the headless one).
const _local = {
  'chrome',
  'edge',
  'web-server',
  'macos',
  'linux',
  'windows',
  'flutter-tester',
};

/// The device `-d` or `--device-id` names in [flutterArgs], or `null`.
String? deviceArgument(List<String> flutterArgs) {
  for (var i = 0; i < flutterArgs.length; i++) {
    final arg = flutterArgs[i];
    if (arg == '-d' || arg == '--device-id') {
      return i + 1 < flutterArgs.length ? flutterArgs[i + 1] : null;
    }
    if (arg.startsWith('--device-id=')) {
      return arg.substring('--device-id='.length);
    }
    if (arg.startsWith('-d') && arg.length > 2) return arg.substring(2);
  }
  return null;
}

/// The devices among [devices] that `flutter run -d [wanted]` would pick,
/// as Flutter matches them: the same id or name, else the ones whose id or
/// name starts with it (ignoring case).
List<DevDevice> matchDevices(List<DevDevice> devices, String wanted) {
  final lower = wanted.toLowerCase();
  final exact = [
    for (final device in devices)
      if (device.id.toLowerCase() == lower ||
          device.name.toLowerCase() == lower)
        device,
  ];
  if (exact.isNotEmpty) return exact;
  return [
    for (final device in devices)
      if (device.id.toLowerCase().startsWith(lower) ||
          device.name.toLowerCase().startsWith(lower))
        device,
  ];
}

/// Decides how the app on the device of [flutterArgs] reaches the server
/// on [port]:
///
/// | Device | Host | How |
/// |---|---|---|
/// | web, macOS, Linux, Windows, iOS simulator | `localhost` | the same machine |
/// | Android emulator | `10.0.2.2` | the emulator's address of the computer |
/// | Android phone | `localhost` | `adb reverse tcp:<port> tcp:<port>`, made here |
/// | iPhone, or an Android phone without `adb` | the IP of the computer on the local network | the server listens on the network; a warning says so |
///
/// The device is the one `-d` names or, without `-d`, the only one
/// connected, read from `flutter devices --machine` in [app]; for `-d`
/// with a web or desktop id (`chrome`, `web-server`, `macos`...) Flutter
/// is not asked. With several devices that need different hosts, or a
/// device that cannot be read, it is `localhost` with a note to pass `-d`.
/// [lanAddress] finds the IP on the local network.
Future<DevTarget> devTarget(
  CliContext context,
  String app,
  List<String> flutterArgs,
  int port, {
  Future<String?> Function() lanAddress = localNetworkAddress,
}) async {
  final wanted = deviceArgument(flutterArgs);
  if (wanted != null && _local.contains(wanted.toLowerCase())) {
    return const DevTarget('localhost');
  }
  final devices = await _devices(context, app);
  if (devices == null) {
    return const DevTarget(
      'localhost',
      notes: [
        'could not list the devices (flutter devices --machine); the app '
            'reaches the server at localhost',
      ],
    );
  }
  final chosen = wanted == null ? devices : matchDevices(devices, wanted);
  if (chosen.isEmpty) return const DevTarget('localhost');
  if (chosen.length > 1) {
    final kinds = {for (final device in chosen) _kind(device)};
    if (kinds.length == 1 && kinds.single == _Kind.local) {
      return const DevTarget('localhost');
    }
    return const DevTarget(
      'localhost',
      notes: [
        'several devices are connected; the app reaches the server at '
            'localhost. Pass the device after -- (trama dev -- -d <id>) so '
            'trama dev picks its address',
      ],
    );
  }
  final device = chosen.single;
  switch (_kind(device)) {
    case _Kind.local:
      return const DevTarget('localhost');
    case _Kind.androidEmulator:
      return const DevTarget('10.0.2.2');
    case _Kind.androidPhone:
      final adb = await _reverse(context, device.id, port);
      if (adb != null) {
        return DevTarget('localhost', reversed: device.id, adb: adb);
      }
      return _lan(
        lanAddress,
        'adb was not found or adb reverse failed for ${device.name}; the '
        'phone reaches the server over the local network',
      );
    case _Kind.iPhone:
      return _lan(
        lanAddress,
        '${device.name} reaches the server over the local network: keep '
        'the phone and this computer on the same network',
      );
  }
}

/// Undoes the `adb reverse` of [target], if any.
Future<void> undoReverse(CliContext context, DevTarget target, int port) async {
  final adb = target.adb;
  final device = target.reversed;
  if (adb == null || device == null) return;
  try {
    await context.runProcess(
      adb,
      ['-s', device, 'reverse', '--remove', 'tcp:$port'],
      workingDirectory: context.workingDirectory,
      capture: true,
    );
  } on ProcessException {
    // adb went away; the forward ends with the device connection.
  }
}

/// The first IPv4 address of this computer that is not the loopback nor
/// link-local, or `null`.
Future<String?> localNetworkAddress() async {
  try {
    for (final interface in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    )) {
      for (final address in interface.addresses) {
        if (!address.isLoopback && !address.isLinkLocal) return address.address;
      }
    }
  } on SocketException {
    return null;
  }
  return null;
}

enum _Kind { local, androidEmulator, androidPhone, iPhone }

_Kind _kind(DevDevice device) {
  if (device.android) {
    return device.emulator ? _Kind.androidEmulator : _Kind.androidPhone;
  }
  if (device.ios && !device.emulator) return _Kind.iPhone;
  return _Kind.local;
}

Future<DevTarget> _lan(
  Future<String?> Function() lanAddress,
  String note,
) async {
  final address = await lanAddress();
  if (address == null) {
    return DevTarget(
      'localhost',
      notes: [
        '$note, but this computer has no address on a local network; the '
            'app uses localhost',
      ],
    );
  }
  return DevTarget(address, lan: true, notes: ['$note ($address)']);
}

Future<List<DevDevice>?> _devices(CliContext context, String app) async {
  final ProcessOutcome run;
  try {
    run = await context.runProcess(
      context.flutter,
      ['devices', '--machine'],
      workingDirectory: app,
      capture: true,
    );
  } on ProcessException {
    return null;
  }
  if (run.exitCode != 0) return null;
  final text = run.stdout;
  final start = text.indexOf('[');
  final end = text.lastIndexOf(']');
  if (start < 0 || end < start) return null;
  try {
    final json = jsonDecode(text.substring(start, end + 1));
    if (json is! List) return null;
    return [
      for (final entry in json)
        if (DevDevice.fromJson(entry) case final device?) device,
    ];
  } on FormatException {
    return null;
  }
}

/// Runs `adb -s <device> reverse tcp:<port> tcp:<port>`; returns the
/// `adb` that did it, or `null` when no `adb` could.
Future<String?> _reverse(CliContext context, String device, int port) async {
  final env = context.environment;
  final candidates = <String>[
    for (final variable in ['ANDROID_HOME', 'ANDROID_SDK_ROOT'])
      if (env[variable] case final String sdk when sdk.isNotEmpty)
        p.join(sdk, 'platform-tools', context.isWindows ? 'adb.exe' : 'adb'),
    'adb',
  ];
  for (final adb in candidates) {
    try {
      final run = await context.runProcess(
        adb,
        ['-s', device, 'reverse', 'tcp:$port', 'tcp:$port'],
        workingDirectory: context.workingDirectory,
        capture: true,
      );
      if (run.exitCode == 0) return adb;
    } on ProcessException {
      continue;
    }
  }
  return null;
}
