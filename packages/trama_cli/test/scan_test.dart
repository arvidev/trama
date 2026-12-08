import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/commands/export.dart';
import 'package:trama_cli/src/scan.dart';

import 'support.dart';

/// Writes [files] in a new package and scans it.
PackageScan _scan(Map<String, String> files) {
  final root = temporary('trama_scan').path;
  files.forEach(
    (path, text) => File(p.join(root, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(text),
  );
  return scanPackage(root);
}

Map<String, ScannedClass> _byName(PackageScan scan) => {
  for (final found in scan.classes) found.name: found,
};

void main() {
  test('a TramaScreens is the entry of the export; a second one is a '
      'problem and modules are not checked then', () {
    final scan = _scan({
      'lib/acme_screens.dart': '''
final class AcmeScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [_ShopModule()];
}

final class _ShopModule extends TramaModule {
  _ShopModule(this.x);
  final int x;
}
''',
    });
    expect(scan.entry?.name, 'AcmeScreens');
    expect(scan.entry?.isScreens, isTrue);
    expect(scan.modules.single.name, '_ShopModule');
    expect(scan.moduleProblems, isEmpty);

    final two = _scan({
      'lib/a.dart': 'final class A extends TramaScreens {}',
      'lib/b.dart': 'final class B extends TramaScreens {}',
    });
    expect(two.entry?.name, 'A');
    expect(two.moduleProblems.single, contains('second TramaScreens'));
  });

  test('finds modules and screens in any folder, directly or through '
      'classes of the package', () {
    final scan = _scan({
      'lib/a/b/c/deep.dart': '''
import 'package:trama/widgets.dart' as dsl;

abstract class Base<T extends Map<String, Object?>> extends dsl.Screen {
  Base(super.id);
}

sealed class Sealed extends Base<Map<String, Object?>> {
  Sealed(super.id);
}

final class Deep extends Sealed {
  Deep() : super("x/deep");
}

base class Other extends Object {}
''',
      'lib/module.dart': '''
final class XModule extends TramaModule {
  @override
  String get namespace => 'x';

  @override
  List<Screen> get screens => [Deep()];
}

abstract class Shared extends TramaModule {}
''',
      'test/not_lib.dart': 'final class T extends Screen {}',
    });
    final found = _byName(scan);
    expect(
      found.keys,
      unorderedEquals(['Base', 'Sealed', 'Deep', 'XModule', 'Shared']),
    );
    expect(found['Base']!.isAbstract, isTrue);
    expect(found['Sealed']!.isAbstract, isTrue);
    expect(found['Deep']!.isAbstract, isFalse);
    expect(found['Deep']!.id, 'x/deep');
    expect(found['Deep']!.file, 'lib/a/b/c/deep.dart');
    expect(found['XModule']!.namespace, 'x');
    expect(scan.modules.map((m) => m.name), ['XModule']);
    expect(scan.screens.map((s) => s.name), ['Deep']);
    expect(scan.moduleProblems, isEmpty);
  });

  test('comments and strings do not declare classes', () {
    final scan = _scan({
      'lib/a.dart': r'''
// final class A extends Screen {}
/* final class B extends Screen {} /* nested */ */
/// final class C extends Screen {}
const text = 'final class D extends Screen {}';
const raw = r"final class E extends Screen {}";
const triple = """
final class F extends Screen {}
""";
final interpolated = 'x ${'final class G extends Screen {}'} y';
final class Real extends Screen {
  Real() : super('a/real');
}
''',
    });
    expect(scan.classes.map((c) => c.name), ['Real']);
  });

  test('a part file belongs to its library', () {
    final scan = _scan({
      'lib/home/home.dart': "part 'home_screen.dart';\n",
      'lib/home/home_screen.dart': '''
part of 'home.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('a/home');
}
''',
      'lib/named.dart': 'library shop.named;\n\npart "named_part.dart";\n',
      'lib/named_part.dart': '''
part of shop.named;

final class NamedScreen extends Screen {
  NamedScreen() : super('a/named');
}
''',
      'lib/lost.dart': '''
part of unknown.library;

final class LostScreen extends Screen {
  LostScreen() : super('a/lost');
}
''',
    });
    final found = _byName(scan);
    expect(found['HomeScreen']!.file, 'lib/home/home_screen.dart');
    expect(found['HomeScreen']!.library, 'lib/home/home.dart');
    expect(found['NamedScreen']!.library, 'lib/named.dart');
    expect(found['LostScreen']!.library, isNull);
    expect(found['LostScreen']!.isImportable, isFalse);
  });

  test('modules the export cannot create', () {
    final scan = _scan({
      'lib/ok.dart': '''
final class Implicit extends TramaModule {}
final class Const extends TramaModule { const Const(); }
final class Optional extends TramaModule { Optional([int x = 1]); }
final class Named extends TramaModule { Named({int x = 1}); }
final class WithFactory extends TramaModule {
  factory WithFactory() => WithFactory._();
  WithFactory._();
}
final class Instance extends TramaModule {
  static final instance = Instance();
}
''',
      'lib/bad.dart': '''
final class Positional extends TramaModule { Positional(this.x); final int x; }
final class Required extends TramaModule {
  Required({required this.x});
  final int x;
}
final class OnlyNamed extends TramaModule { OnlyNamed.create(); }
final class _Private extends TramaModule {}
''',
    });
    final found = _byName(scan);
    for (final name in [
      'Implicit',
      'Const',
      'Optional',
      'Named',
      'WithFactory',
      'Instance',
    ]) {
      expect(found[name]!.constructorProblem, isNull, reason: name);
    }
    expect(
      found['Positional']!.constructorProblem,
      'has a constructor with arguments',
    );
    expect(
      found['Required']!.constructorProblem,
      'has a constructor with required named arguments',
    );
    expect(
      found['OnlyNamed']!.constructorProblem,
      'has only named constructors',
    );
    expect(scan.moduleProblems, [
      contains('lib/bad.dart: Positional has a constructor with arguments'),
      contains('Required has a constructor with required named arguments'),
      contains('OnlyNamed has only named constructors'),
      contains('the module _Private is private'),
    ]);
  });

  test('the export script creates the modules and declares every class', () {
    final scan = _scan({
      'lib/shop_module.dart': '''
final class ShopModule extends TramaModule {
  String get namespace => 'shop';
  List<Screen> get screens => [HomeScreen(), _Hidden()];
}

final class _Hidden extends Screen {
  _Hidden() : super('shop/hidden');
}
''',
      'lib/home/home_screen.dart': '''
final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');
}
''',
    });
    final script = generateExportScript('shop', scan);
    expect(script, '''
// Generated by trama export; do not edit.
import 'dart:io';

import 'package:trama/export.dart';
import 'package:shop/shop_module.dart' as i0;
import 'package:shop/home/home_screen.dart' as i1;

Future<void> main(List<String> args) async {
  exitCode = await runExport(
    args,
    [
      i0.ShopModule(),
    ],
    declared: [
      DeclaredClass.module('lib/shop_module.dart', 'ShopModule', type: i0.ShopModule),
      DeclaredClass.screen('lib/home/home_screen.dart', 'HomeScreen', type: i1.HomeScreen),
      DeclaredClass.screen('lib/shop_module.dart', '_Hidden'),
    ],
    package: 'shop',
  );
}
''');
  });
}
