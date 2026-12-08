import 'dart:io';

import 'package:test/test.dart';

final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

const _layers = [
  'domain',
  'application',
  'adapters',
  'io',
  'author',
  'components',
  'export',
  'testing',
];

const _allowedLayers = {
  'domain': {'domain'},
  'application': {'application', 'domain'},
  'adapters': {'adapters', 'application', 'domain'},
  'io': {'io', 'adapters', 'application', 'domain'},
  'author': {'author', 'domain'},
  'components': {'components', 'author', 'application', 'domain'},
  'export': {'export', 'author', 'adapters', 'application', 'domain'},
  'testing': {'testing', 'author', 'adapters', 'application', 'domain'},
};

List<String> _uris(File file) => [
  for (final match in _directive.allMatches(file.readAsStringSync()))
    match.group(1)!,
];

List<File> _dartFiles(String directory) {
  final root = Directory(directory);
  if (!root.existsSync()) return const [];
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();
}

String _normalize(String path) => Uri.file(path).normalizePath().toFilePath();

String? _resolve(File from, String uri) {
  if (uri.startsWith('package:trama_core/')) {
    return _normalize('lib/${uri.substring('package:trama_core/'.length)}');
  }
  if (uri.contains(':')) return null;
  return _normalize('${from.parent.path}/$uri');
}

String? _layerOf(String path) {
  if (!path.startsWith('lib/src/')) return null;
  final layer = path.substring('lib/src/'.length).split('/').first;
  return _layers.contains(layer) ? layer : null;
}

/// The only third-party libraries trama_core imports, from
/// [_encryptedStorage] alone.
const _pointycastle = {
  'package:pointycastle/api.dart',
  'package:pointycastle/block/aes.dart',
  'package:pointycastle/block/modes/gcm.dart',
};

const _encryptedStorage = 'lib/src/adapters/encrypted_storage.dart';

bool _mayUseIo(String path) =>
    path.startsWith('lib/src/export/') ||
    path == 'lib/export.dart' ||
    path.startsWith('lib/src/io/') ||
    path == 'lib/io.dart' ||
    path.startsWith('bin/');

void main() {
  test('the core libraries only reach dart:async, dart:collection, '
      'dart:convert, dart:math, dart:typed_data and the AES-GCM of '
      'pointycastle', () {
    const allowed = {
      'dart:async',
      'dart:collection',
      'dart:convert',
      'dart:math',
      'dart:typed_data',
      ..._pointycastle,
    };
    final entries = [
      'lib/trama.dart',
      'lib/renderer.dart',
      'lib/widgets.dart',
      'lib/authoring.dart',
      'lib/testing.dart',
    ].where((path) => File(path).existsSync()).toList();
    expect(entries, [
      'lib/trama.dart',
      'lib/renderer.dart',
      'lib/widgets.dart',
      'lib/authoring.dart',
      'lib/testing.dart',
    ]);
    expect(File('lib/engine.dart').existsSync(), isFalse);

    final offenders = <String>[];
    final seen = <String>{};
    final pending = [...entries];
    while (pending.isNotEmpty) {
      final path = pending.removeLast();
      if (!seen.add(path)) continue;
      final file = File(path);
      for (final uri in _uris(file)) {
        final target = _resolve(file, uri);
        if (target != null) {
          pending.add(target);
        } else if (!allowed.contains(uri)) {
          offenders.add('$path: $uri');
        }
      }
    }
    expect(seen.length, greaterThan(5));
    expect(seen.where((path) => path.startsWith('lib/src/export/')), isEmpty);
    expect(seen.where((path) => path.startsWith('lib/src/io/')), isEmpty);
    expect(offenders, isEmpty);
  });

  test('every file in lib/src belongs to a known layer', () {
    final outside = [
      for (final file in _dartFiles('lib/src'))
        if (_layerOf(_normalize(file.path)) == null) file.path,
    ];
    expect(outside, isEmpty);
    for (final layer in [
      'domain',
      'application',
      'adapters',
      'io',
      'author',
      'components',
      'export',
      'testing',
    ]) {
      expect(_dartFiles('lib/src/$layer'), isNotEmpty, reason: layer);
    }
  });

  test('each layer only imports the allowed layers', () {
    final offenders = <String>[];
    for (final file in _dartFiles('lib/src')) {
      final path = _normalize(file.path);
      final layer = _layerOf(path)!;
      for (final uri in _uris(file)) {
        final target = _resolve(file, uri);
        if (target == null) continue;
        final targetLayer = _layerOf(target);
        if (targetLayer == null) {
          offenders.add('$path imports the public library $uri');
        } else if (!_allowedLayers[layer]!.contains(targetLayer)) {
          offenders.add('$path ($layer) imports $uri ($targetLayer)');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test(
    'the domain only uses dart:convert and dart:typed_data from the SDK',
    () {
      const allowed = {'dart:convert', 'dart:typed_data'};
      final offenders = [
        for (final file in _dartFiles('lib/src/domain'))
          for (final uri in _uris(file))
            if (uri.startsWith('dart:') && !allowed.contains(uri))
              '${file.path}: $uri',
      ];
      expect(offenders, isEmpty);
    },
  );

  test('dart:io only appears in the export and the CLI', () {
    final offenders = [
      for (final file in [..._dartFiles('lib'), ..._dartFiles('bin')])
        if (!_mayUseIo(_normalize(file.path)) &&
            _uris(file).contains('dart:io'))
          file.path,
    ];
    expect(offenders, isEmpty);
  });

  test('nothing in the package imports Flutter', () {
    final offenders = [
      for (final file in [
        ..._dartFiles('lib'),
        ..._dartFiles('bin'),
        ..._dartFiles('benchmark'),
      ])
        for (final uri in _uris(file))
          if (uri.startsWith('package:flutter') || uri == 'dart:ui')
            '${file.path}: $uri',
    ];
    expect(offenders, isEmpty);
  });

  test('the package only depends on pointycastle, for the encrypted '
      'storage', () {
    final offenders = [
      for (final file in [
        ..._dartFiles('lib'),
        ..._dartFiles('bin'),
        ..._dartFiles('benchmark'),
      ])
        for (final uri in _uris(file))
          if (uri.startsWith('package:') &&
              !uri.startsWith('package:trama_core/') &&
              !(_pointycastle.contains(uri) &&
                  _normalize(file.path) == _encryptedStorage))
            '${file.path}: $uri',
    ];
    expect(offenders, isEmpty);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final dependencies = RegExp(
      r'^dependencies:\n((?:  .*\n|\s*\n)*)',
      multiLine: true,
    ).firstMatch(pubspec)?.group(1);
    expect(
      [
        for (final line in (dependencies ?? '').split('\n'))
          if (RegExp(r'^  (\w+):').firstMatch(line) case final match?)
            match.group(1),
      ],
      ['pointycastle'],
    );
  });
}
