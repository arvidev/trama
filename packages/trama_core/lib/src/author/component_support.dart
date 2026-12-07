part of 'author.dart';

/// Throws an [AuthorException] with [message], prefixed by where the
/// screen is being generated, as `screen "shop/home" > column > box`.
///
/// For the DSL classes of component packages (such as `package:trama`),
/// which check their arguments in `build` the same way the core does.
Never failAuthoring(String message) => _fail(message);

/// Whether [text] carries an expression: a Dart string that interpolated
/// an `Expr`, such as `'Hi, $name'`.
///
/// For the DSL classes of component packages (such as `package:trama`),
/// which treat such texts differently from plain constants.
bool containsExpression(String text) => _hasMarker(text);
