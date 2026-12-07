/// The base of the rule tests: stubs of `package:trama_core` and
/// `package:trama` with the shape of the real DSL (same libraries, names
/// and signatures, no bodies), the mock Flutter of `analyzer_testing`, and
/// helpers to find offsets and apply a quick fix.
library;

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
// `ExpectedDiagnostic`, the type `lint()` returns, is not exported.
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' // ignore: implementation_imports
    show ExpectedDiagnostic;
import 'package:test/test.dart';

/// `package:trama_core/src/author/author.dart`, reduced to what the rules
/// look at.
const coreAuthor = r'''
final class AuthorException implements Exception {}

final class Key {
  const Key(this.value);
  final String value;
}

abstract class Widget {
  const Widget({this.key});
  final Key? key;
}

final class BuildContext {
  const BuildContext._();
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
  Widget build(BuildContext context);
}

enum ChildPolicy { none, one, many }

final class PropType {
  const PropType._();
  static const PropType string = PropType._();
  static const PropType number = PropType._();
  static const PropType integer = PropType._();
  static const PropType boolean = PropType._();
  static const PropType list = PropType._();
  static const PropType map = PropType._();
  static const PropType any = PropType._();
}

final class Prop {
  const Prop(this.type, {this.required = false});
  final PropType type;
  final bool required;
}

final class ComponentSpec {
  const ComponentSpec(
    this.name, {
    this.props = const {},
    this.variants = const {},
    this.events = const {},
    this.slots = const {},
    this.listSlots = const {},
    this.children = ChildPolicy.none,
    this.bind,
  });
  final String name;
  final Map<String, Prop> props;
  final Map<String, Map<String, Prop>> variants;
  final Set<String> events;
  final Set<String> slots;
  final Set<String> listSlots;
  final ChildPolicy children;
  final PropType? bind;
}

const builderChildSpec = ComponentSpec('builderChild');

final class EdgeInsets {
  const EdgeInsets.all(double value);
}

final class ActionSpec {
  const ActionSpec(this.name);
  final String name;
}

final class FunctionSpec {
  const FunctionSpec(this.name);
  final String name;
}

final class ServiceSpec {
  const ServiceSpec(this.name);
  final String name;
}

final class Node extends Widget {
  const Node(
    this.spec, {
    super.key,
    this.variant,
    this.props = const {},
    this.on = const {},
    this.children = const [],
    this.slots = const {},
    this.listSlots = const {},
    this.bind,
  });
  final ComponentSpec spec;
  final String? variant;
  final Map<String, Object?> props;
  final Map<String, Action?> on;
  final List<Widget> children;
  final Map<String, Widget?> slots;
  final Map<String, List<Widget>> listSlots;
  final Ref<Object?>? bind;
}

final class Visibility extends Widget {
  const Visibility({
    super.key,
    required this.visible,
    required this.child,
    this.replacement,
  });
  final Object visible;
  final Widget child;
  final Widget? replacement;
}

class Expr<T extends Object?> {
  Expr._();
  Expr<bool> eq(Object? other) => throw 0;
  Expr<bool> neq(Object? other) => throw 0;
  Expr<T> orElse(Object? other) => throw 0;
  Expr<Object?> operator [](Object key) => throw 0;
  @override
  bool operator ==(Object other) => throw StateError('use .eq()');
  @override
  int get hashCode => 0;
}

class Ref<T extends Object?> extends Expr<T> {
  Ref._() : super._();
  @override
  Ref<Object?> operator [](Object key) => throw 0;
}

final class StateRef<T extends Object?> extends Ref<T> {
  StateRef._() : super._();
}

final class ParamRef<T extends Object?> extends Expr<T> {
  ParamRef._() : super._();
}

StateRef<T> state<T extends Object?>(String name, T initial) => throw 0;

ParamRef<T> param<T extends Object?>(String name) => throw 0;

Ref<T> local<T extends Object?>(String name) => throw 0;

Expr<R> when<R extends Object?>(Object? test, Object? then, Object? otherwise) =>
    throw 0;

abstract final class HttpResult {}

final class ActionError {
  Expr<String> get message => throw 0;
}

enum EventPolicy { drop, restart, queue }

sealed class Action {
  const Action();
  Action then(Action next) => throw 0;
  Action onError(Action Function(ActionError e) handler) => throw 0;
  Action onErrorDo(Action action) => throw 0;
  Action whenComplete(Action action) => throw 0;
  Action into(Ref<Object?> target) => throw 0;
  Handler policy(EventPolicy policy, {Duration? debounce}) => throw 0;
  Handler debounce(Duration wait, {EventPolicy policy = EventPolicy.drop}) =>
      throw 0;
}

final class If extends Action {
  If(Object condition, {required Action then, Action? orElse});
}

final class Handler extends Action {
  Handler(this.action, {EventPolicy policy = EventPolicy.drop, Duration? debounce});
  final Action action;
}

final class NamedAction<T extends Object?> extends Action {
  NamedAction(
    String name, {
    List<String> params = const [],
    required Action Function(Object? p) build,
  });
}

final class DoActions {
  const DoActions._();
  Action all(List<Action> steps) => throw 0;
  Action get nothing => throw 0;
  Action set<T extends Object?>(Ref<T> target, Object? value) => throw 0;
  Action when(Object condition, {required Action then, Action? orElse}) =>
      throw 0;
  Action run<T extends Object?>(NamedAction<T> action,
          [Map<String, Object?> args = const {}, Ref<T?>? into]) =>
      throw 0;
  Action fetch(ServiceSpec service, Object path, {Ref<HttpResult?>? into}) =>
      throw 0;
  Action get(ServiceSpec service, Object path, {Ref<HttpResult?>? into}) =>
      throw 0;
  Action post(ServiceSpec service, Object path,
          {Object? body, Ref<HttpResult?>? into}) =>
      throw 0;
  Action put(ServiceSpec service, Object path,
          {Object? body, Ref<HttpResult?>? into}) =>
      throw 0;
  Action patch(ServiceSpec service, Object path,
          {Object? body, Ref<HttpResult?>? into}) =>
      throw 0;
  Action delete(ServiceSpec service, Object path,
          {Object? body, Ref<HttpResult?>? into}) =>
      throw 0;
  Action method(Key target, String method) => throw 0;
  Action returns([Object? value]) => throw 0;
}

const Do = DoActions._();

Action fetch(
  ServiceSpec service, {
  required Object path,
  Ref<Object?>? result,
  Action? onError,
  Action? whenComplete,
}) => throw 0;

final class FeedPage {}

final class Feed<T extends Object?> {}

Feed<T> feed<T extends Object?>(
  String name, {
  required Action Function(FeedPage page) load,
}) => throw 0;

final class ForEach<E extends Object?> extends Widget {
  ForEach(
    Expr<List<E>?> items,
    Widget Function(Ref<E> item) builder, {
    Object? Function(Ref<E> item)? key,
  });

  ForEach.indexed(
    Expr<List<E>?> items,
    Widget Function(Ref<E> item, Expr<int> index) builder, {
    Object? Function(Ref<E> item)? key,
  });
}

final class Screen {
  Screen({
    required this.id,
    this.params = const [],
    this.state = const [],
    this.shared = const [],
    this.onInit,
    required this.build,
  });
  final String id;
  final List<ParamRef<Object?>> params;
  final List<StateRef<Object?>> state;
  final List<StateRef<Object?>> shared;
  final Action? onInit;
  final Widget Function() build;
}
''';

