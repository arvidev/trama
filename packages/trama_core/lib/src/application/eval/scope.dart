import '../../domain/protocol/path.dart';
import '../../domain/values.dart';

/// Chained local variables: repeated items, arguments and action results.
///
/// Expressions look a name up in the scope first and fall back to the
/// state. A renderer passes the item of a `for` (with an alias to its state
/// path, so `bind` and `set` on it write the list), the arguments of a
/// template and the `event` of a handler through child scopes.
///
/// ```dart
/// final scope = TramaSession.rootScope.child(
///   {'item': {'id': 1}, 'index': 0},
///   aliases: {'item': ['state', 'items', 0]},
/// );
/// ```
class Scope {
  /// The empty scope at the top of every chain.
  const Scope.root() : parent = null, values = const {}, aliases = const {};

  const Scope._(this.parent, this.values, this.aliases);

  /// The enclosing scope, or `null` at the root.
  final Scope? parent;

  /// The variables declared at this level.
  final Map<String, Object?> values;

  /// State paths that variables of this level stand for, so that writes to
  /// an item of `for` reach the state.
  final Map<String, TramaPath> aliases;

  /// A nested scope with [values] and their [aliases].
  Scope child(
    Map<String, Object?> values, {
    Map<String, TramaPath> aliases = const {},
  }) => Scope._(this, values, aliases);

  /// Whether [name] is declared here or in a parent.
  bool has(String name) {
    for (Scope? scope = this; scope != null; scope = scope.parent) {
      if (scope.values.containsKey(name)) return true;
    }
    return false;
  }

  /// The value of [name], from the nearest level that declares it.
  Object? lookup(String name) {
    for (Scope? scope = this; scope != null; scope = scope.parent) {
      if (scope.values.containsKey(name)) return scope.values[name];
    }
    return null;
  }

  /// The state path [name] stands for, if any.
  TramaPath? alias(String name) {
    for (Scope? scope = this; scope != null; scope = scope.parent) {
      if (scope.values.containsKey(name)) return scope.aliases[name];
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Scope) return false;
    if (parent != other.parent) return false;
    if (values.length != other.values.length) return false;
    if (aliases.length != other.aliases.length) return false;
    for (final entry in values.entries) {
      if (!other.values.containsKey(entry.key)) return false;
      final theirs = other.values[entry.key];
      final mine = entry.value;
      if (identical(mine, theirs)) continue;
      if (tramaIsPrimitive(mine) && mine == theirs) continue;
      return false;
    }
    for (final entry in aliases.entries) {
      final theirs = other.aliases[entry.key];
      if (theirs == null || theirs.length != entry.value.length) return false;
      for (var i = 0; i < theirs.length; i++) {
        if (theirs[i] != entry.value[i]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(parent, values.length, aliases.length);
}
