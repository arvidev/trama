import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/assist/assist.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';

import '../dsl.dart';
import 'support.dart';

/// Replaces the widget of the DSL under the cursor with its only child:
/// offered when a single argument holds widgets (`child:`, or a
/// `children:` with one item) and the child fits where the widget was.
final class RemoveNodeKeepChild extends ResolvedCorrectionProducer {
  /// Creates the assist for [context].
  RemoveNodeKeepChild({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.removeNodeKeepChild',
    assistPriority,
    'Remove this node, keeping its child',
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  AssistKind get assistKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final widget = selectedWidget(node, selectionOffset, selectionLength);
    if (widget == null) return;
    final child = _onlyChild(widget.argumentList);
    if (child == null) return;
    final type = child.staticType;
    if (type == null || !fitsWhere(widget, type, typeSystem)) return;
    final text = utils.getNodeText(child);
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        SourceRange(widget.offset, widget.length),
        text,
      );
    });
  }

  /// The child of the widget when exactly one of [arguments] holds widgets
  /// and holds one, else `null`.
  static Expression? _onlyChild(ArgumentList arguments) {
    Expression? only;
    var holders = 0;
    for (final argument in arguments.arguments) {
      final value = argument.argumentExpression;
      if (isCoreType(value.staticType, 'Widget')) {
        holders++;
        only = value;
      } else if (value is ListLiteral && _holdsWidgets(value)) {
        holders++;
        only = switch (value.elements) {
          [final Expression item] when isCoreType(item.staticType, 'Widget') =>
            item,
          _ => null,
        };
      }
    }
    return holders == 1 ? only : null;
  }

  static bool _holdsWidgets(ListLiteral list) {
    final type = list.staticType;
    return type is InterfaceType &&
        isCoreType(type.typeArguments.firstOrNull, 'Widget');
  }
}
