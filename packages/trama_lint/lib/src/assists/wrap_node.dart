import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart'
    show LinkedEditSuggestionKind;
import 'package:analyzer_plugin/utilities/assist/assist.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_dart.dart';

import '../dsl.dart';
import 'support.dart';

/// Wraps the widget of the DSL under the cursor in [wrapper], a widget of
/// the DSL the file sees (Dart's own "Wrap with widget" only knows the
/// widgets of Flutter).
abstract base class _WrapNode extends ResolvedCorrectionProducer {
  _WrapNode({required super.context});

  /// The class of the new widget.
  String get wrapper;

  /// The named parameters of [wrapper] that [write] uses.
  Set<String> get parameters;

  /// Whether what [write] writes can stand in a constant context.
  bool get constant => true;

  /// Writes the new widget, called [name] (with its import prefix), around
  /// [child]; [prefix] is the import prefix of the DSL, or `null`.
  void write(
    DartEditBuilder builder,
    String name,
    String child,
    String? prefix,
  );

  /// Whether the file sees the other names that [write] uses.
  bool sees(LibraryFragment fragment, String? prefix) => true;

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final widget = selectedWidget(node, selectionOffset, selectionLength);
    if (widget == null) return;
    if (!constant && widget.inConstantContext) return;
    final prefix = prefixOf(widget);
    final fragment = unitResult.libraryFragment;
    final element = dslClass(fragment, prefix, wrapper);
    if (element == null || !hasNamedParameters(element, parameters)) return;
    if (!sees(fragment, prefix)) return;
    if (!fitsWhere(widget, typeOf(element, typeProvider), typeSystem)) return;
    final child = utils.getNodeText(widget);
    await builder.addDartFileEdit(file, (builder) {
      builder.addReplacement(
        SourceRange(widget.offset, widget.length),
        (builder) => write(builder, withPrefix(prefix, wrapper), child, prefix),
      );
    });
  }
}

