import 'package:trama/widgets.dart';

/// The offer of the week, owned by the marketing team and loaded by
/// `defer` into the home. Its terms open in a bottom sheet with a node of
/// this screen.
final class HomeBannerScreen extends Screen {
  HomeBannerScreen() : super('market/home_banner');

  /// Where the banner shows, for the copy.
  late final placement = param<String?>('placement');

  @override
  List<ParamRef<Object?>> get params => [placement];

  @override
  Widget build() => Card(
    key: const Key('offer-card'),
    color: const Color.token('primaryContainer'),
    child: Padding(
      padding: const .all(16),
      child: Row(
        spacing: 12,
        children: [
          const Icon(Icons.local_shipping),
          const Expanded(
            child: Text(
              'Free delivery on orders over \$30 this week',
              key: Key('offer-text'),
              style: TextStyle.token('titleSmall'),
            ),
          ),
          TextButton(
            key: const Key('offer-terms'),
            onPressed: Do.showModalBottomSheet(
              showDragHandle: true,
              child: Padding(
                padding: const .all(24),
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  spacing: 12,
                  children: [
                    const Text(
                      'Offer terms',
                      style: TextStyle.token('titleLarge'),
                    ),
                    Text(
                      'Valid until Sunday for one order per customer. '
                      'Shown on the ${placement.orElse(const .literal('app'))}.',
                      key: const Key('offer-terms-text'),
                    ),
                    FilledButton(
                      key: const Key('offer-terms-close'),
                      onPressed: Do.pop(),
                      child: const Text('Got it'),
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('Terms'),
          ),
        ],
      ),
    ),
  );
}