/// `package:trama/src/catalog/specs.g.dart`, reduced: the contracts of the
/// basic catalog.
const componentSpecs = r'''
import 'package:trama_core/widgets.dart';

const textSpec = ComponentSpec('text');
const cardSpec = ComponentSpec('card', children: ChildPolicy.one);
''';

/// `package:trama/src/catalog/widgets.g.dart`, reduced: a few components
/// with the names of Flutter.
const componentWidgets = r'''
import 'package:trama_core/widgets.dart' hide Visibility;

import 'specs.g.dart';

final class Text extends StatelessWidget {
  const Text(this.data, {super.key});
  final Object data;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class Column extends StatelessWidget {
  const Column({super.key, this.children = const []});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class Row extends StatelessWidget {
  const Row({super.key, this.spacing, this.children = const []});
  final Object? spacing;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class Padding extends StatelessWidget {
  const Padding({super.key, required this.padding, this.child});
  final EdgeInsets padding;
  final Widget? child;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class Center extends StatelessWidget {
  const Center({super.key, this.widthFactor, this.child});
  final Object? widthFactor;
  final Widget? child;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class GestureDetector extends StatelessWidget {
  const GestureDetector({super.key, this.child, this.onTap});
  final Widget? child;
  final Action? onTap;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class Visibility extends StatelessWidget {
  const Visibility({super.key, required this.child, this.visible});
  final Widget child;
  final Object? visible;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class Card extends StatelessWidget {
  const Card({super.key, this.child});
  final Widget? child;
  @override
  Widget build(BuildContext context) => Node(cardSpec, key: key);
}

final class ListTile extends StatelessWidget {
  const ListTile({super.key, this.title, this.subtitle});
  final Widget? title;
  final Widget? subtitle;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class TextField extends StatelessWidget {
  const TextField({super.key, this.bind, this.onChanged, this.onSubmitted});
  final Ref<Object?>? bind;
  final Action? onChanged;
  final Action? onSubmitted;
  @override
  Widget build(BuildContext context) => throw 0;
}

final class FilledButton extends StatelessWidget {
  const FilledButton({super.key, this.onPressed, this.child});
  final Action? onPressed;
  final Widget? child;
  @override
  Widget build(BuildContext context) => throw 0;
}
''';

/// The base class of the rule tests.
abstract class TramaRuleTest extends AnalysisRuleTest {
  @override
  bool get addFlutterPackageDep => true;

