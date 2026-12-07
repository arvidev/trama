/// A path into JSON: string keys and integer indexes.
///
/// State paths start at the root they belong to, as
/// `['state', 'cart', 'items', 0]`; the state middlewares and observers see
/// them relative to the state, as `['cart', 'items', 0]`.
typedef TramaPath = List<Object>;

/// The text form of [path], such as `root.children[2].on`: keys are joined
/// by `.` and integer indexes are written in brackets.
///
/// ```dart
/// formatPath(['cart', 'items', 0, 'name']); // cart.items[0].name
/// ```
String formatPath(TramaPath path) {
  final buffer = StringBuffer();
  for (final segment in path) {
    if (segment is int) {
      buffer.write('[$segment]');
    } else {
      if (buffer.isNotEmpty) buffer.write('.');
      buffer.write(segment);
    }
  }
  return buffer.toString();
}
