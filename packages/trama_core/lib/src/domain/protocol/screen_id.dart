/// A screen id: namespace and path, such as `shop/cards/bill`.
///
/// The namespace (first segment, lowercase letters, digits and `_`) is the
/// folder of the manifest; the path (segments of lowercase letters, digits,
/// `_` and `-`) names the file inside it.
///
/// ```dart
/// final id = ScreenId.parse('shop/cards/bill');
/// id.namespace; // shop
/// id.path; // cards/bill
/// ScreenId.isValid('Shop/Home'); // false
/// ```
extension type const ScreenId._(String value) {
  /// Checks [value]; an invalid id is an [ArgumentError].
  factory ScreenId.parse(String value) {
    if (!isValid(value)) {
      throw ArgumentError.value(
        value,
        'screenId',
        'a screen id needs a namespace and a path, such as "example/home"',
      );
    }
    return ScreenId._(value);
  }

  static final _pattern = RegExp(r'^[a-z][a-z0-9_]*(/[a-z0-9_-]+)+$');

  /// Whether [value] is a valid screen id.
  static bool isValid(String value) => _pattern.hasMatch(value);

  /// The first segment, such as `example`.
  String get namespace => value.substring(0, value.indexOf('/'));

  /// Everything after the namespace, such as `cards/bill`.
  String get path => value.substring(value.indexOf('/') + 1);
}