/// `Visibility(visible: const .literal(true), child: ...)`, with the
/// condition to edit.
final class WrapWithVisibility extends _WrapNode {
  /// Creates the assist for [context].
  WrapWithVisibility({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapVisibility',
    assistPriority,
    'Wrap with Visibility',
  );

  @override
  AssistKind get assistKind => _kind;

  @override
  String get wrapper => 'Visibility';

  @override
  Set<String> get parameters => const {'visible', 'child'};

  @override
  void write(DartEditBuilder builder, String name, String child, String? _) {
    builder
      ..write('$name(visible: ')
      ..addSimpleLinkedEdit('visible', 'const .literal(true)')
      ..write(', child: $child)');
  }
}

/// `Column(children: [...])`.
final class WrapWithColumn extends _WrapNode {
  /// Creates the assist for [context].
  WrapWithColumn({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapColumn',
    assistPriority,
    'Wrap with Column',
  );

  @override
  AssistKind get assistKind => _kind;

  @override
  String get wrapper => 'Column';

  @override
  Set<String> get parameters => const {'children'};

  @override
  void write(DartEditBuilder builder, String name, String child, String? _) {
    builder.write('$name(children: [$child])');
  }
}

/// `Row(children: [...])`.
final class WrapWithRow extends _WrapNode {
  /// Creates the assist for [context].
  WrapWithRow({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapRow',
    assistPriority,
    'Wrap with Row',
  );

  @override
  AssistKind get assistKind => _kind;

  @override
  String get wrapper => 'Row';

  @override
  Set<String> get parameters => const {'children'};

  @override
  void write(DartEditBuilder builder, String name, String child, String? _) {
    builder.write('$name(children: [$child])');
  }
}

/// `Padding(padding: EdgeInsets.all(8), child: ...)`, with the inset to
/// edit.
final class WrapWithPadding extends _WrapNode {
  /// Creates the assist for [context].
  WrapWithPadding({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapPadding',
    assistPriority,
    'Wrap with Padding',
  );

  @override
  AssistKind get assistKind => _kind;

  @override
  String get wrapper => 'Padding';

  @override
  Set<String> get parameters => const {'padding', 'child'};

  @override
  bool sees(LibraryFragment fragment, String? prefix) =>
      dslClass(fragment, prefix, 'EdgeInsets') != null;

  @override
  void write(
    DartEditBuilder builder,
    String name,
    String child,
    String? prefix,
  ) {
    builder
      ..write('$name(padding: ${withPrefix(prefix, 'EdgeInsets')}.all(')
      ..addSimpleLinkedEdit('padding', '8')
      ..write('), child: $child)');
  }
}

/// `Center(child: ...)`.
final class WrapWithCenter extends _WrapNode {
  /// Creates the assist for [context].
  WrapWithCenter({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapCenter',
    assistPriority,
    'Wrap with Center',
  );

  @override
  AssistKind get assistKind => _kind;

  @override
  String get wrapper => 'Center';

  @override
  Set<String> get parameters => const {'child'};

  @override
  void write(DartEditBuilder builder, String name, String child, String? _) {
    builder.write('$name(child: $child)');
  }
}

/// `GestureDetector(onTap: Do.nothing, child: ...)`, with the action to
/// edit. `Do.nothing` is not constant, so it is not offered in a constant
/// context.
final class WrapWithGestureDetector extends _WrapNode {
  /// Creates the assist for [context].
  WrapWithGestureDetector({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapGestureDetector',
    assistPriority,
    'Wrap with GestureDetector',
  );

  @override
  AssistKind get assistKind => _kind;

  @override
  String get wrapper => 'GestureDetector';

  @override
  Set<String> get parameters => const {'onTap', 'child'};

  @override
  bool get constant => false;

  @override
  bool sees(LibraryFragment fragment, String? prefix) =>
      dslElement(fragment, prefix, 'Do') != null;

  @override
  void write(
    DartEditBuilder builder,
    String name,
    String child,
    String? prefix,
  ) {
    builder
      ..write('$name(onTap: ')
      ..addSimpleLinkedEdit('onTap', '${withPrefix(prefix, 'Do')}.nothing')
      ..write(', child: $child)');
  }
}

/// `ForEach(items, (item) => ..., key: (item) => item['id'])` around an
/// item of a list of widgets (`ForEach` cannot be the only child of a
/// widget), with the list to choose among the lists the file declares.
/// `ForEach` is not constant, so it is not offered in a constant context.
final class WrapWithForEach extends ResolvedCorrectionProducer {
  /// Creates the assist for [context].
  WrapWithForEach({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.wrapForEach',
    assistPriority,
    'Wrap with ForEach',
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  AssistKind get assistKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final widget = selectedWidget(node, selectionOffset, selectionLength);
    if (widget == null || widget.parent is! ListLiteral) return;
    if (widget.inConstantContext) return;
    final prefix = prefixOf(widget);
    final element = dslClass(unitResult.libraryFragment, prefix, 'ForEach');
    if (element == null) return;
    if (!fitsWhere(widget, typeOf(element, typeProvider), typeSystem)) return;
    final lists = _listsAround(widget);
    if (lists.isEmpty) return;
    final used = namesIn(widget);
    var item = 'item';
    for (var i = 2; used.contains(item); i++) {
      item = 'item$i';
    }
    final child = utils.getNodeText(widget);
    await builder.addDartFileEdit(file, (builder) {
      builder.addReplacement(SourceRange(widget.offset, widget.length), (
        builder,
      ) {
        builder
          ..write('${withPrefix(prefix, 'ForEach')}(')
          ..addLinkedEdit('items', (builder) {
            builder
              ..write(lists.first)
              ..addSuggestions(LinkedEditSuggestionKind.VARIABLE, lists);
          })
          ..write(", ($item) => $child, key: ($item) => $item['id'])");
      });
    });
  }

  /// The lists of the DSL (an `Expr` of a `List`) that [widget] sees: the
  /// top-level variables of the library and the parameters of the
  /// functions around it.
  List<String> _listsAround(AstNode widget) {
    final names = <String>[];
    for (AstNode? at = widget.parent; at != null; at = at.parent) {
      final List<FormalParameterElement>? parameters = switch (at) {
        FunctionExpression(:final declaredFragment?) =>
          declaredFragment.element.formalParameters,
        MethodDeclaration(:final declaredFragment?) =>
          declaredFragment.element.formalParameters,
        _ => null,
      };
      for (final parameter in parameters ?? const <FormalParameterElement>[]) {
        if (_isList(parameter.type)) names.add(parameter.name!);
      }
    }
    for (final variable in libraryElement2.topLevelVariables) {
      if (_isList(variable.type)) names.add(variable.name!);
    }
    return names;
  }

  static bool _isList(DartType type) {
    if (type is! InterfaceType) return false;
    for (final candidate in [type, ...type.allSupertypes]) {
      if (isCore(candidate.element, 'Expr')) {
        final value = candidate.typeArguments.firstOrNull;
        return value != null && value.isDartCoreList;
      }
    }
    return false;
  }
}
