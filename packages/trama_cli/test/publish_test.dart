@TestOn('!windows')
@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/create/project.dart';
import 'package:trama_cli/src/create/publish.dart';
import 'package:trama_core/export.dart' show sha256;

import 'support.dart';

/// Fakes of the CLIs the script calls, over `$FAKE_ROOT/bucket` (the
/// bucket or container) and `$FAKE_ROOT/live` (the Firebase site). Every
/// call is appended to `$FAKE_ROOT/calls.log`.
const _fakes = {
  'aws': r'''
#!/bin/sh
echo "aws $*" >>"$FAKE_ROOT/calls.log"
[ "$1" = s3 ] || exit 2
op=$2
shift 2
at() { echo "$FAKE_ROOT/bucket/${1#s3://*/}"; }
case $op in
  cp)
    case $1 in
      s3://*) [ -f "$(at "$1")" ] || exit 1; cp "$(at "$1")" "$2" ;;
      *) mkdir -p "$(dirname "$(at "$2")")"; cp "$1" "$(at "$2")" ;;
    esac ;;
  sync) mkdir -p "$(at "$2")"; cp -R "$1/." "$(at "$2")/" ;;
  rm) rm "$(at "$1")" ;;
  *) exit 2 ;;
esac
''',
  'gcloud': r'''
#!/bin/sh
echo "gcloud $*" >>"$FAKE_ROOT/calls.log"
[ "$1" = storage ] || exit 2
op=$2
shift 2
plain() {
  for arg in "$@"; do
    case $arg in
      --*) ;;
      *) echo "$arg" ;;
    esac
  done
}
set -- $(plain "$@")
at() { echo "$FAKE_ROOT/bucket/${1#gs://*/}"; }
case $op in
  cp)
    case $1 in
      gs://*) [ -f "$(at "$1")" ] || exit 1; cp "$(at "$1")" "$2" ;;
      *) mkdir -p "$(dirname "$(at "$2")")"; cp "$1" "$(at "$2")" ;;
    esac ;;
  rsync) mkdir -p "$(at "$2")"; cp -R "$1/." "$(at "$2")/" ;;
  rm) rm "$(at "$1")" ;;
  *) exit 2 ;;
esac
''',
  'az': r'''
#!/bin/sh
echo "az $*" >>"$FAKE_ROOT/calls.log"
[ "$1 $2" = "storage blob" ] || exit 2
op=$3
shift 3
while [ $# -gt 0 ]; do
  case $1 in
    --name) name=$2; shift ;;
    --file) file=$2; shift ;;
    --source) source=$2; shift ;;
    --destination-path) path=$2; shift ;;
  esac
  shift
done
at=$FAKE_ROOT/bucket
case $op in
  download) [ -f "$at/$name" ] || exit 1; cp "$at/$name" "$file" ;;
  upload) mkdir -p "$(dirname "$at/$name")"; cp "$file" "$at/$name" ;;
  upload-batch) mkdir -p "$at/$path"; cp -R "$source/." "$at/$path/" ;;
  delete) rm "$at/$name" ;;
  *) exit 2 ;;
esac
''',
  'curl': r'''
#!/bin/sh
echo "curl $*" >>"$FAKE_ROOT/calls.log"
url=$2
out=$4
file=$FAKE_ROOT/live/${url#"$TRAMA_PUBLIC_URL"/}
[ -f "$file" ] || exit 22
cp "$file" "$out"
''',
  'firebase': r'''
#!/bin/sh
echo "firebase $*" >>"$FAKE_ROOT/calls.log"
[ "$1" = deploy ] && [ -f firebase.json ] || exit 2
cp firebase.json "$FAKE_ROOT/firebase.json"
rm -rf "$FAKE_ROOT/live"
cp -R public "$FAKE_ROOT/live"
''',
};

/// An export of the namespace `shop` with [files] (path to content), as
/// `trama export` writes it: the files and a compact manifest listing
/// them.
String _export(String root, String name, Map<String, String> files) {
  final dir = p.join(root, name);
  for (final MapEntry(:key, :value) in files.entries) {
    File(p.join(dir, key))
      ..createSync(recursive: true)
      ..writeAsStringSync(value);
  }
  final candidates = [
    for (final file in files.keys) '{"file":"$file","hash":"x"}',
  ].join(',');
  File(p.join(dir, 'manifest.json')).writeAsStringSync(
    '{"namespace":"shop","screens":[{"candidates":[$candidates]}],'
    '"name":"$name"}',
  );
  return dir;
}

