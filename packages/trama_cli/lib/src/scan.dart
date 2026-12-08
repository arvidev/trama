import 'dart:io';

import 'package:path/path.dart' as p;

/// What a [ScannedClass] extends.
enum ScannedKind {
  /// `Screen`.
  screen,

  /// `TramaModule`.
  module,

  /// `TramaScreens`, the modules of a base_sdui.
  screens,
}

/// A class of `lib/` that extends `Screen`, `TramaModule` or
/// `TramaScreens`, directly or through other classes of the package, as
/// [scanPackage] finds it.
final class ScannedClass {
  /// The class [name], declared in [file].
  const ScannedClass({
    required this.name,
    required this.file,
    required this.library,
    required this.kind,
    required this.isAbstract,
    this.id,
    this.namespace,
    this.constructorProblem,
  });

  /// The name of the class, as `HomeScreen`.
  final String name;

  /// The file that declares it, relative to the package with `/`, as
  /// `lib/home/home_screen.dart`.
  final String file;

  /// The library to import to reach the class: [file], or the library a
  /// `part` file belongs to; `null` when that library is not known.
  final String? library;

  /// What the class extends.
  final ScannedKind kind;

  /// Whether the class extends `TramaModule`.
  bool get isModule => kind == ScannedKind.module;

  /// Whether the class extends `TramaScreens`.
  bool get isScreens => kind == ScannedKind.screens;

  /// Whether the class extends `Screen`.
  bool get isScreen => kind == ScannedKind.screen;

  /// Whether the class is `abstract` (or `sealed`): neither exported nor
  /// required in a module.
  final bool isAbstract;

  /// The id the class passes to `super(...)`, when it is a literal.
  final String? id;

  /// The `namespace` of a module, when it is a literal.
  final String? namespace;

  /// Why the export cannot create the module (or the `TramaScreens`) with
  /// `Name()`, or `null`.
  final String? constructorProblem;

  /// Whether the name starts with `_`: the export reaches it only by name.
  bool get isPrivate => name.startsWith('_');

  /// Whether the generated script can name the class (`prefix.Name`).
  bool get isImportable => !isPrivate && library != null;
}

/// What [scanPackage] found in a package.
final class PackageScan {
  /// The scan of [classes].
  const PackageScan(this.classes);

  /// Every class of `lib/` that extends `Screen`, `TramaModule` or
  /// `TramaScreens`, abstract ones included, by file and then position.
  final List<ScannedClass> classes;

  /// The `TramaScreens` the export starts from, when the package declares
  /// one that is not abstract: then the export takes its modules instead
  /// of creating every module of `lib/`.
  ScannedClass? get entry {
    for (final found in classes) {
      if (found.isScreens && !found.isAbstract) return found;
    }
    return null;
  }

  /// The modules the export creates: not abstract.
  List<ScannedClass> get modules => [
    for (final found in classes)
      if (found.isModule && !found.isAbstract) found,
  ];

  /// The screens a module must list: not abstract.
  List<ScannedClass> get screens => [
    for (final found in classes)
      if (found.isScreen && !found.isAbstract) found,
  ];

