import 'dart:convert';

import '../domain/contract/validator.dart';
import '../application/validation/validate.dart';
import '../author/author.dart';
import '../domain/contract/catalog.dart';
import '../domain/contract/core_catalog.dart';
import '../domain/contract/issue.dart';
import '../domain/contract/specs.dart';
import '../domain/errors.dart';
import '../domain/manifest/capabilities.dart';
import '../domain/manifest/manifest.dart';
import '../domain/manifest/requirements.dart';
import '../domain/manifest/source_map.dart';
import '../domain/protocol/document.dart';
import '../domain/protocol/repeated_id.dart';
import '../domain/protocol/screen_id.dart';
import '../domain/support/sha256.dart';
import 'canonical.dart';
import 'semantic.dart';
import 'source_map.dart';

/// A class of the package that extends `Screen` or `TramaModule`, as
/// `trama export` finds it scanning `lib/`: its [source] file (with `/`),
/// its [name] and, when the class is public, its [type].
///
/// The export uses them to say in which file each screen and module is
/// (the `source` of the manifest and of the diagnostics) and to report the
/// screens that no module lists ([unlistedScreens]).
///
/// ```dart
/// DeclaredClass.screen('lib/features/home/home_screen.dart', 'HomeScreen',
///     type: HomeScreen)
/// ```
final class DeclaredClass {
  /// The screen class [name] declared in [source]; [type] is the class
  /// itself, `null` for a private class, which is matched by its name.
  DeclaredClass.screen(String source, this.name, {this.type})
    : source = source.replaceAll(r'\', '/'),
      isScreen = true;

  /// The module class [name] declared in [source], as in
  /// [DeclaredClass.screen].
  DeclaredClass.module(String source, this.name, {this.type})
    : source = source.replaceAll(r'\', '/'),
      isScreen = false;

  /// The file of the class, as `lib/features/home/home_screen.dart`.
  final String source;

  /// The name of the class, as `HomeScreen`.
  final String name;

  /// The class, or `null` when it is private.
  final Type? type;

  /// Whether the class extends `Screen` (or else `TramaModule`).
  final bool isScreen;

  /// Whether [value] is an instance of this class (exactly, not of a
  /// subclass).
  bool matches(Object value) {
    final type = this.type;
    if (type != null) return value.runtimeType == type;
    return _className(value.runtimeType) == name;
  }
}

String _className(Type type) {
  final name = '$type';
  final generic = name.indexOf('<');
  return generic < 0 ? name : name.substring(0, generic);
}

/// Where [value] (a screen or a module) is declared, by [declared]; its
/// class name when [declared] does not have it.
String sourceOf(Object value, List<DeclaredClass> declared) {
  for (final item in declared) {
    if (item.matches(value)) return item.source;
  }
  return _className(value.runtimeType);
}

/// The classes of [declared] that extend `Screen` and that none of the
/// [plans] got from its module: `unlisted-screen` errors, one per class.
/// `trama export` and `trama check` fail with them.
List<ExportDiagnostic> unlistedScreens(
  List<DeclaredClass> declared,
  List<ExportPlan> plans,
) {
  final listed = [for (final plan in plans) ...plan.screenTypes];
  return [
    for (final item in declared)
      if (item.isScreen &&
          !listed.any(
            (type) => item.type == null
                ? _className(type) == item.name
                : type == item.type,
          ))
        ExportDiagnostic(
          source: item.source,
          code: 'unlisted-screen',
          message:
              'the class ${item.name} extends Screen, but no module lists it; '
              'add ${item.name}() to the `screens` of a TramaModule (or make '
              'the class abstract)',
        ),
  ];
}

/// Size from which the export warns that a screen is big (64 KiB): a
/// `size` warning suggesting `Defer` or moving big lists to `env`.
const screenSizeWarning = 64 * 1024;

/// Size from which a repeated JSON subtree is reported (300 bytes of
/// compact canonical JSON), as a `repeated-subtree` warning.
const repeatedSubtreeBytes = 300;

const _hints = {
  'unknown-component':
      'declare the component in the catalog of the module or use one of the '
      'basic catalog',
  'unknown-action':
      'declare the action in the catalog of the module or fix the name',
  'unknown-function':
      'declare the function in the catalog of the module or fix the name',
  'unknown-identifier':
      'use a state of the screen, a local variable or a field of env',
  'unknown-service':
      'declare the ServiceSpec in the services of the catalog of the module',
};

/// A problem or warning found while planning the export of one screen.
///
/// Codes of the export itself:
///
/// | Code | Severity | Meaning |
/// |---|---|---|
/// | `dsl` | error | the DSL threw while building the screen (or while the module created its screens) |
/// | `load` | error | the module could not give its `namespace` or `screens` |
/// | `id` | error | invalid screen id |
/// | `duplicate-id` | error | two screens of the module have the same id |
/// | `namespace` | error | an invalid namespace, or a screen id outside the namespace of its module |
/// | `no-screens` | error | the module lists no screen |
/// | `unlisted-screen` | error | a class extends `Screen` and no module lists it ([unlistedScreens]) |
/// | `non-deterministic` | error | two generations gave different JSON |
/// | `format` | error | the JSON does not follow the protocol |
/// | `duplicate-node-id` | error | two nodes of the generated JSON have the same id (the same `Key` twice, or a `StatelessWidget` with a `Key` used twice) |
/// | `validator` | error | an extra `TramaValidator` threw |
/// | `size` | warning | the screen is over [screenSizeWarning] bytes |
/// | `repeated-subtree` | warning | a subtree repeats; write it once |
///
/// Every code of `tramaValidate` (`unknown-component`, `missing-arg`,
/// `unknown-identifier`...), of the checks that need the whole package
/// (`duplicate-node-id` and `duplicate-item-key` for what the runtime
/// repeats, `unknown-screen` for navigation to a screen of the namespace
/// that is not exported) and of the extra validators appears too, with its
/// own severity and, for the common ones, a hint. `runExport` adds
/// `requires-grew`, a warning for a screen that a listed app version
/// opened and would not open now, or, with no app version listed, whose
/// newest candidate needs more than the published one and that no kept
/// candidate covers.
final class ExportDiagnostic {
  /// A diagnostic of [code] about [source]; an error by default.
  const ExportDiagnostic({
    required this.source,
    required this.code,
    required this.message,
    this.screen,
    this.path = '',
    this.severity = Severity.error,
  });

  /// The file of the screen (or of the module), as
  /// `lib/features/home/home_screen.dart`.
  final String source;

  /// The id of the screen, when it got that far.
  final String? screen;

  /// Whether it blocks the export.
  final Severity severity;

  /// Stable code, as `unknown-identifier` or `repeated-subtree`.
  final String code;

  /// JSON path of the problem inside the document; empty for the whole
  /// screen.
  final String path;

  /// What is wrong and, when there is one, how to fix it.
  final String message;

  /// Whether [severity] is an error.
  bool get isError => severity == Severity.error;

  /// One line, as the command line prints it.
  String format() {
    final where = screen == null ? source : '$source ($screen)';
    final at = path.isEmpty ? '' : ' at $path';
    final kind = isError ? 'error' : 'warning';
    return 'trama: $where: $kind $code$at: '
        '${message.replaceAll(RegExp(r'\s*\n\s*'), ' ')}';
  }

  @override
  String toString() => format();
}

/// One exported screen of an [ExportPlan]: its canonical JSON, hash,
/// requirements and the file it goes to.
final class PlannedScreen {
  PlannedScreen._(this.source, this.id, this.text, this.document, this.requires)
    : bytes = utf8.encode(text) {
    hash = sha256(bytes);
  }

  /// The source file of the screen class.
  final String source;

  /// The screen id, as `ns/home`.
  final String id;

  /// The canonical JSON written to [file].
  final String text;

  /// [text] in UTF-8.
  final List<int> bytes;

  /// [text] parsed.
  final TramaDocument document;

  /// What an app needs to open the screen.
  final Requirements requires;

  /// SHA-256 of [bytes], in hex.
  late final String hash;

  /// The namespace part of [id].
  String get namespace => id.substring(0, id.indexOf('/'));

  /// Path of the JSON inside the namespace folder:
  /// `files/<name>.<hash12>.json`.
  String get file =>
      'files/${id.substring(namespace.length + 1)}.${hash.substring(0, 12)}.json';

  /// The `params` the screen declares.
  Map<String, Prop> get params => document.params;

  /// Where its steps and nodes were written, when the plan writes source
  /// maps; `null` otherwise.
  TramaSourceMap? get sourceMap => _sourceMap;
  TramaSourceMap? _sourceMap;

  /// Path of the source map next to [file]: `files/<name>.<hash12>.map.json`.
  String get mapFile => TramaSourceMap.pathFor(file);
}

/// What an export produces, before anything touches the disk: the
/// manifest, the files (paths relative to `<out>/<namespace>`) and the
/// diagnostics. With an error, [manifest] is `null` and [files] is empty.
///
/// Apply it with [writeExport] (or compare with [checkExport]); [files]
/// also feeds a `MapSource` directly, which is how tests and tools load the
/// screens without a disk.
final class ExportPlan {
  ExportPlan._({
    required this.namespace,
    required this.manifest,
    required this.files,
    required this.screens,
    required this.diagnostics,
    this.screenTypes = const [],
  });

  /// The namespace of the module, or `null` when it could not be read.
  final String? namespace;

  /// The manifest to write, or `null` with errors.
  final Manifest? manifest;

  /// The bytes to write, by path relative to the namespace folder.
  final Map<String, List<int>> files;

  /// The screens exported now, in the order of the module.
  final List<PlannedScreen> screens;

  /// The classes of every screen the module listed, valid or not; what
  /// [unlistedScreens] compares with the classes found in `lib/`.
  final List<Type> screenTypes;

  /// Errors and warnings, in the order they were found.
  final List<ExportDiagnostic> diagnostics;

  /// Whether some diagnostic is an error.
  bool get hasErrors => diagnostics.any((issue) => issue.isError);

  /// The diagnostics that are errors.
  List<ExportDiagnostic> get errors => [
    for (final issue in diagnostics)
      if (issue.isError) issue,
  ];

  /// The diagnostics that are warnings.
  List<ExportDiagnostic> get warnings => [
    for (final issue in diagnostics)
      if (!issue.isError) issue,
  ];
}

/// Turns the screens of a [TramaModule] into an [ExportPlan], without I/O.
///
/// Each screen is generated twice (to prove the output is deterministic),
/// parsed, validated against the catalog of the module (plus the [base]
/// one), its extra validators and the `params` of every screen of the
/// module and of the previous manifest (so a `push` to a sibling screen is
/// checked), checked for what only the whole module shows (ids the runtime
/// repeats, a constant `push` to a screen of the namespace the module does
/// not export), then hashed into the manifest. Warnings flag big screens
/// and JSON subtrees of [repeatedBytes] bytes or more that appear more than
/// once.
///
/// Every screen id starts with the namespace of the module. With
/// `previous`, older candidates of each screen stay in the manifest for
/// apps that cannot open the newest one.
///
/// ```dart
/// final plan = ExportPlanner(ShopModule(), package: 'shop_screens').plan();
/// if (plan.hasErrors) {
///   plan.errors.map((issue) => issue.format()).forEach(print);
/// } else {
///   final output = MemoryExportOutput();
///   writeExport(plan, output, 'memory');
///   final cdn = MapSource({
///     for (final MapEntry(:key, :value) in plan.files.entries)
///       '${plan.namespace}/$key': value,
///   });
/// }
/// ```
final class ExportPlanner {
  /// A planner for [module]: its catalog merged with [base] (by default the
  /// [coreCatalog]; `package:trama/export.dart` passes its `basicCatalog`,
  /// with the basic components) and its validators. [declared] says where
  /// the classes are (see [DeclaredClass]).
  ExportPlanner(
    this.module, {
    TramaCatalog? base,
    this.declared = const [],
    this.package,
    this.repeatedBytes = repeatedSubtreeBytes,
    this.sizeWarning = screenSizeWarning,
  }) : catalog = moduleCatalog(module, base: base),
       validators = _validatorsOf(module);

  /// The module whose screens are planned.
  final TramaModule module;

  /// The catalog of the module merged with the base one.
  final TramaCatalog catalog;

  /// The validators of the module, which run after the protocol
  /// validation.
  final List<TramaValidator> validators;

  /// Where the classes of the package are; see [DeclaredClass].
  final List<DeclaredClass> declared;

  /// The package name written in the manifest; the namespace by default.
  final String? package;

  /// Minimum size of a repeated subtree that is reported.
  final int repeatedBytes;

  /// Screen size above which a `size` warning is reported.
  final int sizeWarning;

  /// Plans the export of the screens of the module. With [previous], the
  /// old candidates are kept (up to [keep] per screen, or the ones the app
  /// versions of [keepFor] open, as [Manifest.merge] does) and its `params`
  /// serve the `push` checks of screens that the module no longer lists.
  /// Throws [ArgumentError] when [previous] is of another namespace.
  ///
  /// The screens are created here ([TramaModule.screens]), so what their
  /// constructors throw becomes a diagnostic of the module. With
  /// [sourceMaps], the DSL records where each screen and action step was
  /// written and the plan adds a [TramaSourceMap] next to each screen
  /// ([PlannedScreen.mapFile]): paths relative to the package at [root],
  /// with the SHA-256 of each source file [readSource] gives; the files of
  /// the micro_sdui in [packages] (by name, their folder relative to
  /// [root]) are kept too, as `../wallet/lib/...`.
  ExportPlan plan({
    Manifest? previous,
    int keep = 5,
    List<Capabilities> keepFor = const [],
    bool sourceMaps = false,
    String? root,
    List<int>? Function(String file)? readSource,
    Map<String, String> packages = const {},
  }) {
    final recording = recordSources;
    if (sourceMaps) recordSources = true;
    try {
      return _plan(
        previous: previous,
        keep: keep,
        keepFor: keepFor,
        sourceMaps: sourceMaps,
        root: root,
        readSource: readSource,
        packages: packages,
      );
    } finally {
      recordSources = recording;
    }
  }

  ExportPlan _plan({
    required Manifest? previous,
    required int keep,
    required List<Capabilities> keepFor,
    required bool sourceMaps,
    required String? root,
    required List<int>? Function(String file)? readSource,
    required Map<String, String> packages,
  }) {
    final diagnostics = <ExportDiagnostic>[];
    final generated = <_Generated>[];
    final ids = <String, String>{};
    var allIds = true;
    final moduleSource = sourceOf(module, declared);
    final moduleName = _className(module.runtimeType);
    ExportPlan failed(String code, String message, {String? namespace}) =>
        ExportPlan._(
          namespace: namespace,
          manifest: null,
          files: const {},
          screens: const [],
          diagnostics: [
            ExportDiagnostic(
              source: moduleSource,
              code: code,
              message: message,
            ),
          ],
        );

    final String namespace;
    try {
      namespace = module.namespace;
    } on Object catch (error) {
      return failed(
        'load',
        'could not get the namespace of $moduleName: ${_describe(error)}',
      );
    }
    if (!TramaModule.isValidNamespace(namespace)) {
      return failed(
        'namespace',
        'the namespace "$namespace" of $moduleName is invalid; use lowercase '
            'letters, digits and "_", starting with a letter, as "shop"',
      );
    }
    final List<Screen> listed;
    try {
      listed = module.screens;
    } on AuthorException catch (error) {
      return failed('dsl', error.message, namespace: namespace);
    } on Object catch (error) {
      return failed(
        'load',
        'could not get the screens of $moduleName: ${_describe(error)}; '
            'check the constructors and the fields of its screens',
        namespace: namespace,
      );
    }
    if (listed.isEmpty) {
      return failed(
        'no-screens',
        '$moduleName lists no screen; add them to its `screens`, as '
            '`[HomeScreen()]`',
        namespace: namespace,
      );
    }

    for (final screen in listed) {
      final source = sourceOf(screen, declared);
      final className = _className(screen.runtimeType);
      void fail(String code, String message, {String? id}) => diagnostics.add(
        ExportDiagnostic(
          source: source,
          screen: id,
          code: code,
          message: message,
        ),
      );
      final id = screen.id;
      if (!ScreenId.isValid(id)) {
        allIds = false;
        fail(
          'id',
          'invalid screen id; use "namespace/name", as "$namespace/home"',
          id: id,
        );
        continue;
      }
      if (!id.startsWith('$namespace/')) {
        fail(
          'namespace',
          'the id is outside the namespace "$namespace" of $moduleName; use '
              '"$namespace/${ScreenId.parse(id).path}", or list $className in '
              'the module of the namespace "${ScreenId.parse(id).namespace}"',
          id: id,
        );
      }
      final first = ids[id];
      if (first != null) {
        fail(
          'duplicate-id',
          'the id is also used by $first; give each screen a unique id',
          id: id,
        );
      } else {
        ids[id] = '$className ($source)';
      }
      final result = _generate(source, screen, diagnostics, sourceMaps);
      if (result != null) generated.add(result);
    }

    final screens = <String, Map<String, Prop>>{
      ...?previous?.screenParams,
      for (final screen in generated) screen.id: screen.document.params,
    };
    final known = allIds ? ids.keys.toSet() : null;
    final valid = <PlannedScreen>[];
    for (final screen in generated) {
      final planned = _validate(screen, screens, known, diagnostics);
      if (planned != null) valid.add(planned);
    }

    final screenTypes = [for (final screen in listed) screen.runtimeType];
    final hasErrors = diagnostics.any((issue) => issue.isError);
    if (hasErrors || valid.isEmpty) {
      return ExportPlan._(
        namespace: namespace,
        manifest: null,
        files: const {},
        screens: valid,
        diagnostics: diagnostics,
        screenTypes: screenTypes,
      );
    }

    var manifest = Manifest(
      namespace: namespace,
      package: package ?? namespace,
      screens: [
        for (final screen in valid)
          ManifestEntry(
            id: screen.id,
            source: screen.source,
            params: screen.params,
            candidates: [
              ManifestCandidate(
                file: screen.file,
                hash: screen.hash,
                bytes: screen.bytes.length,
                requires: screen.requires,
              ),
            ],
          ),
      ],
    );
    if (previous != null) {
      manifest = manifest.merge(previous, keep: keep, keepFor: keepFor);
    }

    for (final screen in valid) {
      _sizeWarnings(screen, diagnostics);
    }
    if (sourceMaps) {
      final byId = {for (final screen in generated) screen.id: screen};
      for (final screen in valid) {
        final sources = byId[screen.id]?.sources;
        if (sources == null) continue;
        final map = buildSourceMap(
          sources,
          screen: screen.id,
          hash: screen.hash,
          package: package ?? namespace,
          root: root,
          readSource: readSource,
          packages: packages,
        );
        // Nothing written in the package to point to: no map.
        if (map.locations.isNotEmpty || map.screenSource != null) {
          screen._sourceMap = map;
        }
      }
    }
    return ExportPlan._(
      namespace: namespace,
      manifest: manifest,
      files: {
        for (final screen in valid) screen.file: screen.bytes,
        for (final screen in valid)
          if (screen.sourceMap case final map?)
            screen.mapFile: utf8.encode(canonicalJson(map.toJson())),
        'manifest.json': utf8.encode(canonicalJson(manifest.toJson())),
      },
      screens: valid,
      diagnostics: diagnostics,
      screenTypes: screenTypes,
    );
  }

  _Generated? _generate(
    String source,
    Screen screen,
    List<ExportDiagnostic> diagnostics,
    bool sourceMaps,
  ) {
    final id = screen.id;
    void fail(String code, String path, String message) => diagnostics.add(
      ExportDiagnostic(
        source: source,
        screen: id,
        code: code,
        path: path,
        message: message,
      ),
    );

    final String text;
    GeneratedScreen? sources;
    try {
      if (sourceMaps) {
        sources = generateWithSources(screen);
        text = canonicalJson(sources.json);
      } else {
        text = canonicalJson(screen.toJson());
      }
      final again = canonicalJson(screen.toJson());
      if (again != text) {
        fail(
          'non-deterministic',
          _firstDifference(jsonDecode(text), jsonDecode(again), '') ?? '',
          'two generations of the screen gave different JSON; build runs at '
              'export time and its result is fixed in the JSON: take '
              'DateTime.now(), Random, Platform and the like out of build and '
              'read the value from env or the state',
        );
        return null;
      }
    } on AuthorException catch (error) {
      fail('dsl', '', error.message);
      return null;
    } on ArgumentError catch (error) {
      fail(
        'format',
        (error.name ?? '').replaceFirst(RegExp(r'^\$\.?'), ''),
        '${error.message}',
      );
      return null;
    } on Object catch (error) {
      fail('dsl', '', _describe(error));
      return null;
    }

    final TramaDocument document;
    try {
      document = TramaDocument.parse(text);
    } on TramaFormatException catch (error) {
      final repeated = repeatedIdPattern.firstMatch(error.message);
      if (repeated == null) {
        fail('format', error.path, error.message);
      } else {
        fail(
          'duplicate-node-id',
          error.path,
          'the id "${repeated.group(1)}" is used by two nodes, at '
              '${repeated.group(2)} and ${error.path}; the same Key in two '
              'places, or a StatelessWidget with a Key used twice, gives the '
              'same id: give each node its own Key or remove it',
        );
      }
      return null;
    } on Exception catch (error) {
      fail('format', '', _describe(error));
      return null;
    }
    return _Generated(source, id, text, document, sources);
  }

  PlannedScreen? _validate(
    _Generated screen,
    Map<String, Map<String, Prop>> screens,
    Set<String>? known,
    List<ExportDiagnostic> diagnostics,
  ) {
    final issues = [
      ...tramaValidate(screen.document, catalog, screens: screens),
      ...semanticIssues(screen.document, catalog, screens: known),
    ];
    for (final validator in validators) {
      try {
        issues.addAll(validator.validate(screen.document, catalog));
      } on Object catch (error) {
        issues.add(
          TramaIssue(
            'validator',
            '',
            'the validator ${validator.runtimeType} failed: '
                '${_describe(error)}',
          ),
        );
      }
    }
    var valid = true;
    for (final issue in issues) {
      final hint = _hints[issue.code];
      if (issue.severity == Severity.error) valid = false;
      diagnostics.add(
        ExportDiagnostic(
          source: screen.source,
          screen: screen.id,
          severity: issue.severity,
          code: issue.code,
          path: issue.path,
          message: hint == null ? issue.message : '${issue.message}; $hint',
        ),
      );
    }
    if (!valid) return null;
    return PlannedScreen._(
      screen.source,
      screen.id,
      screen.text,
      screen.document,
      requirementsOf(screen.document, catalog),
    );
  }

  void _sizeWarnings(PlannedScreen screen, List<ExportDiagnostic> out) {
    void warn(String code, String path, String message) => out.add(
      ExportDiagnostic(
        source: screen.source,
        screen: screen.id,
        severity: Severity.warning,
        code: code,
        path: path,
        message: message,
      ),
    );
    if (screen.bytes.length > sizeWarning) {
      warn(
        'size',
        '',
        'the screen has ${screen.bytes.length} bytes, above $sizeWarning; '
            'split it with Defer or move big lists to env',
      );
    }
    for (final repeated in repeatedSubtrees(
      jsonDecode(screen.text),
      minBytes: repeatedBytes,
    )) {
      warn(
        'repeated-subtree',
        repeated.paths.first,
        'the same ${repeated.kind.label} (${repeated.bytes} bytes) appears '
            '${repeated.paths.length} times, at ${repeated.paths.join(', ')}; '
            '${repeated.kind.hint}',
      );
    }
  }
}

/// What a repeated subtree is, to suggest how to write it once: a node
/// (`ForEach` or a `StatelessWidget`), actions (`NamedAction`), an
/// expression (`DocFunction`) or another value (state or `env`).
enum SubtreeKind {
  /// A node of the tree.
  node(
    'subtree',
    'render it once with ForEach over a list in the state or env (a '
        'StatelessWidget only helps the Dart side: each use is written again '
        'in the JSON), or load it with Defer',
  ),

  /// A list of actions or one step.
  actions(
    'list of actions',
    'move it to a NamedAction and call it where it repeats',
  ),

  /// An expression.
  expression(
    'expression',
    'move it to a DocFunction and call it where it repeats',
  ),

  /// Any other JSON value.
  value('value', 'keep it once in the state or env and read it from there');

  const SubtreeKind(this.label, this.hint);

  /// How the warning names it.
  final String label;

  /// How to write it once.
  final String hint;
}

/// A JSON subtree that appears more than once in a document.
final class RepeatedSubtree {
  /// A subtree of [kind] and [bytes] found at [paths].
  const RepeatedSubtree(this.kind, this.bytes, this.paths);

  /// What the subtree is.
  final SubtreeKind kind;

  /// Size of one copy, in compact canonical JSON.
  final int bytes;

  /// Where each copy is, as `root.children[2]`.
  final List<String> paths;
}

/// The subtrees of [json] (objects and lists) of at least [minBytes] bytes
/// that appear [minCount] times or more. Only the outermost repetition is
/// reported: the parts of a repeated subtree are not listed again.
List<RepeatedSubtree> repeatedSubtrees(
  Object? json, {
  int minBytes = repeatedSubtreeBytes,
  int minCount = 2,
}) {
  final texts = <String, List<String>>{};
  final order = <String>[];
  String visit(Object? value, String path) {
    final String text;
    switch (value) {
      case Map<Object?, Object?>():
        final keys = value.keys.map((key) => '$key').toList()..sort();
        final parts = [
          for (final key in keys)
            '${jsonEncode(key)}:${visit(value[key], path.isEmpty ? key : '$path.$key')}',
        ];
        text = '{${parts.join(',')}}';
      case List<Object?>():
        final parts = [
          for (var i = 0; i < value.length; i++) visit(value[i], '$path[$i]'),
        ];
        text = '[${parts.join(',')}]';
      default:
        return jsonEncode(value);
    }
    if (utf8.encode(text).length >= minBytes) {
      final paths = texts[text];
      if (paths == null) {
        texts[text] = [path];
        order.add(text);
      } else {
        paths.add(path);
      }
    }
    return text;
  }

  visit(json, '');
  final repeated = [
    for (final text in order)
      if (texts[text]!.length >= minCount) text,
  ];
  repeated.sort((a, b) => b.length.compareTo(a.length));
  final reported = <String>[];
  final result = <RepeatedSubtree>[];
  for (final text in repeated) {
    final paths = [
      for (final path in texts[text]!)
        if (!reported.any((outer) => _inside(path, outer))) path,
    ];
    if (paths.length < minCount) continue;
    reported.addAll(paths);
    paths.sort();
    result.add(
      RepeatedSubtree(
        _kindOf(jsonDecode(text)),
        utf8.encode(text).length,
        paths,
      ),
    );
  }
  result.sort((a, b) => a.paths.first.compareTo(b.paths.first));
  return result;
}

bool _inside(String path, String outer) =>
    path == outer ||
    outer.isEmpty ||
    path.startsWith('$outer.') ||
    path.startsWith('$outer[');

SubtreeKind _kindOf(Object? value) => switch (value) {
  Map<String, Object?>()
      when value.containsKey('type') || value.containsKey('use') =>
    SubtreeKind.node,
  Map<String, Object?>() when value.containsKey('do') => SubtreeKind.actions,
  Map<String, Object?>() when value.length == 1 && value.containsKey(r'$') =>
    SubtreeKind.expression,
  List<Object?>() when value.isNotEmpty && value.every(_isStep) =>
    SubtreeKind.actions,
  _ => SubtreeKind.value,
};

bool _isStep(Object? value) => value is Map && value.containsKey('do');

final class _Generated {
  _Generated(this.source, this.id, this.text, this.document, this.sources);

  final String source;
  final String id;
  final String text;
  final TramaDocument document;
  final GeneratedScreen? sources;
}

/// The catalog of [module] merged with [base] (the [coreCatalog] by
/// default), as the export validates its screens.
TramaCatalog moduleCatalog(TramaModule module, {TramaCatalog? base}) =>
    _withBase(base ?? coreCatalog, module.catalog);

/// The catalogs of every module of [modules] merged with [base], for what
/// the export does over the whole package (`--describe`, `--validate`,
/// `--schema`): a spec that two modules share appears once.
TramaCatalog packageCatalog(List<TramaModule> modules, {TramaCatalog? base}) {
  var merged = base ?? coreCatalog;
  for (final module in modules) {
    merged = _withBase(merged, module.catalog);
  }
  return merged;
}

List<TramaValidator> _validatorsOf(TramaModule module) => module.validators;

TramaCatalog _withBase(TramaCatalog basic, TramaCatalog? extra) {
  if (extra == null) return basic;
  return TramaCatalog.merge([
    basic,
    TramaCatalog(
      components: [
        for (final spec in extra.components.values)
          if (!identical(basic.components[spec.name], spec)) spec,
      ],
      actions: [
        for (final spec in extra.actions.values)
          if (!identical(basic.actions[spec.name], spec)) spec,
      ],
      functions: [
        for (final spec in extra.functions.values)
          if (!identical(basic.functions[spec.name], spec)) spec,
      ],
      services: [
        for (final spec in extra.services.values)
          if (!identical(basic.services[spec.name], spec)) spec,
      ],
    ),
  ]);
}

String _describe(Object error) => switch (error) {
  TramaFormatException(:final message, :final path) =>
    path.isEmpty ? message : '$message (at $path)',
  _ => '$error',
};

String? _firstDifference(Object? a, Object? b, String path) {
  if (a is Map && b is Map) {
    final keys = {...a.keys.cast<String>(), ...b.keys.cast<String>()}.toList()
      ..sort();
    for (final key in keys) {
      final found = _firstDifference(
        a[key],
        b[key],
        path.isEmpty ? key : '$path.$key',
      );
      if (found != null) return found;
    }
    if (a.length != b.length) return path;
    return null;
  }
  if (a is List && b is List) {
    final length = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final found = _firstDifference(a[i], b[i], '$path[$i]');
      if (found != null) return found;
    }
    return a.length == b.length ? null : path;
  }
  return a == b ? null : path;
}