/// A fake of the publish API of trama_server for the namespace `shop`,
/// following its contract: the publish key in `Authorization: Bearer`,
/// files named by their hash and never changed, a manifest published only
/// when every file it lists is there, the last [keep] manifests kept.
final class _FakeServer {
  _FakeServer(this.key, {this.keep = 10});

  final String key;
  final int keep;
  late final HttpServer _server;

  /// `METHOD path` of every request, in order.
  final requests = <String>[];

  /// The `authorization` header of every request.
  final authorizations = <String?>[];

  /// The `content-type` of every request with a body.
  final contentTypes = <String?>[];
  final files = <String, List<int>>{};
  final manifests = <String, String>{};
  final ids = <String>[];
  String? live;
  int _clock = 0;

  String get url => 'http://127.0.0.1:${_server.port}';

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
  }

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    final path = request.uri.path;
    requests.add(
      '${request.method} $path${request.uri.hasQuery ? '?${request.uri.query}' : ''}',
    );
    authorizations.add(request.headers.value('authorization'));
    final body = await request.fold<List<int>>(
      [],
      (all, part) => all..addAll(part),
    );
    if (body.isNotEmpty) {
      contentTypes.add(request.headers.value('content-type'));
    }
    Future<void> answer(int status, Object json) async {
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json;
      if (json is String) {
        request.response.headers.contentType = ContentType.text;
        request.response.write(json);
      } else {
        request.response.write(jsonEncode(json));
      }
      await request.response.close();
    }

    Future<void> error(
      int status,
      String code,
      String message, [
      Object? details,
    ]) => answer(status, {
      'error': code,
      'message': message,
      'details': ?details,
    });

    if (request.headers.value('authorization') != 'Bearer $key') {
      return error(401, 'unauthorized', 'a valid publish key is required');
    }
    const prefix = '/publish/shop/';
    if (!path.startsWith(prefix)) return error(404, 'not-found', 'no route');
    final route = path.substring(prefix.length);
    switch ((request.method, route)) {
      case ('PUT', final String file) when file.startsWith('files/'):
        if (file.endsWith('.map.json')) {
          return error(400, 'source-map', 'source maps are not published');
        }
        final hash = RegExp(r'\.([0-9a-f]{12})\.json$').firstMatch(file)?[1];
        if (hash == null) {
          return error(400, 'bad-name', 'not a screen file name');
        }
        if (!sha256(body).startsWith(hash)) {
          return error(
            422,
            'hash-mismatch',
            'the content does not have the hash "$hash" of its name',
          );
        }
        if (files.containsKey(file)) {
          return answer(200, {'status': 'unchanged'});
        }
        files[file] = body;
        return answer(201, {'status': 'created'});
      case ('POST', 'manifest'):
        final text = utf8.decode(body);
        final listed = [
          for (final match in RegExp(r'"file" *: *"([^"]*)"').allMatches(text))
            match[1]!,
        ];
        final missing = [
          for (final file in listed)
            if (!files.containsKey(file)) file,
        ];
        if (missing.isNotEmpty) {
          return error(
            422,
            'missing-files',
            'upload every file the manifest lists before committing it',
            {
              'missing': missing,
              'mismatched': <String>[],
            },
          );
        }
        final id =
            '20261207T1200${(_clock++).toString().padLeft(2, '0')}Z-${sha256(body).substring(0, 12)}';
        manifests[id] = text;
        ids.add(id);
        if (ids.length > keep) manifests.remove(ids.removeAt(0));
        live = id;
        return answer(201, {'status': 'published', 'id': id});
      case ('POST', 'rollback'):
        final wanted = request.uri.queryParameters['id'];
        if (wanted != null) {
          if (!ids.contains(wanted)) {
            return error(
              404,
              'unknown-id',
              '"$wanted" is not a kept manifest (see history)',
            );
          }
          live = wanted;
        } else {
          final at = ids.indexOf(live ?? '');
          if (at <= 0) {
            return error(
              409,
              'oldest',
              '$live is the oldest manifest kept; nothing to roll back to',
            );
          }
          live = ids[at - 1];
        }
        return answer(200, {'status': 'rolled-back', 'id': live});
      case ('GET', 'history'):
        return answer(
          200,
          [for (final id in ids) id == live ? '* $id\n' : '  $id\n'].join(),
        );
      case ('GET', 'current'):
        if (live == null) return error(404, 'not-found', 'nothing published');
        return answer(200, manifests[live]!);
    }
    return error(404, 'not-found', 'no route');
  }
}

