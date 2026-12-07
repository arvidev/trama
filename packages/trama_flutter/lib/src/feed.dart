import 'package:flutter/widgets.dart';
import 'package:trama_core/trama.dart';

/// What a scrollable bound to a feed shows by itself where its node has no
/// slot of its own, handed to a [FeedPlaceholderBuilder].
///
/// [slot] is the slot it stands for: `loading` (the first page is on its
/// way, in place of the items), `error` (the first page failed, in place of
/// the items), `loadingMore` (the next page is on its way, after the items)
/// or `moreError` (the next page failed, after the items). [retry] asks for
/// the page again.
final class FeedPlaceholder {
  /// Describes the placeholder of [slot] of the feed [feed].
  const FeedPlaceholder({
    required this.slot,
    required this.feed,
    required this.retry,
    this.error,
  });

  /// `loading`, `error`, `loadingMore` or `moreError`.
  final String slot;

  /// The name of the feed.
  final String feed;

  /// Why the page failed, as `{type, message, data}`; `null` while loading.
  final Map<String, Object?>? error;

  /// Asks for the page that failed again (`loadMore`).
  final VoidCallback retry;

  /// Whether a page failed (`error` or `moreError`).
  bool get failed => slot == 'error' || slot == 'moreError';

  /// Whether it stands after the items (`loadingMore` or `moreError`), as
  /// the footer of the list.
  bool get footer => slot == 'loadingMore' || slot == 'moreError';

  /// The `message` of [error], or `null`.
  String? get message => switch (error?['message']) {
    null => null,
    final Object message => tramaString(message),
  };
}

/// Builds the [FeedPlaceholder] of a scrollable bound to a feed. Register
/// one with `registry.feedPlaceholder`; `coreWidgets` registers
/// [basicFeedPlaceholder] and `materialComponents` one with Material.
///
/// ```dart
/// registry.feedPlaceholder(
///   (context, placeholder) => placeholder.failed
///       ? BrandRetry(message: placeholder.message, onRetry: placeholder.retry)
///       : const BrandSpinner(),
///   override: true,
/// );
/// ```
typedef FeedPlaceholderBuilder = Widget Function(
  BuildContext context,
  FeedPlaceholder placeholder,
);

/// The [FeedPlaceholder] of `coreWidgets`, without a design: the text
/// `Loading` while a page is on its way, the message and `Try again` when
/// it fails.
Widget basicFeedPlaceholder(BuildContext context, FeedPlaceholder placeholder) {
  if (!placeholder.failed) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Semantics(liveRegion: true, child: const Text('Loading')),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(placeholder.message ?? 'Something went wrong'),
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: placeholder.retry,
            behavior: HitTestBehavior.opaque,
            child: const Text('Try again'),
          ),
        ),
      ],
    ),
  );
}
