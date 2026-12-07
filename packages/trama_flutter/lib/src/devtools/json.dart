/// Turns [value] into JSON for the tab, cut to size: texts over
/// [maxText] characters, lists and maps over [maxItems] items and nesting
/// over [maxDepth] levels end in a note of what was left out; values that
/// are not JSON become their text.
Object? toolJson(Object? value, [int depth = 0]) {
  switch (value) {
    case null || bool() || int():
      return value;
    case double():
      return value.isFinite ? value : '$value';
    case String():
      return _text(value);
    case Map<Object?, Object?>():
      if (depth >= maxDepth) return '{${value.length} keys}';
      final json = <String, Object?>{};
      for (final MapEntry(:key, value: item) in value.entries) {
        if (json.length == maxItems) {
          json['...'] = '${value.length - maxItems} more';
          break;
        }
        json['$key'] = toolJson(item, depth + 1);
      }
      return json;
    case Iterable<Object?>():
      if (depth >= maxDepth) return '[${value.length} items]';
      final list = [
        for (final item in value.take(maxItems)) toolJson(item, depth + 1),
      ];
      final more = value.length - maxItems;
      if (more > 0) list.add('... $more more');
      return list;
    default:
      return _text('$value');
  }
}

/// The longest text sent whole.
const maxText = 4096;

/// The most items of a list or map sent.
const maxItems = 100;

/// The deepest nesting sent.
const maxDepth = 12;

String _text(String text) => text.length <= maxText
    ? text
    : '${text.substring(0, maxText)}... ${text.length - maxText} more';