/// An export of the namespace `shop` with [screens] (screen path to
/// content), named as `trama export` names them: each file with the start
/// of its SHA-256, plus a source map next to it.
String _hashedExport(String root, String name, Map<String, String> screens) {
  final dir = p.join(root, name);
  final candidates = <String>[];
  for (final MapEntry(:key, :value) in screens.entries) {
    final hash = sha256(utf8.encode(value));
    final file = 'files/$key.${hash.substring(0, 12)}.json';
    File(p.join(dir, file))
      ..createSync(recursive: true)
      ..writeAsStringSync(value);
    File(p.join(dir, 'files/$key.${hash.substring(0, 12)}.map.json'))
        .writeAsStringSync('{"map":true}');
    candidates.add('{"file":"$file","hash":"$hash"}');
  }
  File(p.join(dir, 'manifest.json')).writeAsStringSync(
    '{"namespace":"shop","screens":[{"candidates":[${candidates.join(',')}]}],'
    '"name":"$name"}',
  );
  return dir;
}

void main() {
  for (final publish in Publish.values.where((p) => p != Publish.bff)) {
    group(publish.label, () {
      late String root;
      late String script;
      late Map<String, String> environment;

      /// The bucket, or the live site of Firebase.
      String store(String path) => p.join(
        root,
        publish == Publish.firebase ? 'live' : 'bucket',
        'trama',
        'shop',
        path,
      );

      Future<ProcessResult> run(List<String> args, {int keep = 10}) =>
          Process.run(
            'sh',
            [script, ...args],
            environment: {...environment, 'TRAMA_KEEP': '$keep'},
            workingDirectory: root,
          );

      String manifest() => File(store('manifest.json')).readAsStringSync();

      List<String> history() =>
          File(store('manifests/index.txt')).readAsLinesSync();

      setUp(() {
        root = temporary('trama_publish').path;
        final bin = Directory(p.join(root, 'bin'))..createSync();
        for (final MapEntry(:key, :value) in _fakes.entries) {
          final file = File(p.join(bin.path, key))
            ..writeAsStringSync(value.trimLeft());
          Process.runSync('chmod', ['+x', file.path]);
        }
        script = p.join(root, 'trama_publish.sh');
        File(script).writeAsStringSync(
          projectFiles(
            Project(
              name: 'shop',
              layout: Layout.three,
              ci: Ci.none,
              publish: publish,
            ),
          )[publishScriptPath]!,
        );
        environment = {
          'PATH': '${bin.path}:${Platform.environment['PATH']}',
          'FAKE_ROOT': root,
          'TRAMA_S3_BUCKET': 'b',
          'TRAMA_GCS_BUCKET': 'b',
          'TRAMA_AZURE_CONTAINER': 'b',
          'TRAMA_FIREBASE_PROJECT': 'shop-project',
          'TRAMA_PUBLIC_URL': 'https://shop.web.app',
        };
      });

      test('publishes the files first and the manifest last, keeps the '
          'manifests and rolls back', () async {
        final nothing = await run(['current']);
        expect(nothing.exitCode, 1);
        expect(nothing.stderr, contains('nothing published at'));

        final v1 = _export(root, 'v1', {'files/home.aaa.json': '{"v":1}'});
        final first = await run(['publish', v1]);
        expect(first.exitCode, 0, reason: '${first.stderr}');
        expect(first.stdout, contains('published'));
        expect(manifest(), contains('"name":"v1"'));
        expect(history(), hasLength(1));

        final log = File(p.join(root, 'calls.log')).readAsLinesSync();
        if (publish != Publish.firebase) {
          final files = log.indexWhere((line) => line.contains('v1/files'));
          final live = log.lastIndexWhere(
            (line) =>
                line.contains('$v1/manifest.json') &&
                line.contains('shop/manifest.json'),
          );
          expect(files, isNonNegative, reason: log.join('\n'));
          expect(live, greaterThan(files), reason: log.join('\n'));
          expect(log[live], contains('max-age=60'));
          expect(log[files], contains('immutable'));
        } else {
          final config = File(p.join(root, 'firebase.json')).readAsStringSync();
          expect(config, contains('"public": "public"'));
          expect(config, contains('max-age=60'));
        }

        // Later: a new file; the old one stays for older apps.
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        final v2 = _export(root, 'v2', {
          'files/sub/list.bbb.json': '{"v":2}',
        });
        expect((await run(['publish', v2])).exitCode, 0);
        expect(manifest(), contains('"name":"v2"'));
        expect(File(store('files/sub/list.bbb.json')).existsSync(), isTrue);
        expect(File(store('files/home.aaa.json')).existsSync(), isTrue);
        final ids = history();
        expect(ids, hasLength(2));
        expect((await run(['history'])).stdout, '  ${ids[0]}\n* ${ids[1]}\n');
        expect((await run(['current'])).stdout, contains('"name":"v2"'));

        final back = await run(['rollback']);
        expect(back.exitCode, 0, reason: '${back.stderr}');
        expect(manifest(), contains('"name":"v1"'));
        expect(File(store('files/sub/list.bbb.json')).existsSync(), isTrue);
        expect((await run(['history'])).stdout, '* ${ids[0]}\n  ${ids[1]}\n');
        final none = await run(['rollback']);
        expect(none.exitCode, 1);
        expect(none.stderr, contains('nothing to roll back to'));

        // Forward again, by id.
        expect((await run(['rollback', ids[1]])).exitCode, 0);
        expect(manifest(), contains('"name":"v2"'));
        expect((await run(['rollback', 'nope'])).exitCode, 1);
      });

      test('keeps only TRAMA_KEEP manifests', () async {
        final ids = <String>[];
        for (final name in ['v1', 'v2', 'v3']) {
          final dir = _export(root, name, {'files/$name.json': name});
          final run1 = await run(['publish', dir], keep: 2);
          expect(run1.exitCode, 0, reason: '${run1.stderr}');
          ids.add(RegExp(r'published (\S+)').firstMatch('${run1.stdout}')![1]!);
          await Future<void>.delayed(const Duration(milliseconds: 1100));
        }
        expect(history(), ids.sublist(1));
        expect(File(store('manifests/${ids[0]}.json')).existsSync(), isFalse);
        expect(File(store('manifests/${ids[2]}.json')).existsSync(), isTrue);
        expect(manifest(), contains('"name":"v3"'));
        // Object storage never deletes files; Firebase keeps those the kept
        // manifests list.
        expect(
          File(store('files/v1.json')).existsSync(),
          publish != Publish.firebase,
        );
        expect(File(store('files/v2.json')).existsSync(), isTrue);
      });

      test('says what is missing', () async {
        final empty = Directory(p.join(root, 'empty'))..createSync();
        final noExport = await run(['publish', empty.path]);
        expect(noExport.exitCode, 1);
        expect(noExport.stderr, contains('run trama export first'));
        expect((await run(['what'])).stderr, contains('usage'));
        environment.remove(switch (publish) {
          Publish.s3 => 'TRAMA_S3_BUCKET',
          Publish.gcs => 'TRAMA_GCS_BUCKET',
          Publish.azure => 'TRAMA_AZURE_CONTAINER',
          Publish.firebase => 'TRAMA_PUBLIC_URL',
          Publish.bff => throw StateError('bff has its own group'),
        });
        final unset = await run(['history']);
        expect(unset.exitCode, 1);
        expect(unset.stderr, contains('set TRAMA_'));
      });
    });
  }

  group('trama_server (bff)', () {
    const key = '0123456789abcdef0123456789abcdef';
    late String root;
    late String script;
    late _FakeServer server;
    late Map<String, String> environment;

    Future<ProcessResult> run(
      List<String> args, {
      Map<String, String> with_ = const {},
    }) => Process.run(
      'sh',
      [script, ...args],
      environment: {...environment, ...with_},
      workingDirectory: root,
    );

    List<String> curlCalls() {
      final log = File(p.join(root, 'calls.log'));
      return log.existsSync() ? log.readAsLinesSync() : [];
    }

    setUp(() async {
      root = temporary('trama_publish_bff').path;
      // curl itself, through a wrapper that logs its command line.
      final curl = Process.runSync('sh', ['-c', 'command -v curl']);
      final bin = Directory(p.join(root, 'bin'))..createSync();
      final wrapper = File(p.join(bin.path, 'curl'))
        ..writeAsStringSync(
          '#!/bin/sh\n'
          'echo "curl \$*" >>"\$FAKE_ROOT/calls.log"\n'
          'exec ${'${curl.stdout}'.trim()} "\$@"\n',
        );
      Process.runSync('chmod', ['+x', wrapper.path]);
      script = p.join(root, 'trama_publish.sh');
      File(script).writeAsStringSync(
        projectFiles(
          const Project(
            name: 'shop',
            layout: Layout.single,
            ci: Ci.none,
            publish: Publish.bff,
          ),
        )[publishScriptPath]!,
      );
      server = _FakeServer(key, keep: 2);
      await server.start();
      addTearDown(server.close);
      environment = {
        'PATH': '${bin.path}:${Platform.environment['PATH']}',
        'FAKE_ROOT': root,
        'TRAMA_SERVER_URL': '${server.url}/',
        'TRAMA_PUBLISH_KEY': key,
      };
    });

    test('uploads every file but the source maps, then the manifest, and '
        'rolls back', () async {
      final nothing = await run(['current']);
      expect(nothing.exitCode, 1);
      expect(nothing.stderr, contains('nothing published at bff:'));

      final v1 = _hashedExport(root, 'v1', {
        'home': '{"v":1}',
        'cards/bill': '{"bill":1}',
      });
      final first = await run(['publish', v1]);
      expect(first.exitCode, 0, reason: '${first.stderr}');
      expect(first.stdout, contains('uploaded 2 files (0 already there)'));
      final id1 = RegExp(
        r'published (\S+) to bff:',
      ).firstMatch('${first.stdout}')![1]!;
      expect(server.live, id1);
      expect(server.files.keys, hasLength(2));
      expect(server.files.keys.where((f) => f.endsWith('.map.json')), isEmpty);
      // Every file first, the manifest last.
      expect(server.requests.last, 'POST /publish/shop/manifest');
      expect(
        server.requests.sublist(
          server.requests.length - 3,
          server.requests.length - 1,
        ),
        everyElement(startsWith('PUT /publish/shop/files/')),
      );
      expect(server.contentTypes, everyElement('application/json'));
      expect(server.authorizations, everyElement('Bearer $key'));
      // The bytes travel unchanged (--data-binary): the hashes match.
      expect(
        utf8.decode(server.files.values.first),
        anyOf('{"v":1}', '{"bill":1}'),
      );

      // Again with a new screen: the unchanged one is accepted as is.
      final v2 = _hashedExport(root, 'v2', {
        'home': '{"v":1}',
        'list': '{"v":2}',
      });
      final second = await run(['publish', v2]);
      expect(second.exitCode, 0, reason: '${second.stderr}');
      expect(second.stdout, contains('uploaded 1 files (1 already there)'));
      final id2 = server.live!;
      expect((await run(['history'])).stdout, '  $id1\n* $id2\n');
      expect((await run(['current'])).stdout, contains('"name":"v2"'));

      final back = await run(['rollback']);
      expect(back.exitCode, 0, reason: '${back.stderr}');
      expect(back.stdout, contains('rolled back'));
      expect(back.stdout, contains(id1));
      expect(server.live, id1);
      final none = await run(['rollback']);
      expect(none.exitCode, 1);
      expect(
        none.stderr,
        contains('HTTP 409 oldest: $id1 is the oldest manifest kept'),
      );
      expect((await run(['rollback', id2])).exitCode, 0);
      expect(server.live, id2);
      final unknown = await run(['rollback', 'nope']);
      expect(unknown.exitCode, 1);
      expect(
        unknown.stderr,
        contains('HTTP 404 unknown-id: "nope" is not a kept manifest'),
      );
      expect(server.requests.last, 'POST /publish/shop/rollback?id=nope');
      final odd = await run(['rollback', 'a&b=c']);
      expect(odd.exitCode, 1);
      expect(odd.stderr, contains('is not a kept manifest'));

      // The key never shows on a command line, in the output or the errors.
      final calls = curlCalls();
      expect(calls, isNotEmpty);
      for (final line in [...calls, '${first.stdout}', '${first.stderr}']) {
        expect(line, isNot(contains(key)));
      }
      expect(calls.first, contains('--config -'));
    });

    test('fails with the error of the server', () async {
      final missing = _hashedExport(root, 'v1', {'home': '{"v":1}'});
      File(
        p.join(missing, 'manifest.json'),
      ).writeAsStringSync(
        '{"screens":[{"candidates":[{"file":"files/x.000000000000.json"}]}]}',
      );
      final refused = await run(['publish', missing]);
      expect(refused.exitCode, 1);
      expect(
        refused.stderr,
        allOf(
          contains('POST manifest: HTTP 422 missing-files: upload every file'),
          contains('files/x.000000000000.json'),
        ),
      );

      final tampered = _hashedExport(root, 'v2', {'home': '{"v":2}'});
      for (final file in Directory(p.join(tampered, 'files')).listSync()) {
        if (!file.path.endsWith('.map.json')) {
          (file as File).writeAsStringSync('{"v":3}');
        }
      }
      final mismatch = await run(['publish', tampered]);
      expect(mismatch.exitCode, 1);
      expect(mismatch.stderr, contains('HTTP 422 hash-mismatch'));

      final wrongKey = await run(
        ['history'],
        with_: {'TRAMA_PUBLISH_KEY': 'f' * 32},
      );
      expect(wrongKey.exitCode, 1);
      expect(wrongKey.stderr, contains('GET history: HTTP 401 unauthorized'));
      expect(wrongKey.stderr, isNot(contains('f' * 32)));

      await server.close();
      final down = await run(['history']);
      expect(down.exitCode, 1);
      expect(down.stderr, contains('could not reach'));
    });

    test('says what is missing or unsafe before sending anything', () async {
      final empty = Directory(p.join(root, 'empty'))..createSync();
      expect(
        (await run(['publish', empty.path])).stderr,
        contains('run trama export first'),
      );
      for (final (variables, message) in [
        (<String, String>{'TRAMA_SERVER_URL': ''}, 'set TRAMA_SERVER_URL'),
        (<String, String>{'TRAMA_PUBLISH_KEY': ''}, 'set TRAMA_PUBLISH_KEY'),
        ({'TRAMA_PUBLISH_KEY': 'with space'}, 'printable ASCII'),
        ({'TRAMA_PUBLISH_KEY': 'with"quote'}, 'printable ASCII'),
        ({'TRAMA_PUBLISH_KEY': r'back\slash'}, 'printable ASCII'),
        ({'TRAMA_SERVER_URL': 'http://screens.example.com'}, 'travel in clear'),
        ({'TRAMA_SERVER_URL': 'screens.example.com'}, 'must be the URL'),
        ({'TRAMA_NAMESPACE': 'Shop'}, 'not a namespace'),
        ({'TRAMA_NAMESPACE': 'shop/../x'}, 'not a namespace'),
      ]) {
        final refused = await run(['history'], with_: variables);
        expect(refused.exitCode, 1, reason: '$variables');
        expect(refused.stderr, contains(message), reason: '$variables');
      }
      expect(server.requests, isEmpty);
      expect(curlCalls(), isEmpty);
      // Plain HTTP beyond localhost only when asked for (a local network).
      final allowed = await run(
        ['history'],
        with_: {
          'TRAMA_SERVER_URL': 'http://0.0.0.0:1',
          'TRAMA_ALLOW_HTTP': 'true',
        },
      );
      expect(allowed.exitCode, 1);
      expect(allowed.stderr, contains('could not reach http://0.0.0.0:1'));
    });
  });

  group('trama create --publish', () {
    test('adds the script and the publish jobs of the CI', () {
      for (final layout in Layout.values) {
        for (final ci in Ci.values) {
          final files = projectFiles(
            Project(
              name: 'my_shop',
              layout: layout,
              ci: ci,
              publish: Publish.gcs,
            ),
          );
          final script = files[publishScriptPath]!;
          expect(script, contains(r'provider=${TRAMA_PROVIDER:-gcs}'));
          expect(script, contains(r'namespace=${TRAMA_NAMESPACE:-my_shop}'));
          expect(files['README.md'], contains('scripts/trama_publish.sh'));
          final export = layout == Layout.three
              ? 'screens/build/publish/my_shop'
              : 'build/publish/my_shop';
          switch (ci) {
            case Ci.github:
              final workflow = files['.github/workflows/trama.yml']!;
              expect(workflow, contains('  publish:\n    needs: check'));
              expect(workflow, contains('google-github-actions/auth@v2'));
              expect(
                workflow,
                contains('sh scripts/trama_publish.sh publish $export'),
              );
            case Ci.gitlab:
              final pipeline = files['.gitlab-ci.yml']!;
              expect(pipeline, contains('trama:publish:'));
              expect(pipeline, contains('image: google/cloud-sdk:slim'));
              expect(
                pipeline,
                contains('sh scripts/trama_publish.sh publish $export'),
              );
            case Ci.none:
              break;
          }
        }
      }
      expect(
        projectFiles(
          const Project(name: 'shop', layout: Layout.three, ci: Ci.github),
        ),
        isNot(contains(publishScriptPath)),
      );
    });

    test('every provider logs in with its official action or CLI', () {
      for (final (publish, github, gitlab) in [
        (
          Publish.s3,
          'aws-actions/configure-aws-credentials@v4',
          'amazon/aws-cli',
        ),
        (Publish.gcs, 'google-github-actions/setup-gcloud@v2', 'gcloud auth'),
        (Publish.azure, 'azure/login@v2', 'az login --service-principal'),
        (
          Publish.firebase,
          'npm install --global firebase-tools',
          'npm install --global firebase-tools',
        ),
        (
          Publish.bff,
          r'TRAMA_PUBLISH_KEY: ${{ secrets.TRAMA_PUBLISH_KEY }}',
          'apk add --no-cache curl',
        ),
      ]) {
        Map<String, String> files(Ci ci) => projectFiles(
          Project(name: 'shop', layout: Layout.three, ci: ci, publish: publish),
        );
        final workflow = files(Ci.github)['.github/workflows/trama.yml']!;
        expect(workflow, contains(github));
        // OpenID Connect only where a cloud login uses it.
        expect(
          workflow.contains('id-token: write'),
          publish != Publish.bff,
          reason: publish.name,
        );
        expect(files(Ci.gitlab)['.gitlab-ci.yml'], contains(gitlab));
      }
    });

    test('bff publishes with curl, the server URL and the publish key', () {
      Map<String, String> files(Ci ci) => projectFiles(
        Project(
          name: 'shop',
          layout: Layout.single,
          ci: ci,
          publish: Publish.bff,
        ),
      );
      final workflow = files(Ci.github)['.github/workflows/trama.yml']!;
      expect(
        workflow,
        allOf(
          contains(r'TRAMA_SERVER_URL: ${{ vars.TRAMA_SERVER_URL }}'),
          contains(r'TRAMA_PUBLISH_KEY: ${{ secrets.TRAMA_PUBLISH_KEY }}'),
          contains('sh scripts/trama_publish.sh publish build/publish/shop'),
          isNot(contains('aws')),
          isNot(contains('google-github-actions')),
        ),
      );
      final pipeline = files(Ci.gitlab)['.gitlab-ci.yml']!;
      expect(
        pipeline,
        allOf(
          contains('image: alpine:3'),
          contains('TRAMA_SERVER_URL and TRAMA_PUBLISH_KEY'),
          contains('sh scripts/trama_publish.sh publish build/publish/shop'),
        ),
      );
      final script = files(Ci.none)[publishScriptPath]!;
      expect(script, contains(r'provider=${TRAMA_PROVIDER:-bff}'));
      expect(script, contains('curl --config -'));
      expect(files(Ci.none)['README.md'], contains('BearerAuthSource'));
    });

    test('the generated files say they are a starting point', () {
      for (final publish in Publish.values) {
        for (final ci in [Ci.github, Ci.gitlab]) {
          final files = projectFiles(
            Project(
              name: 'shop',
              layout: Layout.three,
              ci: ci,
              publish: publish,
            ),
          );
          for (final path in [
            publishScriptPath,
            ci == Ci.github ? '.github/workflows/trama.yml' : '.gitlab-ci.yml',
            'README.md',
          ]) {
            expect(
              // The words, across line breaks and comment markers.
              files[path]!.toLowerCase().replaceAll(RegExp(r'[\s#]+'), ' '),
              allOf(contains('starting point'), contains('no responsibility')),
              reason: path,
            );
          }
        }
      }
    });

    test('the site shows the script that trama create writes', () {
      final page = File(p.join(cliRoot, 'doc', 'guides', 'publishing.md'));
      expect(
        page.readAsStringSync(),
        contains(
          projectFiles(
            const Project(
              name: 'shop',
              layout: Layout.three,
              ci: Ci.none,
              publish: Publish.s3,
            ),
          )[publishScriptPath]!.trim(),
        ),
        reason:
            'copy templates/publish/trama_publish.sh.tmpl (shop, s3) into '
            'the page',
      );
    });
  });
}
