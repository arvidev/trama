/// Which route `popUntil` and `pushAndRemoveUntil` stop at: the first
/// route of the navigator, or the route whose name (`RouteSettings.name`)
/// is [name], a screen id (`shop/home`) or a route name (`/home`).
///
/// In the protocol it is a text: `"first"` or the name.
///
/// ```json
/// {"do": "popUntil", "until": "shop/home"}
/// {"do": "pushAndRemoveUntil", "screen": "auth/login", "until": "first"}
/// ```
final class RouteMatch {
  /// The first route of the navigator.
  const RouteMatch.first() : name = null;

  /// The route named [name].
  const RouteMatch.named(String this.name);

  /// `"first"` or a route name, as the protocol writes it.
  factory RouteMatch.parse(String text) =>
      text == firstName ? const RouteMatch.first() : RouteMatch.named(text);

  /// The text that means the first route.
  static const firstName = 'first';

  /// The route name to stop at, or `null` for the first route.
  final String? name;

  /// Whether this is the first route of the navigator.
  bool get isFirst => name == null;

  /// Whether a route with [routeName], [first] or not, is the one to stop
  /// at.
  bool matches(String? routeName, {required bool first}) =>
      isFirst ? first : routeName == name;

  @override
  bool operator ==(Object other) => other is RouteMatch && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => name ?? firstName;
}
