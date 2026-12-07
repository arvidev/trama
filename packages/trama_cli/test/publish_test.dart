@TestOn('!windows')
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/create/project.dart';
import 'package:trama_cli/src/create/publish.dart';
import 'package:trama_cli/src/create/templates.dart';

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

void main() {
  for (final publish in Publish.values) {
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
          publishScript(
            Project(
              name: 'shop',
              layout: Layout.three,
              ci: Ci.none,
              publish: publish,
            ),
          ),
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
        });
        final unset = await run(['history']);
        expect(unset.exitCode, 1);
        expect(unset.stderr, contains('set TRAMA_'));
      });
    });
  }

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
      ]) {
        final project = Project(
          name: 'shop',
          layout: Layout.three,
          ci: Ci.github,
          publish: publish,
        );
        expect(githubWorkflow(project), contains(github));
        expect(gitlabCi(project), contains(gitlab));
      }
    });

    test('the site shows the script that trama create writes', () {
      final page = File(
        p.join(repositoryRoot, 'website', 'docs', 'guides', 'publishing.md'),
      );
      if (!page.existsSync()) return markTestSkipped('no website/ here');
      expect(
        page.readAsStringSync(),
        contains(
          publishScript(
            const Project(
              name: 'shop',
              layout: Layout.three,
              ci: Ci.none,
              publish: Publish.s3,
            ),
          ).trim(),
        ),
        reason: 'copy publishScriptTemplate (shop, s3) into the page',
      );
    });
  });
}