  /// The path of [relative] (such as `lib/screens/home.dart`) in the
  /// package under test.
  String inPackage(String relative) => '$testPackageRootPath/$relative';

  @override
  void setUp() {
    newPackage('trama_core')
      ..addFile('lib/src/author/author.dart', coreAuthor)
      ..addFile('lib/widgets.dart', "export 'src/author/author.dart';");
    newPackage('trama')
      ..addFile('lib/src/catalog/specs.g.dart', componentSpecs)
      ..addFile('lib/src/catalog/widgets.g.dart', componentWidgets)
      ..addFile(
        'lib/widgets.dart',
        "export 'package:trama_core/widgets.dart' hide Visibility;\n"
            "export 'src/catalog/widgets.g.dart';",
      );
    super.setUp();
  }

  /// The diagnostic of the rule at the [occurrence]th [snippet] of
  /// [code], [length] characters long (the whole [snippet] by default).
  ExpectedDiagnostic lintAt(
    String code,
    String snippet, {
    int occurrence = 1,
    int? length,
  }) {
    var offset = -1;
    for (var i = 0; i < occurrence; i++) {
      offset = code.indexOf(snippet, offset + 1);
    }
    if (offset < 0) throw ArgumentError('"$snippet" not found');
    return lint(offset, length ?? snippet.length);
  }

  /// Writes [before] at [path] (the test file by default), applies the fix
  /// made by [producer] for the only diagnostic of the rule, and checks the
  /// result is [after].
  Future<void> assertFix(
    String before,
    String after,
    CorrectionProducer Function({required CorrectionProducerContext context})
    producer, {
    String? path,
  }) async {
    final file = path ?? testFile.path;
    newFile(file, before);
    final unit = await resolveFile(file);
    final diagnostics = [
      for (final diagnostic in unit.diagnostics)
        if (diagnostic.diagnosticCode.lowerCaseName == rule.name) diagnostic,
    ];
    expect(diagnostics, hasLength(1), reason: 'one diagnostic to fix');
    final library =
        await unit.session.getResolvedLibrary(file) as ResolvedLibraryResult;
    final changed = await applyFix(library, unit, diagnostics.single, producer);
    expect(changed, after);
  }
}

/// The base class of the assist tests: the rules are not under test, so
/// any one will do.
abstract class TramaAssistTest extends TramaRuleTest {
  /// Writes [before] with the cursor at the [occurrence]th [at] (moved
  /// [shift] characters in, selecting [length] of them), runs [producer]
  /// as an assist and checks the result is [after], which must compile;
  /// with [after] `null`, checks the assist is not offered there.
  Future<void> assertAssist(
    String before,
    String? after,
    CorrectionProducer Function({required CorrectionProducerContext context})
    producer, {
    required String at,
    int occurrence = 1,
    int shift = 0,
    int length = 0,
  }) async {
    var offset = -1;
    for (var i = 0; i < occurrence; i++) {
      offset = before.indexOf(at, offset + 1);
    }
    if (offset < 0) throw ArgumentError('"$at" not found');
    final file = testFile.path;
    newFile(file, before);
    final unit = await resolveFile(file);
    final library =
        await unit.session.getResolvedLibrary(file) as ResolvedLibraryResult;
    final assist = producer(
      context: CorrectionProducerContext.createResolved(
        libraryResult: library,
        unitResult: unit,
        selectionOffset: offset + shift,
        selectionLength: length,
      ),
    );
    expect(assist.assistKind, isNotNull, reason: 'an assist');
    final builder = ChangeBuilder(session: unit.session);
    await assist.compute(builder);
    final edits = builder.sourceChange.getFileEdit(unit.path)?.edits;
    if (after == null) {
      expect(edits, isNull, reason: 'not offered');
      return;
    }
    if (edits == null) fail('the assist made no change');
    final changed = SourceEdit.applySequence(unit.content, edits);
    expect(changed, after);
    newFile(file, changed);
    final result = await resolveFile(file);
    final errors = [
      for (final diagnostic in result.diagnostics)
        if (diagnostic.severity == Severity.error) diagnostic,
    ];
    expect(errors, isEmpty, reason: 'the result compiles');
  }
}

/// [unit] with the edits of [producer] for [diagnostic] applied.
Future<String> applyFix(
  ResolvedLibraryResult library,
  ResolvedUnitResult unit,
  Diagnostic diagnostic,
  CorrectionProducer Function({required CorrectionProducerContext context})
  producer,
) async {
  final context = CorrectionProducerContext.createResolved(
    libraryResult: library,
    unitResult: unit,
    diagnostic: diagnostic,
    selectionOffset: diagnostic.offset,
    selectionLength: diagnostic.length,
  );
  final builder = ChangeBuilder(session: unit.session);
  await producer(context: context).compute(builder);
  final edits = builder.sourceChange.getFileEdit(unit.path)?.edits;
  if (edits == null) fail('the fix made no change');
  return SourceEdit.applySequence(unit.content, edits);
}
