import 'document.dart';

/// A feature of the expression grammar that arrived in version [since], and
/// how to tell whether a document uses it.
///
/// The export writes the smallest `requires.expr` a document needs: the
/// largest [since] among the features it uses, or the first version when
/// it uses none. A screen that does not use anything new keeps opening in
/// the apps that only read the first grammar. The protocol (`sdui`) has no
/// such list: the export always writes the version of the SDK, and it
/// changes only when the format breaks.
///
/// ```dart
/// // Hypothetical: if grammar 2 added a `??` operator.
/// VersionedFeature('??', 2, (document) => usesCoalesce(document))
/// ```
final class VersionedFeature {
  /// A feature called [name], available from version [since], that a
  /// document uses when [usedBy] is true.
  const VersionedFeature(this.name, this.since, this.usedBy);

  /// A short name, for messages.
  final String name;

  /// The first version with the feature.
  final int since;

  /// Whether the document uses the feature.
  final bool Function(TramaDocument document) usedBy;
}

/// Expression grammar features newer than grammar 1, oldest first. Empty
/// while grammar 1 is the only one.
const grammarFeatures = <VersionedFeature>[];

/// The first expression grammar version.
const firstGrammarVersion = 1;

/// The smallest expression grammar version (`requires.expr`) able to
/// evaluate [document]: the newest [VersionedFeature.since] among the
/// [features] it uses, or [firstGrammarVersion].
int minimumGrammarVersion(
  TramaDocument document, [
  List<VersionedFeature> features = grammarFeatures,
]) => _minimum(document, features, firstGrammarVersion);

int _minimum(
  TramaDocument document,
  List<VersionedFeature> features,
  int first,
) {
  var version = first;
  for (final feature in features) {
    if (feature.since > version && feature.usedBy(document)) {
      version = feature.since;
    }
  }
  return version;
}
