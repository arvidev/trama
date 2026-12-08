part of 'author.dart';

/// A deferred part: another screen (of any namespace) loaded later.
///
/// Generates `{"type": "defer", "source", "params", "slots":
/// {"placeholder", "error"}}`. The renderer shows [placeholder], asks the
/// `DeferResolver` of the app for [source] (by default, the repository
/// loads it as a screen id) and shows the part with its own state, the
/// [params] as its `params` and the `env` of the parent. Parts of the same
/// frame are resolved together.
///
/// ```dart
/// Defer(
///   source: 'promo/banner',
///   params: {'user': env['user']['id'], 'slot': .literal('home')},
///   placeholder: const SizedBox(height: 120),
/// )
/// ```
final class Defer extends TramaWidget {
  /// Loads the screen [source] with [params].
  const Defer({
    super.key,
    required this.source,
    this.params,
    this.placeholder,
    this.error,
  });

  /// The full id of the screen, such as `offers/featured`: a constant, a
  /// text that interpolates expressions (`'offers/$slug'`) or an
  /// expression as the whole text (`id.asText`).
  final String source;

  /// The parameters of the loaded screen, each a [Value].
  final Map<String, Value<Object?>>? params;

  /// Shown while the part loads.
  final Widget? placeholder;

  /// Shown when the part fails.
  final Widget? error;

  @override
  String get type => 'defer';

  @override
  void encode(NodeWriter w) {
    final source = this.source;
    if (!_hasMarker(source) && !ScreenId.isValid(source)) {
      _fail(
        'Defer(source: "$source"): use the full screen id, as '
        '"offers/featured"',
      );
    }
    w
      ..text('source', source)
      ..value('params', switch (params) {
        final params? => Value.literal(params),
        null => null,
      })
      ..slot('placeholder', placeholder)
      ..slot('error', error);
  }
}
