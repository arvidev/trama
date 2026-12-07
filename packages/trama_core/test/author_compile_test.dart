import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('usos inválidos da DSL não compilam', () async {
    final dir = await Directory.systemTemp.createTemp('trama_dsl_');
    addTearDown(() => dir.delete(recursive: true));
    final root = Directory.current.absolute.path.replaceAll(r'\', '/');
    final trama = Directory.current.parent.absolute.uri
        .resolve('trama')
        .toFilePath()
        .replaceAll(r'\', '/');
    File('${dir.path}/pubspec.yaml').writeAsStringSync('''
name: negativo
publish_to: none
environment:
  sdk: ^3.14.0
dependencies:
  trama:
    path: $trama
dependency_overrides:
  trama_core:
    path: $root
''');
    final source = File('test/fixtures/author/negativo.dart.txt')
        .readAsLinesSync();
    Directory('${dir.path}/lib').createSync();
    File('${dir.path}/lib/negativo.dart').writeAsStringSync(source.join('\n'));
    final dart = Platform.resolvedExecutable;
    final get = await Process.run(dart, [
      'pub',
      'get',
      '--offline',
    ], workingDirectory: dir.path);
    expect(get.exitCode, 0, reason: '${get.stdout}${get.stderr}');
    final analyze = await Process.run(dart, [
      'analyze',
      '--format=machine',
      'lib',
    ], workingDirectory: dir.path);
    final errors = <int, Set<String>>{};
    for (final line in '${analyze.stdout}${analyze.stderr}'.split('\n')) {
      final fields = line.split('|');
      if (fields.length < 8 || fields[0] != 'ERROR') continue;
      errors.putIfAbsent(int.parse(fields[4]), () => {}).add(fields[2]);
    }
    int lineOf(String text) =>
        source.indexWhere((line) => line.contains(text)) + 1;

    expect(errors[lineOf('valido')], isNull);
    expect(errors[lineOf('bind: nome')], {'ARGUMENT_TYPE_NOT_ASSIGNABLE'});
    expect(errors[lineOf('padding: 8')], {'ARGUMENT_TYPE_NOT_ASSIGNABLE'});
    expect(errors[lineOf('if (contador')], {'NON_BOOL_CONDITION'});
    expect(errors[lineOf('onPressed: [')], {'ARGUMENT_TYPE_NOT_ASSIGNABLE'});
    expect(errors.length, 4, reason: '$errors');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
