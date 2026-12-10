import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:args/args.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../package_files.dart';
import 'command.dart';

/// The folder of the local server in a project, by default.
const defaultServerFolder = 'local_server';

/// The port of the gateway on this machine, by default.
const defaultServerPort = 7370;

/// `trama server`: a local server of screens for tests (storage, trama
/// server and gateway) in Docker, copied into the project on the first
/// `up`. Never for production.
final class ServerCommand extends TramaCommand {
  /// The command over [context].
  ServerCommand(super.context) {
    addSubcommand(_ServerUp(context));
    addSubcommand(
      _ServerCompose(
        context,
        'down',
        'Stops the local server and keeps its data.',
        ['down'],
      ),
    );
    addSubcommand(
      _ServerCompose(
        context,
        'status',
        'Shows the services of the local server and their health.',
        ['ps'],
      ),
    );
    addSubcommand(_ServerLogs(context));
    addSubcommand(
      _ServerCompose(
        context,
        'reset',
        'Stops the local server and deletes its data (the published screens).',
        ['down', '--volumes'],
      ),
    );
    addSubcommand(_ServerToken(context));
  }

  @override
  String get name => 'server';

  @override
  String get description =>
      'Runs a local server of screens for tests, in Docker: a storage, the '
      'trama server and a gateway, with keys generated for this machine. '
      'Never for production.';
}

/// What the subcommands share: the folder of the server.
abstract class _ServerSubcommand extends TramaCommand {
  _ServerSubcommand(super.context) {
    argParser.addOption(
      'dir',
      help: 'The folder of the local server in this project.',
      defaultsTo: defaultServerFolder,
    );
  }

  @override
  final ArgParser argParser = ArgParser();

  String get folder =>
      p.normalize(p.join(context.workingDirectory, argResults!.option('dir')));

  /// The values of `.env`, or null (with the reason printed) when the
  /// server was never started here.
  Map<String, String>? readEnv() {
    final file = File(p.join(folder, '.env'));
    if (!file.existsSync()) {
      context.err.writeln(
        'trama: no local server in ${p.relative(folder, from: context.workingDirectory)}; '
        'run trama server up first',
      );
      return null;
    }
    return parseEnv(file.readAsStringSync());
  }

  Future<int> compose(List<String> arguments) async {
    final outcome = await context.runProcess(
      'docker',
      ['compose', ...arguments],
      workingDirectory: folder,
    );
    return outcome.exitCode;
  }
}

final class _ServerUp extends _ServerSubcommand {
  _ServerUp(super.context) {
    argParser.addOption(
      'port',
      help: 'The port of the gateway on this machine, the first time.',
      defaultsTo: '$defaultServerPort',
    );
  }

  @override
  String get name => 'up';

  @override
  String get description =>
      'Starts the local server, copying it into the project and generating '
      'its keys the first time.';

  @override
  Future<int> run() async {
    final port = int.tryParse(argResults!.option('port')!);
    if (port == null || port < 1 || port > 65535) {
      context.err.writeln('trama: --port must be a port number');
      return 64;
    }
    final docker = await context
        .runProcess(
          'docker',
          ['compose', 'version'],
          workingDirectory: context.workingDirectory,
          capture: true,
        )
        .catchError((Object _) => const ProcessOutcome(127));
    if (docker.exitCode != 0) {
      context.err.writeln(
        'trama: the local server needs Docker with Compose '
        '(docker compose version failed)',
      );
      return 69;
    }
    final relative = p.relative(folder, from: context.workingDirectory);
    if (!Directory(folder).existsSync()) {
      final String source;
      try {
        source = p.join(packageRoot(), 'server');
      } on PackageFilesError catch (error) {
        context.err.writeln('trama: $error');
        return 70;
      }
      copyServer(source, folder);
      File(p.join(folder, '.env')).writeAsStringSync(newEnv(port));
      File(p.join(folder, '.gitignore')).writeAsStringSync(
        '# The keys of this machine: never in git.\n.env\n',
      );
      context.out.writeln('trama: wrote $relative/ (keys in $relative/.env)');
    }
    final env = readEnv();
    if (env == null) return 66;
    final code = await compose(['up', '--detach', '--build', '--wait']);
    if (code != 0) return code;
    final url = 'http://127.0.0.1:${env['TRAMA_LOCAL_PORT']}';
    context.out
      ..writeln('trama: the local server is up at $url')
      ..writeln('  screens:  $url/trama/<namespace>/manifest.json')
      ..writeln('  publish:  trama deploy --local $url')
      ..writeln('  a token:  trama server token');
    return 0;
  }
}