  /// What keeps the export from creating the [modules]: a private module or
  /// one without a constructor that takes no arguments. Empty when they
  /// can be created.
  List<String> get moduleProblems => [
    if (entry != null)
      for (final extra in classes.where(
        (found) => found.isScreens && !found.isAbstract && found != entry,
      ))
        '${extra.file}: ${extra.name} is a second TramaScreens of the '
            'package; trama export starts from one, ${entry!.name} '
            '(${entry!.file}), so list every module there and remove '
            '${extra.name} (or make it abstract)',
    if (entry case final entry?)
      if (entry.isPrivate)
        '${entry.file}: the TramaScreens ${entry.name} is private; trama '
            'export creates it with its constructor without arguments, so '
            'rename it to ${entry.name.substring(1)}'
      else if (entry.constructorProblem case final problem?)
        '${entry.file}: ${entry.name} $problem; trama export creates it '
            'with `${entry.name}()`, so give it a constructor without '
            'arguments'
      else if (entry.library == null)
        '${entry.file}: ${entry.name} is in a part file whose library was '
            'not found; declare it in a library of lib/',
    for (final module in entry == null ? modules : const <ScannedClass>[])
      if (module.isPrivate)
        '${module.file}: the module ${module.name} is private; trama export '
            'creates every module with its constructor without arguments, '
            'so rename it to ${module.name.substring(1)}'
      else if (module.constructorProblem case final problem?)
        '${module.file}: ${module.name} $problem; trama export creates '
            'every module with `${module.name}()`, so give it a constructor '
            'without arguments'
      else if (module.library == null)
        '${module.file}: ${module.name} is in a part file whose library was '
            'not found; declare the module in a library of lib/',
  ];
}

/// Scans every `.dart` file of `lib/` in the package at [root] for the
/// classes that extend `Screen`, `TramaModule` or `TramaScreens`; no
/// folder is special.
///
/// It reads the source: comments and strings are left out, a class counts
/// when it `extends Screen`, `TramaModule` or `TramaScreens` (with or without an import
/// prefix) or extends another class of the package that does, and `part`
/// files belong to their library. It does not resolve imports: a class
/// named `Screen` of the package itself would be taken for the one of
/// trama.
PackageScan scanPackage(String root) {
  final lib = Directory(p.join(root, 'lib'));
  if (!lib.existsSync()) return const PackageScan([]);
  final files = <String, String>{};
  for (final entity in lib.listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final relative = p.split(p.relative(entity.path, from: root)).join('/');
    if (relative.split('/').any((part) => part.startsWith('.'))) continue;
    files[relative] = entity.readAsStringSync();
  }
  final paths = files.keys.toList()..sort();

  final libraryNames = <String, String>{};
  for (final path in paths) {
    final code = _blank(files[path]!);
    final name = _libraryName.firstMatch(code)?.group(1);
    if (name != null) libraryNames[name] = path;
  }

  final declared = <_Declared>[];
  for (final path in paths) {
    final text = files[path]!;
    final code = _blank(text);
    declared.addAll(
      _classes(path, text, code, _libraryOf(path, text, code, libraryNames)),
    );
  }

  final byName = <String, List<_Declared>>{};
  for (final found in declared) {
    (byName[found.name] ??= []).add(found);
  }
  String? rootOf(_Declared found, Set<String> seen) {
    final parent = found.superclass;
    if (parent == 'Screen' ||
        parent == 'TramaModule' ||
        parent == 'TramaScreens') {
      return parent;
    }
    if (!seen.add(found.name)) return null;
    for (final candidate in byName[parent] ?? const <_Declared>[]) {
      final root = rootOf(candidate, seen);
      if (root != null) return root;
    }
    return null;
  }

  return PackageScan([
    for (final found in declared)
      if (rootOf(found, {}) case final kind?)
        ScannedClass(
          name: found.name,
          file: found.file,
          library: found.library,
          kind: switch (kind) {
            'TramaModule' => ScannedKind.module,
            'TramaScreens' => ScannedKind.screens,
            _ => ScannedKind.screen,
          },
          isAbstract: found.isAbstract,
          id: kind == 'Screen' ? found.id : null,
          namespace: kind == 'TramaModule' ? found.namespace : null,
          constructorProblem: kind == 'Screen'
              ? null
              : found.constructorProblem,
        ),
  ]);
}

final class _Declared {
  _Declared({
    required this.name,
    required this.file,
    required this.library,
    required this.superclass,
    required this.isAbstract,
    required this.id,
    required this.namespace,
    required this.constructorProblem,
  });

  final String name;
  final String file;
  final String? library;
  final String superclass;
  final bool isAbstract;
  final String? id;
  final String? namespace;
  final String? constructorProblem;
}

