/// How serious a [TramaIssue] is. The export fails on errors and prints
/// warnings.
enum Severity {
  /// The document is invalid.
  error,

  /// The document works, but something looks wrong, as an unknown prop or
  /// a parameter `push` passes that the target does not declare.
  warning,
}

/// A problem found by validation, with a stable [code] and the JSON [path]
/// where it was found.
///
/// ```dart
/// for (final issue in tramaValidate(document, catalog)) {
///   print(issue);
///   // error unknown-identifier at root.children[0].text: "count" is
///   // neither state nor a local variable
/// }
/// ```
///
/// Tools should match on [code], which never changes; [message] is for
/// people. A `TramaValidator` reports its own issues with codes of its
/// choice.
final class TramaIssue {
  /// Creates an issue; [severity] defaults to [Severity.error].
  const TramaIssue(
    this.code,
    this.path,
    this.message, {
    this.severity = Severity.error,
  });

  /// A stable identifier, such as `unknown-identifier`.
  final String code;

  /// The JSON path of the problem, such as `root.children[2].on.tap[0]`.
  final String path;

  /// A human readable description.
  final String message;

  /// Whether this is an error or a warning.
  final Severity severity;

  @override
  String toString() =>
      '${severity == Severity.error ? 'error' : 'warning'} $code at $path: $message';
}
