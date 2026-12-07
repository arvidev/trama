import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/assist/assist.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';

import '../dsl.dart';
import '../rules/component_outside_contract.dart';
import 'support.dart';

/// Moves the `ComponentSpec` written in place in a `Node`,
/// `Node(ComponentSpec('shop.map'), ...)`, to a top-level `const mapSpec`,
/// and points the node at it. A spec with only its name gets the props
/// (typed from their values when they are literals or expressions of a
/// known type, else `PropType.any`), events, children, slots, variant and
/// `bind` the node uses; a spec with more is moved as written.
final class CreateComponentSpec extends ResolvedCorrectionProducer {
  /// Creates the assist for [context].
  CreateComponentSpec({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.createComponentSpec',
    assistPriority,
    "Create the component spec '{0}'",
  );

  String _name = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get assistArguments => [_name];

  @override
  AssistKind get assistKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final found = _selected();
    if (found == null) return;
    final (:node, :spec) = found;
    final type = stringValue(firstPositional(spec.argumentList));
    final member = topLevelOf(node);
    if (type == null || member == null) return;
    final prefix = prefixOf(spec);
    final fragment = unitResult.libraryFragment;
    _name = freeName(fragment, _variableFor(type));
    final eol = utils.endOfLine;
    final String declaration;
    if (spec.argumentList.arguments.length > 1) {
      final text = utils.getNodeText(spec);
      final keyword = spec.keyword;
      final written = keyword == null
          ? text
          : text.substring(keyword.end - spec.offset).trimLeft();
      declaration =
          '${spec.isConst ? 'const' : 'final'} $_name = $written;$eol$eol';
    } else {
      final typed = const {
        'Prop',
        'PropType',
        'ChildPolicy',
      }.every((name) => dslElement(fragment, prefix, name) != null);
      final inferred = _inferred(node.argumentList, prefix, typed: typed);
      final literal = utils.getNodeText(spec.argumentList.arguments.first);
      declaration =
          'const $_name = ${withPrefix(prefix, 'ComponentSpec')}('
          '$literal${[for (final part in inferred) ', $part'].join()});'
          '$eol$eol';
    }
    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addSimpleInsertion(member.offset, declaration)
        ..addSimpleReplacement(SourceRange(spec.offset, spec.length), _name);
    });
  }

  /// The `Node` and its spec written in place: the cursor anywhere in the
  /// spec or on the name of the `Node`, or the `Node` selected whole.
  ({InstanceCreationExpression node, InstanceCreationExpression spec})?
  _selected() {
    final at = node.thisOrAncestorOfType<InstanceCreationExpression>();
    if (at == null) return null;
    if (at.parent?.parent case final InstanceCreationExpression owner
        when identical(inlineSpecOf(owner), at)) {
      return (node: owner, spec: at);
    }
    final spec = inlineSpecOf(at);
    if (spec == null) return null;
    final onName =
        selectionOffset >= at.offset && selectionEnd <= at.constructorName.end;
    final whole = selectionOffset == at.offset && selectionEnd == at.end;
    return onName || whole ? (node: at, spec: spec) : null;
  }

  /// `mapSpec` for `shop.map`.
  static String _variableFor(String type) {
    final last = type.split('.').last;
    final words = last.split(RegExp('[^A-Za-z0-9]+'))
      ..removeWhere((word) => word.isEmpty);
    if (words.isEmpty) return 'componentSpec';
    final name = [
      words.first[0].toLowerCase() + words.first.substring(1),
      for (final word in words.skip(1))
        word[0].toUpperCase() + word.substring(1),
      'Spec',
    ].join();
    return RegExp(r'^[a-z]').hasMatch(name) ? name : 'componentSpec';
  }

  /// The arguments of the spec that the arguments of the node ask for.
  static List<String> _inferred(
    ArgumentList node,
    String? prefix, {
    required bool typed,
  }) {
    String keys(Expression? map) => switch (map) {
      SetOrMapLiteral(:final elements) => [
        for (final entry in elements)
          if (entry case MapLiteralEntry(:final key)
              when stringValue(key) != null)
            key.toSource(),
      ].join(', '),
      _ => '',
    };
    String p(String name) => withPrefix(prefix, name);

    final parts = <String>[];
    final props = namedArgument(node, 'props')?.argumentExpression;
    if (typed && props is SetOrMapLiteral) {
      final entries = [
        for (final entry in props.elements)
          if (entry case MapLiteralEntry(:final key, :final value)
              when stringValue(key) != null)
            "${key.toSource()}: ${p('Prop')}(${p('PropType')}.${_typeOf(value)})",
      ];
      if (entries.isNotEmpty) parts.add('props: {${entries.join(', ')}}');
    }
    final variant = stringValue(
      namedArgument(node, 'variant')?.argumentExpression,
    );
    if (variant != null) parts.add("variants: {'$variant': {}}");
    final events = keys(namedArgument(node, 'on')?.argumentExpression);
    if (events.isNotEmpty) parts.add('events: {$events}');
    final slots = keys(namedArgument(node, 'slots')?.argumentExpression);
    if (slots.isNotEmpty) parts.add('slots: {$slots}');
    final lists = keys(namedArgument(node, 'listSlots')?.argumentExpression);
    if (lists.isNotEmpty) parts.add('listSlots: {$lists}');
    final children = namedArgument(node, 'children')?.argumentExpression;
    if (typed && children is ListLiteral && children.elements.isNotEmpty) {
      parts.add('children: ${p('ChildPolicy')}.many');
    }
    if (typed && namedArgument(node, 'bind') != null) {
      parts.add('bind: ${p('PropType')}.any');
    }
    return parts;
  }

  /// The `PropType` of [value]: by its Dart type, or by the type of the
  /// `Expr` it is.
  static String _typeOf(Expression value) {
    var type = value.staticType;
    if (type is InterfaceType) {
      for (final candidate in [type, ...type.allSupertypes]) {
        if (isCore(candidate.element, 'Expr')) {
          type = candidate.typeArguments.firstOrNull;
          break;
        }
      }
    }
    if (type == null) return 'any';
    if (type.isDartCoreString) return 'string';
    if (type.isDartCoreInt) return 'integer';
    if (type.isDartCoreDouble || type.isDartCoreNum) return 'number';
    if (type.isDartCoreBool) return 'boolean';
    if (type.isDartCoreList) return 'list';
    if (type.isDartCoreMap) return 'map';
    return 'any';
  }
}