final _libraryName = RegExp(r'^\s*library\s+([\w.]+)\s*;', multiLine: true);
final _partOf = RegExp(r'^\s*part\s+of\b', multiLine: true);
final _partOfUri = RegExp(
  r'''^\s*part\s+of\s+['"]([^'"]+)['"]\s*;''',
  multiLine: true,
);
final _partOfName = RegExp(r'^\s*part\s+of\s+([\w.]+)\s*;', multiLine: true);
final _classHeader = RegExp(
  r'\b((?:(?:abstract|base|final|sealed|interface|mixin)\s+)*)class\s+'
  r'([A-Za-z_$][\w$]*)',
);
final _identifier = RegExp(r'[A-Za-z_$][\w$]*(?:\.[A-Za-z_$][\w$]*)?');
final _superId = RegExp(r'''\bsuper\s*\(\s*(['"])([^'"$]+)\1''');
final _namespace = RegExp(
  r'''\bnamespace\s*(?:=>|=)\s*(['"])([^'"$]*)\1''',
);

/// The library of the file at [path]: itself, or the library of its `part
/// of` (by URI, or by the name of a `library` directive).
String? _libraryOf(
  String path,
  String text,
  String code,
  Map<String, String> libraryNames,
) {
  if (!_partOf.hasMatch(code)) return path;
  final uri = _partOfUri.firstMatch(text);
  if (uri != null) {
    final target = uri.group(1)!;
    if (target.startsWith('package:')) {
      return 'lib/${target.substring(target.indexOf('/') + 1)}';
    }
    return p.posix.normalize(p.posix.join(p.posix.dirname(path), target));
  }
  final named = _partOfName.firstMatch(code);
  return named == null ? null : libraryNames[named.group(1)!];
}

/// The classes declared in [code] (the text of [file] without comments
/// and strings), with what they extend.
List<_Declared> _classes(
  String file,
  String text,
  String code,
  String? library,
) {
  final found = <_Declared>[];
  for (final match in _classHeader.allMatches(code)) {
    final modifiers = match.group(1)!;
    final name = match.group(2)!;
    var i = _skipSpace(code, match.end);
    if (i < code.length && code[i] == '<') {
      i = _skipSpace(code, _close(code, i));
    }
    if (i < code.length && code[i] == '=') continue; // class A = B with C;
    if (!code.startsWith('extends', i)) continue;
    i = _skipSpace(code, i + 'extends'.length);
    final parent = _identifier.matchAsPrefix(code, i)?.group(0);
    if (parent == null) continue;
    final superclass = parent.contains('.')
        ? parent.substring(parent.indexOf('.') + 1)
        : parent;
    final open = code.indexOf('{', i);
    final end = open < 0 ? code.length : _close(code, open);
    final body = open < 0 ? '' : text.substring(open, end);
    final bodyCode = open < 0 ? '' : code.substring(open, end);
    found.add(
      _Declared(
        name: name,
        file: file,
        library: library,
        superclass: superclass,
        isAbstract:
            modifiers.contains('abstract') || modifiers.contains('sealed'),
        id: _superId.firstMatch(body)?.group(2),
        namespace: _namespace.firstMatch(body)?.group(2),
        constructorProblem: _constructorProblem(name, bodyCode),
      ),
    );
  }
  return found;
}