final class _ServerCompose extends _ServerSubcommand {
  _ServerCompose(super.context, this.name, this.description, this.arguments);

  @override
  final String name;

  @override
  final String description;

  final List<String> arguments;

  @override
  Future<int> run() async {
    if (readEnv() == null) return 66;
    return compose(arguments);
  }
}

final class _ServerLogs extends _ServerSubcommand {
  _ServerLogs(super.context) {
    argParser.addFlag('follow', abbr: 'f', help: 'Keeps printing new lines.');
  }

  @override
  String get name => 'logs';

  @override
  String get description => 'Prints the logs of the services.';

  @override
  Future<int> run() async {
    if (readEnv() == null) return 66;
    return compose([
      'logs',
      '--tail=200',
      if (argResults!.flag('follow')) '--follow',
    ]);
  }
}

final class _ServerToken extends _ServerSubcommand {
  _ServerToken(super.context) {
    argParser
      ..addOption(
        'subject',
        help: 'The user of the token.',
        defaultsTo: 'local-user',
      )
      ..addOption('hours', help: 'How long the token lasts.', defaultsTo: '24');
  }

  @override
  String get name => 'token';

  @override
  String get description =>
      'Prints a token the local server accepts, for the app '
      '(BearerAuthSource).';

  @override
  Future<int> run() async {
    final env = readEnv();
    if (env == null) return 66;
    final hours = int.tryParse(argResults!.option('hours')!);
    if (hours == null || hours < 1) {
      context.err.writeln('trama: --hours must be a positive number');
      return 64;
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    context.out.writeln(
      signHs256(
        {
          'iss': env['TRAMA_JWT_ISSUER'],
          'aud': env['TRAMA_JWT_AUDIENCE'],
          'sub': argResults!.option('subject'),
          'iat': now,
          'exp': now + hours * 3600,
        },
        env['TRAMA_JWT_HS256_SECRET'] ?? '',
      ),
    );
    return 0;
  }
}

/// Copies the server files of the package at [source] to [target], with
/// no build output.
void copyServer(String source, String target) {
  for (final entity in Directory(source).listSync(recursive: true)) {
    final relative = p.relative(entity.path, from: source);
    final parts = p.split(relative);
    if (parts.contains('.dart_tool') || parts.last == 'pubspec.lock') continue;
    if (entity is File) {
      final file = File(p.join(target, relative))..createSync(recursive: true);
      entity.copySync(file.path);
    }
  }
}

/// The `.env` of a new local server: its port and keys made for this
/// machine.
String newEnv(int port, {Random? random}) {
  final rng = random ?? Random.secure();
  String secret() => base64Url
      .encode(List<int>.generate(32, (_) => rng.nextInt(256)))
      .replaceAll('=', '');
  return '''
# The local server of trama: values made for this machine, for tests only.
# Change them as you need; never commit this file.

# The port of the gateway on this machine.
TRAMA_LOCAL_PORT=$port

# The tokens the app sends (HS256): `trama server token` signs one.
TRAMA_JWT_HS256_SECRET=${secret()}
TRAMA_JWT_ISSUER=trama-local
TRAMA_JWT_AUDIENCE=trama-local-app

# The key of the publish API: `trama deploy --local` reads it from here.
TRAMA_PUBLISH_KEY=${secret()}

# The keys of the storage.
TRAMA_S3_ACCESS_KEY_ID=trama-local
TRAMA_S3_SECRET_ACCESS_KEY=${secret()}
''';
}

/// The `KEY=value` lines of an `.env` file, without comments.
Map<String, String> parseEnv(String text) => {
  for (final line in const LineSplitter().convert(text))
    if (line.trim().isNotEmpty &&
        !line.trimLeft().startsWith('#') &&
        line.contains('='))
      line.substring(0, line.indexOf('=')).trim(): line
          .substring(line.indexOf('=') + 1)
          .trim(),
};

/// A JWT with [claims], signed with HS256 and [secret].
String signHs256(Map<String, Object?> claims, String secret) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final input = '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part(claims)}';
  final signature = Hmac(
    sha256,
    utf8.encode(secret),
  ).convert(utf8.encode(input)).bytes;
  return '$input.${base64Url.encode(signature).replaceAll('=', '')}';
}
