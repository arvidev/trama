import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/create/project.dart';
import 'package:trama_cli/src/create/publish.dart';
import 'package:trama_cli/src/create/templates.dart';
import 'package:trama_cli/src/package_files.dart';

import 'support.dart';

/// Every combination of the options of `trama create`.
Iterable<Project> _projects() sync* {
  for (final layout in Layout.values) {
    for (final ci in Ci.values) {
      for (final sample in [false, true]) {
        for (final publish in [null, ...Publish.values]) {
          for (final local in [null, '/clone/packages']) {
            yield Project(
              name: 'my_shop',
              layout: layout,
              ci: ci,
              sample: sample,
              skills: true,
              publish: publish,
              localPackages: local,
            );
          }
        }
      }
    }
  }
}

void main() {
  group('the files of trama_cli', () {
    test('are found from package:trama_cli: this package', () {
      expect(p.equals(packageRoot(), cliRoot), isTrue);
      final files = PackageFiles.current();
      expect(p.equals(files.root, cliRoot), isTrue);
      expect(
        files.folder('skills', extensions: {'.md'}).keys,
        containsAll(['README.md', 'trama-screens/SKILL.md']),
      );
      expect(
        files.folder('doc', extensions: {'.md', '.mdx'}).keys,
        containsAll([
          'README.md',
          'guide/screens/lists.md',
          'api/trama_widgets.md',
        ]),
      );
      expect(
        files.read('templates/screens/home.dart.tmpl'),
        contains("super('{{namespace}}/home')"),
      );
    });

    test('without package:trama_cli (a compiled binary), say how to run '
        'trama instead', () {
      for (final resolve in <Uri? Function(Uri)>[
        (_) => null,
        (_) => throw UnsupportedError('no packages in AOT'),
        (_) => Uri.parse('https://example.com/trama_cli/lib/'),
      ]) {
        expect(
          () => packageRoot(resolve: resolve),
          throwsA(
            isA<PackageFilesError>().having(
              (error) => error.message,
              'message',
              allOf([
                contains('cannot find the files of trama_cli'),
                contains('dart compile exe'),
                contains('dart pub global activate trama_cli'),
                contains('dart run trama_cli:trama'),
              ]),
            ),
          ),
        );
      }
      expect(
        packageRoot(resolve: (_) => Uri.file('/opt/trama_cli/lib/')),
        p.normalize('/opt/trama_cli'),
      );
    });

    test('a folder or file missing from the package names it', () {
      final empty = PackageFiles(temporary('trama_package').path);
      Matcher names(String path) => throwsA(
        isA<PackageFilesError>().having(
          (error) => error.message,
          'message',
          allOf([
            contains('$path is missing from the trama_cli package at '),
            contains('install it again'),
          ]),
        ),
      );
      expect(
        () => empty.folder('skills', extensions: {'.md'}),
        names('skills'),
      );
      expect(
        () => empty.read('templates/README.md.tmpl'),
        names('templates/README.md.tmpl'),
      );
      expect(
        () => projectFiles(
          const Project(name: 'shop', layout: Layout.three, ci: Ci.none),
          files: empty,
        ),
        throwsA(isA<PackageFilesError>()),
      );
    });
  });

  group('the templates', () {
    test('every combination fills every tag, and every template is used', () {
      final package = PackageFiles.current();
      final used = <String>{};
      for (final project in _projects()) {
        used.addAll(projectTemplates(project, package).values);
        for (final MapEntry(key: path, value: text) in projectFiles(
          project,
        ).entries) {
          // GitHub Actions has its own ${{ ... }}, with spaces.
          expect(
            text.replaceAll(r'${{ ', ''),
            isNot(contains('{{')),
            reason: path,
          );
        }
      }
      final all = package
          .folder(templatesFolder, extensions: {templateExtension})
          .keys
          .map(
            (path) => path.substring(0, path.length - templateExtension.length),
          );
      expect(used, unorderedEquals(all));
    });
  });

  group('renderTemplate', () {
    const values = <String, Object>{
      'name': 'shop',
      'yes': true,
      'no': false,
    };

    test('fills names and keeps or drops sections', () {
      expect(renderTemplate('a {{name}} b', values), 'a shop b');
      expect(
        renderTemplate(
          '[{{#yes}}y{{/yes}}{{#no}}n{{/no}}{{^no}}!{{/no}}]',
          values,
        ),
        '[y!]',
      );
      expect(
        renderTemplate(
          '{{#yes}}{{#no}}x{{/no}}{{^no}}{{name}}{{/no}}{{/yes}}',
          values,
        ),
        'shop',
      );
    });

    test('a line with only a section tag goes away with its line break', () {
      expect(
        renderTemplate(
          'a\n{{#yes}}\nb\n{{/yes}}\n  {{#no}}\nc\n{{/no}}\nd\n',
          values,
        ),
        'a\nb\nd\n',
      );
    });

    test(r'leaves ${{ vars.X }} of GitHub Actions alone', () {
      expect(
        renderTemplate(r'role: ${{ vars.ROLE }} {{name}}', values),
        r'role: ${{ vars.ROLE }} shop',
      );
    });

    test('a tag without its value or an open section is an error', () {
      Matcher fails(String message) => throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'x.tmpl: $message',
        ),
      );
      expect(
        () => renderTemplate('{{other}}', values, source: 'x.tmpl'),
        fails('{{other}} has no value'),
      );
      expect(
        () => renderTemplate('{{#name}}{{/name}}', values, source: 'x.tmpl'),
        fails('{{#name}} is not a flag'),
      );
      expect(
        () => renderTemplate('{{#yes}}', values, source: 'x.tmpl'),
        fails('{{#yes}} is not closed'),
      );
      expect(
        () => renderTemplate('{{#yes}}{{/no}}', values, source: 'x.tmpl'),
        fails('{{/no}} closes no section'),
      );
    });
  });
}
