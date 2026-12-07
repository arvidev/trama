import '../../domain/contract/catalog.dart';
import '../../domain/contract/issue.dart';
import '../../domain/protocol/document.dart';

/// An extra validation rule of the app, added to `tramaValidate`.
///
/// Rules may forbid fixed texts, require ids, cap sizes and so on. They
/// report problems as [TramaIssue]s and never change the document. Add them
/// with `registry.validator(...)` for the app and with
/// `final validators = <TramaValidator>[...]` in the `lib/catalog.dart` of a
/// screens package for the export.
///
/// ```dart
/// final class NoHardcodedText implements TramaValidator {
///   @override
///   List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) {
///     final issues = <TramaIssue>[];
///     document.visitNodes((node) {
///       final text = node.props['text'];
///       if (node.type == 'text' && text is TramaConstant) {
///         issues.add(TramaIssue(
///           'hardcoded-text',
///           node.location,
///           'use a translation key instead of a fixed text',
///           severity: Severity.warning,
///         ));
///       }
///     });
///     return issues;
///   }
/// }
/// ```
abstract interface class TramaValidator {
  /// The problems [document] has under this rule, given [catalog].
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog);
}
