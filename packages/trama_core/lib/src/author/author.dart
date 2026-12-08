import 'dart:collection';
import 'dart:convert';

import '../domain/contract/catalog.dart';
import '../domain/contract/contract_checker.dart';
import '../domain/contract/core_catalog.dart';
import '../domain/contract/issue.dart';
import '../domain/contract/prop_type.dart';
import '../domain/contract/sdk_action_specs.dart';
import '../domain/contract/specs.dart';
import '../domain/contract/validator.dart';
import '../domain/errors.dart';
import '../domain/expr/ast.dart';
import '../domain/protocol/document.dart'
    show TramaConstant, TramaNode, TramaValue;
import '../domain/protocol/event_handler.dart';
import '../domain/protocol/feed.dart';
import '../domain/protocol/protocol.dart';
import '../domain/protocol/route_match.dart';
import '../domain/protocol/screen_id.dart';
import '../domain/values.dart' show tramaString, tramaTruthy;

part 'actions.dart';
part 'component_support.dart';
part 'context.dart';
part 'defer.dart';
part 'do.dart';
part 'document.dart';
part 'expr.dart';
part 'feed.dart';
part 'host_slot.dart';
part 'module.dart';
part 'node_contracts.dart';
part 'node_writer.dart';
part 'nodes.dart';
part 'print.dart';
part 'sources.dart';
part 'styles.dart';
part 'value.dart';
part 'values.dart';
part 'widgets.dart';

/// An authoring error: the screen written with the DSL cannot become a
/// valid document.
///
/// It is thrown while a screen is generated (`Screen.toJson`, and so by
/// `trama export`), never on the device. The [message] starts with
/// where the problem is, as `screen "shop/home" > column > button#buy`, and
/// usually says how to fix it:
///
/// ```dart
/// try {
///   screen.toJson();
/// } on AuthorException catch (error) {
///   print(error.message);
/// }
/// ```
final class AuthorException implements Exception {
  /// Creates the error with [message].
  AuthorException(this.message);

  /// What is wrong and, usually, how to fix it.
  final String message;

  @override
  String toString() => 'AuthorException: $message';
}
