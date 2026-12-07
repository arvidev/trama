import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('the executable lists its commands', () async {
    final run = await trama(cliRoot, ['--help']);
    expect(run.exitCode, 0, reason: '${run.stderr}');
    expect(
      run.stdout,
      allOf([
        contains('Usage: trama <command> [arguments]'),
        contains('  capabilities '),
        contains('  check '),
        contains('  create '),
        contains('  doctor '),
        contains('  export '),
      ]),
    );
  });

  test('help of a command and usage errors', () async {
    final help = await runInProcess(cliRoot, ['help', 'export']);
    expect(help.exitCode, 0);
    expect(help.out, startsWith('usage: trama export'));

    final unknown = await runInProcess(cliRoot, ['deploy']);
    expect(unknown.exitCode, 64);
    expect(unknown.err, contains('Could not find a command named "deploy"'));

    final option = await runInProcess(cliRoot, ['doctor', '--fix']);
    expect(option.exitCode, 64);
    expect(option.err, contains('Could not find an option named "--fix"'));
  });
}
