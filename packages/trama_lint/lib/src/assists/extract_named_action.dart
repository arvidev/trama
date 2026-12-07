import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/assist/assist.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';

import '../dsl.dart';
import 'support.dart';

/// Moves a chain that starts with `Do` (with its `then`, `onError`,
/// `whenComplete` and `into`) to a top-level
/// `final name = NamedAction<void>('name', build: (_) => ...)`, and calls
/// it with `Do.run(name)` where it was. The `policy` and `debounce` of an
/// event stay at the call.
///
/// Not offered when the chain reads what a top-level declaration cannot
/// see (local variables, parameters such as the item of a `ForEach`,
/// members of the class), a local of the sequence it does not fill
/// itself, or has a `Do.returns` (which would end the new action instead).
final class ExtractNamedAction extends ResolvedCorrectionProducer {
  /// Creates the assist for [context].
  ExtractNamedAction({required super.context});

  static const _kind = AssistKind(
    'trama_lint.assist.extractNamedAction',
    assistPriority,
    'Extract to a NamedAction',
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  AssistKind get assistKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final chain = _selectedChain();
    if (chain == null) return;
    final root = _rootOf(chain);
    if (root == null || !_movable(chain)) return;
    final member = topLevelOf(chain);
    if (member == null) return;
    final dotted = importPrefixOf(root);
    final prefix = dotted.isEmpty
        ? null
        : dotted.substring(0, dotted.length - 1);
    final fragment = unitResult.libraryFragment;
    if (dslClass(fragment, prefix, 'NamedAction') == null) return;
    final name = freeName(fragment, 'newAction');
    final body = utils.replaceSourceIndent(
      utils.getNodeText(chain),
      utils.getLinePrefix(chain.offset),
      '',
    );
    final eol = utils.endOfLine;
    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addInsertion(member.offset, (builder) {
          builder
            ..write('final ')
            ..addSimpleLinkedEdit('name', name)
            ..write(" = ${withPrefix(prefix, 'NamedAction')}<void>('")
            ..addSimpleLinkedEdit('name', name)
            ..write("', build: (_) => $body);$eol$eol");
        })
        ..addReplacement(SourceRange(chain.offset, chain.length), (builder) {
          builder
            ..write('${dotted}Do.run(')
            ..addSimpleLinkedEdit('name', name)
            ..write(')');
        });
    });
  }

  /// The chain under the cursor: a call of `Do` with the cursor on `Do` or
  /// on its method, grown with the methods chained after it; or a chain
  /// that starts with `Do`, selected whole.
  Expression? _selectedChain() {
    final covered = node;
    if (selectionLength > 0 &&
        covered is Expression &&
        covered.offset == selectionOffset &&
        covered.end == selectionEnd) {
      return isCoreType(covered.staticType, 'Action') &&
              _rootOf(covered) != null
          ? covered
          : null;
    }
    final call = covered.thisOrAncestorMatching(
      (at) =>
          at is MethodInvocation &&
          _isDo(at) &&
          selectionOffset >= at.offset &&
          selectionEnd <= at.methodName.end,
    );
    if (call is! MethodInvocation) return null;
    Expression chain = call;
    while (true) {
      final parent = chain.parent;
      if (parent is! MethodInvocation ||
          !identical(parent.target, chain) ||
          !isActionMethod(parent, _chained)) {
        return chain;
      }
      chain = parent;
    }
  }

  /// The methods of `Action` that stay in the extracted chain.
  static const _chained = {
    'then',
    'onError',
    'onErrorDo',
    'whenComplete',
    'into',
  };

  static bool _isDo(MethodInvocation node) =>
      isCoreType(node.realTarget?.staticType, 'DoActions');

  /// The call of `Do` that [chain] starts with, or `null`.
  static MethodInvocation? _rootOf(Expression chain) {
    var at = chain;
    while (at is MethodInvocation) {
      if (_isDo(at)) return at;
      final target = at.realTarget;
      if (target == null) return null;
      at = target;
    }
    return null;
  }

  static bool _movable(Expression chain) {
    final check = _Movable(chain);
    chain.accept(check);
    return check.movable && check.localsRead.difference(check.filled).isEmpty;
  }
}

final class _Movable extends RecursiveAstVisitor<void> {
  _Movable(this.chain);

  final Expression chain;
  bool movable = true;

  /// The locals of the sequence (`local(...)`) the chain reads and fills.
  final localsRead = <Element>{};
  final filled = <Element>{};

  @override
  void visitThisExpression(ThisExpression node) => movable = false;

  @override
  void visitSuperExpression(SuperExpression node) => movable = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (isDoCall(node, {'returns'})) movable = false;
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdCoreClass(node, {'Return'}) != null) movable = false;
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is LocalVariableElement || element is FormalParameterElement) {
      final at = element!.firstFragment.offset;
      if (at < chain.offset || at >= chain.end) movable = false;
      return;
    }
    final previous = node.beginToken.previous?.lexeme;
    final hasTarget = previous == '.' || previous == '?.' || previous == '..';
    if (!hasTarget &&
        element is ExecutableElement &&
        !element.isStatic &&
        element.enclosingElement is InterfaceElement) {
      movable = false;
      return;
    }
    final variable = refElement(node);
    if (variable is TopLevelVariableElement && _isLocal(variable.type)) {
      localsRead.add(variable);
      final parameter = switch (node.parent) {
        NamedArgument(:final name) => name.lexeme,
        _ => node.correspondingParameter?.name,
      };
      if (const {'into', 'result', 'target'}.contains(parameter)) {
        filled.add(variable);
      }
    }
  }

  /// Whether [type] is a `Ref` itself, what `local(...)` returns (a state
  /// is a `StateRef`, a parameter a `ParamRef`).
  static bool _isLocal(DartType type) =>
      type is InterfaceType && isCore(type.element, 'Ref');
}
