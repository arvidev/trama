/// The entry point of the `trama_lint` analyzer plugin, loaded by the Dart
/// Analysis Server (in the IDE, `dart analyze` and `flutter analyze`).
///
/// Enable it from the `analysis_options.yaml` of the project:
///
/// ```yaml
/// include: package:trama_lint/strict.yaml
/// ```
library;

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/assists/create_component_spec.dart';
import 'src/assists/extract_named_action.dart';
import 'src/assists/remove_node.dart';
import 'src/assists/wrap_node.dart';
import 'src/rules/app_name_needs_namespace.dart';
import 'src/rules/avoid_expr_equality.dart';
import 'src/rules/avoid_expr_null_comparison.dart';
import 'src/rules/component_outside_contract.dart';
import 'src/rules/dsl_import_needs_prefix.dart';
import 'src/rules/duplicate_node_key.dart';
import 'src/rules/input_action_without_debounce.dart';
import 'src/rules/missing_foreach_key.dart';
import 'src/rules/result_after_on_error.dart';
import 'src/rules/screen_id_mismatch.dart';
import 'src/rules/screen_imports_flutter.dart';
import 'src/rules/screen_not_exported.dart';
import 'src/rules/unhandled_request_error.dart';
import 'src/rules/unused_declarations.dart';

/// The plugin instance the analysis server looks for.
final plugin = TramaLintPlugin();

/// Registers the rules, quick fixes and assists of `trama_lint`.
final class TramaLintPlugin extends Plugin {
  @override
  String get name => 'trama_lint';

  @override
  void register(PluginRegistry registry) {
    // Every rule is on by default, with the severity of its code; the
    // presets only change severities.
    registry
      ..registerWarningRule(AvoidExprEquality())
      ..registerWarningRule(AvoidExprNullComparison())
      ..registerWarningRule(UnhandledRequestError())
      ..registerWarningRule(UnusedState())
      ..registerWarningRule(UnusedParam())
      ..registerWarningRule(MissingForEachKey())
      ..registerWarningRule(DuplicateNodeKey())
      ..registerWarningRule(AppNameNeedsNamespace())
      ..registerWarningRule(ScreenImportsFlutter())
      ..registerWarningRule(ScreenNotExported())
      ..registerWarningRule(ScreenIdMismatch())
      ..registerWarningRule(DslImportNeedsPrefix())
      ..registerWarningRule(InputActionWithoutDebounce())
      ..registerWarningRule(ComponentOutsideContract())
      ..registerWarningRule(ResultAfterOnError())
      ..registerFixForRule(AvoidExprEquality.code, UseExprEquality.new)
      ..registerFixForRule(
        AvoidExprNullComparison.code,
        UseExprNullComparison.new,
      )
      ..registerFixForRule(UnhandledRequestError.code, AddOnError.new)
      ..registerFixForRule(UnusedState.code, RemoveUnusedDeclaration.new)
      ..registerFixForRule(UnusedParam.code, RemoveUnusedDeclaration.new)
      ..registerFixForRule(MissingForEachKey.code, AddForEachKey.new)
      ..registerFixForRule(AppNameNeedsNamespace.code, AddNamespace.new)
      ..registerFixForRule(ScreenImportsFlutter.code, RemoveFlutterImport.new)
      ..registerFixForRule(ScreenIdMismatch.code, FixScreenId.new)
      ..registerFixForRule(DslImportNeedsPrefix.code, AddDslPrefix.new)
      ..registerFixForRule(InputActionWithoutDebounce.code, AddDebounce.new)
      ..registerFixForRule(ResultAfterOnError.code, GuardResult.new)
      // The widgets of the DSL are not Flutter widgets, so Dart's own
      // "Wrap with widget" assists do not apply to them.
      ..registerAssist(WrapWithVisibility.new)
      ..registerAssist(WrapWithColumn.new)
      ..registerAssist(WrapWithRow.new)
      ..registerAssist(WrapWithPadding.new)
      ..registerAssist(WrapWithCenter.new)
      ..registerAssist(WrapWithGestureDetector.new)
      ..registerAssist(WrapWithForEach.new)
      ..registerAssist(RemoveNodeKeepChild.new)
      ..registerAssist(ExtractNamedAction.new)
      ..registerAssist(CreateComponentSpec.new);
  }
}