/// Why `Name()` does not create the class whose body (from its `{`, without
/// comments and strings) is [body], or `null` when it does.
String? _constructorProblem(String name, String body) {
  final declaration = RegExp(
    r'(^|[;{}]|\bconst|\bfactory|\bexternal)\s*'
    '${RegExp.escape(name)}'
    r'(\.[A-Za-z_$][\w$]*)?\s*\(',
  );
  var unnamed = false;
  var named = false;
  for (final match in declaration.allMatches(body)) {
    if (_depth(body, match.end - 1) != 1) continue;
    final open = match.end - 1;
    final params = body.substring(open + 1, _close(body, open) - 1).trim();
    if (match.group(2) != null) {
      named = true;
      continue;
    }
    unnamed = true;
    if (params.isEmpty) return null;
    if (params.startsWith('[')) return null;
    if (params.startsWith('{')) {
      return RegExp(r'\brequired\b').hasMatch(params)
          ? 'has a constructor with required named arguments'
          : null;
    }
    return 'has a constructor with arguments';
  }
  if (!unnamed && named) return 'has only named constructors';
  return null;
}

/// The depth of braces at [index] of [body], which starts at a `{`.
int _depth(String body, int index) {
  var depth = 0;
  for (var i = 0; i < index; i++) {
    final c = body[i];
    if (c == '{') depth++;
    if (c == '}') depth--;
  }
  return depth;
}

int _skipSpace(String code, int i) {
  while (i < code.length && ' \t\r\n'.contains(code[i])) {
    i++;
  }
  return i;
}

/// The index after the bracket that closes the one at [open], in code
/// without strings or comments.
int _close(String code, int open) {
  const pairs = {'(': ')', '[': ']', '{': '}', '<': '>'};
  final closer = pairs[code[open]]!;
  final opener = code[open];
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    final c = code[i];
    if (c == opener) depth++;
    if (c == closer) {
      depth--;
      if (depth == 0) return i + 1;
    }
  }
  return code.length;
}

/// [text] with comments and the contents of strings replaced by spaces
/// (line breaks kept), so offsets match the original.
String _blank(String text) {
  final out = StringBuffer();
  var i = 0;
  void blank(int end) {
    for (var j = i; j < end && j < text.length; j++) {
      out.write(text[j] == '\n' ? '\n' : ' ');
    }
    i = end;
  }

  int stringEnd(int start) {
    var j = start;
    var raw = false;
    if (text[j] == 'r') {
      raw = true;
      j++;
    }
    final quote = text[j];
    final triple = text.startsWith(quote * 3, j);
    final end = triple ? quote * 3 : quote;
    j += end.length;
    while (j < text.length) {
      if (!raw && text[j] == r'\') {
        j += 2;
        continue;
      }
      if (text.startsWith(end, j)) return j + end.length;
      if (!triple && text[j] == '\n') return j;
      if (!raw && text.startsWith(r'${', j)) {
        var depth = 0;
        for (var k = j + 1; k < text.length; k++) {
          if (text[k] == '{') depth++;
          if (text[k] == '}') {
            depth--;
            if (depth == 0) {
              j = k;
              break;
            }
          }
        }
      }
      j++;
    }
    return text.length;
  }

  while (i < text.length) {
    final c = text[i];
    if (text.startsWith('//', i)) {
      final end = text.indexOf('\n', i);
      blank(end < 0 ? text.length : end);
    } else if (text.startsWith('/*', i)) {
      var depth = 0;
      var j = i;
      while (j < text.length) {
        if (text.startsWith('/*', j)) {
          depth++;
          j += 2;
        } else if (text.startsWith('*/', j)) {
          depth--;
          j += 2;
          if (depth == 0) break;
        } else {
          j++;
        }
      }
      blank(j);
    } else if (c == '"' ||
        c == "'" ||
        (c == 'r' &&
            i + 1 < text.length &&
            (text[i + 1] == '"' || text[i + 1] == "'") &&
            (i == 0 || !RegExp(r'[\w$]').hasMatch(text[i - 1])))) {
      final end = stringEnd(i);
      // Keep the quotes, so a string still reads as one.
      out.write(c == 'r' ? 'r${text[i + 1]}' : c);
      i += c == 'r' ? 2 : 1;
      blank(end - 1);
      if (i < text.length) {
        out.write(text[i]);
        i++;
      }
    } else {
      out.write(c);
      i++;
    }
  }
  return '$out';
}
