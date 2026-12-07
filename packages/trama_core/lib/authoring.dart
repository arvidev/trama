/// Helpers for packages that write DSL classes for their components, such
/// as `package:trama`: [failAuthoring] reports an `AuthorException` at the
/// place being generated, and [containsExpression] tells a plain text from
/// one that interpolated an expression.
///
/// Screens packages and design systems use `package:trama/widgets.dart`
/// instead.
library;

export 'src/author/author.dart' show containsExpression, failAuthoring;
