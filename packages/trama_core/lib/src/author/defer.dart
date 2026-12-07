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
///   params: {'user': env['user']['id']},
///   placeholder: const SizedBox(height: 120),
/// )
/// ```
final class Defer extends StatelessWidget {
  /// Loads the screen [source] with [params].
  const Defer({
    super.key,
    required this.source,
    this.params,
    this.placeholder,
    this.error,
  });

  /// The full id of the screen, such as `offers/featured`, or an expression.
  final Object source;

  /// The parameters of the loaded screen.
  final Map<String, Object?>? params;

  /// Shown while the part loads.
  final Widget? placeholder;

  /// Shown when the part fails.
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    if (source is String && !_hasMarker(source) && !ScreenId.isValid(source)) {
      _fail(
        'Defer(source: "$source"): use the full screen id, as '
        '"offers/featured"',
      );
    }
    return Node(
      deferSpec,
      key: key,
      props: {'source': source, 'params': params},
      slots: {'placeholder': placeholder, 'error': error},
    );
  }
}
