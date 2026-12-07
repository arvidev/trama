/// The message of the codec when two nodes of a document have the same
/// `id`; the export reads it back with [repeatedIdPattern] and reports it
/// as `duplicate-node-id`.
String repeatedIdMessage(String id, String first) =>
    'id "$id" is repeated in the document; the first is at $first';

/// Matches [repeatedIdMessage]: group 1 is the id, group 2 the path of the
/// first node.
final repeatedIdPattern = RegExp(
  r'^id "(.*)" is repeated in the document; the first is at (\S+)$',
);
